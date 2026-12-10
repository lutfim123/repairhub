import '../core/network/api_config.dart';
import 'transaction_model.dart';
import 'user_model.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.targetRole,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.transactionId,
    this.transactionCode,
    this.transactionStatus,
  });

  factory AppNotification.fromJson(
    Map<String, dynamic> json, {
    required UserRole targetRole,
  }) {
    final txMap = json['transaction'] is Map<String, dynamic>
        ? json['transaction'] as Map<String, dynamic>
        : null;
    final createdStr = (json['created_at'] ?? '').toString();

    return AppNotification(
      id: ApiConfig.parseInt(json['id']),
      targetRole: targetRole,
      transactionId: json['transaction_id'] != null
          ? ApiConfig.parseInt(json['transaction_id'])
          : null,
      transactionCode: txMap?['transaction_code']?.toString(),
      transactionStatus: txMap?['status'] != null
          ? RepairStatus.fromApi(txMap!['status'].toString())
          : null,
      title: (json['title'] ?? 'Notifikasi').toString(),
      message: (json['message'] ?? '').toString(),
      isRead: ApiConfig.parseBool(json['is_read']),
      createdAt: (DateTime.tryParse(createdStr) ?? DateTime.now()).toLocal(),
    );
  }

  final int id;
  final UserRole targetRole;
  final int? transactionId;
  final String? transactionCode;
  final RepairStatus? transactionStatus;
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      targetRole: targetRole,
      transactionId: transactionId,
      transactionCode: transactionCode,
      transactionStatus: transactionStatus,
      title: title,
      message: message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}
