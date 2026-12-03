import 'package:flutter_test/flutter_test.dart';
import 'package:mzumbefood/core/format.dart';
import 'package:mzumbefood/core/logic.dart';
import 'package:mzumbefood/data/repository.dart';
import 'package:mzumbefood/data/store.dart';
import 'package:mzumbefood/models/models.dart';

SaleLine _line({
  String name = 'Chips Mayai',
  double qty = 1,
  double unitPrice = 2000,
  double unitCost = 700,
}) =>
    SaleLine(
      menuItemId: 'chips',
      name: name,
      qty: qty,
      unitPrice: unitPrice,
      unitCostAtSale: unitCost,
      note: '',
    );

void main() {
  group('sack cycle', () {
    test('activation starts sack 8 without importing old revenue', () async {
      final store = DataStore(InMemoryRepository());
      await store.activateSackCycle();

      final settings = await store.settings().first;
      final sacks = await store.sacks().first;
      expect(settings.activated, isTrue);
      expect(settings.activeSackNumber, 8);
      expect(settings.activeSackId, 'sack-8');
      expect(sacks, hasLength(1));
      expect(sacks.single.number, 8);
      expect(sacks.single.isActive, isTrue);
      expect(sacks.single.openingPotatoStock, 110000);
    });

    test('new sales and expenses are tagged to the active sack', () async {
      final store = DataStore(InMemoryRepository());
      await store.activateSackCycle();
      final day = DateTime.now();

      await store.saveSale(
        Sale.create(
          id: 'sale-1',
          date: day,
          items: [_line()],
          note: '',
          paid: true,
        ),
      );
      await store.saveExpense(
        Expense(
          id: 'expense-1',
          date: day,
          dayKey: Fmt.dayKey(day),
          name: 'Electricity',
          amount: 5000,
          note: '',
        ),
      );

      final sale = (await store.sales().first).single;
      final expense = (await store.expenses().first).single;
      expect(sale.sackId, 'sack-8');
      expect(expense.sackId, 'sack-8');
    });

    test('closing a sack confirms profit and opens the next sack', () async {
      final store = DataStore(InMemoryRepository());
      await store.activateSackCycle();

      final next = await store.closeActiveSack(confirmedProfit: -5000);
      final settings = await store.settings().first;
      final sacks = await store.sacks().first;

      expect(next.number, 9);
      expect(next.isActive, isTrue);
      expect(settings.activeSackNumber, 9);
      expect(settings.activeSackId, 'sack-9');
      expect(sacks, hasLength(2));
      final closed = sacks.firstWhere((sack) => sack.number == 8);
      expect(closed.status, 'closed');
      expect(closed.confirmedProfit, -5000);
      expect(closed.confirmedAt, isNotNull);
    });
  });

  group('customers and orders', () {
    test('customers are deduplicated by normalized phone', () async {
      final store = DataStore(InMemoryRepository());
      final first = await store.upsertCustomer(
        name: 'Amina',
        phone: '+255 700 000 000',
        orderTotal: 2000,
      );
      final second = await store.upsertCustomer(
        name: 'Amina J',
        phone: '255700000000',
        source: 'online',
        orderTotal: 3000,
      );

      final customers = await store.customers().first;
      expect(customers, hasLength(1));
      expect(second.id, first.id);
      expect(second.orderCount, 2);
      expect(second.totalSpend, 5000);
      expect(second.source, 'online');
    });

    test('different phones are not merged just because names match', () async {
      final store = DataStore(InMemoryRepository());
      await store.upsertCustomer(name: 'Amina', phone: '0700000001');
      await store.upsertCustomer(name: 'Amina', phone: '0700000002');

      expect(await store.customers().first, hasLength(2));
    });

    test('saving an order creates and links its customer', () async {
      final store = DataStore(InMemoryRepository());
      final order = Order.create(
        id: 'order-1',
        customerId: '',
        customerName: 'Juma',
        customerPhone: '0712345678',
        source: 'online',
        items: [_line()],
      );

      final saved = await store.saveOrderWithCustomer(order);
      final customers = await store.customers().first;
      final orders = await store.orders().first;

      expect(customers, hasLength(1));
      expect(saved.customerId, customers.single.id);
      expect(orders.single.customerId, customers.single.id);
      expect(customers.single.orderCount, 1);
      expect(customers.single.totalSpend, 2000);
    });
  });

  group('inventory and money summaries', () {
    test('egg reserve is tracked separately from eggs in stock', () {
      final now = DateTime(2026, 11, 21, 10);
      final summary = eggStockSummary(
        entries: [
          EggEntry(
            id: 'e1',
            date: now,
            dayKey: Fmt.dayKey(now),
            type: 'purchase',
            trays: 1,
            cost: 9500,
          ),
          EggEntry(
            id: 'e2',
            date: now,
            dayKey: Fmt.dayKey(now),
            type: 'usage',
            eggs: 4,
          ),
          EggEntry(
            id: 'e3',
            date: now,
            dayKey: Fmt.dayKey(now),
            type: 'reserve',
            cost: 633.33,
          ),
        ],
        settings: BusinessSettings.initial,
      );
      expect(summary.purchasedEggs, 30);
      expect(summary.usedEggs, 4);
      expect(summary.stockEggs, 26);
      expect(summary.purchaseCost, 9500);
      expect(summary.reserve, closeTo(633.33, 0.01));
    });

    test('payroll counts only worked days', () {
      final now = DateTime(2026, 11, 21, 10);
      final summary = payrollSummary(
        attendance: [
          EmployeeAttendance(
            id: 'a1',
            employeeId: 'e1',
            employeeName: 'One',
            date: now,
            dayKey: Fmt.dayKey(now),
            wage: 5000,
          ),
          EmployeeAttendance(
            id: 'a2',
            employeeId: 'e2',
            employeeName: 'Two',
            date: now,
            dayKey: Fmt.dayKey(now),
            wage: 5000,
          ),
          EmployeeAttendance(
            id: 'a3',
            employeeId: 'e2',
            employeeName: 'Two',
            date: now,
            dayKey: Fmt.dayKey(now),
            wage: 5000,
            worked: false,
          ),
        ],
      );
      expect(summary.workedDays, 2);
      expect(summary.wages, 10000);
    });

    test('cash summary groups signed balance by method', () {
      final now = DateTime(2026, 11, 21, 10);
      CashTransaction entry(String id, String type, double amount, String method) =>
          CashTransaction(
            id: id,
            date: now,
            dayKey: Fmt.dayKey(now),
            type: type,
            amount: amount,
            method: method,
          );
      final summary = cashSummary(
        transactions: [
          entry('c1', 'in', 10000, 'cash'),
          entry('c2', 'out', 3000, 'mobile'),
          entry('c3', 'in', 2000, 'bank'),
        ],
      );
      expect(summary.totalIn, 12000);
      expect(summary.totalOut, 3000);
      expect(summary.balance, 9000);
      expect(summary.byMethod['cash'], 10000);
      expect(summary.byMethod['mobile'], -3000);
      expect(summary.byMethod['bank'], 2000);
    });

    test('stock summary handles purchase, usage, wastage and adjustment', () {
      final now = DateTime(2026, 11, 21, 10);
      StockMovement movement(String id, String type, double qty, double amount) =>
          StockMovement(
            id: id,
            date: now,
            dayKey: Fmt.dayKey(now),
            type: type,
            quantity: qty,
            amount: amount,
          );
      final summary = stockSummary(
        movements: [
          movement('m1', 'purchase', 100, 50000),
          movement('m2', 'usage', 30, 0),
          movement('m3', 'wastage', 5, 0),
          movement('m4', 'adjustment', -2, 0),
        ],
      );
      expect(summary.purchased, 100);
      expect(summary.used, 30);
      expect(summary.wasted, 5);
      expect(summary.adjustments, -2);
      expect(summary.balance, 63);
      expect(summary.spend, 50000);
    });

    test('sack cycle summary links sales, expenses, wages and reserve', () {
      final day = DateTime(2026, 11, 21, 10);
      final sack = Sack(
        id: 'sack-8',
        product: 'Potatoes',
        boughtDate: day,
        dayKey: Fmt.dayKey(day),
        cost: 110000,
        finishedDate: null,
        note: '',
        number: 8,
        status: 'active',
        openingPotatoStock: 110000,
      );
      final cycle = buildSackCycle(
        sack: sack,
        sales: [
          Sale.create(
            id: 'sale-1',
            date: day,
            items: [_line()],
            note: '',
            paid: true,
            sackId: sack.id,
            eggReserve: 633.33,
            plates: 1,
          ),
        ],
        expenses: [
          Expense(
            id: 'expense-1',
            date: day,
            dayKey: Fmt.dayKey(day),
            name: 'Electricity',
            amount: 500,
            note: '',
            sackId: sack.id,
          ),
        ],
        attendance: [
          EmployeeAttendance(
            id: 'a1',
            employeeId: 'e1',
            employeeName: 'One',
            date: day,
            dayKey: Fmt.dayKey(day),
            wage: 5000,
            sackId: sack.id,
          ),
        ],
      );
      expect(cycle.revenue, 2000);
      expect(cycle.ingredientCost, 700);
      expect(cycle.expensesTotal, 500);
      expect(cycle.wages, 5000);
      expect(cycle.eggReserve, closeTo(633.33, 0.01));
      expect(cycle.plates, 1);
      expect(cycle.estimatedProfit, closeTo(-114200, 0.01));
    });

    test('plates count only plate-based foods', () {
      final plates = platesForItems([
        _line(name: 'Chips Mayai', qty: 2),
        _line(name: 'Wali Maharage', qty: 1),
        _line(name: 'Boiled Egg', qty: 3),
      ]);
      expect(plates, 3);
    });
  });
}
