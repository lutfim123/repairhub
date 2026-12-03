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
