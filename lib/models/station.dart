enum Trust { confirmed, single, stale, none }

Trust _trustFrom(String? v) {
  switch (v) {
    case 'confirmed':
      return Trust.confirmed;
    case 'single':
      return Trust.single;
    case 'stale':
      return Trust.stale;
    default:
      return Trust.none;
  }
}

class StationPrice {
  const StationPrice({
    required this.id,
    required this.name,
    required this.brand,
    required this.address,
    required this.lat,
    required this.lng,
    required this.distanceM,
    required this.price,
    required this.reportedAt,
    required this.confirmations,
    required this.trust,
  });

  final String id;
  final String name;
  final String? brand;
  final String? address;
  final double lat;
  final double lng;
  final double distanceM;
  final double? price;
  final DateTime? reportedAt;
  final int confirmations;
  final Trust trust;

  /// يصلح للترشيح كأرخص خيار: له سعر وليس قديماً.
  bool get isUsable =>
      price != null && (trust == Trust.confirmed || trust == Trust.single);

  factory StationPrice.fromJson(Map<String, dynamic> j) {
    return StationPrice(
      id: j['id'] as String,
      name: j['name'] as String,
      brand: j['brand'] as String?,
      address: j['address'] as String?,
      lat: (j['lat'] as num).toDouble(),
      lng: (j['lng'] as num).toDouble(),
      distanceM: (j['distance_m'] as num).toDouble(),
      price: j['price'] == null ? null : (j['price'] as num).toDouble(),
      reportedAt: j['reported_at'] == null
          ? null
          : DateTime.parse(j['reported_at'] as String).toLocal(),
      confirmations: (j['confirmations'] as num?)?.toInt() ?? 0,
      trust: _trustFrom(j['trust'] as String?),
    );
  }
}