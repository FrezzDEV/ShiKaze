import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/app_providers.dart';
import '../../../core/ui/shikaze_components.dart';
import '../../manga/domain/entities/parser_manga.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  Future<List<ParserManga>>? _searchFuture;
  bool _coversOnly = false;
  String _sort = 'Релевантности';
  String _source = 'mangalib';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() => _searchFuture = null);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), _search);
  }

  void _search() {
    final query = _controller.text.trim();
    if (query.length < 2) return;
    setState(() {
      _searchFuture = ref
          .read(mangaParserApiProvider)
          .search(
            source: _source,
            query: query,
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () => throw TimeoutException(
              'Сервер поиска не ответил за 30 секунд. Проверь подключение и повтори попытку.',
            ),
          );
    });
  }

  void _selectSource(String value) {
    setState(() {
      _source = value;
      _searchFuture = null;
    });
    if (_controller.text.trim().length >= 2) _search();
  }

  List<ParserManga> _applyFilters(List<ParserManga> items) {
    final result = items.where((item) {
      return !_coversOnly ||
          (item.coverUrl != null && item.coverUrl!.trim().isNotEmpty);
    }).toList();
    if (_sort == 'А—Я') {
      result.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else if (_sort == 'Я—А') {
      result.sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
    }
    return result;
  }

  String? _coverUrl(ParserManga manga) {
    final cover = manga.coverUrl;
    if (cover == null || cover.trim().isEmpty) return null;
    final api = ref.read(mangaParserApiProvider);
    if (cover.startsWith('/api/image')) return api.baseUrlFor(cover);
    return api.imageProxyUrl(source: manga.source, pageUrl: cover);
  }

  @override
  Widget build(BuildContext context) {
    final selectedSource = parserSources.firstWhere(
      (source) => source.id == _source,
      orElse: () => parserSources.first,
    );
    return Scaffold(
      bottomNavigationBar: BottomBar(index: 0, onChanged: (i) {
        const routes = ['/', '/library', '/history', '/profile'];
        context.go(routes[i]);
      }),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    splashRadius: 22,
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Поиск',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F2ED),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  onChanged: _onQueryChanged,
                  onSubmitted: (_) {
                    _debounce?.cancel();
                    _search();
                  },
                  decoration: InputDecoration(
                    hintText: 'Название тайтла',
                    hintStyle: const TextStyle(
                      color: Color(0xFF96928A),
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF77736B),
                    ),
                    suffixIcon: _controller.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _controller.clear();
                              setState(() => _searchFuture = null);
                            },
                            icon: const Icon(Icons.close_rounded, size: 19),
                          ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Text(
                    'Источник',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    initialValue: _source,
                    onSelected: _selectSource,
                    itemBuilder: (context) => parserSources
                        .map(
                          (source) => PopupMenuItem(
                            value: source.id,
                            child: Text(source.label),
                          ),
                        )
                        .toList(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE6E3DC)),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Text(
                            selectedSource.label,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.keyboard_arrow_down_rounded, size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Text(
                    'Фильтры',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  if (_coversOnly || _sort != 'Релевантности')
                    TextButton(
                      onPressed: () => setState(() {
                        _coversOnly = false;
                        _sort = 'Релевантности';
                      }),
                      child: const Text(
                        'Сбросить',
                        style: TextStyle(
                          color: Color(0xFF77736B),
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 42,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                children: [
                  FilterChip(
                    label: const Text('С обложкой'),
                    selected: _coversOnly,
                    onSelected: (value) => setState(() => _coversOnly = value),
                    showCheckmark: false,
                    selectedColor: const Color(0xFFE9E7E1),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFE6E3DC)),
                    labelStyle: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF252525),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    initialValue: _sort,
                    onSelected: (value) => setState(() => _sort = value),
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'Релевантности',
                        child: Text('По релевантности'),
                      ),
                      PopupMenuItem(
                        value: 'А—Я',
                        child: Text('По названию: А—Я'),
                      ),
                      PopupMenuItem(
                        value: 'Я—А',
                        child: Text('По названию: Я—А'),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE6E3DC)),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.sort_rounded, size: 16),
                          const SizedBox(width: 5),
                          Text(
                            _sort == 'Релевантности' ? 'Сортировка' : _sort,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(width: 3),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _searchFuture == null
                  ? const EmptyState(
                      icon: Icons.search_rounded,
                      title: 'Найди свой тайтл',
                      message: 'Введи название и выбери источник. Поиск начнётся автоматически.',
                    )
                  : FutureBuilder<List<ParserManga>>(
                      future: _searchFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          );
                        }
                        if (snapshot.hasError) {
                          return EmptyState(
                            icon: Icons.wifi_off_rounded,
                            title: 'Поиск недоступен',
                            message: snapshot.error.toString(),
                          );
                        }
                        final items = _applyFilters(
                          snapshot.data ?? const <ParserManga>[],
                        );
                        if (items.isEmpty) {
                          return const EmptyState(
                            icon: Icons.menu_book_outlined,
                            title: 'Ничего не найдено',
                            message: 'Измени запрос или отключи часть фильтров.',
                          );
                        }
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.54,
                          ),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final manga = items[index];
                            final cover = _coverUrl(manga);
                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => context.push('/manga', extra: manga),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(11),
                                      child: SizedBox(
                                        width: double.infinity,
                                        child: cover == null
                                            ? const SkeletonBlock(height: 190, radius: 11)
                                            : Image.network(
                                                cover,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, _, _) =>
                                                    const SkeletonBlock(height: 190, radius: 11),
                                                loadingBuilder: (context, child, progress) =>
                                                    progress == null
                                                        ? child
                                                        : const SkeletonBlock(height: 190, radius: 11),
                                              ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Text(
                                    manga.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.2,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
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
