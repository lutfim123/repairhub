import 'package:flutter/foundation.dart';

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
  RepairHubStore({bool authenticated = false, UserRole initialRole = UserRole.user}) {
    _authenticated = authenticated;
    _seedInitialData();
    _currentUser = initialRole == UserRole.admin ? _adminUser : _customerUser;
  }

  late AppUser _customerUser;
  late AppUser _adminUser;
  late AppUser _currentUser;
  late bool _authenticated;

  int _customerTabIndex = 0;
  int _adminTabIndex = 0;
  int? _pendingCatalogCategoryFilter;

  final List<ServiceCategory> _categories = [];
  final List<RepairServiceItem> _items = [];
  final List<RepairTransaction> _transactions = [];
  final List<AppNotification> _notifications = [];
  final Map<int, SelectedBookingItem> _draftCart = {};

  int _nextIdSeed = 100;

  void _seedInitialData() {
    _customerUser = const AppUser(
      id: 2,
      name: 'Rina Kartika',
      email: 'rina.kartika@email.id',
      role: UserRole.user,
      phone: '0812-3456-7890',
      address: 'Jl. Kemang Raya No. 42, Mampang Prapatan, Jakarta Selatan 12730',
    );

    _adminUser = const AppUser(
      id: 1,
      name: 'Hendra Wijaya',
      email: 'admin@repairhub.id',
      role: UserRole.admin,
      phone: '0812-9000-4500',
      address: 'Jl. Teknologi No. 8, Bandung',
    );

    _categories.addAll([
      const ServiceCategory(
        id: 1,
        name: 'Smartphone / HP',
        description:
            'Perbaikan perangkat ponsel Android & iOS (layar, baterai, konektor, software).',
        iconKey: CategoryIconKey.smartphone,
        itemsCount: 3,
      ),
      const ServiceCategory(
        id: 2,
        name: 'Laptop',
        description:
            'Servis laptop hardware maupun software termasuk pembersihan termal dan komponen.',
        iconKey: CategoryIconKey.laptop,
        itemsCount: 3,
      ),
      const ServiceCategory(
        id: 3,
        name: 'Televisi',
        description:
            'Layanan perbaikan LED/LCD/Smart TV untuk kerusakan daya, backlight, maupun panel.',
        iconKey: CategoryIconKey.tv,
        itemsCount: 2,
      ),
      const ServiceCategory(
        id: 4,
        name: 'AC',
        description:
            'Perawatan berkala, cuci unit indoor/outdoor, dan perbaikan kebocoran AC.',
        iconKey: CategoryIconKey.ac,
        itemsCount: 2,
      ),
    ]);

    _items.addAll([
      const RepairServiceItem(
        id: 1,
        categoryId: 1,
        name: 'Ganti LCD / Touchscreen',
        description:
            'Penggantian modul layar retak, bergaris, atau tidak responsif beserta kalibrasi.',
        estimatedPrice: 450000,
        estimatedDuration: '1 - 2 Hari',
        isActive: true,
        iconKey: CategoryIconKey.smartphone,
      ),
      const RepairServiceItem(
        id: 2,
        categoryId: 1,
        name: 'Ganti Baterai Smartphone',
        description:
            'Penggantian baterai bocor, kembung, atau drop dengan garansi servis.',
        estimatedPrice: 200000,
        estimatedDuration: '2 - 4 Jam',
        isActive: true,
        iconKey: CategoryIconKey.smartphone,
      ),
      const RepairServiceItem(
        id: 3,
        categoryId: 1,
        name: 'Perbaikan Port Charging',
        description:
            'Pembersihan atau penggantian konektor USB-C / Lightning yang longgar atau mati.',
        estimatedPrice: 150000,
        estimatedDuration: '3 - 5 Jam',
        isActive: true,
        iconKey: CategoryIconKey.smartphone,
      ),
      const RepairServiceItem(
        id: 4,
        categoryId: 2,
        name: 'Cleaning & Ganti Thermal Paste',
        description:
            'Pembersihan debu kipas, heatsink, serta penggantian thermal paste prosesor/GPU.',
        estimatedPrice: 175000,
        estimatedDuration: '2 - 3 Jam',
        isActive: true,
        iconKey: CategoryIconKey.laptop,
      ),
      const RepairServiceItem(
        id: 5,
        categoryId: 2,
        name: 'Ganti Keyboard Laptop',
        description:
            'Penggantian keyboard laptop error, macet, atau beberapa tombol tidak berfungsi.',
        estimatedPrice: 350000,
        estimatedDuration: '1 Hari',
        isActive: true,
        iconKey: CategoryIconKey.laptop,
      ),
      const RepairServiceItem(
        id: 6,
        categoryId: 2,
        name: 'Install Ulang OS & Optimasi Sistem',
        description:
            'Instalasi sistem operasi bersih, driver resmi, dan pengecekan kesehatan SSD/HDD.',
        estimatedPrice: 125000,
        estimatedDuration: '3 - 4 Jam',
        isActive: true,
        iconKey: CategoryIconKey.laptop,
      ),
      const RepairServiceItem(
        id: 7,
        categoryId: 3,
        name: 'Perbaikan Power Supply TV',
        description:
            'Pengecekan dan perbaikan modul PSU untuk TV mati total atau standby berkedip.',
        estimatedPrice: 320000,
        estimatedDuration: '2 - 3 Hari',
        isActive: true,
        iconKey: CategoryIconKey.tv,
      ),
      const RepairServiceItem(
        id: 8,
        categoryId: 3,
        name: 'Ganti Lampu Backlight LED TV',
        description:
            'Penggantian strip backlight untuk TV ada suara namun layar gelap.',
        estimatedPrice: 400000,
        estimatedDuration: '2 Hari',
        isActive: false,
        iconKey: CategoryIconKey.tv,
      ),
      const RepairServiceItem(
        id: 9,
        categoryId: 4,
        name: 'Cuci AC & Pengecekan Tekanan Freon',
        description:
            'Pembersihan evaporator, filter, kondensor, serta pengecekan arus dan freon.',
        estimatedPrice: 100000,
        estimatedDuration: '1 - 2 Jam',
        isActive: true,
        iconKey: CategoryIconKey.ac,
      ),
      const RepairServiceItem(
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
        technicianNotes:
            'LCD pengganti sudah terpasang, sedang tahap kalibrasi warna dan pengecekan sentuhan layar.',
        submittedAt: DateTime(2026, 12, 1, 9, 15),
        details: const [
          TransactionDetailItem(
            id: 3,
            itemId: 1,
            itemName: 'Ganti LCD / Touchscreen',
            categoryName: 'Smartphone / HP',
            iconKey: CategoryIconKey.smartphone,
            quantity: 1,
            unitPrice: 450000,
            notes: 'Layar bagian bawah tidak merespons',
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
        deviceBrand: 'Asus',
        deviceModel: 'ROG Zephyrus G14',
        problemDescription:
            'Suhu laptop cepat panas dan kipas berisik saat rendering video.',
        devicePhotoPreset: 'laptop_thermal',
        status: RepairStatus.waitingPayment,
        estimatedTotal: 175000,
        finalCost: 225000,
        technicianNotes:
            'Debu heatsink dibersihkan, thermal paste diganti, serta ganti bantalan thermal VRM.',
        submittedAt: DateTime(2026, 11, 30, 11, 20),
        details: const [
          TransactionDetailItem(
            id: 4,
            itemId: 4,
            itemName: 'Cleaning & Ganti Thermal Paste',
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
        transactionCode: 'RH-20261125-0001',
        customerId: 2,
        customerName: 'Rina Kartika',
        customerPhone: '0812-3456-7890',
        customerAddress:
            'Jl. Kemang Raya No. 42, Mampang Prapatan, Jakarta Selatan 12730',
        deviceBrand: 'LG',
        deviceModel: 'Smart TV 43"',
        problemDescription:
            'TV mati total dan lampu indikator merah hanya berkedip saat dicolokkan.',
        devicePhotoPreset: 'tv_psu',
        status: RepairStatus.completed,
        estimatedTotal: 320000,
        finalCost: 320000,
        technicianNotes:
            'Kapasitor modul PSU yang kembung sudah diganti baru dan diuji nyala 4 jam normal.',
        submittedAt: DateTime(2026, 11, 25, 10, 10),
        completedAt: DateTime(2026, 11, 27, 15, 40),
        details: const [
          TransactionDetailItem(
            id: 5,
            itemId: 7,
            itemName: 'Perbaikan Power Supply TV',
            categoryName: 'Televisi',
            iconKey: CategoryIconKey.tv,
            quantity: 1,
            unitPrice: 320000,
            estimatedDuration: '2 - 3 Hari',
          ),
        ],
      ),
      RepairTransaction(
        id: 6,
        transactionCode: 'RH-20261120-0002',
        customerId: 2,
        customerName: 'Rina Kartika',
        customerPhone: '0812-3456-7890',
        customerAddress:
            'Jl. Kemang Raya No. 42, Mampang Prapatan, Jakarta Selatan 12730',
        deviceBrand: 'Apple',
        deviceModel: 'MacBook Air M1',
        problemDescription:
            'Beberapa tombol di baris tengah tidak merespons setelah terkena tumpahan air.',
        devicePhotoPreset: 'laptop_keyboard',
        status: RepairStatus.rejected,
        estimatedTotal: 350000,
        rejectionReason:
            'Suku cadang keyboard original seri M1 A2337 sedang kosong dari distributor resmi. Kami belum dapat menjamin keaslian komponen pengganti untuk saat ini.',
        submittedAt: DateTime(2026, 11, 20, 14, 20),
        details: const [
          TransactionDetailItem(
            id: 6,
            itemId: 5,
            itemName: 'Ganti Keyboard Laptop',
            categoryName: 'Laptop',
            iconKey: CategoryIconKey.laptop,
            quantity: 1,
            unitPrice: 350000,
            estimatedDuration: '1 Hari',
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
        deviceBrand: 'Lenovo',
        deviceModel: 'IdeaPad Slim 3',
        problemDescription:
            'Windows sering blue screen saat membuka aplikasi berat dan butuh instalasi ulang.',
        devicePhotoPreset: 'laptop_thermal',
        status: RepairStatus.cancelled,
        estimatedTotal: 125000,
        submittedAt: DateTime(2026, 11, 18, 13, 05),
        details: const [
          TransactionDetailItem(
            id: 7,
            itemId: 6,
            itemName: 'Install Ulang OS & Optimasi Sistem',
            categoryName: 'Laptop',
            iconKey: CategoryIconKey.laptop,
            quantity: 1,
            unitPrice: 125000,
            estimatedDuration: '3 - 4 Jam',
          ),
        ],
      ),
      // Extra customer records visible in Admin Queue / All Services
      RepairTransaction(
        id: 8,
        transactionCode: 'RH-20261202-0003',
        customerId: 3,
        customerName: 'Budi Santoso',
        customerPhone: '0813-7788-2211',
        customerAddress: 'Jl. Diponegoro No. 19, Bandung',
        deviceBrand: 'Xiaomi',
        deviceModel: 'Redmi Note 13',
        problemDescription:
            'Port pengisian daya longgar dan kabel harus ditekan supaya mengisi.',
        devicePhotoPreset: 'phone_cracked',
        status: RepairStatus.pending,
        estimatedTotal: 150000,
        submittedAt: DateTime(2026, 12, 2, 9, 40),
        details: const [
          TransactionDetailItem(
            id: 8,
            itemId: 3,
            itemName: 'Perbaikan Port Charging',
            categoryName: 'Smartphone / HP',
            iconKey: CategoryIconKey.smartphone,
            quantity: 1,
            unitPrice: 150000,
            estimatedDuration: '3 - 5 Jam',
          ),
        ],
      ),
      RepairTransaction(
        id: 9,
        transactionCode: 'RH-20261124-0001',
        customerId: 4,
        customerName: 'Sari Wulandari',
        customerPhone: '0815-4455-9900',
        customerAddress: 'Jl. Cihampelas No. 88, Bandung',
        deviceBrand: 'Sharp',
        deviceModel: 'AC Split 1.5 PK',
        problemDescription:
            'AC mengeluarkan angin biasa dan pipa outdoor berembun es.',
        devicePhotoPreset: 'ac_unit',
        status: RepairStatus.completed,
        estimatedTotal: 275000,
        finalCost: 275000,
        technicianNotes: 'Las sambungan flare outdoor dan isi ulang freon R32.',
        submittedAt: DateTime(2026, 11, 24, 10, 00),
        completedAt: DateTime(2026, 11, 24, 16, 15),
        details: const [
          TransactionDetailItem(
            id: 9,
            itemId: 10,
            itemName: 'Isi Freon & Perbaikan Kebocoran Pipa',
            categoryName: 'AC',
            iconKey: CategoryIconKey.ac,
            quantity: 1,
            unitPrice: 275000,
            estimatedDuration: '2 - 4 Jam',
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
        message:
            'Perangkat pada servis RH-20261201-0003 sedang ditangani teknisi.',
        isRead: false,
        createdAt: DateTime(2026, 12, 3, 9, 20),
      ),
      AppNotification(
        id: 2,
        targetRole: UserRole.user,
        transactionId: 6,
        transactionCode: 'RH-20261120-0002',
        transactionStatus: RepairStatus.rejected,
        title: 'Permintaan Servis Ditolak',
        message:
            'Pengajuan servis RH-20261120-0002 ditolak. Ketuk untuk melihat alasannya.',
        isRead: false,
        createdAt: DateTime(2026, 12, 3, 8, 15),
      ),
      AppNotification(
        id: 3,
        targetRole: UserRole.user,
        transactionId: 4,
        transactionCode: 'RH-20261130-0001',
        transactionStatus: RepairStatus.waitingPayment,
        title: 'Servis Selesai - Menunggu Pembayaran',
        message:
            'Perbaikan servis RH-20261130-0001 selesai dengan biaya akhir Rp 225.000. Silakan selesaikan pembayaran.',
        isRead: true,
        createdAt: DateTime(2026, 12, 2, 16, 40),
      ),
      AppNotification(
        id: 4,
        targetRole: UserRole.user,
        transactionId: 5,
        transactionCode: 'RH-20261125-0001',
        transactionStatus: RepairStatus.completed,
        title: 'Servis Selesai',
        message:
            'Transaksi servis RH-20261125-0001 telah selesai dengan total biaya Rp 320.000.',
        isRead: true,
        createdAt: DateTime(2026, 12, 2, 11, 05),
      ),
      AppNotification(
        id: 5,
        targetRole: UserRole.admin,
        transactionId: 1,
        transactionCode: 'RH-20261202-0002',
        transactionStatus: RepairStatus.pending,
        title: 'Permintaan Servis Baru',
        message:
            'Pengajuan servis baru RH-20261202-0002 dari Rina Kartika (Samsung Galaxy A54) menunggu verifikasi.',
        isRead: false,
        createdAt: DateTime(2026, 12, 3, 8, 45),
      ),
      AppNotification(
        id: 6,
        targetRole: UserRole.admin,
        transactionId: 8,
        transactionCode: 'RH-20261202-0003',
        transactionStatus: RepairStatus.pending,
        title: 'Permintaan Servis Baru',
        message:
            'Pengajuan servis baru RH-20261202-0003 dari Budi Santoso (Xiaomi Redmi Note 13) menunggu verifikasi.',
        isRead: false,
        createdAt: DateTime(2026, 12, 3, 9, 40),
      ),
    ]);

    // Pre-select 2 items matching stitch Layanan screen for smooth preview
    _draftCart[1] = SelectedBookingItem(item: _items[0], quantity: 1);
    _draftCart[2] = SelectedBookingItem(item: _items[1], quantity: 1);
  }

  // Session & Navigation
  bool get isAuthenticated => _authenticated;
  AppUser get currentUser => _currentUser;
  bool get isAdmin => _currentUser.role == UserRole.admin;
  int get customerTabIndex => _customerTabIndex;
  int get adminTabIndex => _adminTabIndex;
  int? get pendingCatalogCategoryFilter => _pendingCatalogCategoryFilter;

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

  void login({required String email, UserRole? forceRole}) {
    final bool asAdmin = forceRole == UserRole.admin ||
        email.trim().toLowerCase().contains('admin');
    _currentUser = asAdmin ? _adminUser : _customerUser;
    _authenticated = true;
    _customerTabIndex = 0;
    _adminTabIndex = 0;
    notifyListeners();
  }

  void register({
    required String name,
    required String email,
    String? phone,
    String? address,
  }) {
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
  }

  void logout() {
    _authenticated = false;
    notifyListeners();
  }

  // Catalog Getters
  List<ServiceCategory> get categories {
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

  List<RepairServiceItem> get allItems => List.unmodifiable(_items);
  List<RepairServiceItem> get activeItems =>
      _items.where((it) => it.isActive).toList(growable: false);
  List<RepairServiceItem> get latestActiveItems =>
      activeItems.reversed.take(5).toList(growable: false);

  // Draft Booking Cart
  List<SelectedBookingItem> get draftCartItems =>
      _draftCart.values.toList(growable: false);

  bool isInDraftCart(int itemId) => _draftCart.containsKey(itemId);

  int get draftCartCount => _draftCart.length;

  double get draftCartTotal =>
      _draftCart.values.fold<double>(0, (sum, row) => sum + row.subtotal);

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

  // Transactions Getters
  List<RepairTransaction> get allTransactions =>
      List.unmodifiable(_transactions);

  List<RepairTransaction> get customerTransactions => _transactions
      .where((tx) => tx.customerId == _customerUser.id)
      .toList(growable: false);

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

  // Admin Dashboard Metrics
  double get adminTotalRevenue => _transactions
      .where((tx) => tx.status == RepairStatus.completed)
      .fold<double>(0, (sum, tx) => sum + (tx.finalCost ?? tx.estimatedTotal));

  int get totalCustomersCount =>
      _transactions.map((t) => t.customerId).toSet().length + 21;

  int queueCountForStatus(RepairStatus status) =>
      _transactions.where((tx) => tx.status == status).length;

  List<RepairTransaction> transactionsByStatus(RepairStatus status) =>
      _transactions
          .where((tx) => tx.status == status)
          .toList(growable: false);

  // Notifications
  List<AppNotification> notificationsForCurrentRole({bool unreadOnly = false}) {
    final role = _currentUser.role;
    return _notifications
        .where((n) => n.targetRole == role && (!unreadOnly || !n.isRead))
        .toList(growable: false);
  }

  int get unreadNotificationsCount => _notifications
      .where((n) => n.targetRole == _currentUser.role && !n.isRead)
      .length;

  void markNotificationRead(int notificationId) {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index == -1 || _notifications[index].isRead) return;
    _notifications[index] = _notifications[index].copyWith(isRead: true);
    notifyListeners();
  }

  void markAllNotificationsRead() {
    bool changed = false;
    final role = _currentUser.role;
    for (int i = 0; i < _notifications.length; i++) {
      if (_notifications[i].targetRole == role && !_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  // Customer Transaction Actions
  RepairTransaction submitServiceRequest({
    required String deviceBrand,
    required String deviceModel,
    required String problemDescription,
    required String photoPreset,
  }) {
    final int id = ++_nextIdSeed;
    final now = DateTime(2026, 12, 3, 11, 20);
    final seq = (id - 96).toString().padLeft(4, '0');
    final code = 'RH-20261203-$seq';

    final details = _draftCart.values.map((entry) {
      final catName = categoryById(entry.item.categoryId)?.name ?? 'Elektronik';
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
    return tx;
  }

  void replaceTransactionPhoto(int transactionId, String nextPreset) {
    final index = _transactions.indexWhere((t) => t.id == transactionId);
    if (index == -1) return;
    if (!_transactions[index].status.canCustomerReplacePhoto) return;
    _transactions[index] = _transactions[index].copyWith(
      devicePhotoPreset: nextPreset,
    );
    notifyListeners();
  }

  void cancelTransactionByCustomer(int transactionId) {
    final index = _transactions.indexWhere((t) => t.id == transactionId);
    if (index == -1) return;
    final tx = _transactions[index];
    if (!tx.status.canCustomerCancel) return;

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
  }

  // Admin Transaction Actions
  void acceptTransaction(int transactionId, {String? technicianNotes}) {
    final index = _transactions.indexWhere((t) => t.id == transactionId);
    if (index == -1) return;
    final tx = _transactions[index];
    if (tx.status != RepairStatus.pending) return;

    _transactions[index] = tx.copyWith(
      status: RepairStatus.accepted,
      technicianNotes: technicianNotes?.trim().isNotEmpty == true
          ? technicianNotes!.trim()
          : tx.technicianNotes,
    );
    _pushCustomerStatusNotification(_transactions[index]);
    notifyListeners();
  }

  void rejectTransaction(
    int transactionId, {
    required String rejectionReason,
    String? technicianNotes,
  }) {
    final index = _transactions.indexWhere((t) => t.id == transactionId);
    if (index == -1) return;
    final tx = _transactions[index];
    if (tx.status != RepairStatus.pending) return;

    _transactions[index] = tx.copyWith(
      status: RepairStatus.rejected,
      rejectionReason: rejectionReason.trim(),
      technicianNotes: technicianNotes?.trim().isNotEmpty == true
          ? technicianNotes!.trim()
          : tx.technicianNotes,
    );
    _pushCustomerStatusNotification(_transactions[index]);
    notifyListeners();
  }

  void updateTransactionStatus(
    int transactionId, {
    required RepairStatus targetStatus,
    String? technicianNotes,
    double? finalCost,
  }) {
    final index = _transactions.indexWhere((t) => t.id == transactionId);
    if (index == -1) return;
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
        body = 'Perangkat pada servis ${tx.transactionCode} sedang ditangani teknisi.';
      case RepairStatus.waitingPayment:
        title = 'Servis Selesai - Menunggu Pembayaran';
        body =
            'Perbaikan servis ${tx.transactionCode} selesai. Silakan selesaikan pembayaran di loket.';
      case RepairStatus.completed:
        title = 'Servis Selesai';
        body = 'Transaksi servis ${tx.transactionCode} telah selesai.';
      default:
        title = 'Pembaruan Status Servis';
        body = 'Status servis ${tx.transactionCode} diperbarui menjadi ${tx.status.label}.';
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

  // Admin Services & Categories CRUD
  void toggleServiceActive(int itemId) {
    final index = _items.indexWhere((it) => it.id == itemId);
    if (index == -1) return;
    _items[index] = _items[index].copyWith(isActive: !_items[index].isActive);
    notifyListeners();
  }

  void saveServiceItem({
    int? existingId,
    required int categoryId,
    required String name,
    String? description,
    required double estimatedPrice,
    String? estimatedDuration,
    String? localImagePreset,
    required bool isActive,
  }) {
    final catIcon = categoryById(categoryId)?.iconKey ?? CategoryIconKey.other;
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
  }

  /// Returns an Indonesian error message if item is already linked to transactions.
  String? deleteServiceItem(int itemId) {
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

  void saveCategory({
    int? existingId,
    required String name,
    String? description,
    CategoryIconKey iconKey = CategoryIconKey.other,
  }) {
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
  }

  String? deleteCategory(int categoryId) {
    final hasItems = _items.any((it) => it.categoryId == categoryId);
    if (hasItems) {
      return 'Kategori tidak dapat dihapus karena masih memiliki data layanan.';
    }
    _categories.removeWhere((c) => c.id == categoryId);
    notifyListeners();
    return null;
  }

  // Profile
  void updateProfile({
    required String name,
    required String email,
    String? phone,
    String? address,
  }) {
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
  }
}
