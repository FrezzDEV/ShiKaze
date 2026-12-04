import 'package:flutter_test/flutter_test.dart';

import 'package:shikaze/features/manga/domain/entities/parser_manga.dart';

void main() {
  group('ParserManga', () {
    test('maps source-aware search result', () {
      final manga = ParserManga.fromJson(
        {
          'id': 'berserk-1',
          'title': 'Берсерк',
          'coverUrl': 'https://example.test/cover.jpg',
          'type': 'Манга',
          'status': 'Завершён',
          'rating': 9.4,
          'ratingVotes': 1200,
          'ageRating': '18+',
          'contentMarking': ['Насилие'],
          'isLicensed': false,
        },
        fallbackSource: 'mangalib',
      );

      expect(manga.id, 'berserk-1');
      expect(manga.source, 'mangalib');
      expect(manga.title, 'Берсерк');
      expect(manga.rating, 9.4);
      expect(manga.ratingVotes, 1200);
      expect(manga.contentMarking, ['Насилие']);
      expect(manga.isLicensed, isFalse);
    });
  });

  group('ParserChapter', () {
    test('builds readable chapter label from number', () {
      final chapter = ParserChapter.fromJson({
        'id': 'chapter-15',
        'volume': '2',
        'number': '15',
        'title': '',
      });

      expect(chapter.displayTitle, 'Глава 15');
    });

    test('prefers source chapter title', () {
      const chapter = ParserChapter(
        id: 'chapter-1',
        number: '1',
        title: 'Начало',
      );

      expect(chapter.displayTitle, 'Начало');
    });
  });
}
