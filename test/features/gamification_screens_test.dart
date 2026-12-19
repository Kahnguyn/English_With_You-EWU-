import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/features/account/data/profile_repository.dart';
import 'package:nhom4_ewu/features/account/providers/profile_provider.dart';
import 'package:nhom4_ewu/features/gamification/data/badge_repository.dart';
import 'package:nhom4_ewu/features/gamification/domain/gamification.dart';
import 'package:nhom4_ewu/features/gamification/presentation/badge_widgets.dart';
import 'package:nhom4_ewu/features/gamification/providers/badge_providers.dart';
import 'package:nhom4_ewu/features/progress/domain/streak.dart';
import 'package:nhom4_ewu/features/progress/presentation/progress_screen.dart';
import 'package:nhom4_ewu/features/progress/providers/dashboard_providers.dart';

final _today = DateTime.utc(2026, 12, 16);

AppBadge _badge(String code, String name) =>
    AppBadge(id: 'id-$code', code: code, name: name, description: 'Mô tả $name', icon: 'flag', rule: const {});

final _badges = [
  BadgeStatus(badge: _badge('first_review', 'Bước đầu tiên'), earnedAt: _today),
  BadgeStatus(badge: _badge('streak_3', 'Lửa nhỏ'), earnedAt: _today),
  BadgeStatus(badge: _badge('streak_7', 'Lửa bền bỉ')),
  BadgeStatus(badge: _badge('mastered_50', 'Kho từ 50')),
  BadgeStatus(badge: _badge('mastered_100', 'Kho từ 100')),
  BadgeStatus(badge: _badge('grammar_3', 'Nắm chắc ngữ pháp')),
];

Future<void> _pumpProgress(WidgetTester tester, {required Future<List<BadgeStatus>> Function() badges}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      profileProvider.overrideWith((ref) => const Profile(id: 'u1', displayName: 'An', role: 'learner')),
      dashboardProvider.overrideWith((ref) async => Dashboard(
            stats: [
              DailyStat(day: _today.subtract(const Duration(days: 1)), cardsReviewed: 8, xp: 80),
              DailyStat(day: _today, cardsReviewed: 3, exercisesDone: 2, xp: 70),
            ],
            masteredCount: 6,
            today: _today,
          )),
      badgesProvider.overrideWith((ref) => badges()),
    ],
    child: const MaterialApp(home: ProgressScreen()),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Tiến độ: tổng XP, XP hôm nay và lưới 6 huy hiệu vừa màn 360 px', (tester) async {
    await _pumpProgress(tester, badges: () async => _badges);
    expect(find.text('150 XP'), findsOneWidget);
    expect(find.text('70 XP'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Nắm chắc ngữ pháp'), 200);
    expect(find.text('Huy hiệu (2/6)'), findsOneWidget);
    // Đã nhận sáng màu, chưa nhận mờ.
    Opacity opacityOf(String name) =>
        tester.widget<Opacity>(find.ancestor(of: find.text(name), matching: find.byType(Opacity)).first);
    expect(opacityOf('Bước đầu tiên').opacity, 1);
    expect(opacityOf('Kho từ 100').opacity, lessThan(1));
  });

  testWidgets('Tiến độ: chạm huy hiệu chưa nhận thì xem điều kiện', (tester) async {
    await _pumpProgress(tester, badges: () async => _badges);
    await tester.scrollUntilVisible(find.text('Kho từ 50'), 200);
    await tester.ensureVisible(find.text('Kho từ 50'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kho từ 50'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mô tả Kho từ 50'), findsOneWidget);
    expect(find.textContaining('Chưa nhận.'), findsOneWidget);
  });

  testWidgets('Tiến độ: lỗi tải huy hiệu không che số liệu, có nút Thử lại', (tester) async {
    await _pumpProgress(tester, badges: () async => throw Exception('offline'));
    expect(find.text('150 XP'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Chưa tải được huy hiệu.'), 200);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('Hộp thoại chúc mừng liệt kê huy hiệu mới', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: NewBadgesDialog(badges: [_badge('first_review', 'Bước đầu tiên'), _badge('streak_3', 'Lửa nhỏ')]),
    ));
    expect(find.text('Chúc mừng! Bạn nhận 2 huy hiệu mới'), findsOneWidget);
    expect(find.text('Bước đầu tiên'), findsOneWidget);
    expect(find.text('Lửa nhỏ'), findsOneWidget);
    expect(find.text('Tuyệt!'), findsOneWidget);
  });
}
