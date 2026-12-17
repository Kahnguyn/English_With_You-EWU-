import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/grammar/data/grammar_repository.dart';
import 'package:nhom4_ewu/features/progress/data/dashboard_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Hàm order() của gói Supabase cho Dart mặc định xếp GIẢM dần, ngược với SQL.
// Quên ghi `ascending: true` thì bài học hiện từ bài cuối lên bài đầu.
// Test này xem địa chỉ mà app thật sự gửi đi.

void main() {
  test('danh sách bộ từ, thẻ ôn, bài ngữ pháp, câu hỏi và ngày học đều xếp tăng dần', () async {
    // Ghi lại phần "order=..." của mọi yêu cầu, và luôn trả về danh sách rỗng.
    final List<String> orders = [];
    final MockClient fakeServer = MockClient((http.Request request) async {
      final String? order = request.url.queryParameters['order'];
      if (order != null) {
        orders.add(order);
      }
      return http.Response('[]', 200, headers: {'content-type': 'application/json'}, request: request);
    });
    final SupabaseClient client = SupabaseClient('http://may-chu-gia', 'khoa-gia', httpClient: fakeServer);
    final DateTime now = DateTime.utc(2026, 12, 16);

    await FlashcardRepository(client).fetchDecks('u1', dueBefore: now, remainingNewCards: 10);
    await FlashcardRepository(client).fetchDueCards('u1', dueBefore: now);
    await GrammarRepository(client).fetchLessons('u1');
    await GrammarRepository(client).fetchExercises('l1');
    await DashboardRepository(client).fetchDailyStats('u1');

    expect(orders, [
      'sort_order.asc.nullslast',
      'due_at.asc.nullslast',
      'sort_order.asc.nullslast',
      'sort_order.asc.nullslast',
      'stat_date.asc.nullslast',
    ]);
    await client.dispose();
  });
}
