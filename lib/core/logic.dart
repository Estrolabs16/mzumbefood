import 'package:mzumbefood/core/format.dart';
import 'package:mzumbefood/models/models.dart';

class Totals {
  final double revenue;
  final double ingredientCost;
  final double expenses;
  final int orders;

  const Totals({
    this.revenue = 0,
    this.ingredientCost = 0,
    this.expenses = 0,
    this.orders = 0,
  });

  double get netProfit => revenue - ingredientCost - expenses;

  Totals copyWith({
    double? revenue,
    double? ingredientCost,
    double? expenses,
    int? orders,
  }) =>
      Totals(
        revenue: revenue ?? this.revenue,
        ingredientCost: ingredientCost ?? this.ingredientCost,
        expenses: expenses ?? this.expenses,
        orders: orders ?? this.orders,
      );
}

bool _matches(DateTime date, DateTime? from, DateTime? to) =>
    (from == null || !date.isBefore(from)) &&
    (to == null || date.isBefore(to));

Totals totalsFor({
  required Iterable<Sale> sales,
  required Iterable<Expense> expenses,
  required Iterable<MishkakiSale> mishkaki,
  required Iterable<DebtPayment> payments,
  DateTime? from,
  DateTime? to,
}) {
  var revenue = 0.0;
  var cost = 0.0;
  var orders = 0;
  for (final sale in sales) {
    if (!_matches(sale.date, from, to)) continue;
    revenue += sale.total;
    cost += sale.cost;
    orders += sale.items.fold<int>(0, (sum, item) => sum + item.qty.round());
  }
  for (final item in mishkaki) {
    if (!_matches(item.date, from, to)) continue;
    revenue += item.revenue;
    cost += item.cost;
  }
  var expenseTotal = 0.0;
  for (final payment in payments) {
    if (!_matches(payment.date, from, to)) continue;
    if (payment.direction == DebtDirection.iOweThem) {
      expenseTotal += payment.amount;
    } else {
      revenue += payment.amount;
    }
  }
  for (final expense in expenses) {
    if (!_matches(expense.date, from, to)) continue;
    expenseTotal += expense.amount;
  }
  return Totals(
    revenue: revenue,
    ingredientCost: cost,
    expenses: expenseTotal,
    orders: orders,
  );
}

class SackDay {
  final DateTime date;
  final double revenue;
  final double ingredientCost;
  final double sackCost;

  const SackDay({
    required this.date,
    required this.revenue,
    required this.ingredientCost,
    required this.sackCost,
  });

  double get profit => revenue - ingredientCost - sackCost;
}

class SackStats {
  final Sack sack;
  final List<Sale> sales;
  final List<SackDay> days;
  final double revenue;
  final double ingredientCost;
  final double sackCost;
  final double expenses;
  final double wages;
  final int orders;
  final double plates;

  const SackStats({
    required this.sack,
    required this.sales,
    required this.days,
    required this.revenue,
    required this.ingredientCost,
    required this.sackCost,
    this.expenses = 0,
    this.wages = 0,
    this.orders = 0,
    this.plates = 0,
  });

  double get profit => revenue - ingredientCost - sackCost - expenses - wages;
}

List<SackStats> buildSackStats({
  required Iterable<Sack> sacks,
  required Iterable<Sale> sales,
  Iterable<Expense> expenses = const [],
  Iterable<EmployeeAttendance> attendance = const [],
}) {
  final allSales = sales.toList();
  final allExpenses = expenses.toList();
  final allAttendance = attendance.toList();
  final stats = sacks.map((sack) {
    final start = Fmt.startOfDay(sack.boughtDate);
    final finish = Fmt.startOfDay(sack.finishedDate ?? DateTime.now());
    final end = finish.add(const Duration(days: 1));
    final span = end.difference(start).inDays < 1 ? 1 : end.difference(start).inDays;

    final linked = allSales
        .where(
          (sale) =>
              sale.sackId == sack.id &&
              !sale.date.isBefore(start) &&
              sale.date.isBefore(end),
        )
        .toList();
    final attributed = linked.isNotEmpty
        ? linked
        : allSales
            .where(
              (sale) =>
                  (sale.sackId == null || sale.sackId!.isEmpty) &&
                  !sale.date.isBefore(start) &&
                  sale.date.isBefore(end),
            )
            .toList();
    final linkedExpenses = allExpenses
        .where((expense) => expense.sackId == sack.id)
        .toList();
    final attributedExpenses = linkedExpenses.isNotEmpty
        ? linkedExpenses
        : allExpenses
            .where(
              (expense) =>
                  (expense.sackId == null || expense.sackId!.isEmpty) &&
                  !expense.date.isBefore(start) &&
                  expense.date.isBefore(end),
            )
            .toList();
    final linkedAttendance = allAttendance
        .where((entry) => entry.sackId == sack.id && entry.worked)
        .toList();
    final attributedAttendance = linkedAttendance.isNotEmpty
        ? linkedAttendance
        : allAttendance
            .where(
              (entry) =>
                  entry.worked &&
                  (entry.sackId == null || entry.sackId!.isEmpty) &&
                  !entry.date.isBefore(start) &&
                  entry.date.isBefore(end),
            )
            .toList();

    final perDay = sack.cost / span;
    final days = <SackDay>[];
    for (var day = start; day.isBefore(end); day = day.add(const Duration(days: 1))) {
      final daySales =
          attributed.where((sale) => Fmt.sameDay(sale.date, day)).toList();
      days.add(
        SackDay(
          date: day,
          revenue: daySales.fold(0, (sum, sale) => sum + sale.total),
          ingredientCost: daySales.fold(0, (sum, sale) => sum + sale.cost),
          sackCost: perDay,
        ),
      );
    }

    return SackStats(
      sack: sack,
      sales: attributed,
      days: days,
      revenue: attributed.fold(0, (sum, sale) => sum + sale.total),
      ingredientCost: attributed.fold(0, (sum, sale) => sum + sale.cost),
      sackCost: sack.cost,
      expenses: attributedExpenses.fold(0, (sum, e) => sum + e.amount),
      wages: attributedAttendance.fold(0, (sum, e) => sum + e.wage),
      orders: attributed.fold<int>(
        0,
        (sum, sale) => sum + sale.items.fold<int>(0, (s, item) => s + item.qty.round()),
      ),
      plates: attributed.fold(
        0,
        (sum, sale) => sum + (sale.plates > 0 ? sale.plates : platesForItems(sale.items)),
      ),
    );
  }).toList()
    ..sort((a, b) => b.sack.boughtDate.compareTo(a.sack.boughtDate));
  return stats;
}

class DayPoint {
  final DateTime date;
  final Totals totals;

  const DayPoint({required this.date, required this.totals});

  String get label => Fmt.shortDate(date);
}

List<DayPoint> dailyPoints({
  required DateTime start,
  required int days,
  required Iterable<Sale> sales,
  required Iterable<Expense> expenses,
  required Iterable<MishkakiSale> mishkaki,
  required Iterable<DebtPayment> payments,
}) {
  final points = <DayPoint>[];
  for (var i = 0; i < days; i++) {
    final day = DateTime(start.year, start.month, start.day + i);
    final next = DateTime(day.year, day.month, day.day + 1);
    points.add(
      DayPoint(
        date: day,
        totals: totalsFor(
          sales: sales,
          expenses: expenses,
          mishkaki: mishkaki,
          payments: payments,
          from: day,
          to: next,
        ),
      ),
    );
  }
  return points;
}

class FoodStat {
  final String name;
  final String emoji;
  final double units;
  final double revenue;
  final double profit;

  const FoodStat({
    required this.name,
    required this.emoji,
    required this.units,
    required this.revenue,
    required this.profit,
  });
}

List<FoodStat> foodStats(Iterable<Sale> sales) {
  final map = <String, FoodStat>{};
  for (final sale in sales) {
    for (final line in sale.items) {
      final existing = map[line.name];
      map[line.name] = FoodStat(
        name: line.name,
        emoji: _emojiFor(line.name),
        units: (existing?.units ?? 0) + line.qty,
        revenue: (existing?.revenue ?? 0) + line.total,
        profit: (existing?.profit ?? 0) + (line.total - line.cost),
      );
    }
  }
  final stats = map.values.toList()
    ..sort((a, b) => b.units.compareTo(a.units));
  return stats;
}

String _emojiFor(String name) {
  final lower = name.toLowerCase();
  if (lower.contains('mishkaki')) return '🍢';
  if (lower.contains('egg') || lower.contains('mayai')) return '🥚';
  if (lower.contains('chips') || lower.contains('kavu')) return '🍟';
  if (lower.contains('rice') || lower.contains('wali')) return '🍚';
  if (lower.contains('drink') || lower.contains('juice')) return '🥤';
  return '🍽️';
}

Map<String, double> expenseBreakdown(Iterable<Expense> expenses) {
  final map = <String, double>{};
  for (final expense in expenses) {
    map[expense.name] = (map[expense.name] ?? 0) + expense.amount;
  }
  final sorted = Map<String, double>.fromEntries(
    map.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
  );
  return sorted;
}

double paidForDebt(String debtId, Iterable<DebtPayment> payments) => payments
    .where((payment) => payment.debtId == debtId)
    .fold(0, (sum, payment) => sum + payment.amount);

double outstandingDebt(
  Iterable<Debt> debts,
  Iterable<DebtPayment> payments,
) =>
    debts.fold(0, (sum, debt) {
      if (debt.paid) return sum;
      final remaining = debt.amount - paidForDebt(debt.id, payments);
      return sum + (remaining > 0 ? remaining : 0);
    });

double outstandingDebtFor(
  Iterable<Debt> debts,
  Iterable<DebtPayment> payments,
  DebtDirection direction,
) =>
    debts
        .where((debt) => debt.direction == direction)
        .fold(0, (sum, debt) {
      if (debt.paid) return sum;
      final remaining = debt.amount - paidForDebt(debt.id, payments);
      return sum + (remaining > 0 ? remaining : 0);
    });

class PersonalSummary {
  final double income;
  final double spending;
  final double balance;

  const PersonalSummary({
    required this.income,
    required this.spending,
    required this.balance,
  });
}

PersonalSummary personalSummary({
  required Iterable<PersonalIncome> income,
  required Iterable<PersonalExpense> expenses,
  DateTime? from,
  DateTime? to,
}) {
  var incomeTotal = 0.0;
  var spending = 0.0;
  for (final entry in income) {
    if (_matches(entry.date, from, to)) incomeTotal += entry.amount;
  }
  for (final entry in expenses) {
    if (_matches(entry.date, from, to)) spending += entry.amount;
  }
  return PersonalSummary(
    income: incomeTotal,
    spending: spending,
    balance: incomeTotal - spending,
  );
}

double average(Iterable<double> values) {
  final list = values.toList();
  if (list.isEmpty) return 0;
  return list.fold<double>(0, (sum, value) => sum + value) / list.length;
}

class SackCycleSummary {
  final Sack sack;
  final List<Sale> sales;
  final List<Expense> expenses;
  final List<EmployeeAttendance> attendance;
  final double revenue;
  final double ingredientCost;
  final double sackCost;
  final double expensesTotal;
  final double wages;
  final double eggReserve;
  final double plates;

  const SackCycleSummary({
    required this.sack,
    required this.sales,
    required this.expenses,
    required this.attendance,
    required this.revenue,
    required this.ingredientCost,
    required this.sackCost,
    required this.expensesTotal,
    required this.wages,
    required this.eggReserve,
    required this.plates,
  });

  double get estimatedProfit =>
      revenue - ingredientCost - sackCost - expensesTotal - wages;

  double get confirmedProfit => sack.confirmedProfit ?? estimatedProfit;

  bool get isClosed => sack.status == 'closed' || sack.finishedDate != null;
}

SackCycleSummary buildSackCycle({
  required Sack sack,
  required Iterable<Sale> sales,
  required Iterable<Expense> expenses,
  Iterable<EmployeeAttendance> attendance = const [],
  DateTime? from,
  DateTime? to,
}) {
  final sackSales = sales
      .where((sale) => sale.sackId == sack.id)
      .where((sale) => from == null || !sale.date.isBefore(from))
      .where((sale) => to == null || sale.date.isBefore(to))
      .toList();
  final sackExpenses = expenses
      .where((expense) => expense.sackId == sack.id)
      .where((expense) => from == null || !expense.date.isBefore(from))
      .where((expense) => to == null || expense.date.isBefore(to))
      .toList();
  final sackAttendance = attendance
      .where((entry) => entry.sackId == sack.id && entry.worked)
      .where((entry) => from == null || !entry.date.isBefore(from))
      .where((entry) => to == null || entry.date.isBefore(to))
      .toList();
  return SackCycleSummary(
    sack: sack,
    sales: sackSales,
    expenses: sackExpenses,
    attendance: sackAttendance,
    revenue: sackSales.fold(0, (sum, sale) => sum + sale.total),
    ingredientCost: sackSales.fold(0, (sum, sale) => sum + sale.cost),
    sackCost: sack.cost,
    expensesTotal: sackExpenses.fold(0, (sum, expense) => sum + expense.amount),
    wages: sackAttendance.fold(0, (sum, entry) => sum + entry.wage),
    eggReserve: sackSales.fold(0, (sum, sale) => sum + sale.eggReserve),
    plates: sackSales.fold(
      0,
      (sum, sale) => sum + (sale.plates > 0 ? sale.plates : platesForItems(sale.items)),
    ),
  );
}

class EggStockSummary {
  final int purchasedEggs;
  final int usedEggs;
  final int adjustmentEggs;
  final int stockEggs;
  final double purchaseCost;
  final double reserve;

  const EggStockSummary({
    required this.purchasedEggs,
    required this.usedEggs,
    required this.adjustmentEggs,
    required this.stockEggs,
    required this.purchaseCost,
    required this.reserve,
  });
}

EggStockSummary eggStockSummary({
  required Iterable<EggEntry> entries,
  required BusinessSettings settings,
}) {
  var purchased = 0;
  var used = 0;
  var adjustment = 0;
  var cost = 0.0;
  var reserve = 0.0;
  for (final entry in entries) {
    switch (entry.type) {
      case 'purchase':
        purchased += entry.trays * settings.eggTraySize + entry.eggs;
        cost += entry.cost;
        break;
      case 'usage':
        used += entry.eggs;
        break;
      case 'adjustment':
        adjustment += entry.eggs;
        break;
      case 'reserve':
        reserve += entry.cost;
        break;
    }
  }
  return EggStockSummary(
    purchasedEggs: purchased,
    usedEggs: used,
    adjustmentEggs: adjustment,
    stockEggs: purchased + adjustment - used,
    purchaseCost: cost,
    reserve: reserve,
  );
}

class PayrollSummary {
  final int workedDays;
  final double wages;
  final List<EmployeeAttendance> entries;

  const PayrollSummary({
    required this.workedDays,
    required this.wages,
    required this.entries,
  });
}

PayrollSummary payrollSummary({
  required Iterable<EmployeeAttendance> attendance,
  DateTime? from,
  DateTime? to,
  String? sackId,
}) {
  final entries = attendance
      .where((entry) => entry.worked)
      .where((entry) => sackId == null || entry.sackId == sackId)
      .where((entry) => from == null || !entry.date.isBefore(from))
      .where((entry) => to == null || entry.date.isBefore(to))
      .toList();
  return PayrollSummary(
    workedDays: entries.length,
    wages: entries.fold(0, (sum, entry) => sum + entry.wage),
    entries: entries,
  );
}

class CashSummary {
  final double totalIn;
  final double totalOut;
  final double balance;
  final Map<String, double> byMethod;

  const CashSummary({
    required this.totalIn,
    required this.totalOut,
    required this.balance,
    required this.byMethod,
  });
}

CashSummary cashSummary({
  required Iterable<CashTransaction> transactions,
  DateTime? from,
  DateTime? to,
}) {
  var totalIn = 0.0;
  var totalOut = 0.0;
  final byMethod = <String, double>{};
  for (final entry in transactions) {
    if (!_matches(entry.date, from, to)) continue;
    if (entry.type == 'in') {
      totalIn += entry.amount;
    } else {
      totalOut += entry.amount;
    }
    byMethod[entry.method] =
        (byMethod[entry.method] ?? 0) + entry.signedAmount;
  }
  return CashSummary(
    totalIn: totalIn,
    totalOut: totalOut,
    balance: totalIn - totalOut,
    byMethod: byMethod,
  );
}

class StockSummary {
  final double purchased;
  final double used;
  final double wasted;
  final double adjustments;
  final double balance;
  final double spend;

  const StockSummary({
    required this.purchased,
    required this.used,
    required this.wasted,
    required this.adjustments,
    required this.balance,
    required this.spend,
  });
}

StockSummary stockSummary({
  required Iterable<StockMovement> movements,
  String item = 'Potatoes',
  DateTime? from,
  DateTime? to,
}) {
  var purchased = 0.0;
  var used = 0.0;
  var wasted = 0.0;
  var adjustments = 0.0;
  var spend = 0.0;
  for (final entry in movements) {
    if (entry.item != item) continue;
    if (!_matches(entry.date, from, to)) continue;
    switch (entry.type) {
      case 'purchase':
        purchased += entry.quantity;
        spend += entry.amount;
        break;
      case 'usage':
        used += entry.quantity;
        break;
      case 'wastage':
        wasted += entry.quantity;
        break;
      case 'adjustment':
        adjustments += entry.quantity;
        break;
    }
  }
  return StockSummary(
    purchased: purchased,
    used: used,
    wasted: wasted,
    adjustments: adjustments,
    balance: purchased + adjustments - used - wasted,
    spend: spend,
  );
}

double platesForItems(Iterable<SaleLine> items) => items.fold(0, (sum, item) {
      final name = item.name.toLowerCase();
      final isPlate = name.contains('chips') ||
          name.contains('rice') ||
          name.contains('wali') ||
          name.contains('kavu');
      return sum + (isPlate ? item.qty : 0);
    });

