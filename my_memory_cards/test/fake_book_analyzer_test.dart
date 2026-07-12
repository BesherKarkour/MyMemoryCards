import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/data/fake_book_analyzer.dart';
import 'package:my_memory_cards/models/language.dart';

void main() {
  group('fnv1a', () {
    test('is stable across calls and inputs differ', () {
      expect(fnv1a('alice.pdf'), fnv1a('alice.pdf'));
      expect(fnv1a('alice.pdf'), isNot(fnv1a('bob.pdf')));
    });
  });

  group('analyzeBook', () {
    AnalysisSuccess analyze(String name, int size) =>
        analyzeBook(name, size) as AnalysisSuccess;

    test('is deterministic: same input yields the same analysis', () {
      final a = analyze('don_quijote.epub', 2_400_000);
      final b = analyze('don_quijote.epub', 2_400_000);
      expect(a.title, b.title);
      expect(a.detectedLanguage, b.detectedLanguage);
      expect(a.normalizedPages, b.normalizedPages);
      expect(a.chapterTitles, b.chapterTitles);
    });

    test('derives normalized pages from size at ~50 KB per page', () {
      expect(analyze('a.pdf', 100_000).normalizedPages, 2);
      expect(analyze('a.pdf', 500_000).normalizedPages, 10);
      expect(analyze('a.pdf', 501_000).normalizedPages, 11);
    });

    test('clamps pages at the 1,000-page cap', () {
      expect(analyze('a.pdf', 55_000_000).normalizedPages, 1000);
    });

    test('derives a human title from the file name', () {
      expect(analyze('my_spanish-book.pdf', 200_000).title, 'My Spanish Book');
      expect(analyze('der  prozess.epub', 200_000).title, 'Der Prozess');
    });

    test('truncates absurdly long titles at 60 chars', () {
      final name = '${'very_' * 30}long.pdf';
      expect(analyze(name, 200_000).title.length, lessThanOrEqualTo(60));
    });

    test('detected language is drawn from the allowlist deterministically', () {
      final first = analyze('libro.pdf', 200_000).detectedLanguage;
      final second = analyze('libro.pdf', 300_000).detectedLanguage;
      expect(AppLanguage.values, contains(first));
      // Language depends only on the file name, not the size.
      expect(first, second);
    });

    test('short books collapse to a single "Full book" group (plan C1)', () {
      // 2 normalized pages -> below the one-chapter threshold.
      final result = analyze('tiny.pdf', 100_000);
      expect(result.chapterTitles, ['Full book']);
    });

    test('longer books get a bounded, fully titled chapter list', () {
      final result = analyze('big_novel.epub', 10_000_000); // 200 pages
      expect(result.chapterTitles.length, greaterThan(1));
      expect(result.chapterTitles.length, lessThanOrEqualTo(40));
      for (final title in result.chapterTitles) {
        expect(title, isNotEmpty);
        expect(title.length, lessThanOrEqualTo(60));
      }
    });

    group('rejections (pre-payment, plan §13)', () {
      String reasonFor(String name, int size) =>
          (analyzeBook(name, size) as AnalysisRejection).reason;

      test('rejects documents with too little text (D5)', () {
        expect(reasonFor('short.pdf', 60_000), contains('too little'));
      });

      test('rejects scans (D1)', () {
        expect(reasonFor('scan_of_book.pdf', 200_000), contains('scan'));
      });

      test('rejects password-protected files (D2)', () {
        expect(reasonFor('locked_thesis.pdf', 200_000),
            contains('password-protected'));
        expect(reasonFor('protected notes.docx', 200_000),
            contains('password-protected'));
      });

      test('rejects DRM-protected books (D3)', () {
        expect(reasonFor('drm_bestseller.epub', 200_000), contains('DRM'));
      });
    });
  });
}
