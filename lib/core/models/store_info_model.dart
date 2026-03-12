class StoreInfoModel {
  final String storeName;
  final String? logoLight;
  final String? logoDark;
  final String? address;

  const StoreInfoModel({
    required this.storeName,
    this.logoLight,
    this.logoDark,
    this.address,
  });

  factory StoreInfoModel.fromJson(Map<String, dynamic> json) {
    return StoreInfoModel(
      storeName: (json['store_name'] ?? '') as String,
      logoLight: json['logo_light'] as String?,
      logoDark: json['logo_dark'] as String?,
      address: json['address'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'store_name': storeName,
    'logo_light': logoLight,
    'logo_dark': logoDark,
    'address': address,
  };

  String get displayName {
    if (storeName.isEmpty) return 'Marketplace';
    return storeName[0].toUpperCase() + storeName.substring(1);
  }

  String? logoFor(bool isDark) => isDark ? logoDark : logoLight;

  static StoreInfoModel get fallback => const StoreInfoModel(storeName: 'Marketplace');
}
