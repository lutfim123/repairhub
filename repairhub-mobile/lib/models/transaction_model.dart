import 'package:flutter/material.dart';

import '../core/network/api_config.dart';
import '../core/theme/app_colors.dart';
import 'category_model.dart';

enum RepairStatus {
  pending,
  accepted,
  inProgress,
  waitingPayment,
  completed,
  rejected,
  cancelled;

  static RepairStatus fromApi(String? raw) => switch (raw?.toLowerCase()) {
        'accepted' => RepairStatus.accepted,
        'in_progress' => RepairStatus.inProgress,
        'waiting_payment' => RepairStatus.waitingPayment,
        'completed' => RepairStatus.completed,
        'rejected' => RepairStatus.rejected,
        'cancelled' => RepairStatus.cancelled,
        _ => RepairStatus.pending,
      };

  String get apiValue => switch (this) {
        RepairStatus.pending => 'pending',
        RepairStatus.accepted => 'accepted',
        RepairStatus.inProgress => 'in_progress',
        RepairStatus.waitingPayment => 'waiting_payment',
        RepairStatus.completed => 'completed',
        RepairStatus.rejected => 'rejected',
        RepairStatus.cancelled => 'cancelled',
      };

  /// Official status labels from `Transaction::STATUS_LABELS` in `repairhub-api`.
  String get label => switch (this) {
        RepairStatus.pending => 'Menunggu Konfirmasi',
        RepairStatus.accepted => 'Diterima',
        RepairStatus.inProgress => 'Sedang Diperbaiki',
        RepairStatus.waitingPayment => 'Menunggu Pembayaran',
        RepairStatus.completed => 'Selesai',
        RepairStatus.rejected => 'Ditolak',
        RepairStatus.cancelled => 'Dibatalkan',
      };

  bool get isActive => switch (this) {
        RepairStatus.pending ||
        RepairStatus.accepted ||
        RepairStatus.inProgress ||
        RepairStatus.waitingPayment =>
          true,
        RepairStatus.completed ||
        RepairStatus.rejected ||
        RepairStatus.cancelled =>
          false,
      };

  bool get isFinal => !isActive;

  bool get canCustomerCancel =>
      this == RepairStatus.pending || this == RepairStatus.accepted;

  bool get canCustomerReplacePhoto => this == RepairStatus.pending;

  /// Step 1..5 on the 5-step ProgressRail (0 when rejected/cancelled without active rail).
  int get progressStep => switch (this) {
        RepairStatus.pending => 1,
        RepairStatus.accepted => 2,
        RepairStatus.inProgress => 3,
        RepairStatus.waitingPayment => 4,
        RepairStatus.completed => 5,
        RepairStatus.rejected || RepairStatus.cancelled => 0,
      };

  Color get backgroundColor => switch (this) {
        RepairStatus.pending => AppColors.statusMenungguBg,
        RepairStatus.accepted => AppColors.statusDiterimaBg,
        RepairStatus.inProgress => AppColors.statusDikerjakanBg,
        RepairStatus.waitingPayment => AppColors.statusPembayaranBg,
        RepairStatus.completed => AppColors.statusSelesaiBg,
        RepairStatus.rejected => AppColors.statusDitolakBg,
        RepairStatus.cancelled => AppColors.statusDibatalkanBg,
      };

  Color get textColor => switch (this) {
        RepairStatus.pending => AppColors.statusMenungguText,
        RepairStatus.accepted => AppColors.statusDiterimaText,
        RepairStatus.inProgress => AppColors.statusDikerjakanText,
        RepairStatus.waitingPayment => AppColors.statusPembayaranText,
        RepairStatus.completed => AppColors.statusSelesaiText,
        RepairStatus.rejected => AppColors.statusDitolakText,
        RepairStatus.cancelled => AppColors.statusDibatalkanText,
      };

  IconData get iconData => switch (this) {
        RepairStatus.pending => Icons.inbox_rounded,
        RepairStatus.accepted => Icons.assignment_turned_in_rounded,
        RepairStatus.inProgress => Icons.build_rounded,
        RepairStatus.waitingPayment => Icons.receipt_long_rounded,
        RepairStatus.completed => Icons.check_circle_rounded,
        RepairStatus.rejected => Icons.cancel_rounded,
        RepairStatus.cancelled => Icons.block_rounded,
      };
}

class TransactionDetailItem {
  const TransactionDetailItem({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.categoryName,
    required this.iconKey,
    required this.quantity,
    required this.unitPrice,
    this.notes,
    this.estimatedDuration,
  });

  factory TransactionDetailItem.fromJson(Map<String, dynamic> json) {
    final itemMap = json['item'] is Map<String, dynamic>
        ? json['item'] as Map<String, dynamic>
        : null;
    final catMap = itemMap?['category'] is Map<String, dynamic>
        ? itemMap!['category'] as Map<String, dynamic>
        : null;
    final itemName =
        (itemMap?['name'] ?? json['item_name'] ?? 'Layanan Servis').toString();
    final catName = (catMap?['name'] ?? '').toString();

    return TransactionDetailItem(
      id: ApiConfig.parseInt(json['id']),
      itemId: ApiConfig.parseInt(json['item_id']),
      itemName: itemName,
      categoryName: catName.isNotEmpty ? catName : 'Elektronik',
      iconKey: CategoryIconKey.inferFromName(
        catName.isNotEmpty ? catName : itemName,
      ),
      quantity: ApiConfig.parseInt(json['quantity'], 1),
      unitPrice: ApiConfig.parseDouble(json['unit_price']),
      notes: json['notes']?.toString(),
      estimatedDuration: itemMap?['estimated_duration']?.toString(),
    );
  }

  final int id;
  final int itemId;
  final String itemName;
  final String categoryName;
  final CategoryIconKey iconKey;
  final int quantity;
  final double unitPrice;
  final String? notes;
  final String? estimatedDuration;

  double get subtotal => unitPrice * quantity;
}

class RepairTransaction {
  const RepairTransaction({
    required this.id,
    required this.transactionCode,
    required this.customerId,
    required this.customerName,
    required this.deviceBrand,
    required this.deviceModel,
    required this.problemDescription,
    required this.devicePhotoPreset,
    required this.status,
    required this.estimatedTotal,
    required this.submittedAt,
    required this.details,
    this.customerPhone,
    this.customerAddress,
    this.devicePhotoUrl,
    this.finalCost,
    this.technicianNotes,
    this.rejectionReason,
    this.completedAt,
  });

  factory RepairTransaction.fromJson(
    Map<String, dynamic> json, {
    String? baseUrl,
    String? fallbackCustomerName,
    String? fallbackCustomerPhone,
    String? fallbackCustomerAddress,
  }) {
    final userMap = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : null;
    final rawDetails = json['details'];
    final details = rawDetails is List
        ? rawDetails
            .whereType<Map<String, dynamic>>()
            .map(TransactionDetailItem.fromJson)
            .toList(growable: false)
        : const <TransactionDetailItem>[];

    final brand = (json['device_brand'] ?? '').toString();
    final model = (json['device_model'] ?? '').toString();
    final iconKey = details.isNotEmpty
        ? details.first.iconKey
        : CategoryIconKey.inferFromName('$brand $model');
    final preset = switch (iconKey) {
      CategoryIconKey.laptop => 'laptop_thermal',
      CategoryIconKey.tv => 'tv_psu',
      CategoryIconKey.ac => 'ac_unit',
      _ => 'phone_cracked',
    };

    final submittedStr =
        (json['submitted_at'] ?? json['created_at'] ?? '').toString();
    final completedStr = json['completed_at']?.toString();

    return RepairTransaction(
      id: ApiConfig.parseInt(json['id']),
      transactionCode: (json['transaction_code'] ?? 'RH-0000').toString(),
      customerId: ApiConfig.parseInt(json['user_id'] ?? userMap?['id']),
      customerName:
          (userMap?['name'] ?? fallbackCustomerName ?? 'Pelanggan').toString(),
      customerPhone: userMap?['phone']?.toString() ?? fallbackCustomerPhone,
      customerAddress:
          userMap?['address']?.toString() ?? fallbackCustomerAddress,
      deviceBrand: brand,
      deviceModel: model,
      problemDescription: (json['problem_description'] ?? '').toString(),
      devicePhotoPreset: preset,
      devicePhotoUrl: ApiConfig.resolveMediaUrl(
        json['device_photo_url']?.toString(),
        baseUrl,
      ),
      status: RepairStatus.fromApi(json['status']?.toString()),
      estimatedTotal: ApiConfig.parseDouble(json['estimated_total']),
      finalCost: ApiConfig.parseNullableDouble(json['final_cost']),
      technicianNotes: json['technician_notes']?.toString(),
      rejectionReason: json['rejection_reason']?.toString(),
      submittedAt:
          (DateTime.tryParse(submittedStr) ?? DateTime.now()).toLocal(),
      completedAt: completedStr != null
          ? DateTime.tryParse(completedStr)?.toLocal()
          : null,
      details: details,
    );
  }

  final int id;
  final String transactionCode;
  final int customerId;
  final String customerName;
  final String? customerPhone;
  final String? customerAddress;
  final String deviceBrand;
  final String deviceModel;
  final String problemDescription;
  final String devicePhotoPreset;
  final String? devicePhotoUrl;
  final RepairStatus status;
  final double estimatedTotal;
  final double? finalCost;
  final String? technicianNotes;
  final String? rejectionReason;
  final DateTime submittedAt;
  final DateTime? completedAt;
  final List<TransactionDetailItem> details;

  String get deviceFullName => '$deviceBrand $deviceModel';

  String get primaryCategoryName =>
      details.isNotEmpty ? details.first.categoryName : 'Elektronik';

  CategoryIconKey get primaryIconKey =>
      details.isNotEmpty ? details.first.iconKey : CategoryIconKey.other;

  String get servicesSummary {
    if (details.isEmpty) return 'Servis perangkat';
    return details.map((d) => d.itemName).join(', ');
  }

  String get customerInitials {
    final parts = customerName
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'RH';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  RepairTransaction copyWith({
    RepairStatus? status,
    double? finalCost,
    String? technicianNotes,
    String? rejectionReason,
    DateTime? completedAt,
    String? devicePhotoPreset,
    String? devicePhotoUrl,
  }) {
    return RepairTransaction(
      id: id,
      transactionCode: transactionCode,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      customerAddress: customerAddress,
      deviceBrand: deviceBrand,
      deviceModel: deviceModel,
      problemDescription: problemDescription,
      devicePhotoPreset: devicePhotoPreset ?? this.devicePhotoPreset,
      devicePhotoUrl: devicePhotoUrl ?? this.devicePhotoUrl,
      status: status ?? this.status,
      estimatedTotal: estimatedTotal,
      finalCost: finalCost ?? this.finalCost,
      technicianNotes: technicianNotes ?? this.technicianNotes,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      submittedAt: submittedAt,
      completedAt: completedAt ?? this.completedAt,
      details: details,
    );
  }
}
