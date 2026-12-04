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

class ChapterStorageService {
  ChapterStorageService({Saf? saf}) : _saf = saf ?? Saf();

  static const _customDirectoryKey = 'chapter_storage_directory_uri';

  final Saf _saf;

  Future<ChapterStorageLocation> getLocation() async {
    final preferences = await SharedPreferences.getInstance();
    final customUri = preferences.getString(_customDirectoryKey);

    if (customUri != null && Platform.isAndroid) {
      try {
        await _saf.list(customUri);
        return const ChapterStorageLocation(
          displayPath: 'Папка, выбранная в системе Android',
          isCustom: true,
        );
      } on Object {
        // A folder may be deleted or its permission may be revoked.
        await preferences.remove(_customDirectoryKey);
      }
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

    // Check that the selected URI is accessible before persisting it.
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
  }) async {
    if (pages.isEmpty) {
      throw ArgumentError.value(pages, 'pages', 'Chapter has no pages.');
    }

    // Clears a saved folder URI if its Android permission has been revoked.
    await getLocation();

    final safeId = _safeSegment(chapterId);
    final preferences = await SharedPreferences.getInstance();
    final customUri = Platform.isAndroid
        ? preferences.getString(_customDirectoryKey)
        : null;

    final manifest = <String, Object?>{
      'id': chapterId,
      'title': title,
      'downloadedAt': DateTime.now().toUtc().toIso8601String(),
      'pageCount': pages.length,
      'files': [
        for (var index = 0; index < pages.length; index++)
          'page_${(index + 1).toString().padLeft(3, '0')}.${_safeExtension(pages[index].extension)}',
      ],
      'metadata': metadata,
    };

    if (customUri != null) {
      final chapterDirectory = await _saf.mkdirp(customUri, [safeId]);
      for (var index = 0; index < pages.length; index++) {
        final page = pages[index];
        final fileName =
            'page_${(index + 1).toString().padLeft(3, '0')}.${_safeExtension(page.extension)}';
        await _saf.writeFileBytes(
          chapterDirectory.uri,
          fileName,
          page.mimeType,
          page.bytes,
        );
      }
      await _saf.writeFileBytes(
        chapterDirectory.uri,
        'chapter.json',
        'application/json',
        Uint8List.fromList(utf8.encode(jsonEncode(manifest))),
      );
      return chapterDirectory.uri;
    }

    final root = await _defaultDownloadsDirectory();
    final chapterDirectory = Directory(
      '${root.path}${Platform.pathSeparator}$safeId',
    );
    await chapterDirectory.create(recursive: true);

    for (var index = 0; index < pages.length; index++) {
      final page = pages[index];
      final fileName =
          'page_${(index + 1).toString().padLeft(3, '0')}.${_safeExtension(page.extension)}';
      await File(
        '${chapterDirectory.path}${Platform.pathSeparator}$fileName',
      ).writeAsBytes(page.bytes, flush: true);
    }

    await File(
      '${chapterDirectory.path}${Platform.pathSeparator}chapter.json',
    ).writeAsString(jsonEncode(manifest), flush: true);

    return chapterDirectory.path;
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

  String _safeSegment(String value) {
    final safe = value.trim().replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final normalized = safe.replaceAll(RegExp(r'\.{2,}'), '_');
    if (normalized.isEmpty || normalized == '.' || normalized == '..') {
      return 'chapter';
    }
    return normalized.substring(
      0,
      normalized.length > 80 ? 80 : normalized.length,
    );
  }

  String _safeExtension(String value) {
    final safe = value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return safe.isEmpty ? 'jpg' : safe;
  }
}
