import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/date_formatter.dart';
import '../../providers/dashboard_provider.dart';
import '../../routes/route_names.dart';
import '../../widgets/main_layout.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../widgets/loading_widget.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DashboardProvider>().loadStats(silent: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final dashboardProvider = context.watch<DashboardProvider>();
    final stats = dashboardProvider.stats;
    final Size screen = MediaQuery.sizeOf(context);
    final bool isMobile = screen.width < 600;
    final double gap = isMobile ? 12 : 16;
    // On desktop the chart takes the height left over by the other cards, so a
    // typical screen shows the whole dashboard at once.
    final double chartHeight = screen.width >= 1200 ? (screen.height - 755).clamp(188.0, 260.0) : 200;

    return MainLayout(
      title: AppStrings.dashboard,
      subtitle: 'Real-time overview of water plants, 6-month service schedules, and maintenance operations',
      headerActions: [
        IconButton(
          tooltip: 'Refresh Stats',
          icon: const Icon(Icons.refresh_rounded, color: AppColors.textSecondary),
          onPressed: () => dashboardProvider.loadStats(),
        ),
        SizedBox(width: isMobile ? 4 : 8),
        ElevatedButton.icon(
          onPressed: () => context.go(RouteNames.addCustomer),
          icon: const Icon(Icons.add, size: 16),
          label: Text(isMobile ? 'Add' : 'Add Customer'),
          style: isMobile
              ? ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                )
              : null,
        ),
      ],
      child: dashboardProvider.isLoading || stats == null
          ? const LoadingWidget(message: 'Loading dashboard analytics...')
          : RefreshIndicator(
              onRefresh: () => dashboardProvider.loadStats(),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: gap),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Overdue Services Alert Banner (if overdue > 0)
                    if (stats.overdueServices > 0) ...[
                      _buildOverdueBanner(context, stats.overdueServices),
                      SizedBox(height: gap),
                    ],

                    // Top 6 Summary Cards
                    _buildStatsGrid(context, stats),
                    SizedBox(height: gap),

                    // Charts Row (Service Activity Bar Chart & Plant Types Breakdown)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth > 800) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 3, child: _buildServiceActivityCard(context, stats, chartHeight)),
                              SizedBox(width: gap),
                              Expanded(flex: 2, child: _buildPlantDistributionCard(stats)),
                            ],
                          );
                        } else {
                          return Column(
                            children: [
                              _buildServiceActivityCard(context, stats, chartHeight),
                              SizedBox(height: gap),
                              _buildPlantDistributionCard(stats),
                            ],
                          );
                        }
                      },
                    ),
                    SizedBox(height: gap),

                    // Tables Row: Upcoming Schedules & Recent Completed
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth > 800) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _buildUpcomingScheduleCard(context, stats)),
                              SizedBox(width: gap),
                              Expanded(child: _buildRecentCustomersCard(context, stats)),
                            ],
                          );
                        } else {
                          return Column(
                            children: [
                              _buildUpcomingScheduleCard(context, stats),
                              SizedBox(height: gap),
                              _buildRecentCustomersCard(context, stats),
                            ],
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  /// Compact rows at normal text size, full height when the text is enlarged.
  static VisualDensity _listDensity(BuildContext context) =>
      VisualDensity(vertical: MediaQuery.textScalerOf(context).scale(1) > 1.1 ? 0 : -3);

  Widget _buildOverdueBanner(BuildContext context, int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 550;
          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: AppColors.danger,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.priority_high_rounded, color: Colors.white, size: 16),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Attention: $count Plant Service${count > 1 ? 's are' : ' is'} Overdue!',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Immediate filter inspection and chemical maintenance is recommended.',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => context.go(RouteNames.upcomingServices),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.danger),
                    label: const Text(
                      'View Overdue',
                      style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ),
              ],
            );
          }
          return Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: AppColors.danger,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.priority_high_rounded, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Attention: $count Water Treatment Plant Service${count > 1 ? 's are' : ' is'} Overdue!',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.danger,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Immediate filter inspection and chemical maintenance is recommended to prevent membrane scaling.',
                      style: TextStyle(fontSize: 12, color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => context.go(RouteNames.upcomingServices),
                icon: const Icon(Icons.arrow_forward_rounded, size: 16, color: AppColors.danger),
                label: const Text(
                  'View Overdue',
                  style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatsGrid(BuildContext context, dynamic stats) {
    final cards = [
      DashboardStatCard(
        title: 'Total Customers',
        value: '${stats.totalCustomers}',
        subtitle: 'Active corporate & domestic',
        icon: Icons.people_outline_rounded,
        iconColor: AppColors.primary,
        iconBgColor: AppColors.secondaryLight,
        onTap: () => context.go(RouteNames.customers),
      ),
      DashboardStatCard(
        title: 'Installed Plants',
        value: '${stats.totalInstalledPlants}',
        subtitle: 'RO, Softeners, DM & STP',
        icon: Icons.precision_manufacturing_outlined,
        iconColor: AppColors.secondary,
        iconBgColor: AppColors.secondaryLight,
        onTap: () => context.go(RouteNames.customers),
      ),
      DashboardStatCard(
        title: 'Upcoming Services',
        value: '${stats.upcomingServices}',
        subtitle: 'Next 6-month cycles',
        icon: Icons.pending_actions_rounded,
        iconColor: AppColors.success,
        iconBgColor: AppColors.successLight,
        onTap: () => context.go(RouteNames.upcomingServices),
      ),
      DashboardStatCard(
        title: 'Overdue Services',
        value: '${stats.overdueServices}',
        subtitle: stats.overdueServices > 0 ? 'Requires attention!' : 'All plants up to date',
        icon: Icons.warning_amber_rounded,
        iconColor: AppColors.danger,
        iconBgColor: AppColors.dangerLight,
        onTap: () => context.go(RouteNames.upcomingServices),
      ),
      DashboardStatCard(
        title: 'Completed Services',
        value: '${stats.completedServices}',
        subtitle: 'Historical records kept',
        icon: Icons.task_alt_rounded,
        iconColor: AppColors.accent,
        iconBgColor: AppColors.accentLight,
        onTap: () => context.go(RouteNames.completedServices),
      ),
      DashboardStatCard(
        title: 'Services This Month',
        value: '${stats.servicesDueThisMonth}',
        subtitle: 'Current monthly cycle',
        icon: Icons.calendar_month_rounded,
        iconColor: AppColors.warning,
        iconBgColor: AppColors.warningLight,
        onTap: () => context.go(RouteNames.upcomingServices),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 950) {
          return Row(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: cards[i]),
              ],
            ],
          );
        }
        // Tablet: 3 columns. Phone: 2 columns.
        return GridView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: constraints.maxWidth >= 550 ? 3 : 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 38 + MediaQuery.textScalerOf(context).scale(78),
          ),
          children: cards,
        );
      },
    );
  }

  /// Smallest 1, 2 or 5 x 10^n step that covers [highest] in at most five steps.
  static double _axisStep(int highest) {
    for (double magnitude = 1; ; magnitude *= 10) {
      for (final base in const [1, 2, 5]) {
        if (base * magnitude * 5 >= highest) return base * magnitude;
      }
    }
  }

  Widget _buildServiceActivityCard(BuildContext context, dynamic stats, double chartHeight) {
    final Map<String, int> activity = stats.monthlyServiceActivity;
    final keys = activity.keys.toList();
    final textScaler = MediaQuery.textScalerOf(context);

    // Scale the axis to the data; a fixed maximum lets tall bars run out of the card.
    final int highest = activity.values.fold(0, math.max);
    final double step = _axisStep(highest);
    final double maxY = step * math.max(1, (highest / step).ceil());

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Service Activity',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Maintenance and inspection volume across last 6 months',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bar_chart_rounded, size: 16, color: AppColors.secondary),
                    SizedBox(width: 6),
                    Text('6 Months', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: chartHeight,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipColor: (_) => AppColors.primary,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '${keys[group.x]}: ${activity[keys[group.x]]} services',
                        const TextStyle(color: Colors.white, fontSize: 12),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 10 + textScaler.scale(16),
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx >= 0 && idx < keys.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: SizedBox(
                              width: meta.parentAxisSize / keys.length - 4,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  keys[idx],
                                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                ),
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: textScaler.scale(28),
                      interval: step,
                      getTitlesWidget: (value, meta) => Text(
                        value.toInt().toString(),
                        style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                      ),
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: step,
                  getDrawingHorizontalLine: (value) => const FlLine(
                    color: AppColors.borderSubtle,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(keys.length, (index) {
                  final val = (activity[keys[index]] ?? 0).toDouble();
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: val == 0 ? maxY * 0.02 : val,
                        color: index == keys.length - 1 ? AppColors.secondary : AppColors.primary,
                        width: 22,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlantDistributionCard(dynamic stats) {
    final Map<String, int> distribution = stats.plantTypeDistribution;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Plant Type Distribution',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Installed plant technology breakdown',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          if (distribution.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24.0),
              child: Center(child: Text('No plant installations registered yet.')),
            )
          else ...[
            ...distribution.entries.take(5).map((entry) {
              final total = stats.totalCustomers == 0 ? 1 : stats.totalCustomers;
              final percent = (entry.value / total);
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            entry.key,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${entry.value} plants (${(percent * 100).toStringAsFixed(0)}%)',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: percent,
                      backgroundColor: AppColors.background,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.secondary),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildUpcomingScheduleCard(BuildContext context, dynamic stats) {
    final List upcoming = stats.upcomingSchedule;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Upcoming Service Schedule',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ),
              TextButton(
                onPressed: () => context.go(RouteNames.upcomingServices),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (upcoming.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Center(child: Text('No upcoming services scheduled.')),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: upcoming.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final s = upcoming[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  minVerticalPadding: 2,
                  visualDensity: _listDensity(context),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: s.isOverdue
                          ? AppColors.dangerLight
                          : (s.isDueSoon ? AppColors.warningLight : AppColors.successLight),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      s.isOverdue
                          ? Icons.priority_high_rounded
                          : (s.isDueSoon ? Icons.access_time_rounded : Icons.calendar_today_rounded),
                      size: 16,
                      color: s.isOverdue
                          ? AppColors.danger
                          : (s.isDueSoon ? AppColors.warning : AppColors.success),
                    ),
                  ),
                  title: Text(
                    s.customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  subtitle: Text(
                    '${s.siteName} • Service #${s.serviceNumber}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        DateFormatter.formatDate(s.serviceDate),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: s.isOverdue ? AppColors.danger : AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        DateFormatter.formatRemainingDays(s.serviceDate),
                        style: TextStyle(
                          fontSize: 10,
                          color: s.isOverdue
                              ? AppColors.danger
                              : (s.isDueSoon ? AppColors.warning : AppColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildRecentCustomersCard(BuildContext context, dynamic stats) {
    final List recent = stats.recentCustomers;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recently Added Customers',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ),
              TextButton(
                onPressed: () => context.go(RouteNames.customers),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Center(child: Text('No customers registered yet.')),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recent.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final c = recent[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  minVerticalPadding: 2,
                  visualDensity: _listDensity(context),
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.secondaryLight,
                    child: Text(
                      c.name.isNotEmpty ? c.name[0].toUpperCase() : 'C',
                      style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(
                    c.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  subtitle: Text(
                    '${c.city.isNotEmpty ? c.city : 'Site'} • ${c.plantType}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textMuted),
                    onPressed: () => context.go('/customers/${c.id}'),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
