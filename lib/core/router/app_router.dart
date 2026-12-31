import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/account/presentation/account_screen.dart';
import '../../features/account/providers/profile_provider.dart';
import '../../features/admin/data/admin_repository.dart';
import '../../features/admin/presentation/admin_grammar_screens.dart';
import '../../features/admin/presentation/admin_reading_screens.dart';
import '../../features/admin/presentation/admin_screen.dart';
import '../../features/admin/presentation/admin_vocabulary_screens.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../features/flashcard/data/flashcard_repository.dart';
import '../../features/flashcard/presentation/card_form_screen.dart';
import '../../features/flashcard/presentation/my_cards_screen.dart';
import '../../features/flashcard/presentation/review_screen.dart';
import '../../features/grammar/presentation/grammar_screen.dart';
import '../../features/grammar/presentation/lesson_screen.dart';
import '../../features/grammar/presentation/practice_screen.dart';
import '../../features/progress/presentation/progress_screen.dart';
import '../../features/reading/presentation/reading_list_screen.dart';
import '../../features/reading/presentation/reading_screen.dart';
import '../../features/today/presentation/today_screen.dart';
import '../../features/vocabulary/presentation/vocabulary_screen.dart';

typedef _Tab = ({String path, String label, IconData icon, Widget screen, List<RouteBase> routes});

final List<_Tab> _tabs = [
  (path: '/today', label: 'Hôm nay', icon: Icons.today, screen: TodayScreen(), routes: []),
  (
    path: '/vocabulary',
    label: 'Từ vựng',
    icon: Icons.style,
    screen: VocabularyScreen(),
    routes: [
      GoRoute(
        path: 'my-cards',
        builder: (_, _) => const MyCardsScreen(),
        routes: [
          // extra: the Word to edit; none = new card.
          GoRoute(path: 'edit', builder: (_, state) => CardFormScreen(word: state.extra as Word?)),
        ],
      ),
      // Phase 8.2: bài đọc chạm từ thêm vào flashcard.
      GoRoute(
        path: 'readings',
        builder: (_, _) => const ReadingListScreen(),
        routes: [
          GoRoute(path: ':id', builder: (_, state) => ReadingScreen(passageId: state.pathParameters['id']!)),
        ],
      ),
    ],
  ),
  (
    path: '/grammar',
    label: 'Ngữ pháp',
    icon: Icons.menu_book,
    screen: GrammarScreen(),
    routes: [
      GoRoute(path: ':lessonId', builder: (_, state) => LessonScreen(lessonId: state.pathParameters['lessonId']!)),
    ],
  ),
  (path: '/progress', label: 'Tiến độ', icon: Icons.insights, screen: ProgressScreen(), routes: []),
  (path: '/account', label: 'Tài khoản', icon: Icons.person, screen: AccountScreen(), routes: []),
];

const _signedOutPaths = {'/login', '/signup'};

/// All sign-in and role checks live here, not in the screens. Real protection is RLS; this only routes.
String? _redirect(Ref ref, GoRouterState state) {
  final path = state.matchedLocation;
  // Open both signed in and out: the reset code signs the user in halfway through the form.
  if (path == '/forgot-password') return null;
  final signedIn = ref.read(currentUserIdProvider) != null;
  if (!signedIn) return _signedOutPaths.contains(path) ? null : '/login';
  if (_signedOutPaths.contains(path)) return _tabs.first.path;
  if (path.startsWith('/admin') && ref.read(profileProvider).value?.isAdmin != true) return _tabs.first.path;
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run the redirect when the user signs in/out or their profile (role) loads.
  final refresh = ValueNotifier(0);
  ref.listen(currentUserIdProvider, (_, _) => refresh.value++);
  ref.listen(profileProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: _tabs.first.path,
    refreshListenable: refresh,
    redirect: (_, state) => _redirect(ref, state),
    errorBuilder: (context, _) => Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Không tìm thấy trang'),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => context.go(_tabs.first.path), child: const Text('Về trang Hôm nay')),
          ],
        ),
      ),
    ),
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, _) => const SignUpScreen()),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordScreen()),
      // Khu quản trị. `new` đứng trước `:id` để không bị hiểu nhầm là một id. extra = mục cần sửa; không có = thêm mới.
      GoRoute(
        path: '/admin',
        builder: (_, _) => const AdminScreen(),
        routes: [
          GoRoute(
            path: 'decks',
            builder: (_, _) => const AdminDecksScreen(),
            routes: [
              // extra: AdminDeck để sửa, hoặc số thứ tự gợi ý (int) cho bộ mới.
              GoRoute(
                path: 'new',
                builder: (_, state) => DeckFormScreen(
                  deck: state.extra is AdminDeck ? state.extra as AdminDeck : null,
                  nextSortOrder: state.extra is int ? state.extra as int : 1,
                ),
              ),
              GoRoute(
                path: ':deckId',
                builder: (_, state) => AdminWordsScreen(deckId: state.pathParameters['deckId']!),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, state) =>
                        WordFormScreen(deckId: state.pathParameters['deckId']!, word: state.extra as AdminWord?),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: 'readings',
            builder: (_, _) => const AdminReadingsScreen(),
            routes: [
              // extra: AdminReading để sửa, hoặc số thứ tự gợi ý (int) cho bài mới.
              GoRoute(
                path: 'new',
                builder: (_, state) => ReadingFormScreen(
                  reading: state.extra is AdminReading ? state.extra as AdminReading : null,
                  nextSortOrder: state.extra is int ? state.extra as int : 1,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'grammar',
            builder: (_, _) => const AdminLessonsScreen(),
            routes: [
              // extra: AdminLesson để sửa, hoặc số thứ tự gợi ý (int) cho bài mới.
              GoRoute(
                path: 'new',
                builder: (_, state) => LessonFormScreen(
                  lesson: state.extra is AdminLesson ? state.extra as AdminLesson : null,
                  nextSortOrder: state.extra is int ? state.extra as int : 1,
                ),
              ),
              GoRoute(
                path: ':lessonId',
                builder: (_, state) => AdminExercisesScreen(lessonId: state.pathParameters['lessonId']!),
                routes: [
                  // extra: AdminExercise để sửa, hoặc số thứ tự gợi ý (int) cho câu mới.
                  GoRoute(
                    path: 'edit',
                    builder: (_, state) => ExerciseFormScreen(
                      lessonId: state.pathParameters['lessonId']!,
                      exercise: state.extra is AdminExercise ? state.extra as AdminExercise : null,
                      nextSortOrder: state.extra is int ? state.extra as int : 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // Full screen (no tab bar). ?deck=<id> | mine; none = every deck.
      GoRoute(path: '/review', builder: (_, state) => ReviewScreen(deckId: state.uri.queryParameters['deck'])),
      // Full screen: the exercises of one grammar lesson.
      GoRoute(path: '/practice/:lessonId', builder: (_, state) => PracticeScreen(lessonId: state.pathParameters['lessonId']!)),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _HomeShell(shell: shell),
        branches: [
          for (final tab in _tabs)
            StatefulShellBranch(
              routes: [GoRoute(path: tab.path, builder: (_, _) => tab.screen, routes: tab.routes)],
            ),
        ],
      ),
    ],
  );
});

class _HomeShell extends StatelessWidget {
  const _HomeShell({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        // Tapping the current tab again returns it to its first screen.
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          for (final tab in _tabs) NavigationDestination(icon: Icon(tab.icon), label: tab.label),
        ],
      ),
    );
  }
}
