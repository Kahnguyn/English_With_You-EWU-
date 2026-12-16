import 'package:flutter_test/flutter_test.dart';
import 'package:nhom4_ewu/core/utils/study_day.dart';
import 'package:nhom4_ewu/features/flashcard/domain/sm2.dart';

void main() {
  setUpAll(initTimezones);

  // 10:00 in Vietnam on 16/12/2026.
  final now = DateTime.utc(2026, 12, 16, 3);
  // 00:00 Vietnam time on 16/12 + [days], as a UTC moment (Vietnam = UTC+7).
  DateTime vnMidnight(int days) => DateTime.utc(2026, 12, 15, 17).add(Duration(days: days));

  const newCard = CardSchedule();

  group('new card, each button', () {
    test('Khó: lapse, back tomorrow, ease drops', () {
      final r = scheduleReview(newCard, ReviewRating.hard, now);
      expect(r.repetitions, 0);
      expect(r.intervalDays, 1);
      expect(r.easeFactor, closeTo(2.18, 1e-9));
      expect(r.dueAt, vnMidnight(1));
    });

    test('Vừa: 1 day, ease unchanged', () {
      final r = scheduleReview(newCard, ReviewRating.medium, now);
      expect(r.repetitions, 1);
      expect(r.intervalDays, 1);
      expect(r.easeFactor, closeTo(2.5, 1e-9));
      expect(r.dueAt, vnMidnight(1));
    });

    test('Dễ: 3 days, ease +0.1', () {
      final r = scheduleReview(newCard, ReviewRating.easy, now);
      expect(r.repetitions, 1);
      expect(r.intervalDays, 3);
      expect(r.easeFactor, closeTo(2.6, 1e-9));
      expect(r.dueAt, vnMidnight(3));
    });
  });

  test('Khó many times in a row: always tomorrow, ease never below 1.3', () {
    var card = const CardSchedule(easeFactor: 2.5, intervalDays: 30, repetitions: 5);
    for (var i = 0; i < 10; i++) {
      card = scheduleReview(card, ReviewRating.hard, now);
      expect(card.intervalDays, 1);
      expect(card.repetitions, 0);
      expect(card.easeFactor, greaterThanOrEqualTo(1.3));
    }
    expect(card.easeFactor, 1.3);
  });

  test('ease at the floor stays at 1.3 and the card still moves forward on Vừa', () {
    final r = scheduleReview(const CardSchedule(easeFactor: 1.3, intervalDays: 10, repetitions: 3), ReviewRating.medium, now);
    expect(r.easeFactor, 1.3);
    expect(r.intervalDays, 13);
  });

  test('Dễ many times: interval grows every time', () {
    var card = newCard;
    final intervals = <int>[];
    for (var i = 0; i < 6; i++) {
      card = scheduleReview(card, ReviewRating.easy, now);
      intervals.add(card.intervalDays);
    }
    expect(intervals.take(3), [3, 6, 17]);
    for (var i = 1; i < intervals.length; i++) {
      expect(intervals[i], greaterThan(intervals[i - 1]));
    }
  });

  test('Vừa path follows SM-2: 1, 6, then interval × ease', () {
    var card = newCard;
    final intervals = <int>[];
    for (var i = 0; i < 4; i++) {
      card = scheduleReview(card, ReviewRating.medium, now);
      intervals.add(card.intervalDays);
    }
    expect(intervals, [1, 6, 15, 38]);
  });

  test('Khó after a long streak resets to the start', () {
    final r = scheduleReview(const CardSchedule(easeFactor: 2.6, intervalDays: 40, repetitions: 6), ReviewRating.hard, now);
    expect(r.intervalDays, 1);
    expect(r.repetitions, 0);
  });

  group('due_at follows the Vietnam study day', () {
    test('23:30 Vietnam time: due tomorrow is the next calendar day in Vietnam, not in UTC', () {
      // 16:30 UTC 16/12 = 23:30 16/12 in Vietnam.
      final r = scheduleReview(newCard, ReviewRating.medium, DateTime.utc(2026, 12, 16, 16, 30));
      expect(r.dueAt, vnMidnight(1)); // 00:00 17/12 Vietnam = 17:00 UTC 16/12
    });

    test('00:30 Vietnam time already counts as the next day', () {
      // 17:30 UTC 16/12 = 00:30 17/12 in Vietnam.
      final r = scheduleReview(newCard, ReviewRating.medium, DateTime.utc(2026, 12, 16, 17, 30));
      expect(r.dueAt, vnMidnight(2)); // 00:00 18/12 Vietnam
    });

    test('end of study day is next midnight in Vietnam', () {
      expect(endOfStudyDay(now), vnMidnight(1));
    });
  });

  test('mastered from 21 days', () {
    expect(isMastered(20), isFalse);
    expect(isMastered(21), isTrue);
  });
}
