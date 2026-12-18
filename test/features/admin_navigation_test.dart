import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/app.dart';
import 'package:nhom4_ewu/core/router/app_router.dart';
import 'package:nhom4_ewu/features/account/data/profile_repository.dart';
import 'package:nhom4_ewu/features/account/providers/profile_provider.dart';
import 'package:nhom4_ewu/features/admin/data/admin_repository.dart';
import 'package:nhom4_ewu/features/admin/providers/admin_providers.dart';
import 'package:nhom4_ewu/features/auth/presentation/auth_form.dart';
import 'package:nhom4_ewu/features/auth/providers/auth_providers.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/flashcard/providers/flashcard_providers.dart';
import 'package:nhom4_ewu/features/gamification/providers/badge_providers.dart';
import 'package:nhom4_ewu/features/grammar/providers/grammar_providers.dart';
import 'package:nhom4_ewu/features/progress/domain/streak.dart';
import 'package:nhom4_ewu/features/progress/providers/dashboard_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _AdminSession extends SessionNotifier {
  @override
  Session? build() => Session(
        accessToken: 'test',
        tokenType: 'bearer',
        user: const User(id: 'a1', appMetadata: {}, userMetadata: {}, aud: 'authenticated', createdAt: ''),
      );
}

class _FakeAdminRepo implements AdminRepository {
  @override
  Future<void> saveWord(String? id, String deckId, Map<String, Object?> fields) async {}

  @override
  Future<List<AdminDeck>> fetchDecks() async => const [];

  @override
  Future<List<AdminLesson>> fetchLessons() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Lỗi thấy trên máy ảo: lưu một từ xong, màn danh sách từ không quay lại được bằng nút Back.
void main() {
  testWidgets('Lưu từ xong vẫn quay lại được danh sách bộ từ bằng nút Back', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionProvider.overrideWith(_AdminSession.new),
        profileProvider.overrideWith((ref) => const Profile(id: 'a1', displayName: 'Admin', role: 'admin')),
        adminRepositoryProvider.overrideWithValue(_FakeAdminRepo()),
        adminDecksProvider.overrideWith((ref) async => const [AdminDeck(id: 'd1', title: 'Daily Life', wordCount: 0)]),
        adminWordsProvider.overrideWith((ref, deckId) async => const <AdminWord>[]),
      ],
      child: const EwuApp(),
    ));
    final container = ProviderScope.containerOf(tester.element(find.byType(EwuApp)));
    final router = container.read(routerProvider);

    router.go('/admin/decks');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daily Life'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Thêm từ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Từ tiếng Anh *'), 'zz-demo');
    await tester.enterText(find.widgetWithText(TextFormField, 'Nghĩa tiếng Việt *'), 'thử');
    await tester.tap(find.byType(SubmitButton));
    await tester.pumpAndSettle();
    expect(find.text('Daily Life'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Bộ từ vựng'), findsOneWidget, reason: 'Back phải về danh sách bộ từ');
    expect(find.text('Thêm từ'), findsNothing);
  });

  testWidgets('Đúng đường đi trên máy ảo: từ tab Tài khoản, thêm, tìm, sửa rồi Back', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    const word = AdminWord(id: 'w1', deckId: 'd1', term: 'zz-demo', meaningVi: 'thử');
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sessionProvider.overrideWith(_AdminSession.new),
        profileProvider.overrideWith((ref) => const Profile(id: 'a1', displayName: 'Admin', role: 'admin')),
        adminRepositoryProvider.overrideWithValue(_FakeAdminRepo()),
        adminDecksProvider.overrideWith((ref) async => const [AdminDeck(id: 'd1', title: 'Daily Life', wordCount: 1)]),
        adminLessonsProvider.overrideWith((ref) async => const <AdminLesson>[]),
        adminWordsProvider.overrideWith((ref, deckId) async => const [word]),
        decksProvider.overrideWith((ref) async => const <DeckSummary>[]),
        grammarLessonsProvider.overrideWith((ref) async => const []),
        badgesProvider.overrideWith((ref) async => const []),
        dashboardProvider.overrideWith(
            (ref) async => Dashboard(stats: const [], masteredCount: 0, today: DateTime.utc(2026, 12, 18))),
      ],
      child: const EwuApp(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tài khoản').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quản trị nội dung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bộ từ vựng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daily Life'));
    await tester.pumpAndSettle();

    // Thêm từ.
    await tester.tap(find.text('Thêm từ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Từ tiếng Anh *'), 'zz-new');
    await tester.enterText(find.widgetWithText(TextFormField, 'Nghĩa tiếng Việt *'), 'mới');
    await tester.tap(find.byType(SubmitButton));
    await tester.pumpAndSettle();

    // Tìm rồi mở từ ra sửa.
    await tester.enterText(find.byType(TextField).first, 'zz');
    await tester.pumpAndSettle();
    await tester.tap(find.text('zz-demo'));
    await tester.pumpAndSettle();
    expect(find.text('Sửa từ'), findsOneWidget);
    await tester.tap(find.byType(SubmitButton));
    await tester.pumpAndSettle();
    expect(find.text('Daily Life'), findsOneWidget);

    // Back phải về danh sách bộ từ, rồi về màn quản trị, rồi về tab Tài khoản.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Thêm bộ từ'), findsOneWidget, reason: 'Back lần 1 phải về danh sách bộ từ');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Quản trị nội dung'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Đăng xuất'), findsOneWidget, reason: 'Back lần 3 phải về tab Tài khoản');
  });
}
