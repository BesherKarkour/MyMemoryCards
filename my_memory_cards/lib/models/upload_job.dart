import '../data/pricing.dart';
import 'language.dart';

/// Mock job pipeline states, mirroring plan §5.1. `rejected` only ever
/// happens before `quoted`, so a rejected job is never charged.
enum JobStatus {
  analyzing,
  quoted,
  paid,
  extracting,
  generating,
  filtering,
  ready,
  rejected,
}

/// What the file picker hands to the upload flow. Only the name and size are
/// ever used — the mock pipeline never reads file contents.
class PickedBook {
  const PickedBook({required this.fileName, required this.sizeBytes});

  final String fileName;
  final int sizeBytes;
}

class UploadJob {
  const UploadJob({
    required this.id,
    required this.fileName,
    required this.sizeBytes,
    required this.title,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.normalizedPages,
    required this.chapterTitles,
    required this.status,
    this.generatingChapter = 0,
    this.rejectionReason,
  });

  final String id;
  final String fileName;
  final int sizeBytes;
  final String title;
  final AppLanguage sourceLanguage;
  final AppLanguage targetLanguage;
  final int normalizedPages;
  final List<String> chapterTitles;
  final JobStatus status;

  /// 1-based; meaningful only while [status] is [JobStatus.generating].
  final int generatingChapter;
  final String? rejectionReason;

  /// Derived, never stored twice (plan: quote-before-charge).
  int get quotedCredits => creditsForPages(normalizedPages);

  UploadJob copyWith({
    AppLanguage? sourceLanguage,
    AppLanguage? targetLanguage,
    JobStatus? status,
    int? generatingChapter,
    String? rejectionReason,
  }) =>
      UploadJob(
        id: id,
        fileName: fileName,
        sizeBytes: sizeBytes,
        title: title,
        sourceLanguage: sourceLanguage ?? this.sourceLanguage,
        targetLanguage: targetLanguage ?? this.targetLanguage,
        normalizedPages: normalizedPages,
        chapterTitles: chapterTitles,
        status: status ?? this.status,
        generatingChapter: generatingChapter ?? this.generatingChapter,
        rejectionReason: rejectionReason ?? this.rejectionReason,
      );
}
