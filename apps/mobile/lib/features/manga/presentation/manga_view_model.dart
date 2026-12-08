import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/app_providers.dart';
import '../domain/entities/manga.dart';

final mangaViewModelProvider =
    AsyncNotifierProvider<MangaViewModel, List<Manga>>(MangaViewModel.new);

class MangaViewModel extends AsyncNotifier<List<Manga>> {
  @override
  Future<List<Manga>> build() => _load();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<List<Manga>> _load() async {
    // The popular list comes from the catalog backend configured with
    // API_BASE_URL. Without it every request fails, so skip the call instead of
    // leaving the home screen in a loading state.
    if (ref.read(appConfigProvider).apiBaseUrl.trim().isEmpty) {
      return const <Manga>[];
    }
    return ref.read(mangaRepositoryProvider).getPopular();
  }
}
