const parserSources = <ParserSource>[
  ParserSource(id: 'remanga', label: 'ReManga'),
  ParserSource(id: 'mangalib', label: 'MangaLib'),
  ParserSource(id: 'readmanga', label: 'ReadManga'),
  ParserSource(id: 'mangapoisk', label: 'MangaPoisk'),
  ParserSource(id: 'desu', label: 'Desu.uno'),
  ParserSource(id: 'mangahub', label: 'MangaHub'),
  ParserSource(id: 'mangadex', label: 'MangaDex'),
];

class ParserSource {
  const ParserSource({required this.id, required this.label});

  final String id;
  final String label;
}

class ParserManga {
  const ParserManga({
    required this.id,
    required this.source,
    required this.title,
    this.coverUrl,
    this.type,
    this.status,
    this.rating,
    this.ratingVotes,
    this.ageRating,
    this.contentMarking = const [],
    this.isLicensed,
  });

  final String id;
  final String source;
  final String title;
  final String? coverUrl;
  final String? type;
  final String? status;
  final double? rating;
  final int? ratingVotes;
  final String? ageRating;
  final List<String> contentMarking;
  final bool? isLicensed;

  factory ParserManga.fromJson(
    Map<String, dynamic> json, {
    required String fallbackSource,
  }) {
    return ParserManga(
      id: json['id']?.toString() ?? '',
      source: json['source']?.toString() ?? fallbackSource,
      title: json['title']?.toString() ?? 'Без названия',
      coverUrl: json['coverUrl']?.toString(),
      type: json['type']?.toString(),
      status: json['status']?.toString(),
      rating: _asDouble(json['rating']),
      ratingVotes: _asInt(json['ratingVotes']),
      ageRating: json['ageRating']?.toString(),
      contentMarking: (json['contentMarking'] as List<dynamic>?)
              ?.map((item) => item.toString())
              .toList(growable: false) ??
          const [],
      isLicensed: json['isLicensed'] as bool?,
    );
  }
}

class ParserChapter {
  const ParserChapter({
    required this.id,
    this.volume = '',
    this.number = '',
    this.title = '',
  });

  final String id;
  final String volume;
  final String number;
  final String title;

  String get displayTitle {
    if (title.trim().isNotEmpty) return title.trim();
    if (number.trim().isNotEmpty) return 'Глава $number';
    return 'Глава';
  }

  factory ParserChapter.fromJson(Map<String, dynamic> json) {
    return ParserChapter(
      id: json['id']?.toString() ?? '',
      volume: json['volume']?.toString() ?? '',
      number: json['number']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
    );
  }
}

double? _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}

int? _asInt(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}
