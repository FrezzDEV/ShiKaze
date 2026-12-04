import 'package:shared_preferences/shared_preferences.dart';

class ReaderProgress {
  const ReaderProgress({
    this.chapterIndex = 0,
    this.scrollOffset = 0,
    this.progress = 0,
    this.mode = 'web',
  });

  final int chapterIndex;
  final double scrollOffset;
  final double progress;
  final String mode;
}

class ReaderProgressStore {
  static String _key(String scope, String name) =>
      'reader.${Uri.encodeComponent(scope)}.$name';

  static Future<ReaderProgress> load({String scope = 'global'}) async {
    final prefs = await SharedPreferences.getInstance();
    return ReaderProgress(
      chapterIndex: prefs.getInt(_key(scope, 'chapterIndex')) ?? 0,
      scrollOffset: prefs.getDouble(_key(scope, 'scrollOffset')) ?? 0,
      progress: prefs.getDouble(_key(scope, 'progress')) ?? 0,
      mode: prefs.getString(_key(scope, 'mode')) ?? 'web',
    );
  }

  static Future<void> save({
    String scope = 'global',
    required int chapterIndex,
    required double scrollOffset,
    required double progress,
    required String mode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key(scope, 'chapterIndex'), chapterIndex);
    await prefs.setDouble(_key(scope, 'scrollOffset'), scrollOffset);
    await prefs.setDouble(_key(scope, 'progress'), progress.clamp(0.0, 1.0).toDouble());
    await prefs.setString(_key(scope, 'mode'), mode);
  }
}
