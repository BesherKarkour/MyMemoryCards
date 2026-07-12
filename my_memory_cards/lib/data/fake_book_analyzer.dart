import '../models/language.dart';

/// Deterministic stand-in for the real backend analysis step (plan §5.1 step
/// 3). Pure function of the file name and size — the file is never read, so
/// results are stable and platform-independent.
sealed class AnalysisResult {}

class AnalysisSuccess extends AnalysisResult {
  AnalysisSuccess({
    required this.title,
    required this.detectedLanguage,
    required this.normalizedPages,
    required this.chapterTitles,
  });

  final String title;
  final AppLanguage detectedLanguage;
  final int normalizedPages;
  final List<String> chapterTitles;
}

class AnalysisRejection extends AnalysisResult {
  AnalysisRejection(this.reason);

  final String reason;
}

/// 32-bit FNV-1a. `String.hashCode` is not stable across Dart versions, and
/// the fake analysis must give the same answer on every run and platform.
int fnv1a(String input) {
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash;
}

const _bytesPerPage = 50000;
const _maxPages = 1000; // §4 cap
const _minBytes = 100000; // < 2 normalized pages -> D5

const _chapterNamePool = [
  'The Journey Begins',
  'Old Friends',
  'A Turn in the Road',
  'Across the Water',
  'The Long Night',
  'What Was Lost',
  'A New Morning',
  'The Truth Comes Out',
];

AnalysisResult analyzeBook(String fileName, int sizeBytes) {
  final lower = fileName.toLowerCase();
  if (sizeBytes < _minBytes) {
    return AnalysisRejection(
        'This document has too little readable text to make cards from.');
  }
  // Mock D1-D3 triggers so the rejection paths can be demoed by file name.
  if (lower.contains('scan')) {
    return AnalysisRejection('This looks like a scan — OCR is coming soon.');
  }
  if (lower.contains('locked') || lower.contains('protected')) {
    return AnalysisRejection(
        'This file is password-protected. Remove the password and try again.');
  }
  if (lower.contains('drm')) {
    return AnalysisRejection(
        'This book is DRM-protected and cannot be processed.');
  }

  final hash = fnv1a(lower);
  final pages = (sizeBytes / _bytesPerPage).ceil().clamp(1, _maxPages);
  return AnalysisSuccess(
    title: _titleFromFileName(fileName),
    detectedLanguage: AppLanguage.values[hash % AppLanguage.values.length],
    normalizedPages: pages,
    chapterTitles: _chapterTitles(pages, hash),
  );
}

String _titleFromFileName(String fileName) {
  final stem = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');
  final words = stem
      .replaceAll(RegExp(r'[_\-]+'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1));
  var title = words.join(' ');
  if (title.length > 60) title = title.substring(0, 60).trimRight();
  return title;
}

List<String> _chapterTitles(int pages, int hash) {
  final base = (pages / 12).ceil().clamp(1, 40);
  // Plan C1: unclear structure collapses to one group, never a blocker.
  if (base == 1) return const ['Full book'];
  final count = (base + hash % 3).clamp(2, 40);
  return [
    for (var i = 1; i <= count; i++)
      i % 3 == 0
          ? _chapterNamePool[(hash + i) % _chapterNamePool.length]
          : 'Chapter $i',
  ];
}
