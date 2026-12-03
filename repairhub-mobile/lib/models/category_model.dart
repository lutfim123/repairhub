import 'package:flutter/material.dart';

enum CategoryIconKey {
  smartphone,
  laptop,
  tv,
  ac,
  audio,
  other;

  IconData get iconData => switch (this) {
        CategoryIconKey.smartphone => Icons.smartphone_rounded,
        CategoryIconKey.laptop => Icons.laptop_mac_rounded,
        CategoryIconKey.tv => Icons.tv_rounded,
        CategoryIconKey.ac => Icons.ac_unit_rounded,
        CategoryIconKey.audio => Icons.speaker_rounded,
        CategoryIconKey.other => Icons.devices_other_rounded,
      };
}

class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.name,
    this.description,
    this.iconUrl,
    this.iconKey = CategoryIconKey.other,
    this.itemsCount = 0,
  });

  final int id;
  final String name;
  final String? description;
  final String? iconUrl;
  final CategoryIconKey iconKey;
  final int itemsCount;

  ServiceCategory copyWith({
    int? id,
    String? name,
    String? description,
    bool clearDescription = false,
    String? iconUrl,
    bool clearIconUrl = false,
    CategoryIconKey? iconKey,
    int? itemsCount,
  }) {
    return ServiceCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      description: clearDescription ? null : (description ?? this.description),
      iconUrl: clearIconUrl ? null : (iconUrl ?? this.iconUrl),
      iconKey: iconKey ?? this.iconKey,
      itemsCount: itemsCount ?? this.itemsCount,
    );
  }
}
