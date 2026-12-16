import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/features/account/data/profile_repository.dart';
import 'package:nhom4_ewu/features/account/providers/profile_provider.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/flashcard/providers/flashcard_providers.dart';
import 'package:nhom4_ewu/features/grammar/data/grammar_repository.dart';
import 'package:nhom4_ewu/features/grammar/providers/grammar_providers.dart';
import 'package:nhom4_ewu/features/progress/domain/streak.dart';
import 'package:nhom4_ewu/features/progress/presentation/progress_screen.dart';
import 'package:nhom4_ewu/features/progress/providers/dashboard_providers.dart';
import 'package:nhom4_ewu/features/today/presentation/today_screen.dart';

final _today = DateTime.utc(2026, 12, 16);

// Giống dữ liệu demo: học 5 ngày liền tới hôm qua, nghỉ 1 ngày trước đó, hôm nay chưa học.
final _demo = Dashboard(
  stats: [
    for (final i in [1, 2, 3, 4, 5, 7, 8])
      DailyStat(day: _today.subtract(Duration(days: i)), cardsReviewed: 8 + i, studyMs: (5 + i) * 60000),
  ],
  masteredCount: 6,
  today: _today,
);

/// Dựng [screen] trên màn hình 360 × 740 (điện thoại nhỏ); tràn chỗ sẽ làm test lỗi.
Future<void> _pump(WidgetTester tester, Widget screen, {required Future<Dashboard> Function() dashboard}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      dashboardProvider.overrideWith((ref) => dashboard()),
      profileProvider.overrideWith((ref) => const Profile(id: 'u1', displayName: 'An', role: 'learner')),
      decksProvider.overrideWith((ref) => const [
        DeckSummary(id: 'd1', title: 'Daily Life', wordCount: 20, cardCount: 14, dueCount: 10),
      ]),
      grammarLessonsProvider.overrideWith((ref) => const [
        GrammarLesson(id: 'l1', title: 'Present Simple – Hiện tại đơn', content: '', exerciseCount: 8, doneCount: 8),
        GrammarLesson(id: 'l2', title: 'Past Simple – Quá khứ đơn', content: '', exerciseCount: 8, doneCount: 3, correctCount: 2),
      ]),
    ],
    child: MaterialApp(home: screen),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Hôm nay: lời chào, streak giữ từ hôm qua, số thẻ cần ôn, nút Bắt đầu học', (tester) async {
    await _pump(tester, const TodayScreen(), dashboard: () async => _demo);
    expect(find.text('Xin chào, An!'), findsOneWidget);
    expect(find.text('5 ngày liên tiếp'), findsOneWidget);
    expect(find.text('Học hôm nay để giữ chuỗi ngày học.'), findsOneWidget);
    expect(find.text('10 thẻ cần ôn hôm nay'), findsOneWidget);
    expect(find.text('Bắt đầu học'), findsOneWidget);
    // Bài 1 đã làm hết nên gợi ý bài 2, kèm tiến độ.
    expect(find.text('Bài ngữ pháp hôm nay'), findsOneWidget);
    expect(find.text('Past Simple – Quá khứ đơn'), findsOneWidget);
    expect(find.text('Đã làm 3/8 câu · đúng 2'), findsOneWidget);
  });

  testWidgets('Hôm nay: người mới thấy streak 0', (tester) async {
    await _pump(tester, const TodayScreen(),
        dashboard: () async => Dashboard(stats: const [], masteredCount: 0, today: _today));
    expect(find.text('0 ngày liên tiếp'), findsOneWidget);
    expect(find.text('Học hôm nay để bắt đầu chuỗi ngày học.'), findsOneWidget);
  });

  testWidgets('Tiến độ: 4 ô số liệu và biểu đồ vừa màn hình 360 px', (tester) async {
    await _pump(tester, const ProgressScreen(), dashboard: () async => _demo);
    // Hiện tại = dài nhất = 5 (1–5 ngày trước); chuỗi 7–8 ngày trước chỉ dài 2.
    expect(find.text('5 ngày'), findsNWidgets(2));
    expect(find.text('6 từ'), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);
    expect(find.text('Nay'), findsOneWidget);
    expect(find.text('Hôm nay: 0 lượt · 0 giây'), findsOneWidget);
  });

  testWidgets('Tiến độ: người mới chưa học thấy trạng thái trống', (tester) async {
    await _pump(tester, const ProgressScreen(),
        dashboard: () async => Dashboard(stats: const [], masteredCount: 0, today: _today));
    expect(find.textContaining('Bạn chưa học buổi nào'), findsOneWidget);
  });

  testWidgets('Tiến độ: mất mạng thì báo lỗi và có nút Thử lại', (tester) async {
    await _pump(tester, const ProgressScreen(), dashboard: () async => throw Exception('offline'));
    expect(find.textContaining('Kiểm tra kết nối mạng'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });
}
