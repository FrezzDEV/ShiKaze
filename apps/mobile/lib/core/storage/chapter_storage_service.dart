import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:saf/saf.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChapterPageFile {
  const ChapterPageFile({
    required this.bytes,
    this.extension = 'jpg',
    this.mimeType = 'image/jpeg',
  });

  final Uint8List bytes;
  final String extension;
  final String mimeType;
}

class ChapterStorageLocation {
  const ChapterStorageLocation({
    required this.displayPath,
    required this.isCustom,
  });

  final String displayPath;
  final bool isCustom;
}

class SavedChapter {
  const SavedChapter({
    required this.chapterKey,
    required this.title,
    required this.downloadedAt,
    required this.files,
    required this.metadata,
    required this.location,
    required this.isSaf,
  });

  final String chapterKey;
  final String title;
  final String downloadedAt;
  final List<String> files;
  final Map<String, dynamic> metadata;
  final String location;
  final bool isSaf;

  int get pageCount => files.length;
}

class ChapterStorageService {
  ChapterStorageService({Saf? saf}) : _saf = saf ?? Saf();

  static const _customDirectoryKey = 'chapter_storage_directory_uri';

  final Saf _saf;

  Future<ChapterStorageLocation> getLocation() async {
    final customUri = await _activeCustomDirectoryUri();
    if (customUri != null) {
      return const ChapterStorageLocation(
        displayPath: 'Папка, выбранная в системе Android',
        isCustom: true,
      );
    }

    final directory = await _defaultDownloadsDirectory();
    return ChapterStorageLocation(
      displayPath: directory.path,
      isCustom: false,
    );
  }

  Future<bool> chooseDirectory() async {
    if (!Platform.isAndroid) {
      throw UnsupportedError(
        'Выбор папки доступен в Android-версии приложения.',
      );
    }

    final selectedDirectory = await _saf.pickDirectory();
    if (selectedDirectory == null) return false;

    await _saf.list(selectedDirectory.uri);

    final preferences = await SharedPreferences.getInstance();
    final previousUri = preferences.getString(_customDirectoryKey);
    await preferences.setString(
      _customDirectoryKey,
      selectedDirectory.uri,
    );
    if (previousUri != null && previousUri != selectedDirectory.uri) {
      try {
        await _saf.releasePersistedPermission(previousUri);
      } on Object {
        // The old grant may already have been revoked by Android.
      }
    }
    return true;
  }

  Future<void> useDefaultDirectory() async {
    final preferences = await SharedPreferences.getInstance();
    final previousUri = preferences.getString(_customDirectoryKey);
    await preferences.remove(_customDirectoryKey);
    if (previousUri != null && Platform.isAndroid) {
      try {
        await _saf.releasePersistedPermission(previousUri);
      } on Object {
        // Ignore a grant that Android has already removed.
      }
    }
    await _defaultDownloadsDirectory();
  }

  Future<String> saveChapter({
    required String chapterId,
    required String title,
    required List<ChapterPageFile> pages,
    Map<String, Object?> metadata = const {},
  }) {
    return saveChapterStream(
      chapterKey: chapterId,
      title: title,
      pages: Stream<ChapterPageFile>.fromIterable(pages),
      expectedPageCount: pages.length,
      metadata: metadata,
    );
  }

  /// Writes every page as it arrives, so a whole chapter is never held in RAM.
  /// The manifest is committed only after every page was written successfully.
  Future<String> saveChapterStream({
    required String chapterKey,
    required String title,
    required Stream<ChapterPageFile> pages,
    required int expectedPageCount,
    Map<String, Object?> metadata = const {},
    void Function(int saved, int total)? onPageSaved,
  }) async {
    if (expectedPageCount < 1) {
      throw ArgumentError.value(
        expectedPageCount,
        'expectedPageCount',
        'A chapter must contain at least one page.',
      );
    }

    final safeKey = _safeSegment(chapterKey);
    final customUri = await _activeCustomDirectoryUri();
    final String chapterLocation;
    final bool isSaf;

    if (customUri != null) {
      final previous = await _saf.child(customUri, [safeKey]);
      if (previous != null) await _saf.delete(previous.uri);
      final directory = await _saf.mkdirp(customUri, [safeKey]);
      chapterLocation = directory.uri;
      isSaf = true;
    } else {
      final root = await _defaultDownloadsDirectory();
      final directory = Directory(
        '${root.path}${Platform.pathSeparator}$safeKey',
      );
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
      await directory.create(recursive: true);
      chapterLocation = directory.path;
      isSaf = false;
    }

    final files = <String>[];
    var savedCount = 0;
    try {
      await for (final page in pages) {
        if (savedCount >= expectedPageCount) {
          throw StateError('Parser returned more pages than expected.');
        }
        final extension = _safeExtension(page.extension);
        final fileName =
            'page_${(savedCount + 1).toString().padLeft(3, '0')}.$extension';

        if (isSaf) {
          await _saf.writeFileBytes(
            chapterLocation,
            fileName,
            page.mimeType,
            page.bytes,
            overwrite: true,
          );
        } else {
          await File(
            '$chapterLocation${Platform.pathSeparator}$fileName',
          ).writeAsBytes(page.bytes, flush: true);
        }

        files.add(fileName);
        savedCount++;
        onPageSaved?.call(savedCount, expectedPageCount);
      }

      if (savedCount != expectedPageCount) {
        throw StateError(
          'Downloaded $savedCount of $expectedPageCount chapter pages.',
        );
      }

      final manifest = <String, Object?>{
        'chapterKey': chapterKey,
        'title': title,
        'downloadedAt': DateTime.now().toUtc().toIso8601String(),
        'pageCount': files.length,
        'files': files,
        'metadata': metadata,
      };
      final manifestBytes = Uint8List.fromList(
        utf8.encode(jsonEncode(manifest)),
      );

      if (isSaf) {
        await _saf.writeFileBytes(
          chapterLocation,
          'chapter.json',
          'application/json',
          manifestBytes,
          overwrite: true,
        );
      } else {
        await File(
          '$chapterLocation${Platform.pathSeparator}chapter.json',
        ).writeAsBytes(manifestBytes, flush: true);
      }

      return chapterLocation;
    } on Object {
      await _deleteChapterLocation(chapterLocation, isSaf);
      rethrow;
    }
  }

  Future<SavedChapter?> loadSavedChapter(String chapterKey) async {
    final safeKey = _safeSegment(chapterKey);
    final customUri = await _activeCustomDirectoryUri();
    try {
      if (customUri != null) {
        final directory = await _saf.child(customUri, [safeKey]);
        if (directory == null) return null;
        final manifestFile = await _saf.child(
          directory.uri,
          ['chapter.json'],
        );
        if (manifestFile == null) return null;
        final bytes = await _saf.readFileBytes(manifestFile.uri);
        return _parseSavedChapter(
          chapterKey,
          utf8.decode(bytes),
          directory.uri,
          true,
        );
      }

      final root = await _defaultDownloadsDirectory();
      final directory = Directory(
        '${root.path}${Platform.pathSeparator}$safeKey',
      );
      final manifestFile = File(
        '${directory.path}${Platform.pathSeparator}chapter.json',
      );
      if (!await manifestFile.exists()) return null;
      return _parseSavedChapter(
        chapterKey,
        await manifestFile.readAsString(),
        directory.path,
        false,
      );
    } on Object {
      return null;
    }
  }

  Future<Uint8List?> readSavedPage(
    SavedChapter chapter,
    int pageIndex,
  ) async {
    if (pageIndex < 0 || pageIndex >= chapter.files.length) return null;
    final fileName = chapter.files[pageIndex];
    try {
      if (chapter.isSaf) {
        final file = await _saf.child(chapter.location, [fileName]);
        if (file == null) return null;
        return await _saf.readFileBytes(file.uri);
      }
      return await File(
        '${chapter.location}${Platform.pathSeparator}$fileName',
      ).readAsBytes();
    } on Object {
      return null;
    }
  }

  Future<List<SavedChapter>> listSavedChapters() async {
    final results = <SavedChapter>[];
    final customUri = await _activeCustomDirectoryUri();

    if (customUri != null) {
      final directories = await _saf.list(customUri);
      for (final directory in directories.where((entry) => entry.isDir)) {
        try {
          final manifestFile = await _saf.child(
            directory.uri,
            ['chapter.json'],
          );
          if (manifestFile == null) continue;
          final bytes = await _saf.readFileBytes(manifestFile.uri);
          final saved = _parseSavedChapter(
            directory.name,
            utf8.decode(bytes),
            directory.uri,
            true,
          );
          if (saved != null) results.add(saved);
        } on Object {
          // Ignore an incomplete folder; it is not a completed download.
        }
      }
    } else {
      final root = await _defaultDownloadsDirectory();
      await for (final entity in root.list(followLinks: false)) {
        if (entity is! Directory) continue;
        try {
          final manifest = File(
            '${entity.path}${Platform.pathSeparator}chapter.json',
          );
          if (!await manifest.exists()) continue;
          final saved = _parseSavedChapter(
            entity.path.split(Platform.pathSeparator).last,
            await manifest.readAsString(),
            entity.path,
            false,
          );
          if (saved != null) results.add(saved);
        } on Object {
          // Ignore an incomplete folder; it is not a completed download.
        }
      }
    }

    results.sort((a, b) => b.downloadedAt.compareTo(a.downloadedAt));
    return results;
  }

  Future<bool> hasSavedChapter(String chapterKey) async {
    return (await loadSavedChapter(chapterKey)) != null;
  }

  Future<void> removeSavedChapter(String chapterKey) async {
    final safeKey = _safeSegment(chapterKey);
    final customUri = await _activeCustomDirectoryUri();
    if (customUri != null) {
      final directory = await _saf.child(customUri, [safeKey]);
      if (directory != null) await _saf.delete(directory.uri);
      return;
    }

    final root = await _defaultDownloadsDirectory();
    final directory = Directory(
      '${root.path}${Platform.pathSeparator}$safeKey',
    );
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  SavedChapter? _parseSavedChapter(
    String chapterKey,
    String rawJson,
    String location,
    bool isSaf,
  ) {
    final json = jsonDecode(rawJson);
    if (json is! Map) return null;
    final files = (json['files'] as List<dynamic>?)
            ?.map((item) => item.toString())
            .toList(growable: false) ??
        const <String>[];
    if (files.isEmpty) return null;
    final metadata = json['metadata'] is Map
        ? Map<String, dynamic>.from(json['metadata'] as Map)
        : <String, dynamic>{};
    return SavedChapter(
      chapterKey: chapterKey,
      title: json['title']?.toString() ?? '',
      downloadedAt: json['downloadedAt']?.toString() ?? '',
      files: files,
      metadata: metadata,
      location: location,
      isSaf: isSaf,
    );
  }

  Future<String?> _activeCustomDirectoryUri() async {
    if (!Platform.isAndroid) return null;
    final preferences = await SharedPreferences.getInstance();
    final customUri = preferences.getString(_customDirectoryKey);
    if (customUri == null) return null;
    try {
      await _saf.list(customUri);
      return customUri;
    } on Object {
      await preferences.remove(_customDirectoryKey);
      try {
        await _saf.releasePersistedPermission(customUri);
      } on Object {
        // Permission may already be gone.
      }
      return null;
    }
  }

  Future<void> _deleteChapterLocation(String location, bool isSaf) async {
    try {
      if (isSaf) {
        await _saf.delete(location);
      } else {
        final directory = Directory(location);
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    } on Object {
      // Preserve the original download exception.
    }
  }

  Future<Directory> _defaultDownloadsDirectory() async {
    final appExternalDirectory = await getExternalStorageDirectory();
    final baseDirectory =
        appExternalDirectory ?? await getApplicationDocumentsDirectory();
    final downloads = Directory(
      '${baseDirectory.path}${Platform.pathSeparator}downloads',
    );
    await downloads.create(recursive: true);
    return downloads;
  }

  String chapterKey({
    required String source,
    required String mangaId,
    required String chapterId,
  }) {
    return _safeSegment('${source}_${mangaId}_$chapterId');
  }

  String _safeSegment(String value) {
    final safe = value.trim().replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final normalized = safe.replaceAll(RegExp(r'\.{2,}'), '_');
    if (normalized.isEmpty || normalized == '.' || normalized == '..') {
      return 'chapter';
    }
    return normalized.substring(
      0,
      normalized.length > 120 ? 120 : normalized.length,
    );
  }

  String _safeExtension(String value) {
    final safe = value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return safe.isEmpty ? 'jpg' : safe;
  }
}
