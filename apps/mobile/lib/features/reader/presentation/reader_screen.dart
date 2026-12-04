import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/app_providers.dart';
import '../../../core/network/manga_parser_api.dart';
import '../../../core/storage/chapter_storage_service.dart';
import '../../../core/storage/reader_progress_store.dart';
import '../../../core/ui/shikaze_components.dart';
import '../../manga/domain/entities/parser_manga.dart';
import '../domain/reader_route_args.dart';

enum ReaderMode { web, swipe }

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key, required this.args});

  final ReaderRouteArgs? args;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  ReaderMode _mode = ReaderMode.web;
  int _chapterIndex = 0;
  bool _controlsVisible = true;
  bool _menuVisible = false;
  bool _restored = false;
  bool _downloading = false;
  int _downloadedPages = 0;
  int _downloadTotal = 0;
  int _contentRevision = 0;
  double _progress = 0;
  Timer? _saveDebounce;

  late final ScrollController _webScrollController;
  late final PageController _chapterPageController;
  final Map<int, ScrollController> _swipeScrollControllers = {};

  ReaderRouteArgs? get _args => widget.args;
  List<ParserChapter> get _chapters => _args?.chapters ?? const [];
  ParserChapter? get _currentChapter =>
      _chapters.isEmpty ? null : _chapters[_chapterIndex];
  String get _progressScope =>
      '${_args?.manga.source ?? 'unknown'}:${_args?.manga.id ?? 'unknown'}';

  @override
  void initState() {
    super.initState();
    _chapterIndex = (_args?.initialChapterIndex ?? 0)
        .clamp(0, (_args?.chapters.length ?? 1) - 1)
        .toInt();
    _webScrollController = ScrollController()..addListener(_onWebScroll);
    _chapterPageController = PageController(initialPage: _chapterIndex);
    _restoreProgress();
  }

  Future<void> _restoreProgress() async {
    if (_args == null || _chapters.isEmpty) {
      if (mounted) setState(() => _restored = true);
      return;
    }
    final saved = await ReaderProgressStore.load(scope: _progressScope);
    if (!mounted) return;
    final requestedIndex = _args!.initialChapterIndex
        .clamp(0, _chapters.length - 1)
        .toInt();
    final restoreSameChapter = saved.chapterIndex == requestedIndex;
    setState(() {
      _chapterIndex = requestedIndex;
      _mode = saved.mode == 'swipe' ? ReaderMode.swipe : ReaderMode.web;
      _progress = restoreSameChapter
          ? saved.progress
          : requestedIndex / _chapters.length;
      _restored = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_mode == ReaderMode.swipe && _chapterPageController.hasClients) {
        _chapterPageController.jumpToPage(requestedIndex);
        if (restoreSameChapter) {
          final controller = _controllerForChapter(requestedIndex);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (controller.hasClients) {
              controller.jumpTo(
                saved.scrollOffset
                    .clamp(0.0, controller.position.maxScrollExtent)
                    .toDouble(),
              );
              _updateSwipeProgress(controller);
            }
          });
        }
      } else if (_mode == ReaderMode.web &&
          restoreSameChapter &&
          _webScrollController.hasClients) {
        final max = _webScrollController.position.maxScrollExtent;
        _webScrollController.jumpTo(
          saved.scrollOffset.clamp(0.0, max).toDouble(),
        );
        _updateWebProgress();
      }
    });
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    unawaited(_saveProgress());
    _webScrollController
      ..removeListener(_onWebScroll)
      ..dispose();
    _chapterPageController.dispose();
    for (final controller in _swipeScrollControllers.values) {
      controller.dispose();
    }
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _setSystemUi() {
    SystemChrome.setEnabledSystemUIMode(
      _controlsVisible ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky,
    );
  }

  void _toggleControls() {
    setState(() {
      _controlsVisible = !_controlsVisible;
      _menuVisible = false;
    });
    _setSystemUi();
  }

  void _selectMode(ReaderMode mode) {
    setState(() {
      _mode = mode;
      _menuVisible = false;
      _controlsVisible = true;
    });
    _setSystemUi();
    _scheduleSave();
  }

  ScrollController _controllerForChapter(int index) {
    return _swipeScrollControllers.putIfAbsent(
      index,
      () => ScrollController()
        ..addListener(() {
          final controller = _swipeScrollControllers[index];
          if (_mode == ReaderMode.swipe &&
              index == _chapterIndex &&
              controller != null) {
            _updateSwipeProgress(controller);
          }
        }),
    );
  }

  void _onWebScroll() {
    if (_webScrollController.hasClients) _updateWebProgress();
  }

  void _updateWebProgress() {
    if (!_webScrollController.hasClients || _chapters.isEmpty) return;
    final position = _webScrollController.position;
    final fraction = position.maxScrollExtent <= 0
        ? 0.0
        : (position.pixels / position.maxScrollExtent)
            .clamp(0.0, 1.0)
            .toDouble();
    final overall =
        ((_chapterIndex + fraction) / _chapters.length).clamp(0.0, 1.0);
    if (mounted && (overall - _progress).abs() > 0.002) {
      setState(() => _progress = overall);
    }
    _scheduleSave();
  }

  void _updateSwipeProgress(ScrollController controller) {
    if (!controller.hasClients || _chapters.isEmpty) return;
    final max = controller.position.maxScrollExtent;
    final fraction = max <= 0
        ? 0.0
        : (controller.offset / max).clamp(0.0, 1.0).toDouble();
    final overall =
        ((_chapterIndex + fraction) / _chapters.length).clamp(0.0, 1.0);
    if (mounted) setState(() => _progress = overall);
    _scheduleSave();
  }

  void _scheduleSave() {
    if (!_restored || _args == null) return;
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 450), _saveProgress);
  }

  Future<void> _saveProgress() async {
    if (!_restored || _args == null || _chapters.isEmpty) return;
    final offset = _mode == ReaderMode.web
        ? (_webScrollController.hasClients ? _webScrollController.offset : 0.0)
        : (_swipeScrollControllers[_chapterIndex]?.hasClients == true
            ? _swipeScrollControllers[_chapterIndex]!.offset
            : 0.0);
    await ReaderProgressStore.save(
      scope: _progressScope,
      chapterIndex: _chapterIndex,
      scrollOffset: offset,
      progress: _progress,
      mode: _mode.name,
    );
  }

  Future<void> _downloadCurrentChapter() async {
    final manga = _args?.manga;
    final chapter = _currentChapter;
    if (manga == null || chapter == null || _downloading) return;

    setState(() {
      _downloading = true;
      _downloadedPages = 0;
      _downloadTotal = 0;
    });
    try {
      final result = await ref.read(chapterDownloadServiceProvider).download(
            manga: manga,
            chapter: chapter,
            onProgress: (completed, total) {
              if (!mounted) return;
              setState(() {
                _downloadedPages = completed;
                _downloadTotal = total;
              });
            },
          );
      if (!mounted) return;
      setState(() => _contentRevision++);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Глава скачана: ${result.pageCount} стр.')),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_args == null || _chapters.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF171717),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.menu_book_outlined, color: Colors.white70, size: 36),
                  const SizedBox(height: 12),
                  const Text(
                    'Глава не выбрана',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Открой тайтл и выбери главу, чтобы начать чтение.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  TextButton(onPressed: () => context.pop(), child: const Text('Назад')),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (!_restored) {
      return const Scaffold(
        backgroundColor: Color(0xFF171717),
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                SizedBox(height: 12),
                Row(
                  children: [
                    SkeletonBlock(width: 42, height: 42, radius: 14),
                    Spacer(),
                    SkeletonBlock(width: 42, height: 42, radius: 14),
                  ],
                ),
                SizedBox(height: 14),
                Expanded(child: SingleChildScrollView(child: ReaderPageSkeleton())),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF171717),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleControls,
        child: Stack(
          children: [
            Positioned.fill(
              child: _mode == ReaderMode.web
                  ? _buildWebMode()
                  : _buildSwipeMode(),
            ),
            if (_controlsVisible)
              Positioned(
                top: MediaQuery.paddingOf(context).top + 12,
                left: 10,
                right: 10,
                child: GestureDetector(
                  onTap: () {},
                  child: Row(
                    children: [
                      RoundIconButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        dark: true,
                        onTap: () {
                          _saveProgress();
                          context.pop();
                        },
                      ),
                      const Spacer(),
                      RoundIconButton(
                        icon: Icons.download_rounded,
                        dark: true,
                        onTap: _downloadCurrentChapter,
                      ),
                      const SizedBox(width: 8),
                      RoundIconButton(
                        icon: Icons.more_vert_rounded,
                        dark: true,
                        onTap: () => setState(() => _menuVisible = !_menuVisible),
                      ),
                    ],
                  ),
                ),
              ),
            if (_controlsVisible && _menuVisible)
              Positioned(
                top: MediaQuery.paddingOf(context).top + 66,
                right: 12,
                child: GestureDetector(
                  onTap: () {},
                  child: Material(
                    color: const Color(0xFF292929),
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 220,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _modeOption(
                            icon: Icons.view_agenda_outlined,
                            title: 'Веб',
                            subtitle: 'Страницы главы вниз',
                            selected: _mode == ReaderMode.web,
                            onTap: () => _selectMode(ReaderMode.web),
                          ),
                          const Divider(height: 1, color: Color(0xFF454545)),
                          _modeOption(
                            icon: Icons.swipe,
                            title: 'Свайп влево / вправо',
                            subtitle: 'Переключение глав',
                            selected: _mode == ReaderMode.swipe,
                            onTap: () => _selectMode(ReaderMode.swipe),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (_controlsVisible)
              Positioned(
                left: 0,
                right: 0,
                bottom: MediaQuery.paddingOf(context).bottom + 18,
                child: IgnorePointer(
                  child: Center(
                    child: Text(
                      _currentChapter?.displayTitle ?? 'Глава',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            if (_downloading)
              Positioned(
                left: 12,
                right: 12,
                bottom: MediaQuery.paddingOf(context).bottom + 44,
                child: Column(
                  children: [
                    LinearProgressIndicator(
                      value: _downloadTotal == 0 ? null : _downloadedPages / _downloadTotal,
                      minHeight: 3,
                      backgroundColor: const Color(0x55FFFFFF),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFFECEAE5)),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _downloadTotal == 0
                          ? 'Подготовка скачивания…'
                          : 'Скачивание $_downloadedPages / $_downloadTotal',
                      style: const TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                  ],
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 2,
                  backgroundColor: const Color(0x55FFFFFF),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFFECEAE5)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWebMode() {
    return _ChapterPagesView(
      key: ValueKey(
        'web-${_args!.manga.source}-${_args!.manga.id}-${_currentChapter!.id}-$_contentRevision',
      ),
      manga: _args!.manga,
      chapter: _currentChapter!,
      scrollController: _webScrollController,
    );
  }

  Widget _buildSwipeMode() {
    return PageView.builder(
      controller: _chapterPageController,
      itemCount: _chapters.length,
      onPageChanged: (index) {
        setState(() {
          _chapterIndex = index;
          _progress = index / _chapters.length;
          _menuVisible = false;
        });
        _scheduleSave();
      },
      itemBuilder: (context, index) => _ChapterPagesView(
        key: ValueKey(
          'swipe-${_args!.manga.source}-${_args!.manga.id}-${_chapters[index].id}-$_contentRevision',
        ),
        manga: _args!.manga,
        chapter: _chapters[index],
        scrollController: _controllerForChapter(index),
      ),
    );
  }

  Widget _modeOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 21),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: const TextStyle(color: Color(0xFFB9B5B0), fontSize: 10)),
                ],
              ),
            ),
            if (selected) const Icon(Icons.check, color: Colors.white, size: 18),
          ],
        ),
      ),
    );
  }
}

class _ChapterPagesView extends ConsumerStatefulWidget {
  const _ChapterPagesView({
    super.key,
    required this.manga,
    required this.chapter,
    required this.scrollController,
  });

  final ParserManga manga;
  final ParserChapter chapter;
  final ScrollController scrollController;

  @override
  ConsumerState<_ChapterPagesView> createState() => _ChapterPagesViewState();
}

class _ChapterPagesViewState extends ConsumerState<_ChapterPagesView> {
  late Future<_ChapterContent> _contentFuture;

  @override
  void initState() {
    super.initState();
    _contentFuture = _loadContent();
  }

  Future<_ChapterContent> _loadContent() async {
    final downloader = ref.read(chapterDownloadServiceProvider);
    final saved = await downloader.loadSavedChapter(widget.manga, widget.chapter);
    if (saved != null) return _ChapterContent.saved(saved);

    final pages = await ref.read(mangaParserApiProvider).getPages(
          source: widget.manga.source,
          mangaId: widget.manga.id,
          chapterId: widget.chapter.id,
        );
    if (pages.isEmpty) {
      throw const MangaParserException(
        'Парсер не вернул страницы этой главы.',
        code: 'EMPTY_CHAPTER',
      );
    }
    return _ChapterContent.remote(pages);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ChapterContent>(
      future: _contentFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return ListView(
            controller: widget.scrollController,
            children: const [ReaderPageSkeleton()],
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off_rounded, color: Colors.white70, size: 32),
                  const SizedBox(height: 12),
                  const Text(
                    'Не удалось загрузить главу',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => setState(() => _contentFuture = _loadContent()),
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            ),
          );
        }

        final content = snapshot.data!;
        return ListView.builder(
          controller: widget.scrollController,
          padding: const EdgeInsets.only(top: 0, bottom: 80),
          itemCount: content.pageCount,
          itemBuilder: (context, index) {
            if (content.saved != null) {
              return FutureBuilder<Uint8List?>(
                future: ref.read(chapterStorageProvider).readSavedPage(content.saved!, index),
                builder: (context, pageSnapshot) {
                  if (pageSnapshot.connectionState != ConnectionState.done) {
                    return const SkeletonBlock(height: 480, radius: 0);
                  }
                  final bytes = pageSnapshot.data;
                  if (bytes == null) return _pageError('Не удалось прочитать локальную страницу');
                  return Image.memory(
                    bytes,
                    width: double.infinity,
                    fit: BoxFit.fitWidth,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => _pageError('Не удалось открыть изображение'),
                  );
                },
              );
            }
            final pageUrl = content.remotePages![index];
            final imageUrl = ref.read(mangaParserApiProvider).imageProxyUrl(
                  source: widget.manga.source,
                  pageUrl: pageUrl,
                );
            return Image.network(
              imageUrl,
              width: double.infinity,
              fit: BoxFit.fitWidth,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const SkeletonBlock(height: 480, radius: 0),
              errorBuilder: (_, _, _) => _pageError('Не удалось загрузить страницу ${index + 1}'),
            );
          },
        );
      },
    );
  }

  Widget _pageError(String message) {
    return Container(
      height: 240,
      alignment: Alignment.center,
      color: const Color(0xFF222222),
      padding: const EdgeInsets.all(20),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white70, fontSize: 12),
      ),
    );
  }
}

class _ChapterContent {
  const _ChapterContent._({this.saved, this.remotePages});

  factory _ChapterContent.saved(SavedChapter value) =>
      _ChapterContent._(saved: value);

  factory _ChapterContent.remote(List<String> pages) =>
      _ChapterContent._(remotePages: pages);

  final SavedChapter? saved;
  final List<String>? remotePages;

  int get pageCount => saved?.pageCount ?? remotePages?.length ?? 0;
}
