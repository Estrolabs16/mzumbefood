import 'package:flutter/material.dart';
import 'package:mzumbefood/core/format.dart';
import 'package:mzumbefood/core/logic.dart';
import 'package:mzumbefood/core/strings.dart';
import 'package:mzumbefood/core/theme.dart';
import 'package:mzumbefood/data/repository.dart';
import 'package:mzumbefood/data/store.dart';
import 'package:mzumbefood/models/models.dart';
import 'package:mzumbefood/providers.dart';
import 'package:mzumbefood/widgets/common.dart';
import 'package:provider/provider.dart';

const _statuses = ['pending', 'preparing', 'ready', 'delivered', 'cancelled'];

String _statusLabel(String status) => switch (status) {
      'preparing' => S.preparing,
      'ready' => S.ready,
      'delivered' => S.delivered,
      'cancelled' => S.cancelled,
      _ => S.pending,
    };

Color _statusColor(String status) => switch (status) {
      'delivered' => AppColors.success,
      'cancelled' => AppColors.danger,
      'ready' => AppColors.accent,
      'preparing' => AppColors.primaryDark,
      _ => AppColors.muted,
    };

MenuItem? _findMenu(List<MenuItem> menu, String id) =>
    menu.where((item) => item.id == id).firstOrNull;

double _eggReserveFor(List<SaleLine> items, BusinessSettings settings) =>
    items.fold(0, (sum, item) {
      final name = item.name.toLowerCase();
      final usesEggs = name.contains('mayai') || name.contains('egg');
      return sum + (usesEggs ? item.qty * settings.eggReservePerOrder : 0);
    });

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  Future<void> _openEditor() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _OrderEditor(),
    );
  }

  Future<void> _setStatus(Order order, String status) async {
    final store = context.read<DataStore>();
    final data = context.read<DataProvider>();
    if (status == 'delivered' && order.saleId == null) {
      final sale = Sale.create(
        id: newId(),
        date: DateTime.now(),
        items: order.items,
        note: order.note,
        paid: true,
        sackId: order.sackId ?? data.settings.activeSackId,
        customerId: order.customerId,
        customerName: order.customerName,
        orderId: order.id,
        source: order.source,
        eggReserve: _eggReserveFor(order.items, data.settings),
        plates: platesForItems(order.items),
      );
      await store.saveSale(sale);
      await store.saveOrder(
        order.copyWith(status: 'delivered', paid: true, saleId: sale.id),
      );
    } else {
      await store.saveOrder(order.copyWith(status: status));
    }
    if (mounted) showSuccess(context, _statusLabel(status));
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text(S.orders)),
      floatingActionButton: FloatingActionButton(
        heroTag: 'order-add',
        onPressed: _openEditor,
        child: const Icon(Icons.add),
      ),
      body: data.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
              children: [
                SoftCard(
                  color: AppColors.blueSoft,
                  child: const Text(
                    'Create walk-in or online orders. Customers are matched by phone/name '
                    'so the same person is not registered twice.',
                    style: TextStyle(color: AppColors.ink, height: 1.4),
                  ),
                ),
                const SizedBox(height: 18),
                if (data.orders.isEmpty)
                  SoftCard(
                    child: EmptyState(
                      icon: Icons.shopping_bag_outlined,
                      title: 'No orders yet',
                      message: 'Create an order for a walk-in or online customer.',
                      actionLabel: 'Create order',
                      onAction: _openEditor,
                    ),
                  )
                else
                  ...data.orders.map(
                    (order) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SoftCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: _statusColor(order.status)
                                      .withValues(alpha: 0.14),
                                  child: Icon(
                                    Icons.shopping_bag_outlined,
                                    color: _statusColor(order.status),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        order.customerName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.ink,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        '${order.source == 'online' ? S.online : S.walkIn}'
                                        ' • ${Fmt.dateTime(order.createdAt)}',
                                        style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  Fmt.money(order.total),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.accent,
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  tooltip: S.orderStatus,
                                  onSelected: (status) => _setStatus(order, status),
                                  itemBuilder: (context) => _statuses
                                      .map(
                                        (status) => PopupMenuItem(
                                          value: status,
                                          child: Text(_statusLabel(status)),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              order.items
                                  .map((item) => '${Fmt.number(item.qty)}x ${item.name}')
                                  .join(', '),
                              style: const TextStyle(color: AppColors.ink),
                            ),
                            if (order.note.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                order.note,
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _statusColor(order.status)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    _statusLabel(order.status),
                                    style: TextStyle(
                                      color: _statusColor(order.status),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (order.saleId != null) ...[
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Sale recorded',
                                    style: TextStyle(
                                      color: AppColors.success,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                IconButton(
                                  tooltip: S.delete,
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.danger,
                                  ),
                                  onPressed: () async {
                                    final confirm = await confirmAction(
                                      context,
                                      title: S.confirmDelete,
                                      message: 'Delete this order record?',
                                    );
                                    if (confirm && context.mounted) {
                                      await context
                                          .read<DataStore>()
                                          .deleteOrder(order.id);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _LineDraft {
  String menuItemId = '';
  final TextEditingController qty;
  final TextEditingController price;

  _LineDraft({String quantity = '1', String priceText = ''})
      : qty = TextEditingController(text: quantity),
        price = TextEditingController(text: priceText);

  double priceFor(MenuItem? item) {
    final override = double.tryParse(price.text.trim());
    if (override != null && override > 0) return override;
    return item?.price ?? 0;
  }

  double get quantity => double.tryParse(qty.text.trim()) ?? 0;

  void dispose() {
    qty.dispose();
    price.dispose();
  }
}

class _OrderEditor extends StatefulWidget {
  const _OrderEditor();

  @override
  State<_OrderEditor> createState() => _OrderEditorState();
}

class _OrderEditorState extends State<_OrderEditor> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _note = TextEditingController();
  final List<_LineDraft> _lines = [_LineDraft()];
  String? _customerId;
  String _source = 'walkIn';
  String _status = 'pending';
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _note.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _save(List<MenuItem> menu, List<Ingredient> ingredients) async {
    if (!_formKey.currentState!.validate()) return;
    final lines = <SaleLine>[];
    for (final line in _lines) {
      final item = _findMenu(menu, line.menuItemId);
      if (item == null || line.quantity <= 0) continue;
      lines.add(
        SaleLine(
          menuItemId: item.id,
          name: item.name,
          qty: line.quantity,
          unitPrice: line.priceFor(item),
          unitCostAtSale: item.unitCost(ingredients),
          note: '',
        ),
      );
    }
    if (lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one food item.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final data = context.read<DataProvider>();
      final order = Order.create(
        id: newId(),
        customerId: _customerId ?? '',
        customerName: _name.text.trim(),
        customerPhone: _phone.text.trim(),
        source: _source,
        status: _status,
        items: lines,
        note: _note.text.trim(),
        sackId: data.settings.activeSackId,
      );
      await context.read<DataStore>().saveOrderWithCustomer(order);
      if (mounted) {
        showSuccess(context);
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save order: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataProvider>();
    final menu = data.menuItems.where((item) => item.active).toList();
    final total = _lines.fold(0.0, (sum, line) {
      final item = _findMenu(menu, line.menuItemId);
      return sum + line.priceFor(item) * line.quantity;
    });
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Create order',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                initialValue: _customerId,
                decoration: const InputDecoration(labelText: 'Existing customer'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('New / walk-in customer'),
                  ),
                  ...data.customers.map(
                    (customer) => DropdownMenuItem<String?>(
                      value: customer.id,
                      child: Text('${customer.name} ${customer.phone}'),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _customerId = value;
                    final customer =
                        data.customers.where((item) => item.id == value).firstOrNull;
                    if (customer != null) {
                      _name.text = customer.name;
                      _phone.text = customer.phone;
                      _source = customer.source;
                    }
                  });
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: S.customer),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a customer name.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: S.phone),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text(S.walkIn),
                      selected: _source == 'walkIn',
                      onSelected: (_) => setState(() => _source = 'walkIn'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text(S.online),
                      selected: _source == 'online',
                      onSelected: (_) => setState(() => _source = 'online'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const SectionTitle(title: 'Items'),
              const SizedBox(height: 8),
              ...List.generate(_lines.length, (index) {
                final line = _lines[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue:
                            line.menuItemId.isEmpty ? null : line.menuItemId,
                        decoration: const InputDecoration(labelText: 'Food item'),
                        items: menu
                            .map(
                              (item) => DropdownMenuItem(
                                value: item.id,
                                child: Text(
                                  '${item.emoji} ${item.name} • ${Fmt.money(item.price)}',
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          line.menuItemId = value ?? '';
                          setState(() {});
                        },
                        validator: (value) => value == null || value.isEmpty
                            ? 'Choose a food item.'
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: line.qty,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: S.quantity),
                              onChanged: (_) => setState(() {}),
                              validator: (value) {
                                final qty = double.tryParse(value ?? '');
                                if (qty == null || qty <= 0) return 'Enter quantity.';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: line.price,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Price override',
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          if (_lines.length > 1)
                            IconButton(
                              icon: const Icon(
                                Icons.close,
                                color: AppColors.danger,
                              ),
                              onPressed: () {
                                final removed = _lines.removeAt(index);
                                removed.dispose();
                                setState(() {});
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
              OutlinedButton.icon(
                onPressed: () => setState(() => _lines.add(_LineDraft())),
                icon: const Icon(Icons.add),
                label: const Text('Add item'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(labelText: S.note),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: S.orderStatus),
                items: _statuses
                    .map(
                      (status) => DropdownMenuItem(
                        value: status,
                        child: Text(_statusLabel(status)),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _status = value ?? 'pending'),
              ),
              const SizedBox(height: 14),
              SoftCard(
                color: AppColors.accentSoft,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Order total',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      Fmt.money(total),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppColors.accent,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _saving
                  ? const Center(child: CircularProgressIndicator())
                  : PrimaryButton(
                      label: 'Save order',
                      onPressed: () => _save(menu, data.ingredients),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
