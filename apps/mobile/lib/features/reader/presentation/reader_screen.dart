import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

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

  ReaderMode _mode = ReaderMode.web;
  int _chapterIndex = _chapterCount - 1;
  bool _controlsVisible = true;
  bool _menuVisible = false;
  late final PageController _pageController = PageController(initialPage: _chapterIndex);

  @override
  void initState() {
    super.initState();
    _setSystemUi();
  }

  @override
  void dispose() {
    _pageController.dispose();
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
  }

  int get _chapterNumber => _firstChapter + _chapterIndex;

  @override
  Widget build(BuildContext context) {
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
                top: 8,
                left: 10,
                right: 10,
                child: GestureDetector(
                  onTap: () {},
                  child: Row(
                    children: [
                      RoundIconButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        dark: true,
                        onTap: () => context.pop(),
                      ),
                      const Spacer(),
                      Column(
                        children: [
                          const Text(
                            'Jujutsu Kaisen',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Chapter $_chapterNumber',
                            style: const TextStyle(color: Color(0xFFB9B5B0), fontSize: 11),
                          ),
                        ],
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
                top: 62,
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
                bottom: 18,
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
          ],
        ),
      ),
    );
  }

  Widget _buildWebMode() {
    return ListView.builder(
      padding: const EdgeInsets.only(top: 0, bottom: 20),
      itemCount: _chapterCount,
      itemBuilder: (context, index) {
        final chapter = _firstChapter + index;
        return _ChapterPages(chapter: chapter);
      },
    );
  }

  Widget _buildSwipeMode() {
    return PageView.builder(
      controller: _pageController,
      itemCount: _chapterCount,
      onPageChanged: (index) => setState(() => _chapterIndex = index),
      itemBuilder: (context, index) => SingleChildScrollView(
        child: _ChapterPages(chapter: _firstChapter + index),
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

class _ChapterPages extends StatelessWidget {
  const _ChapterPages({required this.chapter});

  final int chapter;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 0),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          height: 560,
          decoration: BoxDecoration(border: Border.all(color: const Color(0xFF49433F))),
          child: const MangaArt(height: 560, radius: 0, label: '呪', dark: true),
        ),
        Container(
          height: 128,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.all(16),
          color: const Color(0xFFEDE5D8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 10, width: 165, decoration: BoxDecoration(color: const Color(0xFFC4B8A8), borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 13),
              Container(height: 9, width: 285, decoration: BoxDecoration(color: const Color(0xFFC4B8A8), borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 13),
              Container(height: 9, width: 230, decoration: BoxDecoration(color: const Color(0xFFC4B8A8), borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 13),
              Container(height: 9, width: 170, decoration: BoxDecoration(color: const Color(0xFFC4B8A8), borderRadius: BorderRadius.circular(10))),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          height: 560,
          child: const MangaArt(height: 560, radius: 0, label: '呪', dark: true),
        ),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(
            'Chapter $chapter',
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ),
      ],
    );
  }
}
