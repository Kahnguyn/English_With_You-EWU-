import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/app.dart';
import 'package:nhom4_ewu/core/router/app_router.dart';
import 'package:nhom4_ewu/core/utils/no_auto_retry.dart';
import 'package:nhom4_ewu/core/utils/study_day.dart';
import 'package:nhom4_ewu/features/account/data/profile_repository.dart';
import 'package:nhom4_ewu/features/account/providers/profile_provider.dart';
import 'package:nhom4_ewu/features/auth/providers/auth_providers.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/flashcard/providers/flashcard_providers.dart';
import 'package:nhom4_ewu/features/grammar/providers/grammar_providers.dart';
import 'package:nhom4_ewu/features/progress/domain/streak.dart';
import 'package:nhom4_ewu/features/progress/providers/dashboard_providers.dart';
import 'package:nhom4_ewu/features/reminder/data/reminder_notifications.dart';
import 'package:nhom4_ewu/features/reminder/data/reminder_repository.dart';
import 'package:nhom4_ewu/features/reminder/domain/reminder_plan.dart';
import 'package:nhom4_ewu/features/reminder/presentation/reminder_tile.dart';
import 'package:nhom4_ewu/features/reminder/providers/reminder_providers.dart';

/// Phần thông báo giả: ghi lại lịch thay vì gọi Android.
class FakeNotifications implements ReminderNotifications {
  bool allowed = true;
  bool settingsOpened = false;
  List<DateTime>? schedule;
  void Function()? tapNotification;

  @override
  Future<void> start({required void Function() onTap}) async {
    tapNotification = onTap;
  }

  @override
  Future<bool> areAllowed() async => allowed;

  @override
  Future<bool> askPermission() async => allowed;

  @override
  Future<void> openSettings() async {
    settingsOpened = true;
  }

  @override
  Future<void> replaceSchedule(List<DateTime> moments) async {
    schedule = moments;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Nơi lưu giả: bộ nhớ thay cho điện thoại và Supabase.
class FakeReminderRepository implements ReminderRepository {
  String? onPhone;
  ReminderTime? inProfile;
  bool offline = false;
  int dueTomorrow = 0;

  @override
  Future<String?> readFromPhone(String userId) async => onPhone;

  @override
  Future<void> saveToPhone(String userId, ReminderTime? time) async {
    onPhone = time?.toText() ?? '';
  }

  @override
  Future<ReminderTime?> readFromProfile(String userId) async => inProfile;

  @override
  Future<void> saveToProfile(String userId, ReminderTime? time) async {
    if (offline) {
      throw Exception('mất mạng');
    }
    inProfile = time;
  }

  @override
  Future<int> countDueCards(String userId, {required DateTime before}) async {
    if (offline) {
      throw Exception('mất mạng');
    }
    return dueTomorrow;
  }
}

DeckSummary deckWithDueCards(int dueCount) {
  return DeckSummary(id: 'd1', title: 'Daily Life', wordCount: 20, cardCount: 20, dueCount: dueCount);
}

void main() {
  setUpAll(initTimezones);

  // 10:00 sáng 16/12/2026 ở Việt Nam = 03:00 giờ UTC.
  final DateTime tenInTheMorning = DateTime.utc(2026, 12, 16, 3);
  const ReminderTime eightPm = ReminderTime(hour: 20, minute: 0);
  const ReminderTime eightAm = ReminderTime(hour: 8, minute: 0);

  group('planReminders', () {
    test('chưa tới giờ và hôm nay còn thẻ: nhắc từ hôm nay, liên tiếp 7 ngày', () {
      final List<DateTime> moments =
          planReminders(now: tenInTheMorning, time: eightPm, dueToday: 5, dueTomorrow: 5);
      expect(moments.length, 7);
      expect(moments.first, DateTime.utc(2026, 12, 16, 13)); // 20:00 giờ Việt Nam
      expect(moments.last, DateTime.utc(2026, 12, 22, 13));
    });

    test('đã qua giờ nhắc: bắt đầu từ ngày mai', () {
      final List<DateTime> moments =
          planReminders(now: tenInTheMorning, time: eightAm, dueToday: 5, dueTomorrow: 5);
      expect(moments.first, DateTime.utc(2026, 12, 17, 1)); // 08:00 ngày 17
    });

    test('hôm nay đã ôn hết nhưng mai có thẻ: bắt đầu từ ngày mai', () {
      final List<DateTime> moments =
          planReminders(now: tenInTheMorning, time: eightPm, dueToday: 0, dueTomorrow: 3);
      expect(moments.first, DateTime.utc(2026, 12, 17, 13));
    });

    test('hôm nay và mai đều hết thẻ: không nhắc', () {
      expect(planReminders(now: tenInTheMorning, time: eightPm, dueToday: 0, dueTomorrow: 0), isEmpty);
    });

    test('đúng giờ nhắc thì tính là đã qua', () {
      final DateTime exactly = DateTime.utc(2026, 12, 16, 13);
      final List<DateTime> moments = planReminders(now: exactly, time: eightPm, dueToday: 5, dueTomorrow: 5);
      expect(moments.first, DateTime.utc(2026, 12, 17, 13));
    });

    test('1 giờ sáng ở Việt Nam vẫn là ngày mới, dù UTC còn là hôm trước', () {
      final DateTime oneAm = DateTime.utc(2026, 12, 15, 18);
      final List<DateTime> moments = planReminders(now: oneAm, time: eightAm, dueToday: 5, dueTomorrow: 5);
      expect(moments.first, DateTime.utc(2026, 12, 16, 1));
    });
  });

  test('ReminderTime đọc được cả hai dạng chuỗi, sai dạng thì là null', () {
    expect(ReminderTime.tryParse('08:05')!.toText(), '08:05');
    expect(ReminderTime.tryParse('20:30:00')!.toText(), '20:30');
    for (final String? wrong in [null, '', 'abc', '25:00', '10:60', '10']) {
      expect(ReminderTime.tryParse(wrong), isNull);
    }
  });

  group('đặt lịch', () {
    late FakeNotifications notifications;
    late FakeReminderRepository repository;
    late int dueToday;

    setUp(() {
      notifications = FakeNotifications();
      repository = FakeReminderRepository();
      dueToday = 5;
    });

    ProviderContainer makeContainer({String? userId = 'u1'}) {
      final ProviderContainer container = ProviderContainer(
        retry: noAutoRetry,
        overrides: [
          currentUserIdProvider.overrideWithValue(userId),
          profileProvider.overrideWith((ref) => const Profile(id: 'u1', displayName: 'An', role: 'learner')),
          decksProvider.overrideWith((ref) => [deckWithDueCards(dueToday)]),
          clockProvider.overrideWithValue(() => tenInTheMorning),
          reminderNotificationsProvider.overrideWithValue(notifications),
          reminderRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      container.listen(reminderScheduleProvider, (previous, next) {}); // giống EwuApp
      return container;
    }

    test('bật: đặt lịch và lưu cả hai nơi; tắt: xóa lịch', () async {
      final ProviderContainer container = makeContainer();
      await container.read(reminderScheduleProvider.future);
      expect(notifications.schedule, isEmpty);

      final ReminderSettings settings = container.read(reminderSettingsProvider.notifier);
      expect(await settings.turnOn(eightPm), ReminderSaveResult.saved);
      await container.read(reminderScheduleProvider.future);
      expect(notifications.schedule!.first, DateTime.utc(2026, 12, 16, 13));
      expect(repository.onPhone, '20:00');
      expect(repository.inProfile!.toText(), '20:00');

      await settings.turnOff();
      await container.read(reminderScheduleProvider.future);
      expect(notifications.schedule, isEmpty);
      expect(repository.onPhone, '');
      expect(repository.inProfile, isNull);
    });

    test('ôn hết thẻ thì lịch bị xóa', () async {
      repository.onPhone = '20:00';
      final ProviderContainer container = makeContainer();
      await container.read(reminderScheduleProvider.future);
      expect(notifications.schedule, hasLength(7));

      dueToday = 0;
      refreshAfterReview(container);
      await container.read(reminderScheduleProvider.future);
      expect(notifications.schedule, isEmpty);
    });

    test('mất mạng: giữ nguyên lịch cũ, và vẫn lưu được giờ trên máy', () async {
      repository.onPhone = '20:00';
      final ProviderContainer container = makeContainer();
      await container.read(reminderScheduleProvider.future);

      repository.offline = true;
      refreshAfterReview(container);
      await expectLater(container.read(reminderScheduleProvider.future), throwsException);
      expect(notifications.schedule, hasLength(7));

      final ReminderSettings settings = container.read(reminderSettingsProvider.notifier);
      expect(await settings.turnOn(eightAm), ReminderSaveResult.savedOnPhoneOnly);
      expect(repository.onPhone, '08:00');
    });

    test('đã đăng xuất: xóa lịch', () async {
      repository.onPhone = '20:00';
      final ProviderContainer container = makeContainer(userId: null);
      await container.read(reminderScheduleProvider.future);
      expect(notifications.schedule, isEmpty);
    });

    test('máy mới: lấy giờ từ tài khoản nếu được phép, chưa được phép thì coi là tắt', () async {
      repository.inProfile = eightPm;
      expect((await makeContainer().read(reminderSettingsProvider.future))!.toText(), '20:00');

      notifications.allowed = false;
      expect(await makeContainer().read(reminderSettingsProvider.future), isNull);
    });
  });

  testWidgets('từ chối quyền: công tắc vẫn tắt, có giải thích và nút mở Cài đặt', (tester) async {
    final FakeNotifications notifications = FakeNotifications()..allowed = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserIdProvider.overrideWithValue('u1'),
          reminderNotificationsProvider.overrideWithValue(notifications),
          reminderRepositoryProvider.overrideWithValue(FakeReminderRepository()),
        ],
        child: const MaterialApp(home: Scaffold(body: ReminderTile())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Chưa được phép gửi thông báo'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    await tester.tap(find.text('Mở Cài đặt'));
    await tester.pumpAndSettle();
    expect(notifications.settingsOpened, isTrue);
  });

  testWidgets('chạm thông báo: mở màn hình ôn, chạm lần nữa không mở chồng', (tester) async {
    final FakeNotifications notifications = FakeNotifications();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserIdProvider.overrideWithValue('u1'),
          profileProvider.overrideWith((ref) => const Profile(id: 'u1', displayName: 'An', role: 'learner')),
          decksProvider.overrideWith((ref) => const <DeckSummary>[]),
          grammarLessonsProvider.overrideWith((ref) => const []),
          dashboardProvider.overrideWith(
            (ref) => Dashboard(stats: const [], masteredCount: 0, today: DateTime.utc(2026, 12, 16)),
          ),
          reviewQueueProvider.overrideWith((ref, deckId) async => const []),
          reminderNotificationsProvider.overrideWithValue(notifications),
          reminderRepositoryProvider.overrideWithValue(FakeReminderRepository()),
        ],
        child: const EwuApp(),
      ),
    );
    await tester.pumpAndSettle();

    notifications.tapNotification!();
    await tester.pumpAndSettle();
    notifications.tapNotification!();
    await tester.pumpAndSettle();
    final ProviderContainer container = ProviderScope.containerOf(tester.element(find.byType(EwuApp)));
    expect(container.read(routerProvider).state.uri.path, '/review');

    // Bấm "Thoát" một lần là về lại Hôm nay, tức là chỉ có một màn hình ôn.
    await tester.tap(find.byTooltip('Thoát'));
    await tester.pumpAndSettle();
    expect(container.read(routerProvider).state.uri.path, '/today');
  });
}
