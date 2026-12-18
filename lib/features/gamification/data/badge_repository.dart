import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_setup.dart';
import '../domain/gamification.dart';

/// Một huy hiệu kèm thời điểm người dùng nhận (null = chưa nhận).
class BadgeStatus {
  const BadgeStatus({required this.badge, this.earnedAt});

  final AppBadge badge;
  final DateTime? earnedAt;

  bool get earned => earnedAt != null;
}

/// Chỗ duy nhất phần huy hiệu đọc/ghi Supabase: bảng `badges` và `user_badges`.
class BadgeRepository {
  BadgeRepository(this._client);

  final SupabaseClient _client;

  /// Mọi huy hiệu theo thứ tự, kèm những cái người dùng đã nhận.
  Future<List<BadgeStatus>> fetchBadges(String userId) async {
    final (badges, earned) = await (
      _client.from('badges').select('id, code, name, description, icon, rule').order('sort_order', ascending: true),
      _client.from('user_badges').select('badge_id, earned_at').eq('user_id', userId),
    ).wait;
    final earnedAt = {
      for (final e in earned) e['badge_id'] as String: DateTime.parse(e['earned_at'] as String),
    };
    return [
      for (final b in badges)
        BadgeStatus(badge: AppBadge.fromJson(b), earnedAt: earnedAt[b['id'] as String]),
    ];
  }

  /// Lưu các huy hiệu vừa đạt. Trả về id những cái THẬT SỰ mới được lưu: cái nào đã có (khóa user_id + badge_id)
  /// thì máy chủ bỏ qua, nên hai máy cùng xét một lúc cũng không trao trùng và không chúc mừng hai lần.
  Future<Set<String>> awardBadges(String userId, Iterable<String> badgeIds) async {
    if (badgeIds.isEmpty) return {};
    final rows = await _client
        .from('user_badges')
        .upsert(
          [for (final id in badgeIds) {'user_id': userId, 'badge_id': id}],
          onConflict: 'user_id,badge_id',
          ignoreDuplicates: true,
        )
        .select('badge_id');
    return {for (final r in rows) r['badge_id'] as String};
  }
}

final badgeRepositoryProvider =
    Provider<BadgeRepository>((ref) => BadgeRepository(ref.watch(supabaseClientProvider)));
