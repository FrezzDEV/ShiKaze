import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/storage/reader_progress_store.dart';
import '../../../core/ui/shikaze_components.dart';

enum ReaderMode { web, swipe }

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  static const int _firstChapter = 268;
  static const int _chapterCount = 24;
  static const double _estimatedChapterHeight = 1311;

  ReaderMode _mode = ReaderMode.web;
  int _chapterIndex = 0;
  bool _controlsVisible = true;
  bool _menuVisible = false;
  bool _restored = false;
  double _progress = 0;
  Timer? _saveDebounce;

  late final ScrollController _webScrollController;
  late final PageController _pageController;
  final Map<int, ScrollController> _swipeScrollControllers = {};

  @override
  void initState() {
    super.initState();
    _webScrollController = ScrollController()..addListener(_onWebScroll);
    _pageController = PageController(initialPage: _chapterIndex);
    _setSystemUi();
    _restoreProgress();
  }

  Future<void> _restoreProgress() async {
    final saved = await ReaderProgressStore.load();
    if (!mounted) return;

    final index = saved.chapterIndex.clamp(0, _chapterCount - 1).toInt();
    setState(() {
      _chapterIndex = index;
      _mode = saved.mode == 'swipe' ? ReaderMode.swipe : ReaderMode.web;
      _progress = saved.progress;
      _restored = true;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_mode == ReaderMode.web && _webScrollController.hasClients) {
        final max = _webScrollController.position.maxScrollExtent;
        _webScrollController.jumpTo(saved.scrollOffset.clamp(0.0, max).toDouble());
        _updateWebProgress();
      } else if (_mode == ReaderMode.swipe && _pageController.hasClients) {
        _pageController.jumpToPage(index);
        final controller = _controllerForChapter(index, initialOffset: saved.scrollOffset);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (controller.hasClients) {
            controller.jumpTo(saved.scrollOffset.clamp(0.0, controller.position.maxScrollExtent).toDouble());
            _updateSwipeProgress(controller);
          }
        });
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
    _pageController.dispose();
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

  int get _chapterNumber => _firstChapter + _chapterIndex;

  ScrollController _controllerForChapter(int index, {double initialOffset = 0}) {
    return _swipeScrollControllers.putIfAbsent(
      index,
      () => ScrollController(initialScrollOffset: initialOffset)
        ..addListener(() {
          if (_mode == ReaderMode.swipe && index == _chapterIndex) {
            _updateSwipeProgress(_swipeScrollControllers[index]!);
          }
        }),
    );
  }

  void _onWebScroll() {
    if (!_webScrollController.hasClients) return;
    _updateWebProgress();
  }

  void _updateWebProgress() {
    if (!_webScrollController.hasClients) return;
    final position = _webScrollController.position;
    final offset = position.pixels;
    final max = position.maxScrollExtent;
    final nextProgress = max <= 0 ? 0.0 : (offset / max).clamp(0.0, 1.0).toDouble();
    final nextChapter = (offset / _estimatedChapterHeight).floor().clamp(0, _chapterCount - 1).toInt();
    if (mounted && (nextProgress - _progress).abs() > 0.002) {
      setState(() {
        _progress = nextProgress;
        _chapterIndex = nextChapter;
      });
    } else {
      _chapterIndex = nextChapter;
    }
    _scheduleSave();
  }

  void _updateSwipeProgress(ScrollController controller) {
    if (!controller.hasClients) return;
    final max = controller.position.maxScrollExtent;
    final withinChapter = max <= 0 ? 0.0 : (controller.offset / max).clamp(0.0, 1.0);
    final overall = ((_chapterIndex + withinChapter) / _chapterCount).clamp(0.0, 1.0).toDouble();
    if (mounted) setState(() => _progress = overall);
    _scheduleSave();
  }

  void _scheduleSave() {
    if (!_restored) return;
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 450), _saveProgress);
  }

  Future<void> _saveProgress() async {
    if (!_restored) return;
    final offset = _mode == ReaderMode.web
        ? (_webScrollController.hasClients ? _webScrollController.offset : 0.0)
        : (_swipeScrollControllers[_chapterIndex]?.hasClients == true
            ? _swipeScrollControllers[_chapterIndex]!.offset
            : 0.0);
    await ReaderProgressStore.save(
      chapterIndex: _chapterIndex,
      scrollOffset: offset,
      progress: _progress,
      mode: _mode.name,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_restored) {
      return const Scaffold(
        backgroundColor: Color(0xFF171717),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Row(children: [const SkeletonBlock(width: 42, height: 42, radius: 14), const Spacer(), const SkeletonBlock(width: 42, height: 42, radius: 14)]),
                const SizedBox(height: 14),
                const Expanded(child: ReaderPageSkeleton()),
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
                            subtitle: 'Все страницы вниз',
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
                      _mode == ReaderMode.web
                          ? 'Глава $_chapterNumber'
                          : '${_chapterIndex + 1} / $_chapterCount',
                      style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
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
    return ListView.builder(
      controller: _webScrollController,
      padding: const EdgeInsets.only(top: 0, bottom: 20),
      itemCount: _chapterCount,
      itemBuilder: (context, index) {
        final chapter = _firstChapter + index;
        return const ReaderPageSkeleton();
      },
    );
  }

  Widget _buildSwipeMode() {
    return PageView.builder(
      controller: _pageController,
      itemCount: _chapterCount,
      onPageChanged: (index) {
        setState(() {
          _chapterIndex = index;
          _progress = index / _chapterCount;
        });
        _scheduleSave();
      },
      itemBuilder: (context, index) {
        final controller = _controllerForChapter(index);
        return SingleChildScrollView(
          controller: controller,
          child: const ReaderPageSkeleton(),
        );
      },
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

