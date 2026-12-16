import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_setup.dart';
import '../domain/sm2.dart';

/// Id used for the virtual deck "Thẻ của tôi": the user's own words (owner_id = user, deck_id null).
const myCardsDeckId = 'mine';

const _wordColumns = 'id, deck_id, term, part_of_speech, phonetic, meaning_vi, example_en';

/// A row of `public.words`.
class Word {
  const Word({
    required this.id,
    required this.term,
    this.deckId,
    this.partOfSpeech,
    this.phonetic,
    this.meaningVi,
    this.exampleEn,
  });

  factory Word.fromJson(Map<String, dynamic> json) => Word(
        id: json['id'] as String,
        deckId: json['deck_id'] as String?,
        term: json['term'] as String,
        partOfSpeech: json['part_of_speech'] as String?,
        phonetic: json['phonetic'] as String?,
        meaningVi: json['meaning_vi'] as String?,
        exampleEn: json['example_en'] as String?,
      );

  final String id;
  final String? deckId;
  final String term;
  final String? partOfSpeech;
  final String? phonetic;
  final String? meaningVi;
  final String? exampleEn;
}

/// A deck in the list, with the signed-in user's progress on it.
class DeckSummary {
  const DeckSummary({
    required this.id,
    required this.title,
    this.description,
    this.level,
    required this.wordCount,
    required this.cardCount,
    required this.dueCount,
  });

  final String id;
  final String title;
  final String? description;
  final String? level;
  final int wordCount;

  /// Words of this deck the user has started (rows in user_cards).
  final int cardCount;

  /// Cards due before the end of today's study day, new cards included.
  final int dueCount;

  bool get isMine => id == myCardsDeckId;
  bool get started => cardCount > 0;

  /// Words added to the deck after the user started it.
  bool get hasUnstartedWords => cardCount < wordCount;
}

/// A user_cards row with its word, ready to review.
class ReviewCard {
  const ReviewCard({required this.id, required this.schedule, required this.isNew, required this.word});

  factory ReviewCard.fromJson(Map<String, dynamic> json) => ReviewCard(
        id: json['id'] as String,
        schedule: CardSchedule(
          easeFactor: (json['ease_factor'] as num).toDouble(),
          intervalDays: json['interval_days'] as int,
          repetitions: json['repetitions'] as int,
          dueAt: DateTime.parse(json['due_at'] as String),
        ),
        isNew: json['last_reviewed_at'] == null,
        word: Word.fromJson(json['words'] as Map<String, dynamic>),
      );

  final String id;
  final CardSchedule schedule;
  final bool isNew;
  final Word word;
}

/// Today's session: cards already in review first, then at most [newLimit] new cards.
List<ReviewCard> buildReviewQueue(List<ReviewCard> due, {required int newLimit}) => [
      ...due.where((c) => !c.isNew),
      ...due.where((c) => c.isNew).take(newLimit < 0 ? 0 : newLimit),
    ];

/// Số thẻ cần ôn hôm nay, dùng chung cho tab Từ vựng và Hôm nay để hai nơi cùng một con số.
int totalDue(List<DeckSummary> decks) => decks.fold(0, (sum, d) => sum + d.dueCount);

/// Error text for the flashcard screens.
String flashcardErrorMessage(Object error) {
  if (error is PostgrestException) {
    if (error.code == '23505') return 'Bạn đã có thẻ cho từ này rồi.';
    return 'Máy chủ báo lỗi, thử lại sau.';
  }
  return 'Không kết nối được. Kiểm tra mạng rồi thử lại.';
}

class FlashcardRepository {
  FlashcardRepository(this._client);

  final SupabaseClient _client;

  Future<List<DeckSummary>> fetchDecks(String userId, {required DateTime dueBefore}) async {
    final (decks, myWords, cards) = await (
      _client.from('decks').select('id, title, description, level, words(count)').isFilter('owner_id', null).order('sort_order'),
      _client.from('words').select('id').eq('owner_id', userId).isFilter('deck_id', null),
      // shortcut: loads every card of the user (~60 in the demo); switch to an SQL view with counts past a few thousand.
      _client.from('user_cards').select('due_at, words!inner(deck_id)').eq('user_id', userId),
    ).wait;

    final started = <String, int>{};
    final due = <String, int>{};
    for (final card in cards) {
      final deck = (card['words'] as Map)['deck_id'] as String? ?? myCardsDeckId;
      started[deck] = (started[deck] ?? 0) + 1;
      if (DateTime.parse(card['due_at'] as String).isBefore(dueBefore)) due[deck] = (due[deck] ?? 0) + 1;
    }

    return [
      DeckSummary(
        id: myCardsDeckId,
        title: 'Thẻ của tôi',
        description: 'Thẻ bạn tự tạo',
        wordCount: myWords.length,
        cardCount: started[myCardsDeckId] ?? 0,
        dueCount: due[myCardsDeckId] ?? 0,
      ),
      for (final d in decks)
        DeckSummary(
          id: d['id'] as String,
          title: d['title'] as String,
          description: d['description'] as String?,
          level: d['level'] as String?,
          wordCount: ((d['words'] as List).firstOrNull as Map?)?['count'] as int? ?? 0,
          cardCount: started[d['id']] ?? 0,
          dueCount: due[d['id']] ?? 0,
        ),
    ];
  }

  /// Adds a card for every word of the deck not started yet; never duplicates. Returns how many were added.
  Future<int> startDeck(String deckId) async =>
      await _client.rpc<int>('start_deck', params: {'p_deck_id': deckId});

  /// Cards due before [dueBefore], oldest first. [deckId]: null = all decks, [myCardsDeckId] = own cards.
  Future<List<ReviewCard>> fetchDueCards(String userId, {required DateTime dueBefore, String? deckId}) async {
    var query = _client
        .from('user_cards')
        .select('id, ease_factor, interval_days, repetitions, due_at, last_reviewed_at, words!inner($_wordColumns)')
        .eq('user_id', userId)
        .lt('due_at', dueBefore.toUtc().toIso8601String());
    if (deckId == myCardsDeckId) {
      query = query.isFilter('words.deck_id', null);
    } else if (deckId != null) {
      query = query.eq('words.deck_id', deckId);
    }
    final rows = await query.order('due_at');
    return rows.map(ReviewCard.fromJson).toList();
  }

  /// New cards first reviewed since [since]. A card's interval is 0 only before its first review
  /// (Khó sets 1), so `interval_before_days = 0` marks exactly those first reviews.
  Future<int> countNewCardsStartedSince(String userId, DateTime since) async {
    final rows = await _client
        .from('review_logs')
        .select('id')
        .eq('user_id', userId)
        .eq('interval_before_days', 0)
        .gte('reviewed_at', since.toUtc().toIso8601String());
    return rows.length;
  }

  /// Saves one review (card, log, daily stats) in a single transaction on the server.
  Future<void> recordReview({
    required String cardId,
    required ReviewRating rating,
    required CardSchedule next,
    required int durationMs,
  }) =>
      _client.rpc<void>('record_review', params: {
        'p_card_id': cardId,
        'p_rating': rating.quality,
        'p_ease_factor': next.easeFactor,
        'p_interval_days': next.intervalDays,
        'p_repetitions': next.repetitions,
        'p_due_at': next.dueAt!.toUtc().toIso8601String(),
        'p_duration_ms': durationMs,
      });

  Future<List<Word>> fetchMyWords(String userId) async {
    final rows = await _client
        .from('words')
        .select(_wordColumns)
        .eq('owner_id', userId)
        .isFilter('deck_id', null)
        .order('created_at', ascending: false);
    return rows.map(Word.fromJson).toList();
  }

  /// A database trigger also creates the user_cards row, so the new word shows up in today's reviews.
  Future<void> addWord(String userId, Map<String, String?> fields) =>
      _client.from('words').insert({...fields, 'owner_id': userId, 'source': 'user'});

  Future<void> updateWord(String wordId, Map<String, String?> fields) =>
      _client.from('words').update(fields).eq('id', wordId);

  /// Also deletes the card and its review history (on delete cascade).
  Future<void> deleteWord(String wordId) => _client.from('words').delete().eq('id', wordId);
}

final flashcardRepositoryProvider =
    Provider<FlashcardRepository>((ref) => FlashcardRepository(ref.watch(supabaseClientProvider)));
