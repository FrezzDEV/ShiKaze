import '../../../core/network/manga_parser_api.dart';
import '../../../core/storage/chapter_storage_service.dart';
import '../../manga/domain/entities/parser_manga.dart';

class ChapterDownloadService {
  const ChapterDownloadService({
    required MangaParserApi api,
    required ChapterStorageService storage,
  })  : _api = api,
        _storage = storage;

  final MangaParserApi _api;
  final ChapterStorageService _storage;

  String chapterKey(ParserManga manga, ParserChapter chapter) {
    return _storage.chapterKey(
      source: manga.source,
      mangaId: manga.id,
      chapterId: chapter.id,
    );
  }

  Future<bool> isDownloaded(
    ParserManga manga,
    ParserChapter chapter,
  ) {
    return _storage.hasSavedChapter(chapterKey(manga, chapter));
  }

  Future<ChapterDownloadResult> download({
    required ParserManga manga,
    required ParserChapter chapter,
    void Function(int completed, int total)? onProgress,
  }) async {
    final remotePages = await _api.getPages(
      source: manga.source,
      mangaId: manga.id,
      chapterId: chapter.id,
    );
    if (remotePages.isEmpty) {
      throw const MangaParserException(
        'Парсер не вернул страницы этой главы.',
        code: 'EMPTY_CHAPTER',
      );
    }

    final key = chapterKey(manga, chapter);
    final pageStream = _downloadPages(
      source: manga.source,
      urls: remotePages,
    );

    final savedLocation = await _storage.saveChapterStream(
      chapterKey: key,
      title: '${manga.title} — ${chapter.displayTitle}',
      pages: pageStream,
      expectedPageCount: remotePages.length,
      metadata: {
        'source': manga.source,
        'mangaId': manga.id,
        'mangaTitle': manga.title,
        'chapterId': chapter.id,
        'chapterTitle': chapter.displayTitle,
        'volume': chapter.volume,
        'number': chapter.number,
      },
      onPageSaved: onProgress,
    );

    return ChapterDownloadResult(
      chapterKey: key,
      pageCount: remotePages.length,
      savedLocation: savedLocation,
    );
  }

  Future<SavedChapter?> loadSavedChapter(
    ParserManga manga,
    ParserChapter chapter,
  ) {
    return _storage.loadSavedChapter(chapterKey(manga, chapter));
  }

  Future<Stream<ChapterPageFile>> _downloadPages({
    required String source,
    required List<String> urls,
  }) async {
    return Stream<ChapterPageFile>.multi((controller) async {
      try {
        for (final url in urls) {
          final page = await _api.fetchPage(source: source, pageUrl: url);
          controller.add(
            ChapterPageFile(
              bytes: page.bytes,
              extension: page.extension,
              mimeType: page.mimeType,
            ),
          );
        }
        controller.close();
      } on Object catch (error, stackTrace) {
        controller.addError(error, stackTrace);
        controller.close();
      }
    });
  }
}

class ChapterDownloadResult {
  const ChapterDownloadResult({
    required this.chapterKey,
    required this.pageCount,
    required this.savedLocation,
  });

  final String chapterKey;
  final int pageCount;
  final String savedLocation;
}
