import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_setup.dart';
import '../../flashcard/domain/sm2.dart';
import '../domain/streak.dart';

/// Chỗ duy nhất dashboard đọc Supabase: bảng `daily_stats`, số từ đã thuộc và số lần ôn.
class DashboardRepository {
  DashboardRepository(this._client);

  final SupabaseClient _client;

  /// Mọi ngày học của người dùng, cũ → mới.
  // shortcut: tải hết lịch sử (1 dòng/ngày, ~365 dòng/năm) vì streak dài nhất và tổng thời gian cần cả lịch sử;
  // khi quá vài nghìn dòng thì chuyển phần cộng dồn sang một view/hàm SQL.
  Future<List<DailyStat>> fetchDailyStats(String userId) async {
    final rows = await _client
        .from('daily_stats')
        .select('stat_date, cards_reviewed, exercises_done, study_ms, xp')
        .eq('user_id', userId)
        .order('stat_date', ascending: true);
    return [
      for (final r in rows)
        DailyStat(
          day: _date(r['stat_date'] as String),
          cardsReviewed: r['cards_reviewed'] as int,
          exercisesDone: r['exercises_done'] as int,
          studyMs: (r['study_ms'] as num).toInt(),
          xp: (r['xp'] as num?)?.toInt() ?? 0,
        ),
    ];
  }

  /// Đếm trên máy chủ, cùng điều kiện với isMastered(): interval_days >= masteredIntervalDays.
  Future<int> countMastered(String userId) =>
      _client.from('user_cards').count().eq('user_id', userId).gte('interval_days', masteredIntervalDays);

  /// Tổng số lần ôn thẻ từ trước tới nay (huy hiệu "Bước đầu tiên"); đếm trên máy chủ.
  Future<int> countReviews(String userId) => _client.from('review_logs').count().eq('user_id', userId);

  /// "2026-12-16" → DateTime.utc(2026, 12, 16), cùng dạng với studyDay(). DateTime.parse sẽ cho giờ máy.
  static DateTime _date(String value) {
    final d = DateTime.parse(value);
    return DateTime.utc(d.year, d.month, d.day);
  }
}

final dashboardRepositoryProvider =
    Provider<DashboardRepository>((ref) => DashboardRepository(ref.watch(supabaseClientProvider)));
