import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/app_providers.dart';
import '../../manga/presentation/manga_view_model.dart';

import '../../../core/storage/reader_progress_store.dart';
import '../../../core/ui/shikaze_components.dart';
import '../../manga/domain/entities/manga.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late Future<ReaderProgress> _progressFuture;

  @override
  void initState() {
    super.initState();
    _progressFuture = ReaderProgressStore.load();
  }

  Future<void> _openReader() async {
    await context.push('/reader');
    if (mounted) {
      setState(() => _progressFuture = ReaderProgressStore.load());
    }
  }

  @override
  Widget build(BuildContext context) {
    final popularAsync = ref.watch(mangaViewModelProvider);
    final apiBaseUrl = ref.watch(appConfigProvider).apiBaseUrl;
    return Scaffold(
      bottomNavigationBar: BottomBar(index: 0, onChanged: (i) {
        const routes = ['/', '/library', '/history', '/profile'];
        context.go(routes[i]);
      }),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const Text('ShiKaze', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -0.7)),
                    const Spacer(),
                    const RoundIconButton(icon: Icons.search_rounded),
                    const SizedBox(width: 8),
                    RoundIconButton(icon: Icons.wb_sunny_outlined, onTap: () {}),
                  ],
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(22, 24, 22, 10),
              sliver: SliverToBoxAdapter(child: SectionHeader(title: 'Популярное', action: 'Смотреть все')),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              sliver: SliverToBoxAdapter(
                child: popularAsync.when(
                  loading: () => const PopularRowSkeleton(),
                  error: (error, stack) => const SizedBox(
                    height: 190,
                    child: Center(child: Text('Не удалось загрузить тайтлы', style: TextStyle(color: Color(0xFF77736B), fontSize: 12))),
                  ),
                  data: (items) => items.isEmpty
                      ? const SizedBox(
                          height: 190,
                          child: Center(child: Text('Пока нет популярных тайтлов', style: TextStyle(color: Color(0xFF77736B), fontSize: 12))),
                        )
                      : _PopularRow(items: items, apiBaseUrl: apiBaseUrl),
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(22, 26, 22, 10),
              sliver: SliverToBoxAdapter(child: SectionHeader(title: 'Продолжить чтение', action: 'Все')),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
              sliver: SliverToBoxAdapter(
                child: FutureBuilder<ReaderProgress>(
                  future: _progressFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const ContinueCardSkeleton();
                    }
                    if (snapshot.hasError) return const ContinueCardSkeleton();
                    return _ContinueCard(
                      progress: snapshot.data ?? const ReaderProgress(),
                      onTap: _openReader,
                    );
                  },
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 22)),
          ],
        ),
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.progress, required this.onTap});
  final ReaderProgress progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final percent = (progress.progress * 100).round();
    final chapter = 268 + progress.chapterIndex;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 122,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE9E6DF))),
          child: Row(
            children: [
              const SkeletonBlock(width: 105, height: 102, radius: 10),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Последнее чтение', style: TextStyle(fontSize: 10, color: Color(0xFF77736B))),
                    const SizedBox(height: 5),
                    const Text('Jujutsu Kaisen', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 5),
                    Text('Chapter $chapter', style: const TextStyle(fontSize: 12, color: Color(0xFF45423D))),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: const BorderRadius.all(Radius.circular(9)),
                      child: LinearProgressIndicator(
                        value: progress.progress,
                        minHeight: 4,
                        backgroundColor: const Color(0xFFE7E4DE),
                        valueColor: const AlwaysStoppedAnimation(Color(0xFF252525)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('$percent% прочитано', style: const TextStyle(fontSize: 10, color: Color(0xFF706C65))),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(width: 36, height: 36, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFF4F2ED)), child: const Icon(Icons.arrow_forward_rounded, size: 19)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PopularRow extends StatelessWidget {
  const _PopularRow({required this.items, required this.apiBaseUrl});

  final List<Manga> items;
  final String apiBaseUrl;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 228,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final manga = items[index];
          final cover = manga.coverPath;
          final coverUri = cover == null
              ? null
              : (cover.startsWith('http') ? cover : Uri.parse(apiBaseUrl).resolve(cover).toString());
          return SizedBox(
            width: 116,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: SizedBox(
                    height: 190,
                    width: 116,
                    child: coverUri == null
                        ? const SkeletonBlock(height: 190, radius: 11)
                        : Image.network(
                            coverUri,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) =>
                                progress == null ? child : const SkeletonBlock(height: 190, radius: 11),
                            errorBuilder: (_, __, ___) => const SkeletonBlock(height: 190, radius: 11),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(manga.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(
                  manga.description ?? 'Манга',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10.5, color: Color(0xFF69655E)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
