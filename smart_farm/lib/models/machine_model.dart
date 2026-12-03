import 'package:smart_farm/services/translation_service.dart';

class MachineVariant {
  final String id;
  final String categoryId;
  final String label; // e.g. "21-40 HP", "8-10 tons"
  final String imageUrl;
  final double pricePerDay;
  final double pricePerWeek;
  final double pricePerMonth;
  final String? brand;
  final String? fuelType;
  final String? description;

  const MachineVariant({
    required this.id,
    required this.categoryId,
    required this.label,
    required this.imageUrl,
    required this.pricePerDay,
    required this.pricePerWeek,
    required this.pricePerMonth,
    this.brand,
    this.fuelType,
    this.description,
  });

  String get localizedLabel {
    final categoryLocalized = TranslationService.translate(categoryId);
    if (label.contains(',')) {
      final parts = label.split(',');
      return '${parts[0].trim()}, $categoryLocalized';
    }
    return label;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'categoryId': categoryId,
      'label': label,
      'imageUrl': imageUrl,
      'pricePerDay': pricePerDay,
      'pricePerWeek': pricePerWeek,
      'pricePerMonth': pricePerMonth,
      'brand': brand,
      'fuelType': fuelType,
      'description': description,
    };
  }

  factory MachineVariant.fromMap(Map<String, dynamic> map) {
    return MachineVariant(
      id: map['id'] ?? '',
      categoryId: map['categoryId'] ?? '',
      label: map['label'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      pricePerDay: (map['pricePerDay'] as num?)?.toDouble() ?? 0.0,
      pricePerWeek: (map['pricePerWeek'] as num?)?.toDouble() ?? 0.0,
      pricePerMonth: (map['pricePerMonth'] as num?)?.toDouble() ?? 0.0,
      brand: map['brand'],
      fuelType: map['fuelType'],
      description: map['description'],
    );
  }
}

class MachineCategory {
  final String id;
  final String name;
  final String imageUrl;
  final String? description;
  final List<MachineVariant> variants;

  const MachineCategory({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.description,
    this.variants = const [],
  });

  String get localizedName => TranslationService.translate(id);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'imageUrl': imageUrl,
      'description': description,
      'variants': variants.map((v) => v.toMap()).toList(),
    };
  }

  factory MachineCategory.fromMap(Map<String, dynamic> map) {
    return MachineCategory(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      description: map['description'],
      variants: (map['variants'] as List<dynamic>?)
              ?.map((v) => MachineVariant.fromMap(v as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}
