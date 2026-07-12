import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/models/language.dart';
import 'package:my_memory_cards/models/upload_job.dart';

UploadJob _job({int pages = 312}) => UploadJob(
      id: 'job-1',
      fileName: 'libro.pdf',
      sizeBytes: 2_000_000,
      title: 'Libro',
      sourceLanguage: AppLanguage.es,
      targetLanguage: AppLanguage.de,
      normalizedPages: pages,
      chapterTitles: const ['Chapter 1', 'Chapter 2'],
      status: JobStatus.quoted,
    );

void main() {
  group('UploadJob', () {
    test('derives the quoted price from normalized pages', () {
      expect(_job(pages: 312).quotedCredits, 7);
      expect(_job(pages: 10).quotedCredits, 1);
    });

    test('copyWith replaces only the given fields', () {
      final paid = _job().copyWith(
        status: JobStatus.generating,
        generatingChapter: 2,
      );
      expect(paid.status, JobStatus.generating);
      expect(paid.generatingChapter, 2);
      expect(paid.sourceLanguage, AppLanguage.es);
      expect(paid.title, 'Libro');
    });
  });
}
