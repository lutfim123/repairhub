import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/network/repairhub_api_client.dart';
import '../models/category_model.dart';
import '../models/notification_model.dart';
import '../models/service_item_model.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';

class SelectedBookingItem {
  const SelectedBookingItem({
    required this.item,
    this.quantity = 1,
    this.notes = '',
  });

  final RepairServiceItem item;
  final int quantity;
  final String notes;

  double get subtotal => item.estimatedPrice * quantity;

  SelectedBookingItem copyWith({
    int? quantity,
    String? notes,
  }) {
    return SelectedBookingItem(
      item: item,
      quantity: quantity ?? this.quantity,
      notes: notes ?? this.notes,
    );
  }
}

class RepairHubStore extends ChangeNotifier {
  /// In-memory / test constructor (kept compatible with deterministic widget tests).
  RepairHubStore({
    bool authenticated = false,
    UserRole initialRole = UserRole.user,
    this.useApi = false,
    RepairHubApiClient? apiClient,
    bool autoBootstrap = false,
  }) : _api = apiClient ?? RepairHubApiClient() {
    _authenticated = authenticated;
    if (!useApi) {
      _seedInitialData();
      _currentUser = initialRole == UserRole.admin ? _adminUser : _customerUser;
    } else {
      _seedPlaceholderUsers();
      _currentUser = initialRole == UserRole.admin ? _adminUser : _customerUser;
      if (autoBootstrap) {
        _initializing = true;
        bootstrap();
      }
    }
  }

  /// Production constructor connected to the Laravel 13 REST API + SharedPreferences.
  factory RepairHubStore.live({RepairHubApiClient? apiClient}) {
    return RepairHubStore(
      useApi: true,
      apiClient: apiClient,
      autoBootstrap: true,
    );
  }

  final bool useApi;
  final RepairHubApiClient _api;

  late AppUser _customerUser;
  late AppUser _adminUser;
  late AppUser _currentUser;
  late bool _authenticated;

  bool _initializing = false;
  bool _refreshing = false;
  String? _networkError;
  AdminDashboardSummary? _adminSummary;
  int? _apiUnreadCount;

  int _customerTabIndex = 0;
  int _adminTabIndex = 0;
  int? _pendingCatalogCategoryFilter;

  final List<ServiceCategory> _categories = <ServiceCategory>[];
  final List<RepairServiceItem> _items = <RepairServiceItem>[];
  final List<RepairTransaction> _transactions = <RepairTransaction>[];
  final List<AppNotification> _notifications = <AppNotification>[];
  final Map<int, SelectedBookingItem> _draftCart = <int, SelectedBookingItem>{};

  int _nextIdSeed = 100;

  bool get isInitializing => _initializing;
  bool get isRefreshing => _refreshing;
  String? get networkError => _networkError;
  String get apiBaseUrl => _api.baseUrl;

  bool get isAuthenticated => _authenticated;
  bool get isAdmin => _currentUser.role == UserRole.admin;
  AppUser get currentUser => _currentUser;

  int get customerTabIndex => _customerTabIndex;
  int get adminTabIndex => _adminTabIndex;
  int? get pendingCatalogCategoryFilter => _pendingCatalogCategoryFilter;

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  void clearNetworkError() {
    if (_networkError != null) {
      _networkError = null;
      notifyListeners();
    }
  }

  Future<void> bootstrap() async {
    if (!useApi) return;
    _initializing = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString(ApiConfig.prefsBaseUrlKey);
      if (savedUrl != null && savedUrl.trim().isNotEmpty) {
        _api.setBaseUrl(savedUrl);
      }

      final savedToken = prefs.getString(ApiConfig.prefsAuthTokenKey);
      final savedUserJson = prefs.getString(ApiConfig.prefsCachedUserKey);

      if (savedToken != null && savedToken.isNotEmpty) {
        _api.authToken = savedToken;
        if (savedUserJson != null && savedUserJson.isNotEmpty) {
          try {
            final map = jsonDecode(savedUserJson);
            if (map is Map<String, dynamic>) {
              _currentUser = AppUser.fromJson(map, baseUrl: _api.baseUrl);
              _authenticated = true;
            }
          } catch (_) {
            // Ignore malformed cached user
          }
        }
        await refreshAll();
      }
    } catch (_) {
      // Keep unauthenticated on unexpected storage error
    } finally {
      _initializing = false;
      notifyListeners();
    }
  }

  Future<String?> updateApiBaseUrl(
    String rawUrl, {
    bool testConnection = true,
  }) async {
    final normalized = ApiConfig.normalizeBaseUrl(rawUrl);
    final previous = _api.baseUrl;
    _api.setBaseUrl(normalized);

    if (useApi && testConnection) {
      try {
        await _api.fetchCategories();
      } on ApiException catch (e) {
        _api.setBaseUrl(previous);
        return e.detailedMessage;
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(ApiConfig.prefsBaseUrlKey, normalized);
    } catch (_) {
      // Ignore in test environments without SharedPreferences setup
    }

    _networkError = null;
    notifyListeners();
    if (_authenticated && useApi) {
      await refreshAll();
    }
    return null;
  }

  Future<void> _persistSession(String token, AppUser user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(ApiConfig.prefsAuthTokenKey, token);
      await prefs.setString(
        ApiConfig.prefsCachedUserKey,
        jsonEncode(user.toJson()),
      );
    } catch (_) {
      // Safe fallback in memory
    }
  }

  Future<void> _clearPersistedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(ApiConfig.prefsAuthTokenKey);
      await prefs.remove(ApiConfig.prefsCachedUserKey);
    } catch (_) {
      // Ignore
    }
  }

  Future<String?> refreshAll() async {
    if (!useApi) {
      notifyListeners();
      return null;
    }

    _refreshing = true;
    notifyListeners();

    try {
      final user = await _api.fetchProfile();
      _currentUser = user;
      _authenticated = true;
      if (_api.authToken != null) {
        await _persistSession(_api.authToken!, user);
      }

      final catsFuture = _api.fetchCategories();
      final itemsFuture = _api.fetchItems();
      final txFuture = _api.fetchTransactions(currentUser: user);
      final notifFuture = _api.fetchNotifications(targetRole: user.role);

      final cats = await catsFuture;
      final items = await itemsFuture;
      final txs = await txFuture;
      final (notifs, unread) = await notifFuture;

      AdminDashboardSummary? adminSum;
      if (user.role == UserRole.admin) {
        adminSum = await _api.fetchAdminDashboard();
      }

      _categories
        ..clear()
        ..addAll(cats);
      _items
        ..clear()
        ..addAll(items);
      _transactions
        ..clear()
        ..addAll(txs);
      _notifications
        ..clear()
        ..addAll(notifs);
      _apiUnreadCount = unread;
      _adminSummary = adminSum;
      _networkError = null;
      return null;
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.unauthorized) {
        _api.authToken = null;
        _authenticated = false;
        _networkError = null;
        await _clearPersistedSession();
        return e.detailedMessage;
      }
      _networkError = e.detailedMessage;
      return e.detailedMessage;
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }

  void setCustomerTab(int index, {int? categoryFilter}) {
    _customerTabIndex = index;
    if (categoryFilter != null) {
      _pendingCatalogCategoryFilter = categoryFilter;
    }
    notifyListeners();
  }

  void clearPendingCatalogCategoryFilter() {
    _pendingCatalogCategoryFilter = null;
  }

  void setAdminTab(int index) {
    _adminTabIndex = index;
    notifyListeners();
  }

  // ================= AUTH ACTIONS =================

  Future<String?> login({
    required String email,
    String password = '',
    UserRole? forceRole,
  }) async {
    if (!useApi) {
      final bool asAdmin = forceRole == UserRole.admin ||
          email.trim().toLowerCase().contains('admin');
      _currentUser = asAdmin ? _adminUser : _customerUser;
      _authenticated = true;
      _customerTabIndex = 0;
      _adminTabIndex = 0;
      notifyListeners();
      return null;
    }

    try {
      final (token, user) = await _api.login(
        email: email,
        password: password,
      );
      _api.authToken = token;
      _currentUser = user;
      _authenticated = true;
      _customerTabIndex = 0;
      _adminTabIndex = 0;
      _draftCart.clear();
      _networkError = null;
      await _persistSession(token, user);
      await refreshAll();
      return null;
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  Future<String?> register({
    required String name,
    required String email,
    String password = '',
    String? passwordConfirmation,
    String? phone,
    String? address,
  }) async {
    if (!useApi) {
      _customerUser = AppUser(
        id: 2,
        name: name.trim(),
        email: email.trim(),
        role: UserRole.user,
        phone: phone?.trim().isEmpty == true ? null : phone?.trim(),
        address: address?.trim().isEmpty == true ? null : address?.trim(),
      );
      _currentUser = _customerUser;
      _authenticated = true;
      _customerTabIndex = 0;
      notifyListeners();
      return null;
    }

    try {
      await _api.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation ?? password,
        phone: phone,
        address: address,
      );
      return await login(email: email, password: password);
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  Future<void> logout() async {
    if (useApi && _api.authToken != null) {
      try {
        await _api.logout();
      } catch (_) {
        // Always clear local token even if offline
      }
      _api.authToken = null;
      await _clearPersistedSession();
    }
    _authenticated = false;
    _networkError = null;
    _draftCart.clear();
    notifyListeners();
  }

  // ================= CATALOG GETTERS & DRAFT CART =================

  List<ServiceCategory> get categories {
    if (useApi) {
      return List<ServiceCategory>.unmodifiable(_categories);
    }
    return _categories.map((cat) {
      final count = _items.where((it) => it.categoryId == cat.id).length;
      return cat.copyWith(itemsCount: count);
    }).toList(growable: false);
  }

  ServiceCategory? categoryById(int id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<RepairServiceItem> get allItems =>
      List<RepairServiceItem>.unmodifiable(_items);

  List<RepairServiceItem> get activeItems =>
      _items.where((it) => it.isActive).toList(growable: false);

  List<RepairServiceItem> get latestActiveItems =>
      activeItems.take(4).toList(growable: false);

  List<SelectedBookingItem> get draftCartItems =>
      _draftCart.values.toList(growable: false);

  int get draftCartCount => _draftCart.length;

  double get draftCartTotal =>
      _draftCart.values.fold<double>(0, (sum, entry) => sum + entry.subtotal);

  bool isInDraftCart(int itemId) => _draftCart.containsKey(itemId);

  void toggleDraftItem(RepairServiceItem item) {
    if (_draftCart.containsKey(item.id)) {
      _draftCart.remove(item.id);
    } else {
      _draftCart[item.id] = SelectedBookingItem(item: item);
    }
    notifyListeners();
  }

  void addDraftItem(RepairServiceItem item) {
    if (!_draftCart.containsKey(item.id)) {
      _draftCart[item.id] = SelectedBookingItem(item: item);
      notifyListeners();
    }
  }

  void removeDraftItem(int itemId) {
    if (_draftCart.remove(itemId) != null) {
      notifyListeners();
    }
  }

  void updateDraftQuantity(int itemId, int quantity) {
    final existing = _draftCart[itemId];
    if (existing == null) return;
    final clamped = quantity.clamp(1, 50);
    _draftCart[itemId] = existing.copyWith(quantity: clamped);
    notifyListeners();
  }

  void updateDraftNotes(int itemId, String notes) {
    final existing = _draftCart[itemId];
    if (existing == null) return;
    _draftCart[itemId] = existing.copyWith(notes: notes);
    notifyListeners();
  }

  // ================= TRANSACTIONS & NOTIFICATIONS GETTERS =================

  List<RepairTransaction> get allTransactions =>
      List<RepairTransaction>.unmodifiable(_transactions);

  List<RepairTransaction> get customerTransactions {
    if (useApi) {
      return List<RepairTransaction>.unmodifiable(_transactions);
    }
    return _transactions
        .where((tx) => tx.customerId == _customerUser.id)
        .toList(growable: false);
  }

  List<RepairTransaction> get customerActiveTransactions => customerTransactions
      .where((tx) => tx.status.isActive)
      .toList(growable: false);

  int get customerCompletedCount => customerTransactions
      .where((tx) => tx.status == RepairStatus.completed)
      .length;

  RepairTransaction? transactionById(int id) {
    for (final tx in _transactions) {
      if (tx.id == id) return tx;
    }
    return null;
  }

  double get adminTotalRevenue {
    if (useApi && _adminSummary != null) {
      return _adminSummary!.totalRevenue;
    }
    return _transactions
        .where((tx) => tx.status == RepairStatus.completed)
        .fold<double>(
            0, (sum, tx) => sum + (tx.finalCost ?? tx.estimatedTotal));
  }

  int get totalCustomersCount {
    if (useApi && _adminSummary != null) {
      return _adminSummary!.totalCustomers;
    }
    return _transactions.map((t) => t.customerId).toSet().length + 21;
  }

  int queueCountForStatus(RepairStatus status) =>
      _transactions.where((tx) => tx.status == status).length;

  List<RepairTransaction> transactionsByStatus(RepairStatus status) =>
      _transactions
          .where((tx) => tx.status == status)
          .toList(growable: false);

  List<AppNotification> notificationsForCurrentRole({bool unreadOnly = false}) {
    final role = _currentUser.role;
    return _notifications
        .where((n) =>
            (useApi || n.targetRole == role) && (!unreadOnly || !n.isRead))
        .toList(growable: false);
  }

  int get unreadNotificationsCount {
    if (useApi && _apiUnreadCount != null) {
      return _apiUnreadCount!;
    }
    return _notifications
        .where((n) =>
            (useApi || n.targetRole == _currentUser.role) && !n.isRead)
        .length;
  }

  Future<void> markNotificationRead(int notificationId) async {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1 && !_notifications[index].isRead) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      if (_apiUnreadCount != null && _apiUnreadCount! > 0) {
        _apiUnreadCount = _apiUnreadCount! - 1;
      }
      notifyListeners();
    }
    if (useApi) {
      try {
        await _api.markNotificationRead(notificationId);
      } on ApiException catch (e) {
        if (e.isOffline) {
          _networkError = e.detailedMessage;
          notifyListeners();
        }
      }
    }
  }

  Future<void> markAllNotificationsRead() async {
    bool changed = false;
    final role = _currentUser.role;
    for (int i = 0; i < _notifications.length; i++) {
      if ((useApi || _notifications[i].targetRole == role) &&
          !_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
        changed = true;
      }
    }
    _apiUnreadCount = 0;
    if (changed) notifyListeners();

    if (useApi) {
      try {
        await _api.markAllNotificationsRead();
      } on ApiException catch (e) {
        if (e.isOffline) {
          _networkError = e.detailedMessage;
          notifyListeners();
        }
      }
    }
  }

  // ================= CUSTOMER TRANSACTION ACTIONS =================

  void _upsertTransaction(RepairTransaction tx) {
    final idx = _transactions.indexWhere((t) => t.id == tx.id);
    if (idx >= 0) {
      _transactions[idx] = tx;
    } else {
      _transactions.insert(0, tx);
    }
  }

  Future<(RepairTransaction? transaction, String? error)> submitServiceRequest({
    required String deviceBrand,
    required String deviceModel,
    required String problemDescription,
    required String photoPreset,
    Uint8List? photoBytes,
    String? photoFilename,
  }) async {
    if (!useApi) {
      final int id = ++_nextIdSeed;
      final now = DateTime(2026, 12, 3, 11, 20);
      final seq = (id - 96).toString().padLeft(4, '0');
      final code = 'RH-20261203-$seq';

      final details = _draftCart.values.map((entry) {
        final catName =
            categoryById(entry.item.categoryId)?.name ?? 'Elektronik';
        return TransactionDetailItem(
          id: ++_nextIdSeed,
          itemId: entry.item.id,
          itemName: entry.item.name,
          categoryName: catName,
          iconKey: entry.item.iconKey,
          quantity: entry.quantity,
          unitPrice: entry.item.estimatedPrice,
          notes: entry.notes.trim().isEmpty ? null : entry.notes.trim(),
          estimatedDuration: entry.item.estimatedDuration,
        );
      }).toList();

      final tx = RepairTransaction(
        id: id,
        transactionCode: code,
        customerId: _customerUser.id,
        customerName: _customerUser.name,
        customerPhone: _customerUser.phone,
        customerAddress: _customerUser.address,
        deviceBrand: deviceBrand.trim(),
        deviceModel: deviceModel.trim(),
        problemDescription: problemDescription.trim(),
        devicePhotoPreset: photoPreset,
        status: RepairStatus.pending,
        estimatedTotal: draftCartTotal,
        submittedAt: now,
        details: details,
      );

      _transactions.insert(0, tx);
      _draftCart.clear();

      _notifications.insert(
        0,
        AppNotification(
          id: ++_nextIdSeed,
          targetRole: UserRole.user,
          transactionId: tx.id,
          transactionCode: tx.transactionCode,
          transactionStatus: RepairStatus.pending,
          title: 'Pengajuan Servis Dikirim',
          message:
              'Pengajuan servis ${tx.transactionCode} untuk ${tx.deviceFullName} berhasil dikirim.',
          isRead: false,
          createdAt: now,
        ),
      );
      _notifications.insert(
        0,
        AppNotification(
          id: ++_nextIdSeed,
          targetRole: UserRole.admin,
          transactionId: tx.id,
          transactionCode: tx.transactionCode,
          transactionStatus: RepairStatus.pending,
          title: 'Permintaan Servis Baru',
          message:
              'Pengajuan servis baru ${tx.transactionCode} dari ${tx.customerName} menunggu verifikasi.',
          isRead: false,
          createdAt: now,
        ),
      );

      notifyListeners();
      return (tx, null);
    }

    try {
      final itemsPayload = _draftCart.values
          .map(
            (entry) => <String, dynamic>{
              'item_id': entry.item.id,
              'quantity': entry.quantity,
              if (entry.notes.trim().isNotEmpty) 'notes': entry.notes.trim(),
            },
          )
          .toList(growable: false);

      final created = await _api.createTransaction(
        deviceBrand: deviceBrand,
        deviceModel: deviceModel,
        problemDescription: problemDescription,
        items: itemsPayload,
        photoBytes: photoBytes ?? ApiConfig.samplePlaceholderPng,
        photoFilename: photoFilename ?? 'device_damage.png',
        currentUser: _currentUser,
      );

      _upsertTransaction(created);
      _draftCart.clear();
      _networkError = null;
      notifyListeners();
      refreshAll();
      return (created, null);
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return (null, e.detailedMessage);
    }
  }

  Future<String?> replaceTransactionPhoto(
    int transactionId,
    String nextPreset, {
    Uint8List? photoBytes,
    String? photoFilename,
  }) async {
    if (!useApi) {
      final index = _transactions.indexWhere((t) => t.id == transactionId);
      if (index == -1) return null;
      if (!_transactions[index].status.canCustomerReplacePhoto) return null;
      _transactions[index] = _transactions[index].copyWith(
        devicePhotoPreset: nextPreset,
      );
      notifyListeners();
      return null;
    }

    try {
      final updated = await _api.updateTransactionPhoto(
        transactionId,
        photoBytes: photoBytes ?? ApiConfig.samplePlaceholderPng,
        photoFilename: photoFilename ?? 'device_photo_updated.png',
        currentUser: _currentUser,
      );
      _upsertTransaction(updated);
      _networkError = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  Future<String?> cancelTransactionByCustomer(int transactionId) async {
    if (!useApi) {
      final index = _transactions.indexWhere((t) => t.id == transactionId);
      if (index == -1) return null;
      final tx = _transactions[index];
      if (!tx.status.canCustomerCancel) return null;

      _transactions[index] = tx.copyWith(status: RepairStatus.cancelled);
      _notifications.insert(
        0,
        AppNotification(
          id: ++_nextIdSeed,
          targetRole: UserRole.admin,
          transactionId: tx.id,
          transactionCode: tx.transactionCode,
          transactionStatus: RepairStatus.cancelled,
          title: 'Pengajuan Servis Dibatalkan',
          message:
              'Pelanggan ${tx.customerName} membatalkan pengajuan servis ${tx.transactionCode}.',
          isRead: false,
          createdAt: DateTime(2026, 12, 3, 11, 25),
        ),
      );
      notifyListeners();
      return null;
    }

    try {
      final updated = await _api.cancelTransaction(
        transactionId,
        currentUser: _currentUser,
      );
      _upsertTransaction(updated);
      _networkError = null;
      notifyListeners();
      refreshAll();
      return null;
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  // ================= ADMIN TRANSACTION ACTIONS =================

  Future<String?> acceptTransaction(
    int transactionId, {
    String? technicianNotes,
  }) async {
    if (!useApi) {
      final index = _transactions.indexWhere((t) => t.id == transactionId);
      if (index == -1) return null;
      final tx = _transactions[index];
      if (tx.status != RepairStatus.pending) return null;

      _transactions[index] = tx.copyWith(
        status: RepairStatus.accepted,
        technicianNotes: technicianNotes?.trim().isNotEmpty == true
            ? technicianNotes!.trim()
            : tx.technicianNotes,
      );
      _pushCustomerStatusNotification(_transactions[index]);
      notifyListeners();
      return null;
    }

    try {
      final updated = await _api.acceptTransaction(
        transactionId,
        technicianNotes: technicianNotes,
      );
      _upsertTransaction(updated);
      _networkError = null;
      notifyListeners();
      refreshAll();
      return null;
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  Future<String?> rejectTransaction(
    int transactionId, {
    required String rejectionReason,
    String? technicianNotes,
  }) async {
    if (!useApi) {
      final index = _transactions.indexWhere((t) => t.id == transactionId);
      if (index == -1) return null;
      final tx = _transactions[index];
      if (tx.status != RepairStatus.pending) return null;

      _transactions[index] = tx.copyWith(
        status: RepairStatus.rejected,
        rejectionReason: rejectionReason.trim(),
        technicianNotes: technicianNotes?.trim().isNotEmpty == true
            ? technicianNotes!.trim()
            : tx.technicianNotes,
      );
      _pushCustomerStatusNotification(_transactions[index]);
      notifyListeners();
      return null;
    }

    try {
      final updated = await _api.rejectTransaction(
        transactionId,
        rejectionReason: rejectionReason,
        technicianNotes: technicianNotes,
      );
      _upsertTransaction(updated);
      _networkError = null;
      notifyListeners();
      refreshAll();
      return null;
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  Future<String?> updateTransactionStatus(
    int transactionId, {
    required RepairStatus targetStatus,
    String? technicianNotes,
    double? finalCost,
  }) async {
    if (!useApi) {
      final index = _transactions.indexWhere((t) => t.id == transactionId);
      if (index == -1) return null;
      final tx = _transactions[index];

      _transactions[index] = tx.copyWith(
        status: targetStatus,
        technicianNotes: technicianNotes?.trim().isNotEmpty == true
            ? technicianNotes!.trim()
            : tx.technicianNotes,
        finalCost: finalCost ?? tx.finalCost,
        completedAt: targetStatus == RepairStatus.completed
            ? DateTime(2026, 12, 3, 11, 30)
            : tx.completedAt,
      );
      _pushCustomerStatusNotification(_transactions[index]);
      notifyListeners();
      return null;
    }

    try {
      final updated = await _api.updateTransactionStatus(
        transactionId,
        targetStatus: targetStatus,
        technicianNotes: technicianNotes,
        finalCost: finalCost,
      );
      _upsertTransaction(updated);
      _networkError = null;
      notifyListeners();
      refreshAll();
      return null;
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  void _pushCustomerStatusNotification(RepairTransaction tx) {
    final String title;
    final String body;
    switch (tx.status) {
      case RepairStatus.accepted:
        title = 'Permintaan Servis Diterima';
        body =
            'Pengajuan servis ${tx.transactionCode} telah diterima admin dan menunggu proses teknisi.';
      case RepairStatus.rejected:
        title = 'Permintaan Servis Ditolak';
        body =
            'Pengajuan servis ${tx.transactionCode} ditolak. Alasan: ${tx.rejectionReason ?? '-'}';
      case RepairStatus.inProgress:
        title = 'Perangkat Sedang Diperbaiki';
        body =
            'Perangkat pada servis ${tx.transactionCode} sedang ditangani teknisi.';
      case RepairStatus.waitingPayment:
        title = 'Servis Selesai - Menunggu Pembayaran';
        body =
            'Perbaikan servis ${tx.transactionCode} selesai. Silakan selesaikan pembayaran di loket.';
      case RepairStatus.completed:
        title = 'Servis Selesai';
        body = 'Transaksi servis ${tx.transactionCode} telah selesai.';
      default:
        title = 'Pembaruan Status Servis';
        body =
            'Status servis ${tx.transactionCode} diperbarui menjadi ${tx.status.label}.';
    }

    _notifications.insert(
      0,
      AppNotification(
        id: ++_nextIdSeed,
        targetRole: UserRole.user,
        transactionId: tx.id,
        transactionCode: tx.transactionCode,
        transactionStatus: tx.status,
        title: title,
        message: body,
        isRead: false,
        createdAt: DateTime(2026, 12, 3, 11, 30),
      ),
    );
  }

  // ================= ADMIN SERVICES & CATEGORIES CRUD =================

  Future<String?> toggleServiceActive(int itemId) async {
    final index = _items.indexWhere((it) => it.id == itemId);
    if (index == -1) return null;
    final current = _items[index];
    final nextActive = !current.isActive;
    _items[index] = current.copyWith(isActive: nextActive);
    notifyListeners();

    if (!useApi) return null;

    try {
      final saved = await _api.saveItem(
        existingId: current.id,
        categoryId: current.categoryId,
        name: current.name,
        description: current.description,
        estimatedPrice: current.estimatedPrice,
        estimatedDuration: current.estimatedDuration,
        isActive: nextActive,
      );
      final idxAfter = _items.indexWhere((it) => it.id == itemId);
      if (idxAfter != -1) {
        _items[idxAfter] = saved;
      }
      _networkError = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      // Revert optimistic toggle
      final idxAfter = _items.indexWhere((it) => it.id == itemId);
      if (idxAfter != -1) {
        _items[idxAfter] = current;
      }
      if (e.isOffline) {
        _networkError = e.detailedMessage;
      }
      notifyListeners();
      return e.detailedMessage;
    }
  }

  Future<String?> saveServiceItem({
    int? existingId,
    required int categoryId,
    required String name,
    String? description,
    required double estimatedPrice,
    String? estimatedDuration,
    String? localImagePreset,
    Uint8List? imageBytes,
    String? imageFilename,
    required bool isActive,
  }) async {
    if (!useApi) {
      final catIcon =
          categoryById(categoryId)?.iconKey ?? CategoryIconKey.other;
      if (existingId != null) {
        final index = _items.indexWhere((it) => it.id == existingId);
        if (index != -1) {
          _items[index] = _items[index].copyWith(
            categoryId: categoryId,
            name: name.trim(),
            description: description?.trim().isEmpty == true
                ? null
                : description?.trim(),
            clearDescription: description?.trim().isEmpty == true,
            estimatedPrice: estimatedPrice,
            estimatedDuration: estimatedDuration?.trim().isEmpty == true
                ? null
                : estimatedDuration?.trim(),
            clearDuration: estimatedDuration?.trim().isEmpty == true,
            localImagePreset: localImagePreset,
            clearImage: localImagePreset == null,
            isActive: isActive,
            iconKey: catIcon,
          );
        }
      } else {
        _items.insert(
          0,
          RepairServiceItem(
            id: ++_nextIdSeed,
            categoryId: categoryId,
            name: name.trim(),
            description: description?.trim().isEmpty == true
                ? null
                : description?.trim(),
            estimatedPrice: estimatedPrice,
            estimatedDuration: estimatedDuration?.trim().isEmpty == true
                ? null
                : estimatedDuration?.trim(),
            localImagePreset: localImagePreset,
            isActive: isActive,
            iconKey: catIcon,
          ),
        );
      }
      notifyListeners();
      return null;
    }

    try {
      final saved = await _api.saveItem(
        existingId: existingId,
        categoryId: categoryId,
        name: name,
        description: description,
        estimatedPrice: estimatedPrice,
        estimatedDuration: estimatedDuration,
        isActive: isActive,
        imageBytes: imageBytes,
        imageFilename: imageFilename,
      );
      final idx = _items.indexWhere((it) => it.id == saved.id);
      if (idx != -1) {
        _items[idx] = saved;
      } else {
        _items.insert(0, saved);
      }
      _networkError = null;
      notifyListeners();
      refreshAll();
      return null;
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  Future<String?> deleteServiceItem(int itemId) async {
    if (!useApi) {
      final used = _transactions.any(
        (tx) => tx.details.any((d) => d.itemId == itemId),
      );
      if (used) {
        return 'Layanan tidak dapat dihapus karena sudah terpakai pada transaksi servis. Nonaktifkan layanan sebagai gantinya.';
      }
      _items.removeWhere((it) => it.id == itemId);
      _draftCart.remove(itemId);
      notifyListeners();
      return null;
    }

    try {
      await _api.deleteItem(itemId);
      _items.removeWhere((it) => it.id == itemId);
      _draftCart.remove(itemId);
      _networkError = null;
      notifyListeners();
      refreshAll();
      return null;
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  Future<String?> saveCategory({
    int? existingId,
    required String name,
    String? description,
    CategoryIconKey iconKey = CategoryIconKey.other,
    Uint8List? iconBytes,
    String? iconFilename,
  }) async {
    if (!useApi) {
      if (existingId != null) {
        final index = _categories.indexWhere((c) => c.id == existingId);
        if (index != -1) {
          _categories[index] = _categories[index].copyWith(
            name: name.trim(),
            description: description?.trim().isEmpty == true
                ? null
                : description?.trim(),
            clearDescription: description?.trim().isEmpty == true,
            iconKey: iconKey,
          );
        }
      } else {
        _categories.add(
          ServiceCategory(
            id: ++_nextIdSeed,
            name: name.trim(),
            description: description?.trim().isEmpty == true
                ? null
                : description?.trim(),
            iconKey: iconKey,
          ),
        );
      }
      notifyListeners();
      return null;
    }

    try {
      final saved = await _api.saveCategory(
        existingId: existingId,
        name: name,
        description: description,
        iconBytes: iconBytes,
        iconFilename: iconFilename,
      );
      final idx = _categories.indexWhere((c) => c.id == saved.id);
      if (idx != -1) {
        _categories[idx] = saved;
      } else {
        _categories.add(saved);
      }
      _networkError = null;
      notifyListeners();
      refreshAll();
      return null;
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  Future<String?> deleteCategory(int categoryId) async {
    if (!useApi) {
      final hasItems = _items.any((it) => it.categoryId == categoryId);
      if (hasItems) {
        return 'Kategori tidak dapat dihapus karena masih memiliki data layanan.';
      }
      _categories.removeWhere((c) => c.id == categoryId);
      notifyListeners();
      return null;
    }

    try {
      await _api.deleteCategory(categoryId);
      _categories.removeWhere((c) => c.id == categoryId);
      _networkError = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  // ================= PROFILE =================

  Future<String?> updateProfile({
    required String name,
    required String email,
    String? phone,
    String? address,
    Uint8List? avatarBytes,
    String? avatarFilename,
  }) async {
    if (!useApi) {
      final updated = _currentUser.copyWith(
        name: name.trim(),
        email: email.trim(),
        phone: phone?.trim().isEmpty == true ? null : phone?.trim(),
        clearPhone: phone?.trim().isEmpty == true,
        address: address?.trim().isEmpty == true ? null : address?.trim(),
        clearAddress: address?.trim().isEmpty == true,
      );
      _currentUser = updated;
      if (updated.role == UserRole.admin) {
        _adminUser = updated;
      } else {
        _customerUser = updated;
      }
      notifyListeners();
      return null;
    }

    try {
      final updated = await _api.updateProfile(
        name: name,
        email: email,
        phone: phone,
        address: address,
        avatarBytes: avatarBytes,
        avatarFilename: avatarFilename,
      );
      _currentUser = updated;
      if (_api.authToken != null) {
        await _persistSession(_api.authToken!, updated);
      }
      _networkError = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (!useApi) return null;

    try {
      await _api.updatePassword(
        currentPassword: currentPassword,
        password: newPassword,
        passwordConfirmation: confirmPassword,
      );
      _networkError = null;
      return null;
    } on ApiException catch (e) {
      if (e.isOffline) {
        _networkError = e.detailedMessage;
        notifyListeners();
      }
      return e.detailedMessage;
    }
  }

  // ================= PLACEHOLDER / SEED DATA FOR MOCK MODE =================

  void _seedPlaceholderUsers() {
    _customerUser = const AppUser(
      id: 2,
      name: 'Rina Kartika',
      email: 'user@repairhub.id',
      role: UserRole.user,
    );
    _adminUser = const AppUser(
      id: 1,
      name: 'Hendra Wijaya',
      email: 'admin@repairhub.id',
      role: UserRole.admin,
    );
  }

  void _seedInitialData() {
    _customerUser = const AppUser(
      id: 2,
      name: 'Rina Kartika',
      email: 'rina.kartika@email.id',
      role: UserRole.user,
      phone: '0812-3456-7890',
      address:
          'Jl. Kemang Raya No. 42, Mampang Prapatan, Jakarta Selatan 12730',
    );

    _adminUser = const AppUser(
      id: 1,
      name: 'Hendra Wijaya',
      email: 'admin@repairhub.id',
      role: UserRole.admin,
      phone: '0812-9000-4500',
      address: 'Jl. Teknologi No. 8, Bandung',
    );

    _categories.addAll(const [
      ServiceCategory(
        id: 1,
        name: 'Smartphone / HP',
        description:
            'Perbaikan perangkat ponsel Android & iOS (layar, baterai, konektor, software).',
        iconKey: CategoryIconKey.smartphone,
        itemsCount: 3,
      ),
      ServiceCategory(
        id: 2,
        name: 'Laptop',
        description:
            'Servis laptop hardware maupun software termasuk pembersihan termal dan komponen.',
        iconKey: CategoryIconKey.laptop,
        itemsCount: 3,
      ),
      ServiceCategory(
        id: 3,
        name: 'Televisi',
        description:
            'Layanan perbaikan LED/LCD/Smart TV untuk kerusakan daya, backlight, maupun panel.',
        iconKey: CategoryIconKey.tv,
        itemsCount: 2,
      ),
      ServiceCategory(
        id: 4,
        name: 'AC',
        description:
            'Perawatan rutin, cuci AC, pengisian freon, dan perbaikan modul elektronik AC.',
        iconKey: CategoryIconKey.ac,
        itemsCount: 2,
      ),
    ]);

    _items.addAll(const [
      RepairServiceItem(
        id: 1,
        categoryId: 1,
        name: 'Ganti LCD / Touchscreen',
        description:
            'Penggantian modul layar pecah, bergaris, atau sentuhan tidak merespons.',
        estimatedPrice: 450000,
        estimatedDuration: '1 - 2 Hari',
        isActive: true,
        iconKey: CategoryIconKey.smartphone,
      ),
      RepairServiceItem(
        id: 2,
        categoryId: 1,
        name: 'Ganti Baterai Smartphone',
        description:
            'Penggantian baterai kembung atau cepat habis dengan suku cadang berkualitas.',
        estimatedPrice: 200000,
        estimatedDuration: '2 - 4 Jam',
        isActive: true,
        iconKey: CategoryIconKey.smartphone,
      ),
      RepairServiceItem(
        id: 3,
        categoryId: 1,
        name: 'Perbaikan Konektor Charger',
        description:
            'Perbaikan port USB-C / Lightning longgar atau tidak mengisi daya.',
        estimatedPrice: 150000,
        estimatedDuration: '1 Hari',
        isActive: true,
        iconKey: CategoryIconKey.smartphone,
      ),
      RepairServiceItem(
        id: 4,
        categoryId: 2,
        name: 'Pembersihan Termal & Ganti Thermal Paste',
        description:
            'Pembersihan kipas pendingin, heatsink, serta penggantian pasta termal prosesor.',
        estimatedPrice: 175000,
        estimatedDuration: '2 - 3 Jam',
        isActive: true,
        iconKey: CategoryIconKey.laptop,
      ),
      RepairServiceItem(
        id: 5,
        categoryId: 2,
        name: 'Servis Mati Total / Motherboard Laptop',
        description:
            'Pengecekan jalur daya dan penggantian IC power pada mainboard laptop.',
        estimatedPrice: 650000,
        estimatedDuration: '2 - 4 Hari',
        isActive: true,
        iconKey: CategoryIconKey.laptop,
      ),
      RepairServiceItem(
        id: 6,
        categoryId: 2,
        name: 'Ganti Keyboard Laptop',
        description:
            'Penggantian modul keyboard tombol macet atau konslet.',
        estimatedPrice: 320000,
        estimatedDuration: '1 - 2 Hari',
        isActive: false,
        iconKey: CategoryIconKey.laptop,
      ),
      RepairServiceItem(
        id: 7,
        categoryId: 3,
        name: 'Perbaikan Power Supply / Mati Standby TV',
        description:
            'Perbaikan modul PSU TV LED/Smart TV yang tidak mau menyala.',
        estimatedPrice: 380000,
        estimatedDuration: '2 - 3 Hari',
        isActive: true,
        iconKey: CategoryIconKey.tv,
      ),
      RepairServiceItem(
        id: 8,
        categoryId: 3,
        name: 'Ganti Lampu Backlight TV LED',
        description:
            'Perbaikan layar TV gelap tetapi suara masih terdengar normal.',
        estimatedPrice: 420000,
        estimatedDuration: '1 - 2 Hari',
        isActive: true,
        iconKey: CategoryIconKey.tv,
      ),
      RepairServiceItem(
        id: 9,
        categoryId: 4,
        name: 'Cuci AC & Pengecekan Tekanan Freon',
        description:
            'Pembersihan unit indoor/outdoor, saluran drainase, dan pengecekan tekanan refrigeran.',
        estimatedPrice: 100000,
        estimatedDuration: '1 - 2 Jam',
        isActive: true,
        iconKey: CategoryIconKey.ac,
      ),
      RepairServiceItem(
        id: 10,
        categoryId: 4,
        name: 'Isi Freon & Perbaikan Kebocoran Pipa',
        description:
            'Deteksi titik bocor, las sambungan pipa, vakum sistem, dan isi ulang freon.',
        estimatedPrice: 275000,
        estimatedDuration: '2 - 4 Jam',
        isActive: true,
        iconKey: CategoryIconKey.ac,
      ),
    ]);

    _draftCart[1] = SelectedBookingItem(item: _items[0]);
    _draftCart[2] = SelectedBookingItem(item: _items[1]);

    _transactions.addAll([
      RepairTransaction(
        id: 1,
        transactionCode: 'RH-20261202-0002',
        customerId: 2,
        customerName: 'Rina Kartika',
        customerPhone: '0812-3456-7890',
        customerAddress:
            'Jl. Kemang Raya No. 42, Mampang Prapatan, Jakarta Selatan 12730',
        deviceBrand: 'Samsung',
        deviceModel: 'Galaxy A54',
        problemDescription:
            'Baterai cepat habis dari 40% langsung mati saat dipakai di luar ruangan.',
        devicePhotoPreset: 'battery_swollen',
        status: RepairStatus.pending,
        estimatedTotal: 200000,
        submittedAt: DateTime(2026, 12, 2, 8, 45),
        details: const [
          TransactionDetailItem(
            id: 1,
            itemId: 2,
            itemName: 'Ganti Baterai Smartphone',
            categoryName: 'Smartphone / HP',
            iconKey: CategoryIconKey.smartphone,
            quantity: 1,
            unitPrice: 200000,
            estimatedDuration: '2 - 4 Jam',
          ),
        ],
      ),
      RepairTransaction(
        id: 2,
        transactionCode: 'RH-20261202-0001',
        customerId: 2,
        customerName: 'Rina Kartika',
        customerPhone: '0812-3456-7890',
        customerAddress:
            'Jl. Kemang Raya No. 42, Mampang Prapatan, Jakarta Selatan 12730',
        deviceBrand: 'Daikin',
        deviceModel: 'Split 1 PK',
        problemDescription:
            'AC kurang dingin dan unit indoor meneteskan air saat dinyalakan malam hari.',
        devicePhotoPreset: 'ac_unit',
        status: RepairStatus.accepted,
        estimatedTotal: 100000,
        technicianNotes:
            'Jadwal teknisi sudah dikonfirmasi untuk pengecekan unit indoor dan saluran pembuangan.',
        submittedAt: DateTime(2026, 12, 2, 7, 30),
        details: const [
          TransactionDetailItem(
            id: 2,
            itemId: 9,
            itemName: 'Cuci AC & Pengecekan Tekanan Freon',
            categoryName: 'AC',
            iconKey: CategoryIconKey.ac,
            quantity: 1,
            unitPrice: 100000,
            estimatedDuration: '1 - 2 Jam',
          ),
        ],
      ),
      RepairTransaction(
        id: 3,
        transactionCode: 'RH-20261201-0003',
        customerId: 2,
        customerName: 'Rina Kartika',
        customerPhone: '0812-3456-7890',
        customerAddress:
            'Jl. Kemang Raya No. 42, Mampang Prapatan, Jakarta Selatan 12730',
        deviceBrand: 'Apple',
        deviceModel: 'iPhone 11',
        problemDescription:
            'Layar retak setelah jatuh kemarin sore, sentuhan di bagian bawah kadang tidak merespons.',
        devicePhotoPreset: 'phone_cracked',
        status: RepairStatus.inProgress,
        estimatedTotal: 450000,
        technicianNotes: 'LCD pengganti sudah tiba, sedang proses pemasangan.',
        submittedAt: DateTime(2026, 12, 1, 14, 15),
        details: const [
          TransactionDetailItem(
            id: 3,
            itemId: 1,
            itemName: 'Ganti LCD / Touchscreen',
            categoryName: 'Smartphone / HP',
            iconKey: CategoryIconKey.smartphone,
            quantity: 1,
            unitPrice: 450000,
            estimatedDuration: '1 - 2 Hari',
          ),
        ],
      ),
      RepairTransaction(
        id: 4,
        transactionCode: 'RH-20261130-0001',
        customerId: 2,
        customerName: 'Rina Kartika',
        customerPhone: '0812-3456-7890',
        customerAddress:
            'Jl. Kemang Raya No. 42, Mampang Prapatan, Jakarta Selatan 12730',
        deviceBrand: 'ASUS',
        deviceModel: 'VivoBook 14',
        problemDescription:
            'Laptop sering mati mendadak karena kipas berbunyi kasar dan suhu tinggi.',
        devicePhotoPreset: 'laptop_thermal',
        status: RepairStatus.waitingPayment,
        estimatedTotal: 175000,
        finalCost: 225000,
        technicianNotes:
            'Pembersihan selesai dan bantalan kipas diganti baru.',
        submittedAt: DateTime(2026, 11, 30, 10, 0),
        details: const [
          TransactionDetailItem(
            id: 4,
            itemId: 4,
            itemName: 'Pembersihan Termal & Ganti Thermal Paste',
            categoryName: 'Laptop',
            iconKey: CategoryIconKey.laptop,
            quantity: 1,
            unitPrice: 175000,
            estimatedDuration: '2 - 3 Jam',
          ),
        ],
      ),
      RepairTransaction(
        id: 5,
        transactionCode: 'RH-20261125-0004',
        customerId: 2,
        customerName: 'Rina Kartika',
        customerPhone: '0812-3456-7890',
        customerAddress:
            'Jl. Kemang Raya No. 42, Mampang Prapatan, Jakarta Selatan 12730',
        deviceBrand: 'Xiaomi',
        deviceModel: 'Redmi Note 12',
        problemDescription: 'Konektor USB-C longgar dan pengisian lambat.',
        devicePhotoPreset: 'phone_cracked',
        status: RepairStatus.completed,
        estimatedTotal: 150000,
        finalCost: 150000,
        technicianNotes: 'Port USB-C diganti baru dan lulus uji pengisian.',
        submittedAt: DateTime(2026, 11, 25, 9, 20),
        completedAt: DateTime(2026, 11, 26, 15, 10),
        details: const [
          TransactionDetailItem(
            id: 5,
            itemId: 3,
            itemName: 'Perbaikan Konektor Charger',
            categoryName: 'Smartphone / HP',
            iconKey: CategoryIconKey.smartphone,
            quantity: 1,
            unitPrice: 150000,
            estimatedDuration: '1 Hari',
          ),
        ],
      ),
      RepairTransaction(
        id: 6,
        transactionCode: 'RH-20261122-0002',
        customerId: 2,
        customerName: 'Rina Kartika',
        customerPhone: '0812-3456-7890',
        customerAddress:
            'Jl. Kemang Raya No. 42, Mampang Prapatan, Jakarta Selatan 12730',
        deviceBrand: 'LG',
        deviceModel: 'Smart TV 43 Inch',
        problemDescription: 'Panel layar retak parah akibat terbentur.',
        devicePhotoPreset: 'tv_psu',
        status: RepairStatus.rejected,
        estimatedTotal: 380000,
        rejectionReason:
            'Suku cadang panel layar 43 inci tipe tersebut sudah tidak diproduksi oleh distributor resmi.',
        submittedAt: DateTime(2026, 11, 22, 13, 0),
        details: const [
          TransactionDetailItem(
            id: 6,
            itemId: 7,
            itemName: 'Perbaikan Power Supply / Mati Standby TV',
            categoryName: 'Televisi',
            iconKey: CategoryIconKey.tv,
            quantity: 1,
            unitPrice: 380000,
            estimatedDuration: '2 - 3 Hari',
          ),
        ],
      ),
      RepairTransaction(
        id: 7,
        transactionCode: 'RH-20261118-0001',
        customerId: 2,
        customerName: 'Rina Kartika',
        customerPhone: '0812-3456-7890',
        customerAddress:
            'Jl. Kemang Raya No. 42, Mampang Prapatan, Jakarta Selatan 12730',
        deviceBrand: 'Sharp',
        deviceModel: 'AC Split 1/2 PK',
        problemDescription: 'Jadwal cuci rutin unit kamar.',
        devicePhotoPreset: 'ac_unit',
        status: RepairStatus.cancelled,
        estimatedTotal: 100000,
        submittedAt: DateTime(2026, 11, 18, 16, 40),
        details: const [
          TransactionDetailItem(
            id: 7,
            itemId: 9,
            itemName: 'Cuci AC & Pengecekan Tekanan Freon',
            categoryName: 'AC',
            iconKey: CategoryIconKey.ac,
            quantity: 1,
            unitPrice: 100000,
            estimatedDuration: '1 - 2 Jam',
          ),
        ],
      ),
    ]);

    _notifications.addAll([
      AppNotification(
        id: 1,
        targetRole: UserRole.user,
        transactionId: 3,
        transactionCode: 'RH-20261201-0003',
        transactionStatus: RepairStatus.inProgress,
        title: 'Perangkat Sedang Diperbaiki',
        message: 'Servis RH-20261201-0003 untuk Apple iPhone 11 sedang dikerjakan.',
        isRead: false,
        createdAt: DateTime(2026, 12, 3, 9, 15),
      ),
      AppNotification(
        id: 2,
        targetRole: UserRole.user,
        transactionId: 4,
        transactionCode: 'RH-20261130-0001',
        transactionStatus: RepairStatus.waitingPayment,
        title: 'Biaya Akhir Ditetapkan',
        message: 'Biaya akhir RH-20261130-0001 sebesar Rp 225.000 sudah ditetapkan.',
        isRead: false,
        createdAt: DateTime(2026, 12, 2, 16, 40),
      ),
      AppNotification(
        id: 3,
        targetRole: UserRole.admin,
        transactionId: 1,
        transactionCode: 'RH-20261202-0002',
        transactionStatus: RepairStatus.pending,
        title: 'Permintaan Servis Baru',
        message: 'Pengajuan baru RH-20261202-0002 menunggu verifikasi.',
        isRead: false,
        createdAt: DateTime(2026, 12, 3, 8, 50),
      ),
    ]);
  }
}
