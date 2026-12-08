import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../features/manga/domain/entities/parser_manga.dart';

class MangaParserException implements Exception {
  const MangaParserException(this.message, {this.code, this.statusCode});

  final String message;
  final String? code;
  final int? statusCode;

  @override
  String toString() => message;
}

class ParserPageBytes {
  const ParserPageBytes({
    required this.bytes,
    required this.mimeType,
    required this.extension,
  });

  final Uint8List bytes;
  final String mimeType;
  final String extension;
}

class MangaParserApi {
  MangaParserApi({
    required this._dio,
    required String baseUrl,
  }) : _baseUri = _normalizeBaseUri(baseUrl);

  final Dio _dio;
  final Uri? _baseUri;

  bool get isConfigured => _baseUri != null;

  String baseUrlFor(String path) {
    _ensureConfigured();
    return _baseUri!.resolve(path).toString();
  }

  /// Wakes a sleeping free-tier backend. Best effort: errors are ignored,
  /// real requests report their own failures.
  Future<void> warmUp() async {
    final baseUri = _baseUri;
    if (baseUri == null) return;
    try {
      await _dio.getUri<Object?>(
        baseUri.resolve('/api/health'),
        options: Options(receiveTimeout: const Duration(seconds: 90)),
      );
    } on Object {
      return;
    }
  }

  Future<List<ParserManga>> search({
    required String source,
    required String query,
  }) async {
    final data = await _getJson(
      '/api/search',
      queryParameters: {'source': source, 'q': query},
    );
    final items = data['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map(
          (item) => ParserManga.fromJson(
            Map<String, dynamic>.from(item),
            fallbackSource: source,
          ),
        )
        .where((item) => item.id.isNotEmpty)
        .toList(growable: false);
  }

  Future<List<ParserChapter>> getChapters({
    required String source,
    required String mangaId,
  }) async {
    final data = await _getJson(
      '/api/chapters',
      queryParameters: {'source': source, 'mangaId': mangaId},
    );
    final chapters = data['chapters'];
    if (chapters is! List) return const [];
    return chapters
        .whereType<Map>()
        .map((item) => ParserChapter.fromJson(Map<String, dynamic>.from(item)))
        .where((item) => item.id.isNotEmpty)
        .toList(growable: false);
  }

  Future<List<String>> getPages({
    required String source,
    required String mangaId,
    required String chapterId,
  }) async {
    final data = await _getJson(
      '/api/pages',
      queryParameters: {
        'source': source,
        'mangaId': mangaId,
        'chapterId': chapterId,
      },
    );
    final pages = data['pages'];
    if (pages is! List) return const [];
    return pages
        .map((item) => item.toString())
        .where((item) => item.trim().isNotEmpty)
        .toList(growable: false);
  }

  Future<ParserPageBytes> fetchPage({
    required String source,
    required String pageUrl,
    CancelToken? cancelToken,
  }) async {
    _ensureConfigured();
    try {
      final imageUri = _baseUri!.resolve('/api/image').replace(
        queryParameters: {
          'source': source,
          'url': _unwrapImageProxyUrl(pageUrl),
        },
      );
      final response = await _dio.getUri<List<int>>(
        imageUri,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 45),
        ),
        cancelToken: cancelToken,
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const MangaParserException('Источник вернул пустую страницу.');
      }

      final contentType = (response.headers.value(Headers.contentTypeHeader) ??
              'image/jpeg')
          .split(';')
          .first
          .trim()
          .toLowerCase();
      if (!contentType.startsWith('image/')) {
        throw const MangaParserException(
          'Сервер источника вернул не изображение.',
        );
      }

      final extension = switch (contentType) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        'image/avif' => 'avif',
        'image/gif' => 'gif',
        _ => 'jpg',
      };
      return ParserPageBytes(
        bytes: Uint8List.fromList(data),
        mimeType: contentType,
        extension: extension,
      );
    } on DioException catch (error) {
      throw _mapDioError(error);
    }
  }

  String imageProxyUrl({
    required String source,
    required String pageUrl,
  }) {
    _ensureConfigured();
    return _baseUri!
        .resolve('/api/image')
        .replace(
          queryParameters: {
            'source': source,
            'url': _unwrapImageProxyUrl(pageUrl),
          },
        )
        .toString();
  }

  String _unwrapImageProxyUrl(String rawUrl) {
    final parsed = Uri.tryParse(rawUrl);
    if (parsed != null && parsed.path == '/api/image') {
      final nested = parsed.queryParameters['url'];
      if (nested != null && nested.isNotEmpty) {
        return _unwrapImageProxyUrl(nested);
      }
    }
    return rawUrl;
  }

  Future<Map<String, dynamic>> _getJson(
    String path, {
    required Map<String, String> queryParameters,
  }) async {
    _ensureConfigured();
    try {
      final requestUri = _baseUri!.resolve(path).replace(
        queryParameters: queryParameters,
      );
      final response = await _dio.getUri<Object?>(
        requestUri,
        options: Options(
          responseType: ResponseType.json,
          // Covers a free-tier backend that has to wake up first (~1 minute).
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      final data = response.data;
      if (data is Map<String, dynamic>) return data;
      if (data is Map) return Map<String, dynamic>.from(data);
      throw const MangaParserException('Некорректный ответ парсера.');
    } on DioException catch (error) {
      throw _mapDioError(error);
    }
  }

  void _ensureConfigured() {
    if (_baseUri == null) {
      throw const MangaParserException(
        'Не задан MANGA_PARSER_API_BASE_URL для подключения парсера.',
        code: 'CONFIGURATION_ERROR',
      );
    }
  }

  MangaParserException _mapDioError(DioException error) {
    final response = error.response;
    final body = response?.data;
    if (body is Map) {
      final errorObject = body['error'];
      if (errorObject is Map) {
        final message = errorObject['message']?.toString();
        final code = errorObject['code']?.toString();
        if (message != null && message.isNotEmpty) {
          return MangaParserException(
            message,
            code: code,
            statusCode: response?.statusCode,
          );
        }
      }
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const MangaParserException(
        'Сервер парсера не ответил вовремя. Повтори попытку.',
        code: 'TIMEOUT',
      );
    }
    if (response?.statusCode == 404) {
      return const MangaParserException(
        'Запрошенная глава или страница не найдена.',
        code: 'NOT_FOUND',
        statusCode: 404,
      );
    }
    return MangaParserException(
      'Не удалось связаться с сервером парсера.',
      code: 'NETWORK_ERROR',
      statusCode: response?.statusCode,
    );
  }

  static Uri? _normalizeBaseUri(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    return uri;
  }
}
