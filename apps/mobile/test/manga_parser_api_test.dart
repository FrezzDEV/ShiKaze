import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shikaze/core/network/manga_parser_api.dart';

void main() {
  group('MangaParserApi image proxy URLs', () {
    late MangaParserApi api;

    setUp(() {
      api = MangaParserApi(
        dio: Dio(),
        baseUrl: 'https://parser.example.test',
      );
    });

    test('wraps a direct image URL in the parser proxy', () {
      final proxy = Uri.parse(
        api.imageProxyUrl(
          source: 'mangalib',
          pageUrl: 'https://cdn.example.test/page-1.webp',
        ),
      );

      expect(proxy.path, '/api/image');
      expect(proxy.queryParameters['source'], 'mangalib');
      expect(
        proxy.queryParameters['url'],
        'https://cdn.example.test/page-1.webp',
      );
    });

    test('does not nest an image proxy URL inside another proxy URL', () {
      const original = 'https://cdn.example.test/page-2.webp';
      final alreadyProxied =
          '/api/image?source=mangalib&url=${Uri.encodeComponent(original)}';

      final proxy = Uri.parse(
        api.imageProxyUrl(
          source: 'mangalib',
          pageUrl: alreadyProxied,
        ),
      );

      expect(proxy.queryParameters['url'], original);
    });
  });

  test('resolves API calls against the configured backend host', () async {
    final dio = Dio();
    Uri? requestedUri;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requestedUri = options.uri;
          handler.reject(DioException(requestOptions: options));
        },
      ),
    );
    final client = MangaParserApi(
      dio: dio,
      baseUrl: 'https://parser.example.test',
    );

    await expectLater(
      client.search(source: 'mangalib', query: 'Berserk'),
      throwsA(isA<MangaParserException>()),
    );

    expect(requestedUri?.scheme, 'https');
    expect(requestedUri?.host, 'parser.example.test');
    expect(requestedUri?.path, '/api/search');
  });

  test('rejects an empty parser API base URL before sending requests', () {
    final api = MangaParserApi(dio: Dio(), baseUrl: '');

    expect(api.isConfigured, isFalse);
    expect(
      () => api.imageProxyUrl(
        source: 'mangalib',
        pageUrl: 'https://cdn.example.test/page.webp',
      ),
      throwsA(isA<MangaParserException>()),
    );
  });
}
