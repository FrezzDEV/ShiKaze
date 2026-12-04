import 'package:shared_preferences/shared_preferences.dart';

class ReaderProgress {
  const ReaderProgress({
    this.chapterIndex = 23,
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
  static const _chapterKey = 'reader.chapterIndex';
  static const _offsetKey = 'reader.scrollOffset';
  static const _progressKey = 'reader.progress';
  static const _modeKey = 'reader.mode';

  static Future<ReaderProgress> load() async {
    final prefs = await SharedPreferences.getInstance();
    return ReaderProgress(
      chapterIndex: prefs.getInt(_chapterKey) ?? 23,
      scrollOffset: prefs.getDouble(_offsetKey) ?? 0,
      progress: prefs.getDouble(_progressKey) ?? 0,
      mode: prefs.getString(_modeKey) ?? 'web',
    );
  }

  static Future<void> save({
    required int chapterIndex,
    required double scrollOffset,
    required double progress,
    required String mode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_chapterKey, chapterIndex);
    await prefs.setDouble(_offsetKey, scrollOffset);
    await prefs.setDouble(_progressKey, progress.clamp(0.0, 1.0).toDouble());
    await prefs.setString(_modeKey, mode);
  }
}
