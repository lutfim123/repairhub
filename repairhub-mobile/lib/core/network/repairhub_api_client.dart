import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../models/category_model.dart';
import '../../models/notification_model.dart';
import '../../models/service_item_model.dart';
import '../../models/transaction_model.dart';
import '../../models/user_model.dart';
import 'api_config.dart';
import 'api_exception.dart';

class AdminDashboardSummary {
  const AdminDashboardSummary({
    required this.totalRevenue,
    required this.totalCustomers,
    required this.activeItems,
  });

  final double totalRevenue;
  final int totalCustomers;
  final int activeItems;
}

class RepairHubApiClient {
  RepairHubApiClient({
    http.Client? httpClient,
    String baseUrl = ApiConfig.defaultBaseUrl,
    this.authToken,
  })  : _http = httpClient ?? http.Client(),
        _ownsClient = httpClient == null,
        _baseUrl = ApiConfig.normalizeBaseUrl(baseUrl);

  final http.Client _http;
  final bool _ownsClient;
  String _baseUrl;
  String? authToken;

  static const Duration _timeout = Duration(seconds: 25);

  String get baseUrl => _baseUrl;

  void setBaseUrl(String raw) {
    _baseUrl = ApiConfig.normalizeBaseUrl(raw);
  }

  void close() {
    if (_ownsClient) {
      _http.close();
    }
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final full = '$_baseUrl$cleanPath';
    final parsed = Uri.parse(full);
    if (query == null || query.isEmpty) return parsed;
    return parsed.replace(queryParameters: query);
  }

  Map<String, String> _headers({bool jsonContent = true}) {
    return <String, String>{
      'Accept': 'application/json',
      if (jsonContent) 'Content-Type': 'application/json',
      if (authToken != null && authToken!.isNotEmpty)
        'Authorization': 'Bearer $authToken',
    };
  }

  Future<Map<String, dynamic>> _sendJson(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = _uri(path, query);
    final headers = _headers(jsonContent: body != null);
    final encoded = body != null ? jsonEncode(body) : null;

    try {
      final http.Response response = await switch (method.toUpperCase()) {
        'GET' => _http.get(uri, headers: headers),
        'POST' => _http.post(uri, headers: headers, body: encoded),
        'PUT' => _http.put(uri, headers: headers, body: encoded),
        'PATCH' => _http.patch(uri, headers: headers, body: encoded),
        'DELETE' => _http.delete(uri, headers: headers, body: encoded),
        _ => throw ArgumentError('Unsupported HTTP method: $method'),
      }
          .timeout(_timeout);

      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        kind: ApiErrorKind.offline,
        message:
            'Koneksi ke server habis waktu (timeout). Periksa internet Anda lalu coba lagi.',
      );
    } on SocketException {
      throw const ApiException(
        kind: ApiErrorKind.offline,
        message:
            'Tidak ada koneksi internet atau server tidak dapat dijangkau.',
      );
    } on http.ClientException {
      throw const ApiException(
        kind: ApiErrorKind.offline,
        message:
            'Tidak ada koneksi internet atau server tidak dapat dijangkau.',
      );
    } catch (_) {
      throw const ApiException(
        kind: ApiErrorKind.offline,
        message: 'Gagal terhubung ke server. Periksa koneksi jaringan Anda.',
      );
    }
  }

  Future<Map<String, dynamic>> _sendMultipart(
    String method,
    String path, {
    required Map<String, String> fields,
    http.MultipartFile? file,
  }) async {
    final uri = _uri(path);
    final req = http.MultipartRequest(method.toUpperCase(), uri);
    req.headers.addAll(_headers(jsonContent: false));
    req.fields.addAll(fields);
    if (file != null) {
      req.files.add(file);
    }

    try {
      final streamed = await _http.send(req).timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        kind: ApiErrorKind.offline,
        message:
            'Koneksi ke server habis waktu (timeout). Periksa internet Anda lalu coba lagi.',
      );
    } on SocketException {
      throw const ApiException(
        kind: ApiErrorKind.offline,
        message:
            'Tidak ada koneksi internet atau server tidak dapat dijangkau.',
      );
    } on http.ClientException {
      throw const ApiException(
        kind: ApiErrorKind.offline,
        message:
            'Tidak ada koneksi internet atau server tidak dapat dijangkau.',
      );
    } catch (_) {
      throw const ApiException(
        kind: ApiErrorKind.offline,
        message: 'Gagal mengirim data ke server. Periksa koneksi jaringan Anda.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> decoded = const <String, dynamic>{};
    if (response.body.trim().isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        // Non-JSON error response (e.g. proxy HTML 502/503)
      }
    }

    final int code = response.statusCode;
    if (code >= 200 && code < 300) {
      return decoded;
    }

    final String message = (decoded['message'] ?? '').toString().trim();
    final Map<String, List<String>> fieldErrors = <String, List<String>>{};
    final rawErrors = decoded['errors'];
    if (rawErrors is Map) {
      rawErrors.forEach((key, val) {
        if (val is List) {
          fieldErrors[key.toString()] =
              val.map((e) => e.toString()).toList(growable: false);
        } else if (val != null) {
          fieldErrors[key.toString()] = <String>[val.toString()];
        }
      });
    }

    final ApiErrorKind kind = switch (code) {
      401 => ApiErrorKind.unauthorized,
      403 => ApiErrorKind.forbidden,
      404 => ApiErrorKind.notFound,
      422 => ApiErrorKind.validation,
      >= 500 => ApiErrorKind.server,
      _ => ApiErrorKind.unknown,
    };

    final String fallback = switch (kind) {
      ApiErrorKind.unauthorized => 'Email atau kata sandi salah.',
      ApiErrorKind.forbidden => 'Anda tidak memiliki izin untuk aksi ini.',
      ApiErrorKind.notFound => 'Data tidak ditemukan.',
      ApiErrorKind.validation => 'Data yang dikirim tidak valid.',
      ApiErrorKind.server => 'Terjadi gangguan pada server ($code).',
      _ => 'Permintaan gagal diproses ($code).',
    };

    throw ApiException(
      message: message.isNotEmpty ? message : fallback,
      kind: kind,
      statusCode: code,
      fieldErrors: fieldErrors,
    );
  }

  // ================= AUTH =================

  Future<(String token, AppUser user)> login({
    required String email,
    required String password,
  }) async {
    final res = await _sendJson(
      'POST',
      '/login',
      body: <String, dynamic>{
        'email': email.trim(),
        'password': password,
        'device_name': 'repairhub-flutter-android',
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    final token = (data['token'] ?? '').toString();
    final userMap = (data['user'] as Map<String, dynamic>?) ?? const {};
    return (token, AppUser.fromJson(userMap, baseUrl: _baseUrl));
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? phone,
    String? address,
  }) async {
    final res = await _sendJson(
      'POST',
      '/register',
      body: <String, dynamic>{
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    final userMap = (data['user'] as Map<String, dynamic>?) ?? data;
    return AppUser.fromJson(userMap, baseUrl: _baseUrl);
  }

  Future<void> logout() async {
    await _sendJson('POST', '/logout');
  }

  // ================= PROFILE =================

  Future<AppUser> fetchProfile() async {
    final res = await _sendJson('GET', '/profile');
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    return AppUser.fromJson(data, baseUrl: _baseUrl);
  }

  Future<AppUser> updateProfile({
    required String name,
    required String email,
    String? phone,
    String? address,
    Uint8List? avatarBytes,
    String? avatarFilename,
  }) async {
    final fields = <String, String>{
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone?.trim() ?? '',
      'address': address?.trim() ?? '',
    };

    final Map<String, dynamic> res;
    if (avatarBytes != null && avatarBytes.isNotEmpty) {
      res = await _sendMultipart(
        'POST',
        '/profile',
        fields: fields,
        file: http.MultipartFile.fromBytes(
          'avatar',
          avatarBytes,
          filename: avatarFilename ?? 'avatar.jpg',
        ),
      );
    } else {
      res = await _sendJson('PUT', '/profile', body: fields);
    }

    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    return AppUser.fromJson(data, baseUrl: _baseUrl);
  }

  Future<void> updatePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _sendJson(
      'PUT',
      '/profile/password',
      body: <String, dynamic>{
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
  }

  // ================= DASHBOARD =================

  Future<AdminDashboardSummary> fetchAdminDashboard() async {
    final res = await _sendJson('GET', '/admin/dashboard');
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    final summary = (data['summary'] as Map<String, dynamic>?) ?? const {};
    return AdminDashboardSummary(
      totalRevenue: ApiConfig.parseDouble(summary['total_revenue']),
      totalCustomers: ApiConfig.parseInt(summary['total_customers']),
      activeItems: ApiConfig.parseInt(summary['active_items']),
    );
  }

  // ================= CATEGORIES =================

  Future<List<ServiceCategory>> fetchCategories() async {
    final res = await _sendJson('GET', '/categories');
    final list = res['data'];
    if (list is! List) return const <ServiceCategory>[];
    return list
        .whereType<Map<String, dynamic>>()
        .map((m) => ServiceCategory.fromJson(m, baseUrl: _baseUrl))
        .toList(growable: false);
  }

  Future<ServiceCategory> saveCategory({
    int? existingId,
    required String name,
    String? description,
    Uint8List? iconBytes,
    String? iconFilename,
  }) async {
    final path =
        existingId != null ? '/categories/$existingId' : '/categories';
    final fields = <String, String>{
      'name': name.trim(),
      if (description != null) 'description': description.trim(),
    };

    final Map<String, dynamic> res;
    if (iconBytes != null && iconBytes.isNotEmpty) {
      res = await _sendMultipart(
        'POST',
        path,
        fields: fields,
        file: http.MultipartFile.fromBytes(
          'icon',
          iconBytes,
          filename: iconFilename ?? 'category-icon.png',
        ),
      );
    } else {
      res = await _sendJson(
        existingId != null ? 'PUT' : 'POST',
        path,
        body: fields,
      );
    }

    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    return ServiceCategory.fromJson(data, baseUrl: _baseUrl);
  }

  Future<void> deleteCategory(int id) async {
    await _sendJson('DELETE', '/categories/$id');
  }

  // ================= REPAIR ITEMS =================

  Future<List<RepairServiceItem>> fetchItems() async {
    final res = await _sendJson(
      'GET',
      '/items',
      query: const <String, String>{'per_page': '100'},
    );
    final list = res['data'];
    if (list is! List) return const <RepairServiceItem>[];
    return list
        .whereType<Map<String, dynamic>>()
        .map((m) => RepairServiceItem.fromJson(m, baseUrl: _baseUrl))
        .toList(growable: false);
  }

  Future<RepairServiceItem> saveItem({
    int? existingId,
    required int categoryId,
    required String name,
    String? description,
    required double estimatedPrice,
    String? estimatedDuration,
    required bool isActive,
    Uint8List? imageBytes,
    String? imageFilename,
  }) async {
    final path = existingId != null ? '/items/$existingId' : '/items';
    if (imageBytes != null && imageBytes.isNotEmpty) {
      final fields = <String, String>{
        'category_id': categoryId.toString(),
        'name': name.trim(),
        'description': description?.trim() ?? '',
        'estimated_price': estimatedPrice.toStringAsFixed(0),
        'estimated_duration': estimatedDuration?.trim() ?? '',
        'is_active': isActive ? '1' : '0',
      };
      final res = await _sendMultipart(
        'POST',
        path,
        fields: fields,
        file: http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: imageFilename ?? 'service-image.jpg',
        ),
      );
      final data = (res['data'] as Map<String, dynamic>?) ?? const {};
      return RepairServiceItem.fromJson(data, baseUrl: _baseUrl);
    }

    final res = await _sendJson(
      existingId != null ? 'PUT' : 'POST',
      path,
      body: <String, dynamic>{
        'category_id': categoryId,
        'name': name.trim(),
        'description':
            description?.trim().isEmpty == true ? null : description?.trim(),
        'estimated_price': estimatedPrice,
        'estimated_duration': estimatedDuration?.trim().isEmpty == true
            ? null
            : estimatedDuration?.trim(),
        'is_active': isActive,
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    return RepairServiceItem.fromJson(data, baseUrl: _baseUrl);
  }

  Future<void> deleteItem(int id) async {
    await _sendJson('DELETE', '/items/$id');
  }

  // ================= TRANSACTIONS =================

  Future<List<RepairTransaction>> fetchTransactions({
    AppUser? currentUser,
  }) async {
    final res = await _sendJson(
      'GET',
      '/transactions',
      query: const <String, String>{'per_page': '100'},
    );
    final list = res['data'];
    if (list is! List) return const <RepairTransaction>[];
    return list
        .whereType<Map<String, dynamic>>()
        .map(
          (m) => RepairTransaction.fromJson(
            m,
            baseUrl: _baseUrl,
            fallbackCustomerName: currentUser?.name,
            fallbackCustomerPhone: currentUser?.phone,
            fallbackCustomerAddress: currentUser?.address,
          ),
        )
        .toList(growable: false);
  }

  Future<RepairTransaction> createTransaction({
    required String deviceBrand,
    required String deviceModel,
    required String problemDescription,
    required List<Map<String, dynamic>> items,
    required Uint8List photoBytes,
    required String photoFilename,
    AppUser? currentUser,
  }) async {
    final res = await _sendMultipart(
      'POST',
      '/transactions',
      fields: <String, String>{
        'device_brand': deviceBrand.trim(),
        'device_model': deviceModel.trim(),
        'problem_description': problemDescription.trim(),
        'items': jsonEncode(items),
      },
      file: http.MultipartFile.fromBytes(
        'device_photo',
        photoBytes,
        filename: photoFilename,
      ),
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    return RepairTransaction.fromJson(
      data,
      baseUrl: _baseUrl,
      fallbackCustomerName: currentUser?.name,
      fallbackCustomerPhone: currentUser?.phone,
      fallbackCustomerAddress: currentUser?.address,
    );
  }

  Future<RepairTransaction> updateTransactionPhoto(
    int transactionId, {
    required Uint8List photoBytes,
    required String photoFilename,
    AppUser? currentUser,
  }) async {
    final res = await _sendMultipart(
      'POST',
      '/transactions/$transactionId/photo',
      fields: const <String, String>{},
      file: http.MultipartFile.fromBytes(
        'device_photo',
        photoBytes,
        filename: photoFilename,
      ),
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    return RepairTransaction.fromJson(
      data,
      baseUrl: _baseUrl,
      fallbackCustomerName: currentUser?.name,
      fallbackCustomerPhone: currentUser?.phone,
      fallbackCustomerAddress: currentUser?.address,
    );
  }

  Future<RepairTransaction> cancelTransaction(
    int transactionId, {
    AppUser? currentUser,
  }) async {
    final res = await _sendJson('POST', '/transactions/$transactionId/cancel');
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    return RepairTransaction.fromJson(
      data,
      baseUrl: _baseUrl,
      fallbackCustomerName: currentUser?.name,
      fallbackCustomerPhone: currentUser?.phone,
      fallbackCustomerAddress: currentUser?.address,
    );
  }

  Future<RepairTransaction> acceptTransaction(
    int transactionId, {
    String? technicianNotes,
  }) async {
    final res = await _sendJson(
      'POST',
      '/transactions/$transactionId/accept',
      body: <String, dynamic>{
        if (technicianNotes != null && technicianNotes.trim().isNotEmpty)
          'technician_notes': technicianNotes.trim(),
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    return RepairTransaction.fromJson(data, baseUrl: _baseUrl);
  }

  Future<RepairTransaction> rejectTransaction(
    int transactionId, {
    required String rejectionReason,
    String? technicianNotes,
  }) async {
    final res = await _sendJson(
      'POST',
      '/transactions/$transactionId/reject',
      body: <String, dynamic>{
        'rejection_reason': rejectionReason.trim(),
        if (technicianNotes != null && technicianNotes.trim().isNotEmpty)
          'technician_notes': technicianNotes.trim(),
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    return RepairTransaction.fromJson(data, baseUrl: _baseUrl);
  }

  Future<RepairTransaction> updateTransactionStatus(
    int transactionId, {
    required RepairStatus targetStatus,
    String? technicianNotes,
    double? finalCost,
  }) async {
    final res = await _sendJson(
      'PATCH',
      '/transactions/$transactionId/status',
      body: <String, dynamic>{
        'status': targetStatus.apiValue,
        if (technicianNotes != null && technicianNotes.trim().isNotEmpty)
          'technician_notes': technicianNotes.trim(),
        'final_cost': ?finalCost,
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    return RepairTransaction.fromJson(data, baseUrl: _baseUrl);
  }

  // ================= NOTIFICATIONS =================

  Future<(List<AppNotification> items, int unreadCount)> fetchNotifications({
    required UserRole targetRole,
  }) async {
    final res = await _sendJson(
      'GET',
      '/notifications',
      query: const <String, String>{'per_page': '100'},
    );
    final list = res['data'];
    final meta = res['meta'] is Map<String, dynamic>
        ? res['meta'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final items = list is List
        ? list
            .whereType<Map<String, dynamic>>()
            .map((m) => AppNotification.fromJson(m, targetRole: targetRole))
            .toList(growable: false)
        : const <AppNotification>[];
    final unread = meta['unread_count'] != null
        ? ApiConfig.parseInt(meta['unread_count'])
        : items.where((n) => !n.isRead).length;
    return (items, unread);
  }

  Future<void> markNotificationRead(int id) async {
    await _sendJson('PATCH', '/notifications/$id/read');
  }

  Future<void> markAllNotificationsRead() async {
    await _sendJson('PATCH', '/notifications/read-all');
  }
}
