import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/app_providers.dart';
import '../../manga/domain/entities/parser_manga.dart';
import '../../reader/domain/reader_route_args.dart';

class MangaDetailScreen extends ConsumerStatefulWidget {
  const MangaDetailScreen({super.key, required this.manga});

  final ParserManga manga;

  @override
  ConsumerState<MangaDetailScreen> createState() => _MangaDetailScreenState();
}

class _MangaDetailScreenState extends ConsumerState<MangaDetailScreen> {
  late Future<List<ParserChapter>> _chaptersFuture;

  @override
  void initState() {
    super.initState();
    _chaptersFuture = _loadChapters();
  }

  Future<List<ParserChapter>> _loadChapters() {
    return ref.read(mangaParserApiProvider).getChapters(
          source: widget.manga.source,
          mangaId: widget.manga.id,
        );
  }

  Future<void> _retry() async {
    setState(() => _chaptersFuture = _loadChapters());
  }

  String? _coverUrl() {
    final cover = widget.manga.coverUrl;
    if (cover == null || cover.trim().isEmpty) return null;
    if (cover.startsWith('/')) {
      return ref.read(mangaParserApiProvider).baseUrlFor(cover);
    }
    return ref.read(mangaParserApiProvider).imageProxyUrl(
          source: widget.manga.source,
          pageUrl: cover,
        );
  }

  @override
  Widget build(BuildContext context) {
    final coverUrl = _coverUrl();
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 20, 12),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Тайтл',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (coverUrl != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        coverUrl,
                        width: 100,
                        height: 145,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _coverPlaceholder(),
                      ),
                    )
                  else
                    _coverPlaceholder(),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.manga.title,
                          style: const TextStyle(
                            fontSize: 18,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          parserSources
                              .firstWhere(
                                (source) => source.id == widget.manga.source,
                                orElse: () => ParserSource(
                                  id: widget.manga.source,
                                  label: widget.manga.source,
                                ),
                              )
                              .label,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF77736B),
                          ),
                        ),
                        if (widget.manga.type != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            widget.manga.type!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF77736B),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Text(
                'Главы',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<ParserChapter>>(
                future: _chaptersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    );
                  }
                  if (snapshot.hasError) {
                    return _message(
                      icon: Icons.wifi_off_rounded,
                      title: 'Не удалось загрузить главы',
                      message: snapshot.error.toString(),
                      action: 'Повторить',
                      onPressed: _retry,
                    );
                  }
                  final chapters = snapshot.data ?? const <ParserChapter>[];
                  if (chapters.isEmpty) {
                    return _message(
                      icon: Icons.menu_book_outlined,
                      title: 'Глав пока нет',
                      message: 'Источник не вернул список глав для этого тайтла.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: chapters.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: Color(0xFFEAE7E1)),
                    itemBuilder: (context, index) {
                      final chapter = chapters[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        title: Text(
                          chapter.displayTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: chapter.volume.isEmpty
                            ? null
                            : Text(
                                'Том ${chapter.volume}',
                                style: const TextStyle(fontSize: 11),
                              ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFF77736B),
                        ),
                        onTap: () {
                          context.push(
                            '/reader',
                            extra: ReaderRouteArgs(
                              manga: widget.manga,
                              chapters: chapters,
                              initialChapterIndex: index,
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _coverPlaceholder() {
    return Container(
      width: 100,
      height: 145,
      decoration: BoxDecoration(
        color: const Color(0xFFEDEAE4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.menu_book_outlined,
        size: 30,
        color: Color(0xFF77736B),
      ),
    );
  }

  Widget _message({
    required IconData icon,
    required String title,
    required String message,
    String? action,
    VoidCallback? onPressed,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: const Color(0xFF8A867E)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF77736B),
              ),
            ),
            if (action != null && onPressed != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onPressed, child: Text(action)),
            ],
          ],
        ),
      ),
    );
  }
}
