import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_setup.dart';
import '../domain/reminder_plan.dart';

/// Đọc và lưu cài đặt nhắc học.
///
/// Lưu ở HAI nơi:
/// - Trên máy (`shared_preferences`): mở app là đọc được ngay, kể cả khi mất mạng.
/// - Trên Supabase (`profiles.reminder_time`): đổi điện thoại vẫn còn giờ đã chọn.
class ReminderRepository {
  ReminderRepository(this._client);

  final SupabaseClient _client;

  /// Mỗi tài khoản một khóa riêng, vì hai người có thể dùng chung một máy.
  String _key(String userId) => 'reminder_time_$userId';

  /// Trả về null nếu tài khoản này chưa từng chỉnh nhắc học trên máy này.
  /// Trả về chuỗi trống nếu người dùng đã TẮT nhắc học.
  Future<String?> readFromPhone(String userId) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    return preferences.getString(_key(userId));
  }

  /// [time] là null khi tắt nhắc học.
  Future<void> saveToPhone(String userId, ReminderTime? time) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setString(_key(userId), time?.toText() ?? '');
  }

  Future<ReminderTime?> readFromProfile(String userId) async {
    final Map<String, dynamic> row = await _client
        .from('profiles')
        .select('reminder_time')
        .eq('id', userId)
        .single();
    return ReminderTime.tryParse(row['reminder_time'] as String?);
  }

  /// [time] là null khi tắt nhắc học.
  Future<void> saveToProfile(String userId, ReminderTime? time) async {
    await _client
        .from('profiles')
        .update({'reminder_time': time?.toText()})
        .eq('id', userId);
  }

  /// Đếm số thẻ đến hạn trước thời điểm [before]. Máy chủ chỉ trả về con số, không tải cả danh sách.
  Future<int> countDueCards(String userId, {required DateTime before}) async {
    return _client
        .from('user_cards')
        .count()
        .eq('user_id', userId)
        .lt('due_at', before.toUtc().toIso8601String());
  }
}

final Provider<ReminderRepository> reminderRepositoryProvider =
    Provider<ReminderRepository>((ref) => ReminderRepository(ref.watch(supabaseClientProvider)));
