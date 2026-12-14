import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/account/presentation/account_screen.dart';
import '../../features/grammar/presentation/grammar_screen.dart';
import '../../features/progress/presentation/progress_screen.dart';
import '../../features/today/presentation/today_screen.dart';
import '../../features/vocabulary/presentation/vocabulary_screen.dart';

typedef _Tab = ({String path, String label, IconData icon, Widget screen});

const List<_Tab> _tabs = [
  (path: '/today', label: 'Hôm nay', icon: Icons.today, screen: TodayScreen()),
  (path: '/vocabulary', label: 'Từ vựng', icon: Icons.style, screen: VocabularyScreen()),
  (path: '/grammar', label: 'Ngữ pháp', icon: Icons.menu_book, screen: GrammarScreen()),
  (path: '/progress', label: 'Tiến độ', icon: Icons.insights, screen: ProgressScreen()),
  (path: '/account', label: 'Tài khoản', icon: Icons.person, screen: AccountScreen()),
];

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: _tabs.first.path,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _HomeShell(shell: shell),
        branches: [
          for (final tab in _tabs)
            StatefulShellBranch(
              routes: [GoRoute(path: tab.path, builder: (_, _) => tab.screen)],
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
