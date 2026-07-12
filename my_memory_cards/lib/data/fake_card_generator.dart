import 'dart:math';

import '../models/deck.dart';
import '../models/language.dart';
import '../models/upload_job.dart';
import 'fake_book_analyzer.dart';

/// Deterministic stand-in for the AI extraction pass (plan §5.1 steps 5-7).
/// Pure: the same job and deckId always produce the same deck, because the
/// RNG is seeded from the file identity.
Deck generateFakeDeck(UploadJob job, {required String deckId}) {
  final rng = Random(fnv1a('${job.fileName}:${job.sizeBytes}'));
  final baseOffset = rng.nextInt(_concepts.length);
  final chapters = <Chapter>[];
  for (var index = 0; index < job.chapterTitles.length; index++) {
    final chapterId = '$deckId-ch$index';
    final count = min(6 + rng.nextInt(5), _concepts.length);
    // Rotating the start by 3 per chapter guarantees neighboring chapters
    // never share the same card sequence.
    final offset = (baseOffset + index * 3) % _concepts.length;
    chapters.add(Chapter(
      id: chapterId,
      index: index,
      title: job.chapterTitles[index],
      cards: [
        for (var order = 0; order < count; order++)
          _card(
            concept: _concepts[(offset + order) % _concepts.length],
            id: '$deckId-c$index-$order',
            chapterId: chapterId,
            chapterIndex: index,
            order: order,
            source: job.sourceLanguage,
            target: job.targetLanguage,
          ),
      ],
    ));
  }
  return Deck(
    id: deckId,
    title: job.title,
    sourceLanguage: job.sourceLanguage.code,
    targetLanguage: job.targetLanguage.code,
    isRTLSource: job.sourceLanguage.isRTL,
    normalizedPages: job.normalizedPages,
    chapters: chapters,
  );
}

Flashcard _card({
  required List<String> concept,
  required String id,
  required String chapterId,
  required int chapterIndex,
  required int order,
  required AppLanguage source,
  required AppLanguage target,
}) {
  final word = concept[source.index];
  final translation = concept[target.index];
  return Flashcard(
    id: id,
    chapterId: chapterId,
    chapterIndex: chapterIndex,
    word: word,
    lemma: word,
    pos: 'noun',
    difficulty: 1 + order % 6,
    translation: translation,
    definition: _definitionTemplates[target.index].replaceAll('{t}', translation),
    sentence: _sentenceTemplates[source.index].replaceAll('{w}', word),
    sentenceTranslation:
        _sentenceTemplates[target.index].replaceAll('{w}', translation),
    status: CardStatus.newCard,
    order: order,
  );
}

/// One everyday concept per row, one column per [AppLanguage] (enum order:
/// en, es, fr, it, de, pt, nl, tr, ru, ja, zh, ko, ar).
const _concepts = [
  ['house', 'casa', 'maison', 'casa', 'Haus', 'casa', 'huis', 'ev', 'дом', '家', '房子', '집', 'بيت'],
  ['water', 'agua', 'eau', 'acqua', 'Wasser', 'água', 'water', 'su', 'вода', '水', '水', '물', 'ماء'],
  ['bread', 'pan', 'pain', 'pane', 'Brot', 'pão', 'brood', 'ekmek', 'хлеб', 'パン', '面包', '빵', 'خبز'],
  ['road', 'camino', 'route', 'strada', 'Straße', 'estrada', 'weg', 'yol', 'дорога', '道', '路', '길', 'طريق'],
  ['night', 'noche', 'nuit', 'notte', 'Nacht', 'noite', 'nacht', 'gece', 'ночь', '夜', '夜', '밤', 'ليل'],
  ['friend', 'amigo', 'ami', 'amico', 'Freund', 'amigo', 'vriend', 'arkadaş', 'друг', '友達', '朋友', '친구', 'صديق'],
  ['book', 'libro', 'livre', 'libro', 'Buch', 'livro', 'boek', 'kitap', 'книга', '本', '书', '책', 'كتاب'],
  ['city', 'ciudad', 'ville', 'città', 'Stadt', 'cidade', 'stad', 'şehir', 'город', '都市', '城市', '도시', 'مدينة'],
  ['morning', 'mañana', 'matin', 'mattina', 'Morgen', 'manhã', 'ochtend', 'sabah', 'утро', '朝', '早晨', '아침', 'صباح'],
  ['tree', 'árbol', 'arbre', 'albero', 'Baum', 'árvore', 'boom', 'ağaç', 'дерево', '木', '树', '나무', 'شجرة'],
  ['door', 'puerta', 'porte', 'porta', 'Tür', 'porta', 'deur', 'kapı', 'дверь', 'ドア', '门', '문', 'باب'],
  ['fire', 'fuego', 'feu', 'fuoco', 'Feuer', 'fogo', 'vuur', 'ateş', 'огонь', '火', '火', '불', 'نار'],
  ['river', 'río', 'rivière', 'fiume', 'Fluss', 'rio', 'rivier', 'nehir', 'река', '川', '河', '강', 'نهر'],
  ['voice', 'voz', 'voix', 'voce', 'Stimme', 'voz', 'stem', 'ses', 'голос', '声', '声音', '목소리', 'صوت'],
  ['dream', 'sueño', 'rêve', 'sogno', 'Traum', 'sonho', 'droom', 'rüya', 'сон', '夢', '梦', '꿈', 'حلم'],
];

/// `{w}` is replaced with the word; one template per language, enum order.
const _sentenceTemplates = [
  'The {w} was there from the very beginning.',
  'El {w} estaba allí desde el principio.',
  'Le {w} était là depuis le début.',
  'Il {w} era lì fin dall’inizio.',
  'Das {w} war von Anfang an da.',
  'O {w} estava lá desde o início.',
  'De {w} was er vanaf het begin.',
  '{w} en başından beri oradaydı.',
  '{w} был там с самого начала.',
  'その{w}は最初からそこにあった。',
  '那个{w}从一开始就在那里。',
  '그 {w}은 처음부터 거기에 있었다.',
  'كان {w} هناك منذ البداية.',
];

/// `{t}` is replaced with the translation; one template per language.
const _definitionTemplates = [
  'An everyday word: {t}.',
  'Una palabra cotidiana: {t}.',
  'Un mot du quotidien : {t}.',
  'Una parola di tutti i giorni: {t}.',
  'Ein alltägliches Wort: {t}.',
  'Uma palavra do dia a dia: {t}.',
  'Een alledaags woord: {t}.',
  'Günlük bir kelime: {t}.',
  'Повседневное слово: {t}.',
  '日常的な言葉:{t}。',
  '日常词语:{t}。',
  '일상적인 단어: {t}.',
  'كلمة يومية: {t}.',
];
