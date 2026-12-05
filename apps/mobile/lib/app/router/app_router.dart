import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/history/presentation/history_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/library/presentation/library_screen.dart';
import '../../features/manga/domain/entities/parser_manga.dart';
import '../../features/manga/presentation/manga_detail_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/reader/domain/reader_route_args.dart';
import '../../features/reader/presentation/reader_screen.dart';
import '../../features/search/presentation/search_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const HomeScreen(),
        ),
      ),
      GoRoute(
        path: '/search',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const SearchScreen(),
        ),
      ),
      GoRoute(
        path: '/manga',
        pageBuilder: (context, state) {
          final manga = state.extra;
          return NoTransitionPage(
            key: state.pageKey,
            child: manga is ParserManga
                ? MangaDetailScreen(manga: manga)
                : const SearchScreen(),
          );
        },
      ),
      GoRoute(
        path: '/library',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const LibraryScreen(),
        ),
      ),
      GoRoute(
        path: '/history',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const HistoryScreen(),
        ),
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const ProfileScreen(),
        ),
      ),
      GoRoute(
        path: '/reader',
        pageBuilder: (context, state) {
          final args = state.extra;
          return NoTransitionPage(
            key: state.pageKey,
            child: ReaderScreen(
              args: args is ReaderRouteArgs ? args : null,
            ),
          );
        },
      ),
    ],
  );
});
