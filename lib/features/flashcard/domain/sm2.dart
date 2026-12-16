import 'dart:math';

import '../../../core/utils/study_day.dart';

/// The 3 review buttons and their SM-2 quality (0–5), stored in `review_logs.rating`.
/// Hard counts as a lapse (quality < 3): the card starts over and comes back tomorrow.
enum ReviewRating {
  hard(2, 'Khó'),
  medium(4, 'Vừa'),
  easy(5, 'Dễ');

  const ReviewRating(this.quality, this.label);

  final int quality;
  final String label;
}

/// Most new cards a learner starts per study day.
const newCardsPerDay = 10;

/// A card counts as "mastered" from this interval on. Dashboard, badges and reports all use [isMastered].
const masteredIntervalDays = 21;

bool isMastered(int intervalDays) => intervalDays >= masteredIntervalDays;

/// Time spent on one card is capped so a card left open does not inflate study time.
const maxReviewDurationMs = 60000;

/// First successful review of a new card: Easy jumps further than plain SM-2's 1 day (team decision).
const firstIntervalEasyDays = 3;

/// SM-2 state of a card, the columns of `user_cards` the algorithm reads and writes.
class CardSchedule {
  const CardSchedule({
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.repetitions = 0,
    this.dueAt,
  });

  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final DateTime? dueAt;
}

/// SM-2: the new schedule of [card] after the learner pressed [rating] at [now].
/// due_at is 00:00 (in [timezone]) of the study day the card comes back, so it is due all of that day.
CardSchedule scheduleReview(
  CardSchedule card,
  ReviewRating rating,
  DateTime now, {
  String timezone = defaultTimezone,
}) {
  final q = rating.quality;
  final ease = max(1.3, card.easeFactor + 0.1 - (5 - q) * (0.08 + (5 - q) * 0.02));

  final int repetitions;
  final int interval;
  if (q < 3) {
    repetitions = 0;
    interval = 1;
  } else {
    repetitions = card.repetitions + 1;
    interval = switch (repetitions) {
      1 => rating == ReviewRating.easy ? firstIntervalEasyDays : 1,
      2 => 6,
      // max(): a success never shortens the gap, even for odd stored data.
      _ => max(card.intervalDays + 1, (card.intervalDays * ease).round()),
    };
  }

  final dueDay = studyDay(now, timezone).add(Duration(days: interval));
  return CardSchedule(
    easeFactor: ease,
    intervalDays: interval,
    repetitions: repetitions,
    dueAt: startOfStudyDay(dueDay, timezone),
  );
}
