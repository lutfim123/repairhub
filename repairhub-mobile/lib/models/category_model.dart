import 'package:flutter/material.dart';

import '../core/network/api_config.dart';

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

  static CategoryIconKey inferFromName(String raw) {
    final s = raw.toLowerCase();
    if (s.contains('phone') ||
        s.contains('hp') ||
        s.contains('ponsel') ||
        s.contains('iphone') ||
        s.contains('android') ||
        s.contains('lcd') ||
        s.contains('baterai')) {
      return CategoryIconKey.smartphone;
    }
    if (s.contains('laptop') ||
        s.contains('notebook') ||
        s.contains('macbook') ||
        s.contains('komputer') ||
        s.contains('pc')) {
      return CategoryIconKey.laptop;
    }
    if (s.contains('tv') || s.contains('televisi') || s.contains('monitor')) {
      return CategoryIconKey.tv;
    }
    if (s.contains('ac') || s.contains('freon') || s.contains('pendingin')) {
      return CategoryIconKey.ac;
    }
    if (s.contains('audio') ||
        s.contains('speaker') ||
        s.contains('sound') ||
        s.contains('headset')) {
      return CategoryIconKey.audio;
    }
    return CategoryIconKey.other;
  }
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

  factory ServiceCategory.fromJson(
    Map<String, dynamic> json, {
    String? baseUrl,
  }) {
    final name = (json['name'] ?? '').toString();
    return ServiceCategory(
      id: ApiConfig.parseInt(json['id']),
      name: name,
      description: json['description']?.toString(),
      iconUrl: ApiConfig.resolveMediaUrl(
        json['icon_url']?.toString(),
        baseUrl,
      ),
      iconKey: CategoryIconKey.inferFromName(name),
      itemsCount: ApiConfig.parseInt(
        json['items_count'] ?? json['active_items_count'],
      ),
    );
  }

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
