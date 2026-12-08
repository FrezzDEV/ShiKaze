import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../../features/manga/data/repositories/manga_repository_impl.dart';
import '../../features/manga/domain/repositories/manga_repository.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/chapter_storage_service.dart';
import '../../core/network/manga_parser_api.dart';
import '../../features/reader/data/chapter_download_service.dart';

final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});

final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  return Dio(BaseOptions(baseUrl: config.apiBaseUrl));
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(dio: ref.watch(dioProvider));
});

final mangaRepositoryProvider = Provider<MangaRepository>((ref) {
  return MangaRepositoryImpl(ref.watch(apiClientProvider));
});

final chapterStorageProvider = Provider<ChapterStorageService>((ref) {
  return ChapterStorageService();
});

final mangaParserDioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      // A free-tier backend that went to sleep needs up to ~1 minute to wake.
      receiveTimeout: const Duration(seconds: 90),
      sendTimeout: const Duration(seconds: 45),
    ),
  );
});

final mangaParserApiProvider = Provider<MangaParserApi>((ref) {
  final config = ref.watch(appConfigProvider);
  return MangaParserApi(
    dio: ref.watch(mangaParserDioProvider),
    baseUrl: config.mangaParserApiBaseUrl,
  );
});

final chapterDownloadServiceProvider = Provider<ChapterDownloadService>((ref) {
  return ChapterDownloadService(
    api: ref.watch(mangaParserApiProvider),
    storage: ref.watch(chapterStorageProvider),
  );
});

/// Pings the parser backend once at startup so a sleeping free-tier host wakes
/// up while the user is still looking at the home screen.
final serverWarmupProvider = FutureProvider<void>((ref) {
  return ref.watch(mangaParserApiProvider).warmUp();
});
