import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/app.dart';
import 'package:nhom4_ewu/core/router/app_router.dart';
import 'package:nhom4_ewu/core/utils/study_day.dart';
import 'package:nhom4_ewu/features/account/data/profile_repository.dart';
import 'package:nhom4_ewu/features/account/providers/profile_provider.dart';
import 'package:nhom4_ewu/features/auth/providers/auth_providers.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/flashcard/providers/flashcard_providers.dart';
import 'package:nhom4_ewu/features/grammar/data/grammar_repository.dart';
import 'package:nhom4_ewu/features/grammar/providers/grammar_providers.dart';
import 'package:nhom4_ewu/features/progress/domain/streak.dart';
import 'package:nhom4_ewu/features/progress/providers/dashboard_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FixedSession extends SessionNotifier {
  _FixedSession(this._session);
  final Session? _session;
  @override
  Session? build() => _session;
}

Session _session() => Session(
      accessToken: 'test',
      tokenType: 'bearer',
      user: const User(id: 'u1', appMetadata: {}, userMetadata: {}, aud: 'authenticated', createdAt: ''),
    );

/// Pumps the app with a fake session (or none) and a profile with [role]; no Supabase needed.
Future<ProviderContainer> _pumpApp(WidgetTester tester, {required bool signedIn, String role = 'learner'}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sessionProvider.overrideWith(() => _FixedSession(signedIn ? _session() : null)),
      profileProvider.overrideWith((ref) => signedIn ? Profile(id: 'u1', displayName: 'An', role: role) : null),
      decksProvider.overrideWith((ref) => const [
        DeckSummary(id: myCardsDeckId, title: 'Thẻ của tôi', wordCount: 0, cardCount: 0, dueCount: 0),
        DeckSummary(id: 'd1', title: 'Daily Life', wordCount: 20, cardCount: 20, dueCount: 4),
      ]),
      grammarLessonsProvider.overrideWith((ref) => const [
        GrammarLesson(id: 'l1', title: 'Present Simple – Hiện tại đơn', content: '', exerciseCount: 8, doneCount: 8),
        GrammarLesson(id: 'l2', title: 'Past Simple – Quá khứ đơn', content: '', exerciseCount: 8, doneCount: 3, correctCount: 2),
      ]),
      dashboardProvider.overrideWith((ref) => Dashboard(
            stats: [DailyStat(day: DateTime.utc(2026, 12, 15), cardsReviewed: 5, studyMs: 60000)],
            masteredCount: 2,
            today: DateTime.utc(2026, 12, 16),
          )),
    ],
    child: const EwuApp(),
  ));
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(EwuApp)));
}

String _location(ProviderContainer c) => c.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

void main() {
  testWidgets('signed out: opens on the login screen, tabs are not reachable', (tester) async {
    final c = await _pumpApp(tester, signedIn: false);
    expect(_location(c), '/login');

    c.read(routerProvider).go('/progress');
    await tester.pumpAndSettle();
    expect(_location(c), '/login');
  });

  testWidgets('unknown path: Vietnamese "not found" page with a way back', (tester) async {
    final c = await _pumpApp(tester, signedIn: true);
    c.read(routerProvider).go('/khong-co');
    await tester.pumpAndSettle();
    expect(find.text('Không tìm thấy trang'), findsOneWidget);

    await tester.tap(find.text('Về trang Hôm nay'));
    await tester.pumpAndSettle();
    expect(_location(c), '/today');
  });

  testWidgets('signed in: opens on Hôm nay and switches between the 5 tabs', (tester) async {
    await _pumpApp(tester, signedIn: true);

    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Xin chào, An!'), findsOneWidget);

    // Tap theo nhãn tab: icon menu_book còn nằm ở thẻ bài ngữ pháp của tab Hôm nay.
    await tester.tap(find.text('Ngữ pháp'));
    await tester.pumpAndSettle();
    expect(find.text('Present Simple – Hiện tại đơn'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.insights));
    await tester.pumpAndSettle();
    expect(find.text('Streak hiện tại'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.style));
    await tester.pumpAndSettle();
    expect(find.text('Daily Life'), findsOneWidget);
    expect(find.text('20 từ · 4 thẻ đến hạn'), findsOneWidget);
    expect(find.text('Ôn tất cả thẻ đến hạn (4)'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person));
    await tester.pumpAndSettle();
    expect(find.text('An'), findsOneWidget);
    expect(find.text('Người học'), findsOneWidget);
    expect(find.text('Quản trị nội dung'), findsNothing);

    // Sign-out asks first; "Hủy" keeps the user on the account tab.
    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng xuất?'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng xuất?'), findsNothing);
    expect(find.text('An'), findsOneWidget);
  });

  testWidgets('learner typing /admin is sent back to Hôm nay', (tester) async {
    final c = await _pumpApp(tester, signedIn: true);
    c.read(routerProvider).go('/admin');
    await tester.pumpAndSettle();
    expect(_location(c), '/today');
  });

  testWidgets('admin can open /admin', (tester) async {
    final c = await _pumpApp(tester, signedIn: true, role: 'admin');
    c.read(routerProvider).go('/admin');
    await tester.pumpAndSettle();
    expect(find.text('Bộ từ vựng'), findsOneWidget);
    expect(find.text('Bài ngữ pháp'), findsOneWidget);
  });

  testWidgets('learner typing a deep admin link is sent back to Hôm nay', (tester) async {
    final c = await _pumpApp(tester, signedIn: true);
    for (final path in ['/admin/decks', '/admin/decks/d1/edit', '/admin/grammar/new', '/admin/readings', '/admin/readings/new']) {
      c.read(routerProvider).go(path);
      await tester.pumpAndSettle();
      expect(_location(c), '/today', reason: path);
    }
  });

  testWidgets('signed in user opening /login goes to Hôm nay', (tester) async {
    final c = await _pumpApp(tester, signedIn: true);
    c.read(routerProvider).go('/login');
    await tester.pumpAndSettle();
    expect(_location(c), '/today');
  });

  testWidgets('mở lại app vào ngày hôm sau: tải lại số thẻ cần ôn; cùng ngày thì không', (tester) async {
    initTimezones();
    DateTime now = DateTime.utc(2026, 12, 16, 15); // 22:00 ngày 16 ở Việt Nam
    int timesLoaded = 0;

    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionProvider.overrideWith(() => _FixedSession(_session())),
        profileProvider.overrideWith((ref) => const Profile(id: 'u1', displayName: 'An', role: 'learner')),
        clockProvider.overrideWithValue(() => now),
        grammarLessonsProvider.overrideWith((ref) => const []),
        dashboardProvider.overrideWith(
          (ref) => Dashboard(stats: const [], masteredCount: 0, today: DateTime.utc(2026, 12, 16)),
        ),
        decksProvider.overrideWith((ref) {
          timesLoaded = timesLoaded + 1;
          return const [];
        }),
      ],
      child: const EwuApp(),
    ));
    await tester.pumpAndSettle();
    expect(timesLoaded, 1);

    // Thoát ra màn hình chính rồi mở lại app, giống người dùng làm trên điện thoại.
    Future<void> leaveAndReturnAt(DateTime returnTime) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      now = returnTime;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    await leaveAndReturnAt(DateTime.utc(2026, 12, 16, 16)); // 23:00, vẫn là ngày 16
    expect(timesLoaded, 1);

    await leaveAndReturnAt(DateTime.utc(2026, 12, 16, 23)); // 06:00 sáng ngày 17
    expect(timesLoaded, 2);
  });
}
