import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/badge_repository.dart';
import '../domain/gamification.dart';
import '../providers/badge_providers.dart';

/// Tên biểu tượng trong cột `badges.icon` → biểu tượng Material. Tên lạ thì dùng cúp.
IconData badgeIcon(String name) => switch (name) {
      'flag' => Icons.flag,
      'fire' => Icons.local_fire_department,
      'flame' => Icons.whatshot,
      'star' => Icons.star,
      'trophy' => Icons.emoji_events,
      'book' => Icons.menu_book,
      _ => Icons.military_tech,
    };

/// Bọc màn tổng kết (ôn thẻ, làm bài): khi hiện ra thì xét huy hiệu mới và chúc mừng nếu có.
class BadgeCheck extends ConsumerStatefulWidget {
  const BadgeCheck({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BadgeCheck> createState() => _BadgeCheckState();
}

class _BadgeCheckState extends ConsumerState<BadgeCheck> {
  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final container = ProviderScope.containerOf(context, listen: false);
    final earned = await checkNewBadges(container);
    if (!mounted || earned.isEmpty) return;
    await showDialog<void>(context: context, builder: (_) => NewBadgesDialog(badges: earned));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Hộp thoại "Chúc mừng" liệt kê huy hiệu vừa nhận.
class NewBadgesDialog extends StatelessWidget {
  const NewBadgesDialog({super.key, required this.badges});

  final List<AppBadge> badges;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      icon: Icon(Icons.celebration, size: 48, color: theme.colorScheme.primary),
      title: Text(badges.length == 1 ? 'Chúc mừng! Bạn nhận huy hiệu mới' : 'Chúc mừng! Bạn nhận ${badges.length} huy hiệu mới'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final b in badges)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(badgeIcon(b.icon), color: theme.colorScheme.onPrimaryContainer),
                ),
                title: Text(b.name),
                subtitle: Text(b.description),
              ),
          ],
        ),
      ),
      actions: [FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Tuyệt!'))],
    );
  }
}

/// Lưới huy hiệu: đã nhận sáng màu, chưa nhận mờ. Chạm vào để xem điều kiện.
class BadgeGrid extends StatelessWidget {
  const BadgeGrid({super.key, required this.badges});

  final List<BadgeStatus> badges;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 3 ô mỗi hàng trên điện thoại, nhiều hơn trên máy tính bảng.
        final perRow = constraints.maxWidth >= 600 ? 6 : 3;
        final width = (constraints.maxWidth - (perRow - 1) * 8) / perRow;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final b in badges) SizedBox(width: width, child: _BadgeTile(status: b))],
        );
      },
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.status});

  final BadgeStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = status.badge;
    final earned = status.earned;
    return Semantics(
      label: '${badge.name}, ${earned ? 'đã nhận' : 'chưa nhận'}',
      button: true,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            icon: Icon(badgeIcon(badge.icon), size: 40),
            title: Text(badge.name),
            content: Text('${badge.description}\n\n${earned ? 'Đã nhận.' : 'Chưa nhận.'}'),
            actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Đóng'))],
          ),
        ),
        child: Opacity(
          opacity: earned ? 1 : 0.35,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: earned ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHighest,
                  child: Icon(
                    badgeIcon(badge.icon),
                    size: 28,
                    color: earned ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.outline,
                  ),
                ),
                const SizedBox(height: 6),
                Text(badge.name, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
