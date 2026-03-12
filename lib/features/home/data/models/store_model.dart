class StoreAddress {
  final String address;
  final double? latitude;
  final double? longitude;

  const StoreAddress({
    required this.address,
    this.latitude,
    this.longitude,
  });

  factory StoreAddress.fromJson(Map<String, dynamic> json) {
    return StoreAddress(
      address: (json['address'] ?? json['adresse'] ?? '') as String,
      latitude: double.tryParse(json['latitude']?.toString() ?? ''),
      longitude: double.tryParse(json['longitude']?.toString() ?? ''),
    );
  }

  /// Returns the city name extracted from the full address
  String get city {
    final parts = address.split(',');
    // Look for a short part that looks like a city (Casablanca, etc.)
    for (final part in parts.reversed) {
      final trimmed = part.trim();
      if (trimmed.isNotEmpty &&
          !trimmed.contains(RegExp(r'\d')) &&
          trimmed.length < 30) {
        return trimmed;
      }
    }
    return parts.first.trim();
  }

  /// Returns a shortened version of the address (first 2 parts)
  String get shortAddress {
    final parts = address.split(',');
    if (parts.length >= 2) {
      return '${parts[0].trim()}, ${parts[1].trim()}';
    }
    return address;
  }
}

class StoreModel {
  final String slug;
  final String? logo;
  final StoreAddress? address;
  /// true = store directly assigned to this category
  /// false = store inherited from a subcategory (bubbled up)
  final bool isDirect;

  const StoreModel({
    required this.slug,
    this.logo,
    this.address,
    this.isDirect = true,
  });

  /// Parse from the /get-products-restaurant response
  /// where the key is the slug and value is {logo, adresse}
  factory StoreModel.fromMapEntry(String slug, Map<String, dynamic> data) {
    StoreAddress? addr;
    final adresseRaw = data['adresse'];
    if (adresseRaw is Map<String, dynamic>) {
      addr = StoreAddress.fromJson(adresseRaw);
    }

    return StoreModel(
      slug: slug,
      logo: data['logo'] as String?,
      address: addr,
    );
  }

  /// Parse from the stores map inside a category
  factory StoreModel.fromCategoryStore(
      String slug, Map<String, dynamic> data) {
    StoreAddress? addr;
    final loc = data['location'];
    if (loc is Map<String, dynamic>) {
      addr = StoreAddress.fromJson(loc);
    }
    return StoreModel(
      slug: slug,
      logo: data['logo'] as String?,
      address: addr,
      isDirect: (data['is_direct'] as bool?) ?? true,
    );
  }

  /// Display name: capitalize slug nicely
  String get displayName {
    if (slug.isEmpty) return '';
    return slug[0].toUpperCase() + slug.substring(1);
  }

  bool get hasLogo => logo != null && logo!.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StoreModel &&
          runtimeType == other.runtimeType &&
          slug == other.slug;

  @override
  int get hashCode => slug.hashCode;
}

/// Parse the full /get-products-restaurant response into a list of StoreModel
List<StoreModel> parseStoresResponse(Map<String, dynamic> data) {
  final List<StoreModel> stores = [];
  data.forEach((slug, value) {
    if (value is Map<String, dynamic>) {
      stores.add(StoreModel.fromMapEntry(slug, value));
    }
  });
  return stores;
}
