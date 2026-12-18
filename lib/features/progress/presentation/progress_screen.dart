import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_view.dart';
import '../../account/providers/profile_provider.dart';
import '../../gamification/data/badge_repository.dart';
import '../../gamification/presentation/badge_widgets.dart';
import '../../gamification/providers/badge_providers.dart';
import '../domain/streak.dart';
import '../providers/dashboard_providers.dart';

/// Tab "Tiến độ": streak hiện tại và dài nhất, số từ đã thuộc, tổng thời gian học, XP, biểu đồ 7 ngày, huy hiệu.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tiến độ')),
      body: AsyncView<Dashboard>(
        value: ref.watch(dashboardProvider),
        onRetry: () {
          reloadProfileIfFailed(ref);
          ref.invalidate(dashboardProvider);
        },
        isEmpty: (d) => d.isEmpty,
        emptyText: 'Bạn chưa học buổi nào.\nÔn vài thẻ ở tab Từ vựng để thấy tiến độ ở đây.',
        builder: (d) => RefreshIndicator(
          onRefresh: () {
            reloadProfileIfFailed(ref);
            ref.invalidate(badgesProvider);
            return waitForReload(ref.refresh(dashboardProvider.future));
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  _StatTile(icon: Icons.local_fire_department, value: '${d.streak.current} ngày', label: 'Streak hiện tại'),
                  const SizedBox(width: 12),
                  _StatTile(icon: Icons.emoji_events, value: '${d.streak.longest} ngày', label: 'Streak dài nhất'),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _StatTile(icon: Icons.check_circle, value: '${d.masteredCount} từ', label: 'Đã thuộc'),
                  const SizedBox(width: 12),
                  _StatTile(icon: Icons.timer, value: formatStudyTime(d.totalStudyMs), label: 'Tổng thời gian học'),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _StatTile(icon: Icons.bolt, value: '${d.totalXp} XP', label: 'Tổng XP'),
                  const SizedBox(width: 12),
                  _StatTile(icon: Icons.today, value: '${d.todayStat.xp} XP', label: 'XP hôm nay'),
                ],
              ),
              const SizedBox(height: 16),
              _WeekChart(dashboard: d),
              const SizedBox(height: 16),
              const _BadgesCard(),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(height: 8),
              // FittedBox: "1 giờ 5 phút" vẫn vừa ô trên màn hình 360 px.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: theme.textTheme.titleLarge),
              ),
              Text(label, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Biểu đồ cột 7 ngày gần nhất: mỗi cột là số lượt học (thẻ đã ôn + câu ngữ pháp) của một ngày.
class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.dashboard});

  final Dashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final week = dashboard.week;
    final today = dashboard.todayStat;
    // Trục Y tối thiểu 5 để vài lượt học vẫn thành cột thấp, không chiếm hết chiều cao.
    final maxY = max(5, week.map((s) => s.activities).reduce(max)) * 1.2;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('7 ngày gần đây', style: theme.textTheme.titleMedium),
            Text('Số thẻ đã ôn và câu ngữ pháp đã làm mỗi ngày', style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  alignment: BarChartAlignment.spaceAround,
                  borderData: FlBorderData(show: false),
                  gridData: const FlGridData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        // Không ghi số ở đỉnh trục: maxY thường là số lẻ (vd 21.6) và đè lên số 20 ngay dưới nó.
                        maxIncluded: false,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32, // đủ cao để chữ "Nay" không bị cắt chân
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(i == week.length - 1 ? 'Nay' : weekdayLabel(week[i].day)),
                          );
                        },
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => theme.colorScheme.inverseSurface,
                      getTooltipItem: (group, i, rod, _) => BarTooltipItem(
                        '${week[i].activities} lượt\n${formatStudyTime(week[i].studyMs)}',
                        TextStyle(color: theme.colorScheme.onInverseSurface),
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < week.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: week[i].activities.toDouble(),
                            width: 18,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                            // Cột hôm nay đậm hơn để thấy ngay nó tăng sau buổi học.
                            color: i == week.length - 1
                                ? theme.colorScheme.primary
                                : theme.colorScheme.primary.withValues(alpha: 0.45),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text('Hôm nay: ${today.activities} lượt · ${formatStudyTime(today.studyMs)}'),
          ],
        ),
      ),
    );
  }
}

/// Lưới huy hiệu. Tải riêng với số liệu ở trên: lỗi ở đây không che mất streak và biểu đồ.
class _BadgesCard extends ConsumerWidget {
  const _BadgesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final badges = ref.watch(badgesProvider);
    final earned = badges.value?.where((b) => b.earned).length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              earned == null ? 'Huy hiệu' : 'Huy hiệu ($earned/${badges.value!.length})',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            switch (badges) {
              AsyncData<List<BadgeStatus>>(:final value) when value.isEmpty => const Text('Chưa có huy hiệu nào.'),
              AsyncData<List<BadgeStatus>>(:final value) => BadgeGrid(badges: value),
              AsyncError() => Row(
                  children: [
                    const Expanded(child: Text('Chưa tải được huy hiệu.')),
                    TextButton(onPressed: () => ref.invalidate(badgesProvider), child: const Text('Thử lại')),
                  ],
                ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ],
        ),
      ),
    );
  }
}
