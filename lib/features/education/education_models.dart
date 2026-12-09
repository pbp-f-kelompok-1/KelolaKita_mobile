import 'dart:typed_data';

typedef UrlNormalizer = String Function(String raw);

String _identityUrl(String raw) => raw;

int _asInt(dynamic value, [int fallback = 0]) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? fallback;

double? _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String && value.isNotEmpty) return double.tryParse(value);
  return null;
}

bool isValidEduCoordinates(double? lat, double? lng) =>
    lat != null &&
    lng != null &&
    lat.isFinite &&
    lng.isFinite &&
    lat >= -90 &&
    lat <= 90 &&
    lng >= -180 &&
    lng <= 180;

class PickedEducationImage {
  const PickedEducationImage({required this.filename, required this.bytes});

  final String filename;
  final Uint8List bytes;
}

String _asString(dynamic value, [String fallback = '']) =>
    value == null ? fallback : '$value';

DateTime? _parseDate(dynamic value) =>
    value is String && value.isNotEmpty ? DateTime.tryParse(value) : null;

const List<({String value, String label})> kArticleCategories = [
  (value: 'panduan', label: 'Panduan'),
  (value: 'reuse', label: 'Guna ulang'),
  (value: 'reduce', label: 'Pengurangan sampah'),
  (value: 'kebiasaan', label: 'Kebiasaan'),
];

const List<({String value, String label})> kDistributionStatuses = [
  (value: 'planned', label: 'Direncanakan'),
  (value: 'delivered', label: 'Tersalurkan'),
  (value: 'cancelled', label: 'Dibatalkan'),
];

class PaginatedResult<T> {
  const PaginatedResult({
    required this.count,
    required this.results,
    this.next,
    this.previous,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<T> results;

  bool get hasMore => next != null && next!.isNotEmpty;

  factory PaginatedResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> item) parseItem, {
    UrlNormalizer normalizeUrl = _identityUrl,
  }) {
    final rawNext = json['next'] as String?;
    final rawPrev = json['previous'] as String?;
    final list = (json['results'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(parseItem)
        .toList();
    return PaginatedResult<T>(
      count: _asInt(json['count'], list.length),
      next: rawNext == null || rawNext.isEmpty ? null : normalizeUrl(rawNext),
      previous: rawPrev == null || rawPrev.isEmpty
          ? null
          : normalizeUrl(rawPrev),
      results: list,
    );
  }
}

class EducationArticle {
  const EducationArticle({
    this.id,
    required this.slug,
    required this.title,
    required this.summary,
    this.body = '',
    this.category = 'panduan',
    required this.categoryLabel,
    this.readMinutes = 1,
    this.coverUrl = '',
    this.isPublished = true,
    this.publishedAt,
    this.updatedAt,
  });

  final int? id;
  final String slug;
  final String title;
  final String summary;
  final String body;
  final String category;
  final String categoryLabel;
  final int readMinutes;
  final String coverUrl;
  final bool isPublished;
  final DateTime? publishedAt;
  final DateTime? updatedAt;

  factory EducationArticle.fromJson(
    Map<String, dynamic> json, {
    UrlNormalizer normalizeUrl = _identityUrl,
  }) {
    final rawCover = _asString(json['cover_url']);
    return EducationArticle(
      id: json['id'] == null ? null : _asInt(json['id']),
      slug: _asString(json['slug']),
      title: _asString(json['title']),
      summary: _asString(json['summary']),
      body: _asString(json['body']),
      category: _asString(json['category'], 'panduan'),
      categoryLabel: _asString(json['category_label'], 'Panduan'),
      readMinutes: _asInt(json['read_minutes'], 1),
      coverUrl: rawCover.isEmpty ? '' : normalizeUrl(rawCover),
      isPublished: json['is_published'] as bool? ?? true,
      publishedAt: _parseDate(json['published_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }
}

class EducationEvent {
  const EducationEvent({
    required this.id,
    required this.title,
    this.description = '',
    required this.startAt,
    this.endAt,
    this.coverUrl = '',
    this.locationId,
    required this.locationName,
    this.locationAddress = '',
    this.locationCity = '',
    this.locationCategory = '',
    this.locationLatitude,
    this.locationLongitude,
    this.isPublished = true,
  });

  final int id;
  final String title;
  final String description;
  final DateTime startAt;
  final DateTime? endAt;
  final String coverUrl;
  final String? locationId;
  final String locationName;
  final String locationAddress;
  final String locationCity;
  final String locationCategory;
  final double? locationLatitude;
  final double? locationLongitude;
  final bool isPublished;

  bool get hasLocationCoordinates =>
      isValidEduCoordinates(locationLatitude, locationLongitude);

  factory EducationEvent.fromJson(
    Map<String, dynamic> json, {
    UrlNormalizer normalizeUrl = _identityUrl,
  }) {
    final rawCover = _asString(json['cover_url']);
    return EducationEvent(
      id: _asInt(json['id']),
      title: _asString(json['title']),
      description: _asString(json['description']),
      startAt: _parseDate(json['start_at']) ?? DateTime.now(),
      endAt: _parseDate(json['end_at']),
      coverUrl: rawCover.isEmpty ? '' : normalizeUrl(rawCover),
      locationId: json['location']?.toString(),
      locationName: _asString(json['location_name']),
      locationAddress: _asString(json['location_address']),
      locationCity: _asString(json['location_city']),
      locationCategory: _asString(json['location_category']),
      locationLatitude: _asDouble(json['location_latitude']),
      locationLongitude: _asDouble(json['location_longitude']),
      isPublished: json['is_published'] as bool? ?? true,
    );
  }
}

class EducationDistribution {
  const EducationDistribution({
    required this.id,
    required this.itemName,
    this.description = '',
    required this.quantity,
    this.coverUrl = '',
    this.destinationId,
    required this.destinationName,
    this.destinationCategory = '',
    this.status = 'delivered',
    this.statusLabel = 'Tersalurkan',
    this.distributedAt,
  });

  final int id;
  final String itemName;
  final String description;
  final int quantity;
  final String coverUrl;
  final String? destinationId;
  final String destinationName;
  final String destinationCategory;
  final String status;
  final String statusLabel;
  final DateTime? distributedAt;

  factory EducationDistribution.fromJson(
    Map<String, dynamic> json, {
    UrlNormalizer normalizeUrl = _identityUrl,
  }) {
    final rawCover = _asString(json['cover_url']);
    return EducationDistribution(
      id: _asInt(json['id']),
      itemName: _asString(json['item_name']),
      description: _asString(json['description']),
      quantity: _asInt(json['quantity'], 1),
      coverUrl: rawCover.isEmpty ? '' : normalizeUrl(rawCover),
      destinationId: json['destination']?.toString(),
      destinationName: _asString(json['destination_name']),
      destinationCategory: _asString(json['destination_category']),
      status: _asString(json['status'], 'delivered'),
      statusLabel: _asString(json['status_label'], 'Tersalurkan'),
      distributedAt: _parseDate(json['distributed_at']),
    );
  }
}

class DistributionStats {
  const DistributionStats({
    required this.totalRecords,
    required this.totalQuantity,
    required this.totalDestinations,
  });

  final int totalRecords;
  final int totalQuantity;
  final int totalDestinations;

  factory DistributionStats.fromJson(Map<String, dynamic> json) {
    return DistributionStats(
      totalRecords: _asInt(json['total_records']),
      totalQuantity: _asInt(json['total_quantity']),
      totalDestinations: _asInt(json['total_destinations']),
    );
  }
}

class DistributionPageResult {
  const DistributionPageResult({required this.page, required this.stats});

  final PaginatedResult<EducationDistribution> page;
  final DistributionStats stats;
}

class EducationPartner {
  const EducationPartner({
    required this.id,
    required this.name,
    required this.category,
    required this.categoryLabel,
    this.description = '',
    this.address = '',
    this.city = '',
    this.province = '',
    this.openHours = '',
    this.contactPerson = '',
  });

  final String id;
  final String name;
  final String category;
  final String categoryLabel;
  final String description;
  final String address;
  final String city;
  final String province;
  final String openHours;
  final String contactPerson;

  String get cityLabel =>
      [city, province].where((s) => s.isNotEmpty).join(', ');

  factory EducationPartner.fromJson(Map<String, dynamic> json) {
    return EducationPartner(
      id: _asString(json['id']),
      name: _asString(json['name']),
      category: _asString(json['category']),
      categoryLabel: _asString(json['category_label']),
      description: _asString(json['description']),
      address: _asString(json['address']),
      city: _asString(json['city']),
      province: _asString(json['province']),
      openHours: _asString(json['open_hours']),
      contactPerson: _asString(json['contact_person']),
    );
  }
}

class ReusableProduct {
  const ReusableProduct({
    required this.title,
    required this.summary,
    required this.impactNote,
    required this.imagePath,
  });

  final String title;
  final String summary;
  final String impactNote;
  final String imagePath;
}

const List<ReusableProduct> kReusableProducts = [
  ReusableProduct(
    title: 'Tas belanja kain',
    summary: 'Tas lipat yang dapat digunakan berulang untuk belanja harian.',
    impactNote: 'Membantu mengurangi penggunaan kantong plastik sekali pakai.',
    imagePath: 'images/education/products/tote-bag-kain.jpg',
  ),
  ReusableProduct(
    title: 'Botol minum baja tahan karat',
    summary: 'Botol isi ulang untuk minuman sehari-hari.',
    impactNote:
        'Membantu mengurangi penggunaan botol air kemasan sekali pakai.',
    imagePath: 'images/education/products/botol-stainless.jpg',
  ),
  ReusableProduct(
    title: 'Sedotan guna ulang',
    summary: 'Sedotan logam yang mudah dicuci dan dibawa.',
    impactNote: 'Membantu mengurangi penggunaan sedotan plastik sekali pakai.',
    imagePath: 'images/education/products/sedotan-reusable.jpg',
  ),
  ReusableProduct(
    title: 'Wadah makanan',
    summary: 'Kotak bekal untuk membawa makanan dari rumah atau sisa makanan.',
    impactNote: 'Membantu mengurangi penggunaan kemasan makanan sekali pakai.',
    imagePath: 'images/education/products/wadah-makanan.jpg',
  ),
];

class StaffSessionStatus {
  const StaffSessionStatus({
    required this.authenticated,
    required this.isStaff,
    this.username = '',
  });

  final bool authenticated;
  final bool isStaff;
  final String username;

  factory StaffSessionStatus.fromJson(Map<String, dynamic> json) {
    return StaffSessionStatus(
      authenticated: json['authenticated'] as bool? ?? false,
      isStaff: json['is_staff'] as bool? ?? false,
      username: _asString(json['username']),
    );
  }
}

class EducationLocationOption {
  const EducationLocationOption({
    required this.id,
    required this.name,
    required this.category,
    required this.categoryLabel,
    required this.isActive,
    this.address = '',
    this.city = '',
    this.province = '',
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String category;
  final String categoryLabel;
  final bool isActive;
  final String address;
  final String city;
  final String province;
  final double? latitude;
  final double? longitude;

  String get cityLabel =>
      [city, province].where((s) => s.isNotEmpty).join(', ');
  bool get hasCoordinates => isValidEduCoordinates(latitude, longitude);

  factory EducationLocationOption.fromJson(Map<String, dynamic> json) {
    return EducationLocationOption(
      id: _asString(json['id']),
      name: _asString(json['name']),
      category: _asString(json['category']),
      categoryLabel: _asString(json['category_label']),
      isActive: json['is_active'] as bool? ?? true,
      address: _asString(json['address']),
      city: _asString(json['city']),
      province: _asString(json['province']),
      latitude: _asDouble(json['latitude']),
      longitude: _asDouble(json['longitude']),
    );
  }
}
