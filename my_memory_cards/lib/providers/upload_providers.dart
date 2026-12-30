import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fake_book_analyzer.dart';
import '../data/fake_card_generator.dart';
import '../data/file_pick.dart';
import '../models/upload_job.dart';
import '../models/language.dart';
import 'credits_provider.dart';
import 'providers.dart';
import 'settings_providers.dart';

/// Indirection over the file_picker plugin so tests can stub the pick
/// without touching platform channels.
final filePickerProvider =
    Provider<Future<PickedBook?> Function()>((ref) => pickBookFile);

/// The one in-flight mock upload job; `null` means idle. Deliberately not
/// autoDispose: the flow starts from a FAB callback before any screen
/// watches it, so [UploadFlowNotifier.reset] handles cleanup instead.
final uploadFlowProvider =
    NotifierProvider<UploadFlowNotifier, UploadJob?>(UploadFlowNotifier.new);

class UploadFlowNotifier extends Notifier<UploadJob?> {
  static const _paidJobKey = 'paidJob';

  String? _readyDeckId;

  /// Deck created by the last completed run, for "Open deck" on the
  /// processing screen.
  String? get readyDeckId => _readyDeckId;

  bool get languagesConflict {
    final job = state;
    return job != null && job.sourceLanguage == job.targetLanguage;
  }

  @override
  UploadJob? build() => _restorePaidJob();

  /// A book that was paid for but not delivered before the app closed. The
  /// home screen resumes it on launch.
  UploadJob? _restorePaidJob() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_paidJobKey);
    if (raw == null) return null;
    try {
      return UploadJob.paidFromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (error) {
      debugPrint('Ignoring unreadable paid job: $error');
      return null;
    }
  }

  /// Analyze the picked file (plan §5.1 step 3, pre-payment). Returns the
  /// rejection to show, or null when the job moved to `quoted`.
  AnalysisRejection? start(PickedBook file) {
    switch (analyzeBook(file.fileName, file.sizeBytes)) {
      case AnalysisRejection(:final reason):
        return AnalysisRejection(reason);
      case AnalysisSuccess(
          :final title,
          :final detectedLanguage,
          :final normalizedPages,
          :final chapterTitles,
        ):
        _readyDeckId = null;
        state = UploadJob(
          id: 'job-${fnv1a(file.fileName)}-'
              '${DateTime.now().millisecondsSinceEpoch}',
          fileName: file.fileName,
          sizeBytes: file.sizeBytes,
          title: title,
          sourceLanguage: detectedLanguage,
          targetLanguage: ref.read(defaultTargetLanguageProvider),
          normalizedPages: normalizedPages,
          chapterTitles: chapterTitles,
          status: JobStatus.quoted,
        );
        return null;
    }
  }

  /// Wrong detection is corrected here, on the quote screen (plan L1).
  void setSourceLanguage(AppLanguage language) {
    final job = state;
    if (job == null || job.status != JobStatus.quoted) return;
    state = job.copyWith(sourceLanguage: language);
  }

  void setTargetLanguage(AppLanguage language) {
    final job = state;
    if (job == null || job.status != JobStatus.quoted) return;
    state = job.copyWith(targetLanguage: language);
  }

  /// Quote-before-charge: deducts the quoted credits and marks the job paid.
  /// Refuses when the balance is short or the language pair conflicts (L3).
  Future<bool> confirm() async {
    final job = state;
    if (job == null || job.status != JobStatus.quoted || languagesConflict) {
      return false;
    }
    if (ref.read(creditsProvider) < job.quotedCredits) return false;
    // Saved before charging, so that closing the app at any point after the
    // charge still leaves a job to resume.
    await ref
        .read(sharedPreferencesProvider)
        .setString(_paidJobKey, jsonEncode(job.toJson()));
    final paid =
        await ref.read(creditsProvider.notifier).spend(job.quotedCredits);
    if (!paid) {
      await ref.read(sharedPreferencesProvider).remove(_paidJobKey);
      return false;
    }
    state = job.copyWith(status: JobStatus.paid);
    return true;
  }

  /// Simulated server-side pipeline (plan §5.1 steps 5-8). `unit` scales the
  /// stage delays; tests pass [Duration.zero].
  Future<void> runProcessing(
      {Duration unit = const Duration(milliseconds: 900)}) async {
    final job = state;
    if (job == null || job.status != JobStatus.paid) return;

    // Bail out silently if reset() replaced or cleared the job mid-run.
    Future<bool> step(JobStatus status, {int? chapter, Duration? delay}) async {
      if (state?.id != job.id) return false;
      state = state!.copyWith(status: status, generatingChapter: chapter);
      await Future<void>.delayed(delay ?? unit);
      return state?.id == job.id;
    }

    if (!await step(JobStatus.analyzing)) return;
    if (!await step(JobStatus.extracting)) return;
    final chapterCount = job.chapterTitles.length;
    final perChapter =
        Duration(microseconds: unit.inMicroseconds * 4 ~/ chapterCount);
    for (var chapter = 1; chapter <= chapterCount; chapter++) {
      if (!await step(JobStatus.generating,
          chapter: chapter, delay: perChapter)) {
        return;
      }
    }
    if (!await step(JobStatus.filtering)) return;
    if (state?.id != job.id) return;

    // Derived from the job, so a resumed job cannot deliver its deck twice.
    final deckId = 'deck-${job.id}';
    final decks = await ref.read(decksProvider.future);
    if (!decks.any((deck) => deck.id == deckId)) {
      await ref
          .read(decksProvider.notifier)
          .addDeck(generateFakeDeck(job, deckId: deckId));
    }
    await ref.read(sharedPreferencesProvider).remove(_paidJobKey);
    if (state?.id != job.id) return;
    _readyDeckId = deckId;
    state = state!.copyWith(status: JobStatus.ready);
  }

  /// Clears the job from the screen. One that is paid but not yet delivered
  /// stays saved, and resumes on the next launch.
  void reset() {
    state = null;
  }
}
