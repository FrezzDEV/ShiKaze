import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/app_providers.dart';
import '../../../core/storage/chapter_storage_service.dart';
import '../../../core/ui/shikaze_components.dart';
import '../../manga/domain/entities/parser_manga.dart';
import '../../reader/domain/reader_route_args.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  late Future<List<SavedChapter>> _savedChaptersFuture;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _savedChaptersFuture =
        ref.read(chapterStorageProvider).listSavedChapters();
  }

  Future<void> _deleteChapter(SavedChapter chapter) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить скачанную главу?'),
        content: Text(chapter.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(chapterStorageProvider).removeSavedChapter(chapter.chapterKey);
    if (!mounted) return;
    setState(_reload);
  }

  void _openChapter(SavedChapter saved) {
    final metadata = saved.metadata;
    final source = metadata['source']?.toString() ?? '';
    final mangaId = metadata['mangaId']?.toString() ?? '';
    final mangaTitle = metadata['mangaTitle']?.toString() ?? saved.title;
    final chapterId = metadata['chapterId']?.toString() ?? saved.chapterKey;
    final chapterTitle = metadata['chapterTitle']?.toString() ?? saved.title;

    final manga = ParserManga(
      id: mangaId,
      source: source,
      title: mangaTitle,
    );
    final chapter = ParserChapter(
      id: chapterId,
      volume: metadata['volume']?.toString() ?? '',
      number: metadata['number']?.toString() ?? '',
      title: chapterTitle,
    );

    context.push(
      '/reader',
      extra: ReaderRouteArgs(
        manga: manga,
        chapters: [chapter],
        initialChapterIndex: 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: BottomBar(
        index: 1,
        onChanged: (i) {
          const routes = ['/', '/library', '/history', '/profile'];
          context.go(routes[i]);
        },
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 18, 14),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Библиотека',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(_reload),
                    tooltip: 'Обновить',
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 0, 22, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Скачанные главы',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<SavedChapter>>(
                future: _savedChaptersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    );
                  }
                  if (snapshot.hasError) {
                    return EmptyState(
                      icon: Icons.folder_off_outlined,
                      title: 'Не удалось открыть загрузки',
                      message: snapshot.error.toString(),
                    );
                  }
                  final chapters = snapshot.data ?? const <SavedChapter>[];
                  if (chapters.isEmpty) {
                    return const EmptyState(
                      icon: Icons.download_for_offline_outlined,
                      title: 'Нет скачанных глав',
                      message: 'Скачай главу в читалке — она появится здесь и будет доступна офлайн.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: chapters.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: Color(0xFFEAE7E1)),
                    itemBuilder: (context, index) {
                      final chapter = chapters[index];
                      final mangaTitle =
                          chapter.metadata['mangaTitle']?.toString() ??
                              chapter.title;
                      final chapterTitle =
                          chapter.metadata['chapterTitle']?.toString() ??
                              chapter.title;
                      final source = chapter.metadata['source']?.toString() ?? '';
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        leading: Container(
                          width: 44,
                          height: 56,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDEAE4),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.menu_book_outlined,
                            color: Color(0xFF69655E),
                          ),
                        ),
                        title: Text(
                          mangaTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '$chapterTitle · ${chapter.pageCount} стр. · $source',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF77736B),
                            ),
                          ),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'delete') _deleteChapter(chapter);
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Удалить загрузку'),
                            ),
                          ],
                          icon: const Icon(Icons.more_vert_rounded, size: 20),
                        ),
                        onTap: () => _openChapter(chapter),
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
}
