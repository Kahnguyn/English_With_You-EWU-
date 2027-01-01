import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_setup.dart';
import '../../../core/utils/server_error.dart';
import '../../gamification/domain/gamification.dart';
import '../domain/sm2.dart';
import '../domain/term.dart';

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

/// Một bộ từ trong danh sách, kèm tiến độ của người đang đăng nhập.
class DeckSummary {
  const DeckSummary({
    required this.id,
    required this.title,
    this.description,
    this.level,
    required this.wordCount,
    required this.cardCount,
    required this.dueCount,
    this.newDueCount = 0,
    this.remainingNewCards = newCardsPerDay,
  });

  final String id;
  final String title;
  final String? description;
  final String? level;

  /// Số từ có trong bộ.
  final int wordCount;

  /// Số từ người dùng đã bắt đầu học (đã có dòng trong bảng user_cards).
  final int cardCount;

  /// Tất cả thẻ đến hạn trước khi hết ngày hôm nay, TÍNH CẢ thẻ mới.
  final int dueCount;

  /// Trong [dueCount] thẻ đó, có bao nhiêu thẻ mới (chưa ôn lần nào).
  final int newDueCount;

  /// Hôm nay còn được học thêm bao nhiêu thẻ mới. Số này dùng chung cho mọi bộ từ.
  final int remainingNewCards;

  bool get isMine => id == myCardsDeckId;
  bool get started => cardCount > 0;

  /// Bộ từ còn từ mà người dùng chưa bắt đầu học.
  bool get hasUnstartedWords => cardCount < wordCount;

  /// Số thẻ đã từng ôn và hôm nay phải ôn lại.
  int get oldDueCount => dueCount - newDueCount;

  /// Số thẻ THẬT SỰ được ôn hôm nay nếu bấm ôn bộ này.
  ///
  /// Ví dụ: vừa bấm "Học bộ này" với bộ 20 từ. Cả 20 thẻ đều mới và đều đến hạn,
  /// nhưng mỗi ngày chỉ học 10 thẻ mới, nên phải hiện 10 chứ không phải 20.
  int get dueToday {
    return oldDueCount + limitNewCards(newDueCount, remainingNewCards);
  }
}

/// Số thẻ mới được học: không nhiều hơn số thẻ mới đang có, cũng không nhiều hơn số còn được phép.
int limitNewCards(int newCards, int remainingNewCards) {
  // Đã học đủ (hoặc quá) số thẻ mới hôm nay.
  if (remainingNewCards <= 0) {
    return 0;
  }
  if (newCards > remainingNewCards) {
    return remainingNewCards;
  }
  return newCards;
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

/// Tổng số thẻ cần ôn hôm nay của mọi bộ. Tab Từ vựng và tab Hôm nay cùng dùng hàm này
/// để hai nơi luôn hiện cùng một con số, và bằng đúng số thẻ trong màn hình ôn.
///
/// Không được cộng `dueToday` của từng bộ: giới hạn 10 thẻ mới là chung cho TẤT CẢ các bộ.
/// Có 2 bộ mới, mỗi bộ 20 thẻ, thì hôm nay vẫn chỉ học 10 thẻ mới chứ không phải 20.
int totalDue(List<DeckSummary> decks) {
  if (decks.isEmpty) {
    return 0;
  }

  int totalOldCards = 0;
  int totalNewCards = 0;
  for (final DeckSummary deck in decks) {
    totalOldCards = totalOldCards + deck.oldDueCount;
    totalNewCards = totalNewCards + deck.newDueCount;
  }

  // Bộ nào cũng giữ cùng một giá trị remainingNewCards nên lấy của bộ đầu tiên.
  final int remainingNewCards = decks.first.remainingNewCards;
  return totalOldCards + limitNewCards(totalNewCards, remainingNewCards);
}

/// Câu báo khi thêm một từ đã có thẻ.
const String duplicateCardMessage = 'Bạn đã có thẻ cho từ này rồi.';

/// Error text for the flashcard screens.
String flashcardErrorMessage(Object error) {
  if (error is PostgrestException) {
    if (error.code == '23505') return duplicateCardMessage;
    return 'Máy chủ báo lỗi, thử lại sau.';
  }
  if (isServerError(error)) return 'Máy chủ báo lỗi, thử lại sau.';
  return 'Không kết nối được. Kiểm tra mạng rồi thử lại.';
}

class FlashcardRepository {
  FlashcardRepository(this._client);

  final SupabaseClient _client;

  /// Tải danh sách bộ từ kèm số từ và số thẻ đến hạn.
  ///
  /// [dueBefore] là lúc hết ngày hôm nay. [remainingNewCards] là số thẻ mới còn được học hôm nay.
  Future<List<DeckSummary>> fetchDecks(
    String userId, {
    required DateTime dueBefore,
    required int remainingNewCards,
  }) async {
    // Gửi 3 yêu cầu CÙNG LÚC rồi chờ cả ba, nhanh hơn gửi lần lượt từng cái.
    final (decks, myWords, cards) = await (
      _client
          .from('decks')
          .select('id, title, description, level, words(count)')
          .isFilter('owner_id', null)
          .order('sort_order', ascending: true),
      _client.from('words').select('id').eq('owner_id', userId).isFilter('deck_id', null),
      // shortcut: tải mọi thẻ của người dùng (demo khoảng 60 thẻ); quá 1000 thẻ thì phải đếm bằng view SQL,
      // vì Supabase chỉ trả về tối đa 1000 dòng mỗi lần.
      _client.from('user_cards').select('due_at, last_reviewed_at, words!inner(deck_id)').eq('user_id', userId),
    ).wait;

    // Ba "bảng đếm" theo id của bộ từ. Ví dụ: startedCounts['bộ A'] = 20.
    final Map<String, int> startedCounts = {};
    final Map<String, int> dueCounts = {};
    final Map<String, int> newDueCounts = {};

    for (final Map<String, dynamic> card in cards) {
      // Thẻ không thuộc bộ nào là thẻ tự tạo, tính vào bộ "Thẻ của tôi".
      final Map<String, dynamic> word = card['words'] as Map<String, dynamic>;
      final String deckId = word['deck_id'] as String? ?? myCardsDeckId;

      startedCounts[deckId] = (startedCounts[deckId] ?? 0) + 1;

      final DateTime dueAt = DateTime.parse(card['due_at'] as String);
      if (dueAt.isBefore(dueBefore)) {
        dueCounts[deckId] = (dueCounts[deckId] ?? 0) + 1;

        // Chưa có ngày ôn gần nhất nghĩa là chưa ôn lần nào, tức là thẻ mới.
        if (card['last_reviewed_at'] == null) {
          newDueCounts[deckId] = (newDueCounts[deckId] ?? 0) + 1;
        }
      }
    }

    final List<DeckSummary> result = [];

    // Bộ "Thẻ của tôi" luôn đứng đầu danh sách.
    result.add(
      DeckSummary(
        id: myCardsDeckId,
        title: 'Thẻ của tôi',
        description: 'Thẻ bạn tự tạo',
        wordCount: myWords.length,
        cardCount: startedCounts[myCardsDeckId] ?? 0,
        dueCount: dueCounts[myCardsDeckId] ?? 0,
        newDueCount: newDueCounts[myCardsDeckId] ?? 0,
        remainingNewCards: remainingNewCards,
      ),
    );

    for (final Map<String, dynamic> deck in decks) {
      final String deckId = deck['id'] as String;

      // words(count) trả về dạng [{count: 20}]; bộ rỗng thì có thể là danh sách rỗng.
      int wordCount = 0;
      final List<dynamic> countRows = deck['words'] as List<dynamic>;
      if (countRows.isNotEmpty) {
        final Map<String, dynamic> firstRow = countRows.first as Map<String, dynamic>;
        wordCount = firstRow['count'] as int? ?? 0;
      }

      result.add(
        DeckSummary(
          id: deckId,
          title: deck['title'] as String,
          description: deck['description'] as String?,
          level: deck['level'] as String?,
          wordCount: wordCount,
          cardCount: startedCounts[deckId] ?? 0,
          dueCount: dueCounts[deckId] ?? 0,
          newDueCount: newDueCounts[deckId] ?? 0,
          remainingNewCards: remainingNewCards,
        ),
      );
    }

    return result;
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
    final rows = await query.order('due_at', ascending: true);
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

  /// Saves one review (card, log, daily stats and its XP) in a single transaction on the server.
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
        'p_xp': xpForReview(),
      });

  /// Hỏi máy chủ: lượt ôn vừa rồi đã được lưu chưa?
  ///
  /// [dueAt] là ngày ôn kế tiếp mà app đã gửi đi trong lần lưu đó.
  /// Nếu thẻ trên máy chủ đang mang đúng ngày này thì nghĩa là lần lưu đó đã thành công.
  Future<bool> wasReviewSaved({required String cardId, required DateTime dueAt}) async {
    final Map<String, dynamic> row = await _client
        .from('user_cards')
        .select('due_at')
        .eq('id', cardId)
        .single();
    final DateTime dueAtOnServer = DateTime.parse(row['due_at'] as String);
    return dueAtOnServer.isAtSameMomentAs(dueAt);
  }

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
  /// [source]: 'user' = form "Thêm thẻ", 'reading' = chạm từ trong bài đọc (Phase 8.2).
  Future<void> addWord(String userId, Map<String, String?> fields, {String source = 'user'}) =>
      _client.from('words').insert({...fields, 'owner_id': userId, 'source': source});

  /// Từ người dùng ĐÃ CÓ trong flashcard, đã chuẩn hóa bằng [normalizeTerm]: từ trong "Thẻ của tôi" và từ của bộ chung đã bắt đầu học.
  /// Từ của bộ chung chưa học không tính. Dùng để báo "Đã có trong flashcard" và tô từ trong bài đọc.
  Future<Set<String>> fetchKnownTerms(String userId) async {
    // Từ tự tạo luôn có thẻ (trigger enroll_own_word), nên đọc user_cards là đủ cả hai loại.
    // shortcut: như fetchDecks, quá 1000 thẻ thì phải phân trang.
    final List<Map<String, dynamic>> rows =
        await _client.from('user_cards').select('words!inner(term)').eq('user_id', userId);
    final Set<String> terms = {};
    for (final Map<String, dynamic> row in rows) {
      final Map<String, dynamic> word = row['words'] as Map<String, dynamic>;
      final String term = word['term'] as String;
      // Thẻ tạo từ trước có thể chưa chuẩn hóa ("Habit."), nên chuẩn hóa lại ở đây thì mới so trùng đúng.
      terms.add(normalizeTerm(term) ?? term.trim().toLowerCase());
    }
    return terms;
  }

  Future<void> updateWord(String wordId, Map<String, String?> fields) =>
      _client.from('words').update(fields).eq('id', wordId);

  /// Also deletes the card and its review history (on delete cascade).
  Future<void> deleteWord(String wordId) => _client.from('words').delete().eq('id', wordId);
}

final flashcardRepositoryProvider =
    Provider<FlashcardRepository>((ref) => FlashcardRepository(ref.watch(supabaseClientProvider)));
