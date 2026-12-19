/// Модели, отражающие DTO CRM (snake_case) и кэшированный релиз lookup.
/// Парсинг толерантный: недостающие поля превращаются в null, а не падают.

String? _s(Object? value) => value == null ? null : value.toString();

bool _b(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  return fallback;
}

DateTime? _d(Object? value) {
  final raw = _s(value);
  return raw == null ? null : DateTime.tryParse(raw);
}

class VinylTrack {
  VinylTrack({required this.position, required this.title, this.duration});

  final String position;
  final String title;
  final String? duration;

  factory VinylTrack.fromJson(Map<String, dynamic> json) => VinylTrack(
        position: _s(json['position']) ?? '',
        title: _s(json['title']) ?? '',
        duration: _s(json['duration']),
      );
}

class VinylRelease {
  VinylRelease({
    required this.discogsId,
    required this.title,
    required this.artist,
    this.year,
    this.country,
    this.format,
    this.color,
    this.label,
    this.catalogNumber,
    this.coverUrl,
    this.coverThumbUrl,
    this.tracks = const [],
  });

  final String discogsId;
  final String title;
  final String artist;
  final String? year;
  final String? country;
  final String? format;
  final String? color;
  final String? label;
  final String? catalogNumber;
  final String? coverUrl;
  final String? coverThumbUrl;
  final List<VinylTrack> tracks;

  /// Умеем и клиентский формат lookup (id), и кэш CRM (discogs_id).
  factory VinylRelease.fromJson(Map<String, dynamic> json) => VinylRelease(
        discogsId: _s(json['discogs_id']) ?? _s(json['id']) ?? '',
        title: _s(json['title']) ?? '',
        artist: _s(json['artist']) ?? '',
        year: _s(json['year']),
        country: _s(json['country']),
        format: _s(json['format']),
        color: _s(json['color']),
        label: _s(json['label']),
        catalogNumber: _s(json['catalog_number']),
        coverUrl: _s(json['cover_url']),
        coverThumbUrl: _s(json['cover_thumb_url']),
        tracks: (json['tracks'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(VinylTrack.fromJson)
            .toList(),
      );
}

class VinylCopy {
  VinylCopy({
    required this.id,
    required this.barcode,
    this.status = 'owned',
    this.conditionMedia,
    this.conditionSleeve,
    this.digitized = false,
    this.digitizedAt,
    this.shelf,
    this.notes,
    this.purchaseDate,
    this.purchasePrice,
    this.release,
    this.createdAt,
    this.updatedAt,
  });

  static const statuses = ['owned', 'for_sale', 'wanted'];
  static const gradings = ['M', 'NM', 'VG+', 'VG', 'G+', 'G', 'F', 'P'];

  final int id;
  final String barcode;
  final String status;
  final String? conditionMedia;
  final String? conditionSleeve;
  final bool digitized;
  final DateTime? digitizedAt;
  final String? shelf;
  final String? notes;
  final String? purchaseDate;
  final String? purchasePrice;
  final VinylRelease? release;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get artist => release?.artist ?? '';
  String get title => release?.title ?? '';

  factory VinylCopy.fromJson(Map<String, dynamic> json) => VinylCopy(
        id: int.tryParse(_s(json['id']) ?? '') ?? 0,
        barcode: _s(json['barcode']) ?? '',
        status: _s(json['status']) ?? 'owned',
        conditionMedia: _s(json['condition_media']),
        conditionSleeve: _s(json['condition_sleeve']),
        digitized: _b(json['digitized']),
        digitizedAt: _d(json['digitized_at']),
        shelf: _s(json['shelf']),
        notes: _s(json['notes']),
        purchaseDate: _s(json['purchase_date']),
        purchasePrice: _s(json['purchase_price']),
        release: json['release'] is Map<String, dynamic>
            ? VinylRelease.fromJson(json['release'] as Map<String, dynamic>)
            : null,
        createdAt: _d(json['created_at']),
        updatedAt: _d(json['updated_at']),
      );
}

/// Фильтры списка /api/v1/copies. digitized = null — без фильтра.
class CopyFilters {
  const CopyFilters({
    this.query,
    this.status,
    this.digitized,
    this.shelf,
  });

  /// Единый поиск q: CRM ищет и по артисту, и по названию релиза.
  final String? query;
  final String? status;
  final bool? digitized;
  final String? shelf;

  CopyFilters copyWith({
    String? query,
    String? status,
    bool? digitized,
    String? shelf,
    bool resetQuery = false,
    bool resetStatus = false,
    bool resetDigitized = false,
    bool resetShelf = false,
  }) =>
      CopyFilters(
        query: resetQuery ? null : (query ?? this.query),
        status: resetStatus ? null : (status ?? this.status),
        digitized: resetDigitized ? null : (digitized ?? this.digitized),
        shelf: resetShelf ? null : (shelf ?? this.shelf),
      );

  Map<String, String> toQuery() {
    final params = <String, String>{};
    if (query != null && query!.isNotEmpty) params['q'] = query!;
    if (status != null && status!.isNotEmpty) params['status'] = status!;
    if (digitized != null) params['digitized'] = digitized! ? 'true' : 'false';
    if (shelf != null && shelf!.isNotEmpty) params['shelf'] = shelf!;
    return params;
  }

  bool get isEmpty =>
      (query?.isEmpty ?? true) &&
      (status?.isEmpty ?? true) &&
      digitized == null &&
      (shelf?.isEmpty ?? true);
}
