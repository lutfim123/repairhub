import '../core/network/api_config.dart';
import 'category_model.dart';

class RepairServiceItem {
  const RepairServiceItem({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.estimatedPrice,
    this.description,
    this.estimatedDuration,
    this.imageUrl,
    this.localImagePreset,
    this.isActive = true,
    this.iconKey = CategoryIconKey.other,
  });

  factory RepairServiceItem.fromJson(
    Map<String, dynamic> json, {
    String? baseUrl,
  }) {
    final name = (json['name'] ?? '').toString();
    final catMap = json['category'] is Map<String, dynamic>
        ? json['category'] as Map<String, dynamic>
        : null;
    final catName = (catMap?['name'] ?? '').toString();

    return RepairServiceItem(
      id: ApiConfig.parseInt(json['id']),
      categoryId: ApiConfig.parseInt(json['category_id']),
      name: name,
      description: json['description']?.toString(),
      estimatedPrice: ApiConfig.parseDouble(json['estimated_price']),
      estimatedDuration: json['estimated_duration']?.toString(),
      imageUrl: ApiConfig.resolveMediaUrl(
        json['image_url']?.toString(),
        baseUrl,
      ),
      isActive: ApiConfig.parseBool(json['is_active'], true),
      iconKey: CategoryIconKey.inferFromName(
        catName.isNotEmpty ? catName : name,
      ),
    );
  }

  final int id;
  final int categoryId;
  final String name;
  final String? description;
  final double estimatedPrice;
  final String? estimatedDuration;
  final String? imageUrl;
  final String? localImagePreset;
  final bool isActive;
  final CategoryIconKey iconKey;

  RepairServiceItem copyWith({
    int? id,
    int? categoryId,
    String? name,
    String? description,
    bool clearDescription = false,
    double? estimatedPrice,
    String? estimatedDuration,
    bool clearDuration = false,
    String? imageUrl,
    String? localImagePreset,
    bool clearImage = false,
    bool? isActive,
    CategoryIconKey? iconKey,
  }) {
    return RepairServiceItem(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      description: clearDescription ? null : (description ?? this.description),
      estimatedPrice: estimatedPrice ?? this.estimatedPrice,
      estimatedDuration:
          clearDuration ? null : (estimatedDuration ?? this.estimatedDuration),
      imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
      localImagePreset:
          clearImage ? null : (localImagePreset ?? this.localImagePreset),
      isActive: isActive ?? this.isActive,
      iconKey: iconKey ?? this.iconKey,
    );
  }
}
