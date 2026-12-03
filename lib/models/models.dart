import 'package:mzumbefood/core/format.dart';
import 'package:mzumbefood/core/serialization.dart';

enum DebtDirection {
  theyOweMe('theyOweMe'),
  iOweThem('iOweThem');

  const DebtDirection(this.value);

  final String value;

  static DebtDirection fromValue(String? value) =>
      value == 'iOweThem' ? iOweThem : theyOweMe;
}

class Ingredient {
  final String id;
  final String name;
  final double packPrice;
  final double packQuantity;

  const Ingredient({
    required this.id,
    required this.name,
    required this.packPrice,
    required this.packQuantity,
  });

  double get costPerUnit =>
      packQuantity <= 0 ? 0 : packPrice / packQuantity;

  Map<String, dynamic> toMap() => {
        'name': name,
        'packPrice': packPrice,
        'packQuantity': packQuantity,
        'costPerUnit': costPerUnit,
      };

  factory Ingredient.fromMap(String id, Map<String, dynamic> map) => Ingredient(
        id: id,
        name: asString(map['name']),
        packPrice: asNum(map['packPrice']),
        packQuantity: asNum(map['packQuantity'], 1),
      );

  Ingredient copyWith({
    String? name,
    double? packPrice,
    double? packQuantity,
  }) =>
      Ingredient(
        id: id,
        name: name ?? this.name,
        packPrice: packPrice ?? this.packPrice,
        packQuantity: packQuantity ?? this.packQuantity,
      );
}

class IngredientLink {
  final String ingredientId;
  final double quantity;

  const IngredientLink({required this.ingredientId, required this.quantity});

  Map<String, dynamic> toMap() => {
        'ingredientId': ingredientId,
        'quantity': quantity,
      };

  factory IngredientLink.fromMap(Map<String, dynamic> map) => IngredientLink(
        ingredientId: asString(map['ingredientId']),
        quantity: asNum(map['quantity']),
      );
}

class MenuItem {
  final String id;
  final String name;
  final String category;
  final double price;
  final double otherCost;
  final List<IngredientLink> ingredients;
  final bool active;

  const MenuItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.otherCost,
    required this.ingredients,
    required this.active,
  });

  String get emoji => switch (category) {
        'Chips' => '🍟',
        'Eggs' => '🥚',
        'Rice' => '🍚',
        'Mishkaki' => '🍢',
        'Drinks' => '🥤',
        _ => '🍽️',
      };

  double unitCost(List<Ingredient> allIngredients) {
    var cost = otherCost;
    for (final link in ingredients) {
      final ingredient = allIngredients
          .where((element) => element.id == link.ingredientId)
          .firstOrNull;
      if (ingredient != null) cost += ingredient.costPerUnit * link.quantity;
    }
    return cost;
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'price': price,
        'otherCost': otherCost,
        'ingredients': ingredients.map((e) => e.toMap()).toList(),
        'active': active,
      };

  factory MenuItem.fromMap(String id, Map<String, dynamic> map) => MenuItem(
        id: id,
        name: asString(map['name']),
        category: asString(map['category'], 'Other'),
        price: asNum(map['price']),
        otherCost: asNum(map['otherCost']),
        ingredients: asList<IngredientLink>(
          map['ingredients'],
          (item) => item is Map
              ? IngredientLink.fromMap(Map<String, dynamic>.from(item))
              : null,
        ),
        active: asBool(map['active'], true),
      );
}

class SaleLine {
  final String menuItemId;
  final String name;
  final double qty;
  final double unitPrice;
  final double unitCostAtSale;
  final String note;

  const SaleLine({
    required this.menuItemId,
    required this.name,
    required this.qty,
    required this.unitPrice,
    required this.unitCostAtSale,
    required this.note,
  });

  double get total => unitPrice * qty;
  double get cost => unitCostAtSale * qty;

  Map<String, dynamic> toMap() => {
        'menuItemId': menuItemId,
        'name': name,
        'qty': qty,
        'unitPrice': unitPrice,
        'unitCostAtSale': unitCostAtSale,
        'note': note,
      };

  factory SaleLine.fromMap(Map<String, dynamic> map) => SaleLine(
        menuItemId: asString(map['menuItemId']),
        name: asString(map['name']),
        qty: asNum(map['qty'], 1),
        unitPrice: asNum(map['unitPrice']),
        unitCostAtSale: asNum(map['unitCostAtSale']),
        note: asString(map['note']),
      );
}

class Sale {
  final String id;
  final DateTime date;
  final String dayKey;
  final List<SaleLine> items;
  final double total;
  final double cost;
  final String note;
  final bool paid;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? sackId;
  final String? customerId;
  final String customerName;
  final String? orderId;
  final String source;
  final double eggReserve;
  final double plates;

  const Sale({
    required this.id,
    required this.date,
    required this.dayKey,
    required this.items,
    required this.total,
    required this.cost,
    required this.note,
    required this.paid,
    required this.createdAt,
    this.updatedAt,
    this.sackId,
    this.customerId,
    this.customerName = '',
    this.orderId,
    this.source = 'walkIn',
    this.eggReserve = 0,
    this.plates = 0,
  });

  factory Sale.create({
    required String id,
    required DateTime date,
    required List<SaleLine> items,
    required String note,
    required bool paid,
    String? sackId,
    String? customerId,
    String customerName = '',
    String? orderId,
    String source = 'walkIn',
    double eggReserve = 0,
    double plates = 0,
  }) =>
      Sale(
        id: id,
        date: date,
        dayKey: Fmt.dayKey(date),
        items: items,
        total: items.fold(0, (sum, item) => sum + item.total),
        cost: items.fold(0, (sum, item) => sum + item.cost),
        note: note,
        paid: paid,
        createdAt: DateTime.now(),
        sackId: sackId,
        customerId: customerId,
        customerName: customerName,
        orderId: orderId,
        source: source,
        eggReserve: eggReserve,
        plates: plates,
      );

  Sale copyWith({
    String? id,
    DateTime? date,
    List<SaleLine>? items,
    String? note,
    bool? paid,
    String? sackId,
    String? customerId,
    String? customerName,
    String? orderId,
    String? source,
    double? eggReserve,
    double? plates,
  }) =>
      Sale(
        id: id ?? this.id,
        date: date ?? this.date,
        dayKey: date == null ? dayKey : Fmt.dayKey(date),
        items: items ?? this.items,
        total: items == null
            ? total
            : items.fold(0, (sum, item) => sum + item.total),
        cost:
            items == null ? cost : items.fold(0, (sum, item) => sum + item.cost),
        note: note ?? this.note,
        paid: paid ?? this.paid,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        sackId: sackId ?? this.sackId,
        customerId: customerId ?? this.customerId,
        customerName: customerName ?? this.customerName,
        orderId: orderId ?? this.orderId,
        source: source ?? this.source,
        eggReserve: eggReserve ?? this.eggReserve,
        plates: plates ?? this.plates,
      );

  String get itemSummary => items
      .map((item) => '${Fmt.number(item.qty)}x ${item.name}')
      .join(', ');

  String get displayLines => items
      .map(
        (item) =>
            '${Fmt.number(item.qty)}x ${item.name} • ${Fmt.money(item.unitPrice)}',
      )
      .join('\n');

  double get profit => total - cost;

  Map<String, dynamic> toMap() => {
        'date': date,
        'dayKey': dayKey,
        'items': items.map((e) => e.toMap()).toList(),
        'total': total,
        'cost': cost,
        'note': note,
        'paid': paid,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'sackId': sackId,
        'customerId': customerId,
        'customerName': customerName,
        'orderId': orderId,
        'source': source,
        'eggReserve': eggReserve,
        'plates': plates,
      };

  factory Sale.fromMap(String id, Map<String, dynamic> map) {
    final items = asList<SaleLine>(
      map['items'],
      (item) => item is Map
          ? SaleLine.fromMap(Map<String, dynamic>.from(item))
          : null,
    );
    final date = asDate(map['date']);
    return Sale(
      id: id,
      date: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      items: items,
      total: asNum(map['total'], items.fold(0, (s, e) => s + e.total)),
      cost: asNum(map['cost'], items.fold(0, (s, e) => s + e.cost)),
      note: asString(map['note']),
      paid: asBool(map['paid'], true),
      createdAt: asDate(map['createdAt'], date),
      updatedAt: asOptionalDate(map['updatedAt']),
      sackId: map['sackId'] == null ? null : asString(map['sackId']),
      customerId: map['customerId'] == null ? null : asString(map['customerId']),
      customerName: asString(map['customerName']),
      orderId: map['orderId'] == null ? null : asString(map['orderId']),
      source: asString(map['source'], 'walkIn'),
      eggReserve: asNum(map['eggReserve']),
      plates: asNum(map['plates']),
    );
  }
}

class Expense {
  final String id;
  final DateTime date;
  final String dayKey;
  final String name;
  final double amount;
  final String note;
  final String category;
  final String? sackId;
  final bool stockCounted;
  final String? employeeId;
  final DateTime createdAt;

  Expense({
    required this.id,
    required this.date,
    required this.dayKey,
    required this.name,
    required this.amount,
    required this.note,
    this.category = 'General',
    this.sackId,
    this.stockCounted = false,
    this.employeeId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? date;

  Expense copyWith({
    String? name,
    double? amount,
    String? note,
    String? category,
    String? sackId,
    bool? stockCounted,
    String? employeeId,
  }) =>
      Expense(
        id: id,
        date: date,
        dayKey: dayKey,
        name: name ?? this.name,
        amount: amount ?? this.amount,
        note: note ?? this.note,
        category: category ?? this.category,
        sackId: sackId ?? this.sackId,
        stockCounted: stockCounted ?? this.stockCounted,
        employeeId: employeeId ?? this.employeeId,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'date': date,
        'dayKey': dayKey,
        'name': name,
        'amount': amount,
        'note': note,
        'category': category,
        'sackId': sackId,
        'stockCounted': stockCounted,
        'employeeId': employeeId,
        'createdAt': createdAt,
      };

  factory Expense.fromMap(String id, Map<String, dynamic> map) {
    final date = asDate(map['date']);
    return Expense(
      id: id,
      date: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      name: asString(map['name']),
      amount: asNum(map['amount']),
      note: asString(map['note']),
      category: asString(map['category'], 'General'),
      sackId: map['sackId'] == null ? null : asString(map['sackId']),
      stockCounted: asBool(map['stockCounted']),
      employeeId: map['employeeId'] == null ? null : asString(map['employeeId']),
      createdAt: asDate(map['createdAt'], date),
    );
  }
}

class ExpenseName {
  final String id;
  final String name;
  final double defaultAmount;
  final int useCount;

  const ExpenseName({
    required this.id,
    required this.name,
    required this.defaultAmount,
    required this.useCount,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'defaultAmount': defaultAmount,
        'useCount': useCount,
      };

  factory ExpenseName.fromMap(String id, Map<String, dynamic> map) =>
      ExpenseName(
        id: id,
        name: asString(map['name']),
        defaultAmount: asNum(map['defaultAmount']),
        useCount: asInt(map['useCount']),
      );
}

class MishkakiSale {
  final String id;
  final DateTime date;
  final String dayKey;
  final String type;
  final double sticksSold;
  final double pricePerStick;
  final double costPerStick;
  final String note;

  const MishkakiSale({
    required this.id,
    required this.date,
    required this.dayKey,
    required this.type,
    required this.sticksSold,
    required this.pricePerStick,
    required this.costPerStick,
    required this.note,
  });

  double get revenue => sticksSold * pricePerStick;
  double get cost => sticksSold * costPerStick;
  double get profit => revenue - cost;

  Map<String, dynamic> toMap() => {
        'date': date,
        'dayKey': dayKey,
        'type': type,
        'sticksSold': sticksSold,
        'pricePerStick': pricePerStick,
        'costPerStick': costPerStick,
        'note': note,
      };

  factory MishkakiSale.fromMap(String id, Map<String, dynamic> map) {
    final date = asDate(map['date']);
    return MishkakiSale(
      id: id,
      date: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      type: asString(map['type'], 'Mishkaki ya Ng\'ombe'),
      sticksSold: asNum(map['sticksSold']),
      pricePerStick: asNum(map['pricePerStick']),
      costPerStick: asNum(map['costPerStick']),
      note: asString(map['note']),
    );
  }
}

class MishkakiStock {
  final String id;
  final DateTime date;
  final String dayKey;
  final String type;
  final double quantity;
  final String unit;
  final double cost;
  final String note;

  const MishkakiStock({
    required this.id,
    required this.date,
    required this.dayKey,
    required this.type,
    required this.quantity,
    required this.unit,
    required this.cost,
    required this.note,
  });

  Map<String, dynamic> toMap() => {
        'date': date,
        'dayKey': dayKey,
        'type': type,
        'quantity': quantity,
        'unit': unit,
        'cost': cost,
        'note': note,
      };

  factory MishkakiStock.fromMap(String id, Map<String, dynamic> map) {
    final date = asDate(map['date']);
    return MishkakiStock(
      id: id,
      date: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      type: asString(map['type'], 'Mishkaki ya Ng\'ombe'),
      quantity: asNum(map['quantity']),
      unit: asString(map['unit'], 'sticks'),
      cost: asNum(map['cost']),
      note: asString(map['note']),
    );
  }
}

class Sack {
  final String id;
  final String product;
  final DateTime boughtDate;
  final String dayKey;
  final double cost;
  final DateTime? finishedDate;
  final String note;
  final int? number;
  final String status;
  final double openingPotatoStock;
  final double? confirmedProfit;
  final DateTime? confirmedAt;

  const Sack({
    required this.id,
    required this.product,
    required this.boughtDate,
    required this.dayKey,
    required this.cost,
    required this.finishedDate,
    required this.note,
    this.number,
    this.status = 'legacy',
    this.openingPotatoStock = 0,
    this.confirmedProfit,
    this.confirmedAt,
  });

  bool get isActive => status == 'active' && finishedDate == null;

  int get daysLasted {
    final end = confirmedAt ?? finishedDate ?? DateTime.now();
    final days = end.difference(boughtDate).inDays + 1;
    return days < 1 ? 1 : days;
  }

  double get costPerDay => cost / daysLasted;

  Sack copyWith({
    String? product,
    DateTime? boughtDate,
    double? cost,
    DateTime? finishedDate,
    String? note,
    int? number,
    String? status,
    double? openingPotatoStock,
    double? confirmedProfit,
    DateTime? confirmedAt,
  }) {
    final purchaseDate = boughtDate ?? this.boughtDate;
    return Sack(
      id: id,
      product: product ?? this.product,
      boughtDate: purchaseDate,
      dayKey: Fmt.dayKey(purchaseDate),
      cost: cost ?? this.cost,
      finishedDate: finishedDate ?? this.finishedDate,
      note: note ?? this.note,
      number: number ?? this.number,
      status: status ?? this.status,
      openingPotatoStock: openingPotatoStock ?? this.openingPotatoStock,
      confirmedProfit: confirmedProfit ?? this.confirmedProfit,
      confirmedAt: confirmedAt ?? this.confirmedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'product': product,
        'boughtDate': boughtDate,
        'dayKey': dayKey,
        'cost': cost,
        'finishedDate': finishedDate,
        'note': note,
        'number': number,
        'status': status,
        'openingPotatoStock': openingPotatoStock,
        'confirmedProfit': confirmedProfit,
        'confirmedAt': confirmedAt,
      };

  factory Sack.fromMap(String id, Map<String, dynamic> map) {
    final date = asDate(map['boughtDate']);
    final finished = asOptionalDate(map['finishedDate']);
    return Sack(
      id: id,
      product: asString(map['product'], 'Potatoes'),
      boughtDate: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      cost: asNum(map['cost']),
      finishedDate: finished,
      note: asString(map['note']),
      number: map['number'] == null ? null : asInt(map['number']),
      status: asString(
        map['status'],
        finished == null ? 'legacy' : 'closed',
      ),
      openingPotatoStock: asNum(map['openingPotatoStock']),
      confirmedProfit: map['confirmedProfit'] == null
          ? null
          : asNum(map['confirmedProfit']),
      confirmedAt: asOptionalDate(map['confirmedAt']),
    );
  }
}

class DebtPayment {
  final String id;
  final String debtId;
  final String customer;
  final double amount;
  final DateTime date;
  final String dayKey;
  final String note;
  final DebtDirection direction;

  const DebtPayment({
    required this.id,
    required this.debtId,
    required this.customer,
    required this.amount,
    required this.date,
    required this.dayKey,
    required this.note,
    this.direction = DebtDirection.theyOweMe,
  });

  Map<String, dynamic> toMap() => {
        'debtId': debtId,
        'customer': customer,
        'amount': amount,
        'date': date,
        'dayKey': dayKey,
        'note': note,
        'direction': direction.value,
      };

  factory DebtPayment.fromMap(String id, Map<String, dynamic> map) {
    final date = asDate(map['date']);
    return DebtPayment(
      id: id,
      debtId: asString(map['debtId']),
      customer: asString(map['customer']),
      amount: asNum(map['amount']),
      date: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      note: asString(map['note']),
      direction: DebtDirection.fromValue(asString(map['direction'])),
    );
  }
}

class Debt {
  final String id;
  final String customer;
  final String phone;
  final String reason;
  final double amount;
  final DateTime createdAt;
  final String dayKey;
  final DateTime? deadline;
  final bool paid;
  final DebtDirection direction;
  final String? customerId;
  final String type;
  final String? sackId;

  const Debt({
    required this.id,
    required this.customer,
    required this.phone,
    required this.reason,
    required this.amount,
    required this.createdAt,
    required this.dayKey,
    required this.deadline,
    required this.paid,
    this.direction = DebtDirection.theyOweMe,
    this.customerId,
    this.type = 'customer',
    this.sackId,
  });

  bool isOverdue(DateTime now, double paidAmount) =>
      !paid &&
      paidAmount < amount &&
      deadline != null &&
      deadline!.isBefore(now);

  Debt copyWith({
    bool? paid,
    DebtDirection? direction,
    String? customerId,
    String? type,
    String? sackId,
  }) =>
      Debt(
        id: id,
        customer: customer,
        phone: phone,
        reason: reason,
        amount: amount,
        createdAt: createdAt,
        dayKey: dayKey,
        deadline: deadline,
        paid: paid ?? this.paid,
        direction: direction ?? this.direction,
        customerId: customerId ?? this.customerId,
        type: type ?? this.type,
        sackId: sackId ?? this.sackId,
      );

  Map<String, dynamic> toMap() => {
        'customer': customer,
        'phone': phone,
        'reason': reason,
        'amount': amount,
        'createdAt': createdAt,
        'dayKey': dayKey,
        'deadline': deadline,
        'paid': paid,
        'direction': direction.value,
        'customerId': customerId,
        'type': type,
        'sackId': sackId,
      };

  factory Debt.fromMap(String id, Map<String, dynamic> map) {
    final date = asDate(map['createdAt']);
    return Debt(
      id: id,
      customer: asString(map['customer']),
      phone: asString(map['phone']),
      reason: asString(map['reason']),
      amount: asNum(map['amount']),
      createdAt: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      deadline: asOptionalDate(map['deadline']),
      paid: asBool(map['paid']),
      direction: DebtDirection.fromValue(asString(map['direction'])),
      customerId: map['customerId'] == null ? null : asString(map['customerId']),
      type: asString(map['type'], 'customer'),
      sackId: map['sackId'] == null ? null : asString(map['sackId']),
    );
  }
}

class PersonalExpense {
  final String id;
  final DateTime date;
  final String dayKey;
  final String name;
  final double amount;

  const PersonalExpense({
    required this.id,
    required this.date,
    required this.dayKey,
    required this.name,
    required this.amount,
  });

  Map<String, dynamic> toMap() => {
        'date': date,
        'dayKey': dayKey,
        'name': name,
        'amount': amount,
      };

  factory PersonalExpense.fromMap(String id, Map<String, dynamic> map) {
    final date = asDate(map['date']);
    return PersonalExpense(
      id: id,
      date: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      name: asString(map['name']),
      amount: asNum(map['amount']),
    );
  }
}

class PersonalIncome {
  final String id;
  final DateTime date;
  final String dayKey;
  final String source;
  final double amount;
  final String note;

  const PersonalIncome({
    required this.id,
    required this.date,
    required this.dayKey,
    required this.source,
    required this.amount,
    required this.note,
  });

  Map<String, dynamic> toMap() => {
        'date': date,
        'dayKey': dayKey,
        'source': source,
        'amount': amount,
        'note': note,
      };

  factory PersonalIncome.fromMap(String id, Map<String, dynamic> map) {
    final date = asDate(map['date']);
    return PersonalIncome(
      id: id,
      date: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      source: asString(map['source']),
      amount: asNum(map['amount']),
      note: asString(map['note']),
    );
  }
}

class OwnerProfile {
  final String name;
  final String businessName;
  final double dailyBudget;

  const OwnerProfile({
    required this.name,
    required this.businessName,
    required this.dailyBudget,
  });

  OwnerProfile copyWith({
    String? name,
    String? businessName,
    double? dailyBudget,
  }) =>
      OwnerProfile(
        name: name ?? this.name,
        businessName: businessName ?? this.businessName,
        dailyBudget: dailyBudget ?? this.dailyBudget,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'businessName': businessName,
        'dailyBudget': dailyBudget,
      };

  factory OwnerProfile.fromMap(Map<String, dynamic> map) => OwnerProfile(
        name: asString(map['name']),
        businessName: asString(map['businessName']),
        dailyBudget: asNum(map['dailyBudget']),
      );
}

class BusinessSettings {
  final bool activated;
  final int activeSackNumber;
  final String? activeSackId;
  final DateTime? cycleStartedAt;
  final double potatoStartingStock;
  final int bucketsPerSack;
  final int platesPerBucketMin;
  final int platesPerBucketMax;
  final double oilLitresPerBucket;
  final double oilCostPerLitre;
  final double foilCostPerSack;
  final double tomatoCostPerSack;
  final double electricityPerDay;
  final int employeeCount;
  final double employeeDailyWageTotal;
  final double gasRefillCost;
  final int gasSacksMin;
  final int gasSacksMax;
  final int eggTraySize;
  final double eggTrayCost;
  final int eggsPerChipsMayai;
  final double eggReservePerOrder;

  const BusinessSettings({
    this.activated = false,
    this.activeSackNumber = 8,
    this.activeSackId,
    this.cycleStartedAt,
    this.potatoStartingStock = 110000,
    this.bucketsPerSack = 6,
    this.platesPerBucketMin = 25,
    this.platesPerBucketMax = 30,
    this.oilLitresPerBucket = 1,
    this.oilCostPerLitre = 5000,
    this.foilCostPerSack = 10000,
    this.tomatoCostPerSack = 5000,
    this.electricityPerDay = 5000,
    this.employeeCount = 2,
    this.employeeDailyWageTotal = 10000,
    this.gasRefillCost = 28000,
    this.gasSacksMin = 5,
    this.gasSacksMax = 6,
    this.eggTraySize = 30,
    this.eggTrayCost = 9500,
    this.eggsPerChipsMayai = 2,
    this.eggReservePerOrder = 633.33,
  });

  static const initial = BusinessSettings();

  double get eggCostPerEgg => eggTraySize <= 0 ? 0 : eggTrayCost / eggTraySize;

  double get employeeDailyWagePerPerson =>
      employeeCount <= 0 ? 0 : employeeDailyWageTotal / employeeCount;

  double get gasCostPerSack {
    final average = (gasSacksMin + gasSacksMax) / 2;
    return average <= 0 ? 0 : gasRefillCost / average;
  }

  BusinessSettings copyWith({
    bool? activated,
    int? activeSackNumber,
    String? activeSackId,
    DateTime? cycleStartedAt,
    double? potatoStartingStock,
    int? bucketsPerSack,
    int? platesPerBucketMin,
    int? platesPerBucketMax,
    double? oilLitresPerBucket,
    double? oilCostPerLitre,
    double? foilCostPerSack,
    double? tomatoCostPerSack,
    double? electricityPerDay,
    int? employeeCount,
    double? employeeDailyWageTotal,
    double? gasRefillCost,
    int? gasSacksMin,
    int? gasSacksMax,
    int? eggTraySize,
    double? eggTrayCost,
    int? eggsPerChipsMayai,
    double? eggReservePerOrder,
  }) =>
      BusinessSettings(
        activated: activated ?? this.activated,
        activeSackNumber: activeSackNumber ?? this.activeSackNumber,
        activeSackId: activeSackId ?? this.activeSackId,
        cycleStartedAt: cycleStartedAt ?? this.cycleStartedAt,
        potatoStartingStock: potatoStartingStock ?? this.potatoStartingStock,
        bucketsPerSack: bucketsPerSack ?? this.bucketsPerSack,
        platesPerBucketMin: platesPerBucketMin ?? this.platesPerBucketMin,
        platesPerBucketMax: platesPerBucketMax ?? this.platesPerBucketMax,
        oilLitresPerBucket: oilLitresPerBucket ?? this.oilLitresPerBucket,
        oilCostPerLitre: oilCostPerLitre ?? this.oilCostPerLitre,
        foilCostPerSack: foilCostPerSack ?? this.foilCostPerSack,
        tomatoCostPerSack: tomatoCostPerSack ?? this.tomatoCostPerSack,
        electricityPerDay: electricityPerDay ?? this.electricityPerDay,
        employeeCount: employeeCount ?? this.employeeCount,
        employeeDailyWageTotal:
            employeeDailyWageTotal ?? this.employeeDailyWageTotal,
        gasRefillCost: gasRefillCost ?? this.gasRefillCost,
        gasSacksMin: gasSacksMin ?? this.gasSacksMin,
        gasSacksMax: gasSacksMax ?? this.gasSacksMax,
        eggTraySize: eggTraySize ?? this.eggTraySize,
        eggTrayCost: eggTrayCost ?? this.eggTrayCost,
        eggsPerChipsMayai: eggsPerChipsMayai ?? this.eggsPerChipsMayai,
        eggReservePerOrder: eggReservePerOrder ?? this.eggReservePerOrder,
      );

  Map<String, dynamic> toMap() => {
        'activated': activated,
        'activeSackNumber': activeSackNumber,
        'activeSackId': activeSackId,
        'cycleStartedAt': cycleStartedAt,
        'potatoStartingStock': potatoStartingStock,
        'bucketsPerSack': bucketsPerSack,
        'platesPerBucketMin': platesPerBucketMin,
        'platesPerBucketMax': platesPerBucketMax,
        'oilLitresPerBucket': oilLitresPerBucket,
        'oilCostPerLitre': oilCostPerLitre,
        'foilCostPerSack': foilCostPerSack,
        'tomatoCostPerSack': tomatoCostPerSack,
        'electricityPerDay': electricityPerDay,
        'employeeCount': employeeCount,
        'employeeDailyWageTotal': employeeDailyWageTotal,
        'gasRefillCost': gasRefillCost,
        'gasSacksMin': gasSacksMin,
        'gasSacksMax': gasSacksMax,
        'eggTraySize': eggTraySize,
        'eggTrayCost': eggTrayCost,
        'eggsPerChipsMayai': eggsPerChipsMayai,
        'eggReservePerOrder': eggReservePerOrder,
      };

  factory BusinessSettings.fromMap(Map<String, dynamic> map) => BusinessSettings(
        activated: asBool(map['activated']),
        activeSackNumber: asInt(map['activeSackNumber'], 8),
        activeSackId: map['activeSackId'] == null
            ? null
            : asString(map['activeSackId']),
        cycleStartedAt: asOptionalDate(map['cycleStartedAt']),
        potatoStartingStock: asNum(map['potatoStartingStock'], 110000),
        bucketsPerSack: asInt(map['bucketsPerSack'], 6),
        platesPerBucketMin: asInt(map['platesPerBucketMin'], 25),
        platesPerBucketMax: asInt(map['platesPerBucketMax'], 30),
        oilLitresPerBucket: asNum(map['oilLitresPerBucket'], 1),
        oilCostPerLitre: asNum(map['oilCostPerLitre'], 5000),
        foilCostPerSack: asNum(map['foilCostPerSack'], 10000),
        tomatoCostPerSack: asNum(map['tomatoCostPerSack'], 5000),
        electricityPerDay: asNum(map['electricityPerDay'], 5000),
        employeeCount: asInt(map['employeeCount'], 2),
        employeeDailyWageTotal: asNum(map['employeeDailyWageTotal'], 10000),
        gasRefillCost: asNum(map['gasRefillCost'], 28000),
        gasSacksMin: asInt(map['gasSacksMin'], 5),
        gasSacksMax: asInt(map['gasSacksMax'], 6),
        eggTraySize: asInt(map['eggTraySize'], 30),
        eggTrayCost: asNum(map['eggTrayCost'], 9500),
        eggsPerChipsMayai: asInt(map['eggsPerChipsMayai'], 2),
        eggReservePerOrder: asNum(map['eggReservePerOrder'], 633.33),
      );
}

class Customer {
  final String id;
  final String name;
  final String phone;
  final String source;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastOrderAt;
  final int orderCount;
  final double totalSpend;
  final String notes;

  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    this.source = 'walkIn',
    required this.createdAt,
    required this.updatedAt,
    this.lastOrderAt,
    this.orderCount = 0,
    this.totalSpend = 0,
    this.notes = '',
  });

  String get key => normalizeKey(phone.isNotEmpty ? phone : name);

  static String normalizeKey(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  Customer copyWith({
    String? name,
    String? phone,
    String? source,
    DateTime? updatedAt,
    DateTime? lastOrderAt,
    int? orderCount,
    double? totalSpend,
    String? notes,
  }) =>
      Customer(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        source: source ?? this.source,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        lastOrderAt: lastOrderAt ?? this.lastOrderAt,
        orderCount: orderCount ?? this.orderCount,
        totalSpend: totalSpend ?? this.totalSpend,
        notes: notes ?? this.notes,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'phone': phone,
        'source': source,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'lastOrderAt': lastOrderAt,
        'orderCount': orderCount,
        'totalSpend': totalSpend,
        'notes': notes,
      };

  factory Customer.fromMap(String id, Map<String, dynamic> map) {
    final created = asDate(map['createdAt']);
    return Customer(
      id: id,
      name: asString(map['name']),
      phone: asString(map['phone']),
      source: asString(map['source'], 'walkIn'),
      createdAt: created,
      updatedAt: asDate(map['updatedAt'], created),
      lastOrderAt: asOptionalDate(map['lastOrderAt']),
      orderCount: asInt(map['orderCount']),
      totalSpend: asNum(map['totalSpend']),
      notes: asString(map['notes']),
    );
  }
}

class Order {
  final String id;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String source;
  final String status;
  final List<SaleLine> items;
  final double total;
  final double cost;
  final DateTime createdAt;
  final String dayKey;
  final String note;
  final String? sackId;
  final bool paid;
  final String? saleId;

  const Order({
    required this.id,
    required this.customerId,
    required this.customerName,
    this.customerPhone = '',
    this.source = 'walkIn',
    this.status = 'pending',
    required this.items,
    required this.total,
    required this.cost,
    required this.createdAt,
    required this.dayKey,
    this.note = '',
    this.sackId,
    this.paid = false,
    this.saleId,
  });

  factory Order.create({
    required String id,
    required String customerId,
    required String customerName,
    String customerPhone = '',
    String source = 'walkIn',
    String status = 'pending',
    required List<SaleLine> items,
    String note = '',
    String? sackId,
    bool paid = false,
  }) {
    final now = DateTime.now();
    return Order(
      id: id,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      source: source,
      status: status,
      items: items,
      total: items.fold(0, (sum, item) => sum + item.total),
      cost: items.fold(0, (sum, item) => sum + item.cost),
      createdAt: now,
      dayKey: Fmt.dayKey(now),
      note: note,
      sackId: sackId,
      paid: paid,
    );
  }

  double get profit => total - cost;

  Order copyWith({
    String? customerId,
    String? customerName,
    String? customerPhone,
    String? source,
    String? status,
    List<SaleLine>? items,
    String? note,
    String? sackId,
    bool? paid,
    String? saleId,
  }) =>
      Order(
        id: id,
        customerId: customerId ?? this.customerId,
        customerName: customerName ?? this.customerName,
        customerPhone: customerPhone ?? this.customerPhone,
        source: source ?? this.source,
        status: status ?? this.status,
        items: items ?? this.items,
        total: items == null
            ? total
            : items.fold(0, (sum, item) => sum + item.total),
        cost:
            items == null ? cost : items.fold(0, (sum, item) => sum + item.cost),
        createdAt: createdAt,
        dayKey: dayKey,
        note: note ?? this.note,
        sackId: sackId ?? this.sackId,
        paid: paid ?? this.paid,
        saleId: saleId ?? this.saleId,
      );

  Map<String, dynamic> toMap() => {
        'customerId': customerId,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'source': source,
        'status': status,
        'items': items.map((e) => e.toMap()).toList(),
        'total': total,
        'cost': cost,
        'createdAt': createdAt,
        'dayKey': dayKey,
        'note': note,
        'sackId': sackId,
        'paid': paid,
        'saleId': saleId,
      };

  factory Order.fromMap(String id, Map<String, dynamic> map) {
    final items = asList<SaleLine>(
      map['items'],
      (item) => item is Map
          ? SaleLine.fromMap(Map<String, dynamic>.from(item))
          : null,
    );
    final created = asDate(map['createdAt']);
    return Order(
      id: id,
      customerId: asString(map['customerId']),
      customerName: asString(map['customerName']),
      customerPhone: asString(map['customerPhone']),
      source: asString(map['source'], 'walkIn'),
      status: asString(map['status'], 'pending'),
      items: items,
      total: asNum(map['total'], items.fold(0, (s, e) => s + e.total)),
      cost: asNum(map['cost'], items.fold(0, (s, e) => s + e.cost)),
      createdAt: created,
      dayKey: asString(map['dayKey'], Fmt.dayKey(created)),
      note: asString(map['note']),
      sackId: map['sackId'] == null ? null : asString(map['sackId']),
      paid: asBool(map['paid']),
      saleId: map['saleId'] == null ? null : asString(map['saleId']),
    );
  }
}

class Employee {
  final String id;
  final String name;
  final String phone;
  final double dailyWage;
  final bool active;
  final DateTime createdAt;

  const Employee({
    required this.id,
    required this.name,
    required this.phone,
    required this.dailyWage,
    this.active = true,
    required this.createdAt,
  });

  Employee copyWith({
    String? name,
    String? phone,
    double? dailyWage,
    bool? active,
  }) =>
      Employee(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        dailyWage: dailyWage ?? this.dailyWage,
        active: active ?? this.active,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'phone': phone,
        'dailyWage': dailyWage,
        'active': active,
        'createdAt': createdAt,
      };

  factory Employee.fromMap(String id, Map<String, dynamic> map) {
    final created = asDate(map['createdAt']);
    return Employee(
      id: id,
      name: asString(map['name']),
      phone: asString(map['phone']),
      dailyWage: asNum(map['dailyWage']),
      active: asBool(map['active'], true),
      createdAt: created,
    );
  }
}

class EmployeeAttendance {
  final String id;
  final String employeeId;
  final String employeeName;
  final DateTime date;
  final String dayKey;
  final double wage;
  final bool worked;
  final String note;
  final String? sackId;

  const EmployeeAttendance({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.date,
    required this.dayKey,
    required this.wage,
    this.worked = true,
    this.note = '',
    this.sackId,
  });

  Map<String, dynamic> toMap() => {
        'employeeId': employeeId,
        'employeeName': employeeName,
        'date': date,
        'dayKey': dayKey,
        'wage': wage,
        'worked': worked,
        'note': note,
        'sackId': sackId,
      };

  factory EmployeeAttendance.fromMap(String id, Map<String, dynamic> map) {
    final date = asDate(map['date']);
    return EmployeeAttendance(
      id: id,
      employeeId: asString(map['employeeId']),
      employeeName: asString(map['employeeName']),
      date: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      wage: asNum(map['wage']),
      worked: asBool(map['worked'], true),
      note: asString(map['note']),
      sackId: map['sackId'] == null ? null : asString(map['sackId']),
    );
  }
}

class EggEntry {
  final String id;
  final DateTime date;
  final String dayKey;
  final String type;
  final int trays;
  final int eggs;
  final double cost;
  final String note;
  final String? sackId;
  final String? orderId;
  final String? expenseId;

  const EggEntry({
    required this.id,
    required this.date,
    required this.dayKey,
    required this.type,
    this.trays = 0,
    this.eggs = 0,
    this.cost = 0,
    this.note = '',
    this.sackId,
    this.orderId,
    this.expenseId,
  });

  bool get isPurchase => type == 'purchase';

  Map<String, dynamic> toMap() => {
        'date': date,
        'dayKey': dayKey,
        'type': type,
        'trays': trays,
        'eggs': eggs,
        'cost': cost,
        'note': note,
        'sackId': sackId,
        'orderId': orderId,
        'expenseId': expenseId,
      };

  factory EggEntry.fromMap(String id, Map<String, dynamic> map) {
    final date = asDate(map['date']);
    return EggEntry(
      id: id,
      date: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      type: asString(map['type'], 'adjustment'),
      trays: asInt(map['trays']),
      eggs: asInt(map['eggs']),
      cost: asNum(map['cost']),
      note: asString(map['note']),
      sackId: map['sackId'] == null ? null : asString(map['sackId']),
      orderId: map['orderId'] == null ? null : asString(map['orderId']),
      expenseId: map['expenseId'] == null ? null : asString(map['expenseId']),
    );
  }
}

class StockMovement {
  final String id;
  final DateTime date;
  final String dayKey;
  final String type;
  final String item;
  final double quantity;
  final String unit;
  final double amount;
  final String note;
  final String? sackId;

  const StockMovement({
    required this.id,
    required this.date,
    required this.dayKey,
    required this.type,
    this.item = 'Potatoes',
    required this.quantity,
    this.unit = 'plates',
    this.amount = 0,
    this.note = '',
    this.sackId,
  });

  Map<String, dynamic> toMap() => {
        'date': date,
        'dayKey': dayKey,
        'type': type,
        'item': item,
        'quantity': quantity,
        'unit': unit,
        'amount': amount,
        'note': note,
        'sackId': sackId,
      };

  factory StockMovement.fromMap(String id, Map<String, dynamic> map) {
    final date = asDate(map['date']);
    return StockMovement(
      id: id,
      date: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      type: asString(map['type'], 'usage'),
      item: asString(map['item'], 'Potatoes'),
      quantity: asNum(map['quantity']),
      unit: asString(map['unit'], 'plates'),
      amount: asNum(map['amount']),
      note: asString(map['note']),
      sackId: map['sackId'] == null ? null : asString(map['sackId']),
    );
  }
}

class CashTransaction {
  final String id;
  final DateTime date;
  final String dayKey;
  final String type;
  final double amount;
  final String category;
  final String method;
  final String note;
  final String? sackId;
  final String? reference;

  const CashTransaction({
    required this.id,
    required this.date,
    required this.dayKey,
    required this.type,
    required this.amount,
    this.category = 'General',
    this.method = 'cash',
    this.note = '',
    this.sackId,
    this.reference,
  });

  double get signedAmount => type == 'in' ? amount : -amount;

  Map<String, dynamic> toMap() => {
        'date': date,
        'dayKey': dayKey,
        'type': type,
        'amount': amount,
        'category': category,
        'method': method,
        'note': note,
        'sackId': sackId,
        'reference': reference,
      };

  factory CashTransaction.fromMap(String id, Map<String, dynamic> map) {
    final date = asDate(map['date']);
    return CashTransaction(
      id: id,
      date: date,
      dayKey: asString(map['dayKey'], Fmt.dayKey(date)),
      type: asString(map['type'], 'in'),
      amount: asNum(map['amount']),
      category: asString(map['category'], 'General'),
      method: asString(map['method'], 'cash'),
      note: asString(map['note']),
      sackId: map['sackId'] == null ? null : asString(map['sackId']),
      reference: map['reference'] == null ? null : asString(map['reference']),
    );
  }
}
