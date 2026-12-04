import '../../manga/domain/entities/parser_manga.dart';

class ReaderRouteArgs {
  const ReaderRouteArgs({
    required this.manga,
    required this.chapters,
    required this.initialChapterIndex,
  });

  final ParserManga manga;
  final List<ParserChapter> chapters;
  final int initialChapterIndex;
}
