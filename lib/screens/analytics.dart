import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mzumbefood/core/format.dart';
import 'package:mzumbefood/core/logic.dart';
import 'package:mzumbefood/core/strings.dart';
import 'package:mzumbefood/core/theme.dart';
import 'package:mzumbefood/providers.dart';
import 'package:mzumbefood/widgets/common.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  String _period = S.thisWeek;
  static const periods = [S.thisWeek, S.thisMonth, '6 months', S.bySack];

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataProvider>();
    final points = _points(data);
    final hasData = points.any((point) =>
        point.totals.revenue > 0 ||
        point.totals.expenses > 0 ||
        point.totals.orders > 0);
    final range = _range(data, points);
    final salesInRange = data.sales
        .where((sale) => Fmt.inRange(sale.date, range.$1, range.$2))
        .toList();
    final expensesInRange = data.expenses
        .where((expense) => Fmt.inRange(expense.date, range.$1, range.$2))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final stats = foodStats(salesInRange);
    final breakdown = expenseBreakdown(expensesInRange);
    final allTotals = points.fold(
      const Totals(),
      (sum, point) => Totals(
        revenue: sum.revenue + point.totals.revenue,
        ingredientCost: sum.ingredientCost + point.totals.ingredientCost,
        expenses: sum.expenses + point.totals.expenses,
        orders: sum.orders + point.totals.orders,
      ),
    );
    final sticks = data.mishkakiSales
        .where((item) => Fmt.inRange(item.date, range.$1, range.$2))
        .fold<double>(0, (sum, item) => sum + item.sticksSold);
    final sackCycles = data.sacks
        .where((sack) => sack.number != null || sack.status != 'legacy')
        .map((sack) => buildSackCycle(
              sack: sack,
              sales: data.sales,
              expenses: data.expenses,
              attendance: data.attendance,
            ))
        .toList()
      ..sort((a, b) => b.sack.boughtDate.compareTo(a.sack.boughtDate));

    return Scaffold(
      body: data.isLoading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: GradientHeader(
                    title: S.analytics,
                    subtitle: 'Revenue, expenses, profit, sacks and demand',
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: periods
                            .map(
                              (period) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(period),
                                  selected: _period == period,
                                  onSelected: (_) =>
                                      setState(() => _period = period),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                ),
                if (!hasData)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.insert_chart,
                      title: 'No numbers yet',
                      message: S.noAnalytics,
                    ),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                      child: Column(
                        children: [
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 1.5,
                            children: [
                              SummaryCard(
                                label: S.revenue,
                                value: allTotals.revenue,
                                icon: Icons.attach_money,
                                color: AppColors.primaryDark,
                              ),
                              SummaryCard(
                                label: S.expenses,
                                value: allTotals.expenses,
                                icon: Icons.receipt_long,
                                color: AppColors.accent,
                              ),
                              SummaryCard(
                                label: S.profit,
                                value: allTotals.netProfit,
                                icon: Icons.trending_up,
                                color: AppColors.success,
                              ),
                              SummaryCard(
                                label: S.orders,
                                value: allTotals.orders.toDouble(),
                                icon: Icons.shopping_bag,
                                color: AppColors.primary,
                                monetary: false,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _ChartCard(
                            title: 'Revenue / expenses / profit',
                            subtitle: 'Bar comparison by $_period',
                            child: SizedBox(
                              height: 230,
                              child: BarChart(
                                BarChartData(
                                  alignment: BarChartAlignment.spaceAround,
                                  maxY: _maxY(points),
                                  barTouchData: BarTouchData(
                                    touchTooltipData: BarTouchTooltipData(
                                      getTooltipItem:
                                          (group, groupIndex, rod, rodIndex) {
                                        final labels = [S.revenue, S.expenses, S.profit];
                                        return BarTooltipItem(
                                          '${points[group.x].label}\n${labels[rodIndex]}: ${Fmt.money(rod.toY)}',
                                          const TextStyle(color: Colors.white, fontSize: 11),
                                        );
                                      },
                                    ),
                                  ),
                                  titlesData: FlTitlesData(
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 44,
                                        getTitlesWidget: (value, _) => Text(
                                          value >= 1000 ? '${(value / 1000).round()}k' : value.toStringAsFixed(0),
                                          style: const TextStyle(fontSize: 9, color: AppColors.muted),
                                        ),
                                      ),
                                    ),
                                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (value, _) {
                                          final i = value.toInt();
                                          if (i < 0 || i >= points.length) return const SizedBox();
                                          return Padding(
                                            padding: const EdgeInsets.only(top: 6),
                                            child: Text(points[i].label,
                                                style: const TextStyle(fontSize: 10, color: AppColors.muted)),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  borderData: FlBorderData(show: false),
                                  gridData: FlGridData(
                                    drawVerticalLine: false,
                                    getDrawingHorizontalLine: (_) => const FlLine(
                                      color: AppColors.line,
                                      strokeWidth: 1,
                                    ),
                                  ),
                                  barGroups: List.generate(points.length, (index) {
                                    final t = points[index].totals;
                                    return BarChartGroupData(
                                      x: index,
                                      barRods: [
                                        _rod(t.revenue, AppColors.primaryDark),
                                        _rod(t.expenses, AppColors.accent),
                                        _rod(t.netProfit < 0 ? 0 : t.netProfit, AppColors.success),
                                      ],
                                    );
                                  }),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _ChartCard(
                            title: 'Profit trend',
                            subtitle: 'Line view for quick direction',
                            child: SizedBox(
                              height: 180,
                              child: LineChart(
                                LineChartData(
                                  minY: _minProfit(points),
                                  maxY: _maxProfit(points),
                                  gridData: FlGridData(
                                    drawVerticalLine: false,
                                    getDrawingHorizontalLine: (_) =>
                                        const FlLine(color: AppColors.line, strokeWidth: 1),
                                  ),
                                  borderData: FlBorderData(show: false),
                                  titlesData: FlTitlesData(
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 44,
                                        getTitlesWidget: (value, _) => Text(
                                          value >= 1000 || value <= -1000
                                              ? '${(value / 1000).round()}k'
                                              : value.toStringAsFixed(0),
                                          style: const TextStyle(fontSize: 9, color: AppColors.muted),
                                        ),
                                      ),
                                    ),
                                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (value, _) {
                                          final i = value.toInt();
                                          if (i < 0 || i >= points.length) return const SizedBox();
                                          return Padding(
                                            padding: const EdgeInsets.only(top: 6),
                                            child: Text(points[i].label,
                                                style: const TextStyle(fontSize: 10, color: AppColors.muted)),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  lineBarsData: [
                                    LineChartBarData(
                                      spots: List.generate(points.length,
                                          (i) => FlSpot(i.toDouble(), points[i].totals.netProfit)),
                                      isCurved: true,
                                      color: AppColors.success,
                                      barWidth: 3,
                                      dotData: const FlDotData(show: true),
                                      belowBarData: BarAreaData(
                                        show: true,
                                        color: AppColors.success.withValues(alpha: 0.12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (sackCycles.isNotEmpty) _SackPerformanceCard(cycles: sackCycles),
                          if (sackCycles.isNotEmpty) const SizedBox(height: 12),
                          _ChartCard(
                            title: 'Expense breakdown',
                            subtitle: 'Where money is going in this period',
                            child: breakdown.isEmpty
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: Text('No expenses in this period.'),
                                  )
                                : Column(
                                    children: [
                                      SizedBox(
                                        height: 190,
                                        child: PieChart(
                                          PieChartData(
                                            sectionsSpace: 2,
                                            centerSpaceRadius: 34,
                                            sections: _expenseSections(breakdown),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      ...breakdown.entries.take(6).map((entry) {
                                        final max = breakdown.values.first;
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 8),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(child: Text(entry.key, maxLines: 1, overflow: TextOverflow.ellipsis)),
                                                  Text(Fmt.money(entry.value),
                                                      style: const TextStyle(
                                                          fontWeight: FontWeight.w800, color: AppColors.accent)),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              LinearProgressIndicator(
                                                value: max <= 0 ? 0 : (entry.value / max).clamp(0, 1),
                                                minHeight: 7,
                                                color: AppColors.accent,
                                                backgroundColor: AppColors.accentSoft,
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: 12),
                          SoftCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SectionTitle(title: 'Expenses in this period', action: Text('${expensesInRange.length}')),
                                const SizedBox(height: 8),
                                if (expensesInRange.isEmpty)
                                  const Text('No expenses in this period.', style: TextStyle(color: AppColors.muted))
                                else
                                  ...expensesInRange.take(12).map((expense) => Padding(
                                        padding: const EdgeInsets.only(bottom: 8),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(expense.name,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                          fontWeight: FontWeight.w700, color: AppColors.ink)),
                                                  Text(
                                                    '${Fmt.date(expense.date)} • ${expense.category}',
                                                    style: const TextStyle(color: AppColors.muted, fontSize: 11),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Text(Fmt.money(expense.amount),
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w900, color: AppColors.accent)),
                                          ],
                                        ),
                                      )),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          SoftCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SectionTitle(title: 'Demand and totals'),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _TotalChip('Orders', Fmt.number(allTotals.orders.toDouble())),
                                    _TotalChip('Mishkaki sticks', Fmt.number(sticks)),
                                    ...stats.take(6).map((stat) => _TotalChip(stat.name, Fmt.number(stat.units))),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          SoftCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SectionTitle(title: 'Food demand ranking'),
                                const SizedBox(height: 8),
                                if (stats.isEmpty)
                                  const Text('No food sales in this period.', style: TextStyle(color: AppColors.muted))
                                else
                                  ...List.generate(stats.length, (index) {
                                    final stat = stats[index];
                                    final max = stats.first.units <= 0 ? 1.0 : stats.first.units;
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text('${index + 1}. ${stat.emoji} ${stat.name}',
                                                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                                              const Spacer(),
                                              Text('${Fmt.number(stat.units)} sold',
                                                  style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          LinearProgressIndicator(
                                            value: (stat.units / max).clamp(0, 1),
                                            minHeight: 7,
                                            color: AppColors.primaryDark,
                                            backgroundColor: AppColors.blueSoft,
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  List<({String label, Totals totals})> _points(DataProvider data) {
    final now = DateTime.now();
    final args = (
      sales: data.sales,
      expenses: data.expenses,
      mishkaki: data.mishkakiSales,
      payments: data.debtPayments,
    );
    if (_period == S.thisWeek) {
      return dailyPoints(
        start: Fmt.startOfWeek(now),
        days: 7,
        sales: args.sales,
        expenses: args.expenses,
        mishkaki: args.mishkaki,
        payments: args.payments,
      ).map((point) => (label: point.label, totals: point.totals)).toList();
    }
    if (_period == S.thisMonth) {
      return List.generate(4, (index) {
        final start = DateTime(now.year, now.month, 1 + index * 7);
        final end = DateTime(start.year, start.month, start.day + 7);
        return (
          label: 'W${index + 1}',
          totals: totalsFor(
            sales: args.sales,
            expenses: args.expenses,
            mishkaki: args.mishkaki,
            payments: args.payments,
            from: start,
            to: end,
          ),
        );
      });
    }
    if (_period == '6 months') {
      return List.generate(6, (index) {
        final month = DateTime(now.year, now.month - 5 + index, 1);
        final next = DateTime(month.year, month.month + 1, 1);
        return (
          label: Fmt.shortDate(month).replaceAll(' ', ''),
          totals: totalsFor(
            sales: args.sales,
            expenses: args.expenses,
            mishkaki: args.mishkaki,
            payments: args.payments,
            from: month,
            to: next,
          ),
        );
      });
    }
    final sacks = [...data.sacks]
      ..sort((a, b) => b.boughtDate.compareTo(a.boughtDate));
    if (sacks.isEmpty) {
      return [
        (
          label: 'No sacks',
          totals: totalsFor(
            sales: args.sales,
            expenses: args.expenses,
            mishkaki: args.mishkaki,
            payments: args.payments,
          ),
        ),
      ];
    }
    return sacks.take(8).map((sack) {
      final cycle = buildSackCycle(
        sack: sack,
        sales: data.sales,
        expenses: data.expenses,
        attendance: data.attendance,
      );
      return (
        label: 'S${sack.number ?? '?'}',
        totals: Totals(
          revenue: cycle.revenue,
          ingredientCost: cycle.ingredientCost + cycle.sackCost,
          expenses: cycle.expensesTotal + cycle.wages,
          orders: cycle.sales.length,
        ),
      );
    }).toList().reversed.toList();
  }

  (DateTime, DateTime) _range(
    DataProvider data,
    List<({String label, Totals totals})> points,
  ) {
    final now = DateTime.now();
    if (_period == S.thisWeek) return (Fmt.startOfWeek(now), Fmt.endOfWeek(now));
    if (_period == S.thisMonth) return (Fmt.startOfMonth(now), Fmt.endOfMonth(now));
    if (_period == '6 months') return (DateTime(now.year, now.month - 5, 1), Fmt.endOfMonth(now));
    if (data.sacks.isEmpty) return (DateTime(2020), now.add(const Duration(days: 1)));
    final sacks = [...data.sacks]..sort((a, b) => a.boughtDate.compareTo(b.boughtDate));
    final last = [...data.sacks]..sort((a, b) => b.boughtDate.compareTo(a.boughtDate));
    final end = last.first.finishedDate ?? now.add(const Duration(days: 1));
    return (sacks.first.boughtDate, end.add(const Duration(days: 1)));
  }

  double _maxY(List<({String label, Totals totals})> points) {
    var max = 1000.0;
    for (final point in points) {
      final profit = point.totals.netProfit < 0 ? 0.0 : point.totals.netProfit;
      max = [max, point.totals.revenue, point.totals.expenses, profit].reduce((a, b) => a > b ? a : b);
    }
    return max * 1.25;
  }

  double _maxProfit(List<({String label, Totals totals})> points) {
    var max = 1000.0;
    for (final point in points) {
      if (point.totals.netProfit > max) max = point.totals.netProfit;
    }
    return max * 1.2;
  }

  double _minProfit(List<({String label, Totals totals})> points) {
    var min = 0.0;
    for (final point in points) {
      if (point.totals.netProfit < min) min = point.totals.netProfit;
    }
    return min < 0 ? min * 1.2 : 0;
  }

  BarChartRodData _rod(double y, Color color) => BarChartRodData(
        toY: y,
        color: color,
        width: 8,
        borderRadius: BorderRadius.circular(4),
      );

  List<PieChartSectionData> _expenseSections(Map<String, double> breakdown) {
    final colors = [
      AppColors.accent,
      AppColors.primaryDark,
      AppColors.primary,
      AppColors.success,
      AppColors.danger,
      AppColors.muted,
    ];
    final entries = breakdown.entries.take(6).toList();
    final total = entries.fold(0.0, (sum, e) => sum + e.value);
    return List.generate(entries.length, (index) {
      final entry = entries[index];
      final pct = total <= 0 ? 0 : (entry.value / total * 100);
      return PieChartSectionData(
        value: entry.value,
        color: colors[index % colors.length],
        radius: 42,
        title: pct >= 10 ? '${pct.round()}%' : '',
        titleStyle: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
      );
    });
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _ChartCard({required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) => SoftCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(title: title),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 10),
            const Wrap(
              spacing: 12,
              children: [
                _LegendDot(AppColors.primaryDark, S.revenue),
                _LegendDot(AppColors.accent, S.expenses),
                _LegendDot(AppColors.success, S.profit),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      );
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot(this.color, this.label);

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        ],
      );
}

class _TotalChip extends StatelessWidget {
  final String label;
  final String value;
  const _TotalChip(this.label, this.value);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: AppColors.blueSoft, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.primaryDark)),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        ]),
      );
}

class _SackPerformanceCard extends StatelessWidget {
  final List<SackCycleSummary> cycles;
  const _SackPerformanceCard({required this.cycles});

  @override
  Widget build(BuildContext context) {
    final shown = cycles.take(6).toList().reversed.toList();
    final max = shown.fold<double>(1, (m, c) {
      final v = c.revenue > c.expensesTotal + c.wages + c.sackCost ? c.revenue : c.expensesTotal + c.wages + c.sackCost;
      return v > m ? v : m;
    });
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(title: 'Per-sack performance'),
          const SizedBox(height: 4),
          const Text('Revenue, cost and estimated profit per sack cycle.',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 12),
          SizedBox(
            height: 210,
            child: BarChart(
              BarChartData(
                maxY: max * 1.25,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(drawVerticalLine: false, getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.line, strokeWidth: 1)),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 42, getTitlesWidget: (v, _) => Text(v >= 1000 ? '${(v / 1000).round()}k' : '${v.round()}', style: const TextStyle(fontSize: 9, color: AppColors.muted)))),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, _) {
                    final i = v.toInt();
                    if (i < 0 || i >= shown.length) return const SizedBox();
                    return Padding(padding: const EdgeInsets.only(top: 6), child: Text('S${shown[i].sack.number ?? '?'}', style: const TextStyle(fontSize: 10, color: AppColors.muted)));
                  })),
                ),
                barGroups: List.generate(shown.length, (i) {
                  final c = shown[i];
                  final cost = c.sackCost + c.expensesTotal + c.wages + c.ingredientCost;
                  final profit = c.estimatedProfit < 0 ? 0.0 : c.estimatedProfit;
                  return BarChartGroupData(x: i, barRods: [
                    BarChartRodData(toY: c.revenue, color: AppColors.primaryDark, width: 8, borderRadius: BorderRadius.circular(4)),
                    BarChartRodData(toY: cost, color: AppColors.accent, width: 8, borderRadius: BorderRadius.circular(4)),
                    BarChartRodData(toY: profit, color: AppColors.success, width: 8, borderRadius: BorderRadius.circular(4)),
                  ]);
                }),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ...cycles.take(4).map((c) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Sack ${c.sack.number ?? '?'} ${c.sack.status}',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
                    ),
                    Text(Fmt.money(c.estimatedProfit),
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: c.estimatedProfit >= 0 ? AppColors.success : AppColors.danger)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
