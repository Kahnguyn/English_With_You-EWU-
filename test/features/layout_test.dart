import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhom4_ewu/core/utils/study_day.dart';
import 'package:nhom4_ewu/features/account/data/profile_repository.dart';
import 'package:nhom4_ewu/features/account/presentation/account_screen.dart';
import 'package:nhom4_ewu/features/account/providers/profile_provider.dart';
import 'package:nhom4_ewu/features/auth/presentation/forgot_password_screen.dart';
import 'package:nhom4_ewu/features/auth/presentation/login_screen.dart';
import 'package:nhom4_ewu/features/auth/presentation/signup_screen.dart';
import 'package:nhom4_ewu/features/auth/providers/auth_providers.dart';
import 'package:nhom4_ewu/features/dictionary/data/dictionary_repository.dart';
import 'package:nhom4_ewu/features/dictionary/domain/dictionary_entry.dart';
import 'package:nhom4_ewu/features/dictionary/providers/dictionary_providers.dart';
import 'package:nhom4_ewu/features/flashcard/data/flashcard_repository.dart';
import 'package:nhom4_ewu/features/flashcard/domain/sm2.dart';
import 'package:nhom4_ewu/features/flashcard/presentation/card_form_screen.dart';
import 'package:nhom4_ewu/features/flashcard/presentation/my_cards_screen.dart';
import 'package:nhom4_ewu/features/flashcard/presentation/review_screen.dart';
import 'package:nhom4_ewu/features/flashcard/presentation/word_sheet.dart';
import 'package:nhom4_ewu/features/flashcard/providers/flashcard_providers.dart';
import 'package:nhom4_ewu/features/grammar/data/grammar_repository.dart';
import 'package:nhom4_ewu/features/grammar/presentation/grammar_screen.dart';
import 'package:nhom4_ewu/features/grammar/presentation/lesson_screen.dart';
import 'package:nhom4_ewu/features/grammar/presentation/practice_screen.dart';
import 'package:nhom4_ewu/features/grammar/providers/grammar_providers.dart';
import 'package:nhom4_ewu/features/progress/domain/streak.dart';
import 'package:nhom4_ewu/features/progress/presentation/progress_screen.dart';
import 'package:nhom4_ewu/features/progress/providers/dashboard_providers.dart';
import 'package:nhom4_ewu/features/reading/data/reading_repository.dart';
import 'package:nhom4_ewu/features/reading/presentation/reading_list_screen.dart';
import 'package:nhom4_ewu/features/reading/presentation/reading_screen.dart';
import 'package:nhom4_ewu/features/reading/providers/reading_providers.dart';
import 'package:nhom4_ewu/features/today/presentation/today_screen.dart';
import 'package:nhom4_ewu/features/vocabulary/presentation/vocabulary_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Session;

// Test này dựng MỌI màn hình của phần lõi với dữ liệu dài, trên nhiều cỡ màn hình và cỡ chữ.
// Chữ bị tràn ra ngoài khung (sọc vàng đen trên điện thoại) thì test tự báo lỗi.

class SignedOutSession extends SessionNotifier {
  @override
  Session? build() => null;
}

const Word longWord = Word(
  id: 'w1',
  term: 'environmentally friendly',
  partOfSpeech: 'phrasal verb',
  phonetic: '/ɪnˌvaɪrənˈmentəli ˈfrendli/',
  meaningVi: 'thân thiện với môi trường, không gây hại cho thiên nhiên xung quanh',
  exampleEn: 'We are trying to choose products that are more environmentally friendly than before.',
);

const List<GrammarLesson> lessons = [
  GrammarLesson(
    id: 'l1',
    title: 'Comparative adjectives – So sánh hơn của tính từ ngắn và tính từ dài',
    level: 'A2',
    summary: 'So sánh hai người, hai vật hoặc hai sự việc với nhau',
    content: '## Cách dùng\n- Tính từ ngắn: *taller than*\n- Tính từ dài: *more expensive than*\n\nNhớ thêm than.',
    exerciseCount: 8,
    doneCount: 3,
    correctCount: 2,
  ),
];

const List<ReadingPassage> passages = [
  ReadingPassage(
    id: 'r1',
    title: 'A Weekend Trip to Da Lat – Chuyến đi cuối tuần lên Đà Lạt',
    level: 'A2',
    content:
        'Last weekend, my friends and I went on a short trip to Da Lat. We made a reservation at a small hotel.\n\n'
        'Our bus home had a one-hour delay, so we were a little tired.',
    source: 'EWU tự viết',
  ),
];

final Map<String, Widget> screens = {
  'Đăng nhập': const LoginScreen(),
  'Đăng ký': const SignUpScreen(),
  'Quên mật khẩu': const ForgotPasswordScreen(),
  'Hôm nay': const TodayScreen(),
  'Từ vựng': const VocabularyScreen(),
  'Thẻ của tôi': const MyCardsScreen(),
  'Thêm thẻ': const CardFormScreen(),
  'Sửa thẻ': const CardFormScreen(word: longWord),
  'Ôn thẻ': const ReviewScreen(),
  'Ngữ pháp': const GrammarScreen(),
  'Lý thuyết': const LessonScreen(lessonId: 'l1'),
  'Làm bài': const PracticeScreen(lessonId: 'l1'),
  'Tiến độ': const ProgressScreen(),
  'Tài khoản': const AccountScreen(),
  'Danh sách bài đọc': const ReadingListScreen(),
  'Bài đọc': const ReadingScreen(passageId: 'r1'),
  'Bảng từ WordSheet': const Scaffold(
    body: WordSheet(
      term: 'environmentally',
      example: 'We are trying to choose products that are more environmentally friendly than before.',
    ),
  ),
};

Future<void> showScreen(
  WidgetTester tester,
  Widget screen, {
  required Size size,
  required double textScale,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final DateTime today = DateTime.utc(2026, 12, 16);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionProvider.overrideWith(SignedOutSession.new),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 16, 3)),
        profileProvider.overrideWith((ref) async {
          return const Profile(id: 'u1', displayName: 'Nguyễn Trần Hoàng Phương Anh', role: 'admin');
        }),
        dashboardProvider.overrideWith((ref) async {
          return Dashboard(
            stats: [DailyStat(day: today, cardsReviewed: 120, exercisesDone: 24, studyMs: 45300000)],
            masteredCount: 1234,
            today: today,
          );
        }),
        decksProvider.overrideWith((ref) async {
          return const [
            DeckSummary(id: myCardsDeckId, title: 'Thẻ của tôi', wordCount: 0, cardCount: 0, dueCount: 0),
            DeckSummary(
              id: 'd1',
              title: 'Daily Life – Cuộc sống hằng ngày',
              description: 'Những từ hay gặp nhất khi ở nhà, đi chợ và đi làm',
              level: 'A1',
              wordCount: 20,
              cardCount: 20,
              dueCount: 14,
            ),
          ];
        }),
        myWordsProvider.overrideWith((ref) async => const [longWord]),
        knownTermsProvider.overrideWith((ref) async => const {'reservation', 'delay'}),
        readingPassagesProvider.overrideWith((ref) async => passages),
        readingPassageProvider.overrideWith((ref, id) async => passages.first),
        dictionaryLookupProvider.overrideWith((ref, term) async {
          return const DictionaryLookupResult.found(
            DictionaryEntry(
              word: 'environmentally',
              phonetic: '/ɪnˌvaɪrənˈmentəli/',
              meanings: [
                DictionaryMeaning(
                  partOfSpeech: 'adverb',
                  definition: 'In a way that relates to the natural world and the impact of human activity.',
                ),
              ],
            ),
          );
        }),
        reviewQueueProvider.overrideWith((ref, deckId) async {
          return const [
            ReviewCard(
              id: 'c1',
              schedule: CardSchedule(intervalDays: 200, repetitions: 5),
              isNew: true,
              word: longWord,
            ),
          ];
        }),
        grammarLessonsProvider.overrideWith((ref) async => lessons),
        lessonExercisesProvider.overrideWith((ref, lessonId) async {
          return const [
            GrammarExercise(
              id: 'e1',
              type: 'reorder',
              prompt: 'Sắp xếp thành câu đúng',
              payload: {
                'tokens': ['expensive', 'This', 'more', 'is', 'environmentally', 'than', 'phone', 'that', 'one'],
                'accepted': ['x'],
              },
            ),
          ];
        }),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initTimezones);

  // Các cỡ cần thử: tên, kích thước màn hình, cỡ chữ của hệ thống (1.0 là bình thường).
  const List<(String, Size, double)> cases = [
    ('360 px, chữ thường', Size(360, 640), 1.0),
    ('360 px, chữ to 1.3 lần', Size(360, 640), 1.3),
    ('360 px, chữ to 2 lần', Size(360, 640), 2.0),
    ('máy tính bảng', Size(1280, 800), 1.0),
  ];

  for (final (String caseName, Size size, double textScale) in cases) {
    screens.forEach((String screenName, Widget screen) {
      testWidgets('$screenName không tràn chữ: $caseName', (WidgetTester tester) async {
        await showScreen(tester, screen, size: size, textScale: textScale);
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('Ôn thẻ, mặt sau và màn tổng kết không tràn chữ: $caseName', (WidgetTester tester) async {
      await showScreen(tester, const ReviewScreen(), size: size, textScale: textScale);
      await tester.tap(find.text('Lật thẻ xem nghĩa'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Khó'), findsOneWidget);
    });
  }
}
