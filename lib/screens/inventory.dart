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

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  Future<void> _potatoMovement() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _PotatoMovementSheet(),
    );
  }

  Future<void> _eggPurchase() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _EggPurchaseSheet(),
    );
  }

  Future<void> _eggMovement() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _EggMovementSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataProvider>();
    final settings = data.settings;
    final sack = data.activeSack;
    final from = sack?.boughtDate ?? DateTime.now();
    final potato = stockSummary(
      movements: data.stockMovements,
      from: settings.cycleStartedAt,
      to: DateTime.now().add(const Duration(days: 1)),
    );
    final egg = eggStockSummary(entries: data.eggLedger, settings: settings);
    final reserve = data.sales
        .where((sale) => sack == null || sale.sackId == sack.id)
        .fold(0.0, (sum, sale) => sum + sale.eggReserve);
    final available = egg.stockEggs - reserve;
    final opening = sack?.openingPotatoStock ?? 0;
    final potatoBalance = potato.balance;

    return Scaffold(
      appBar: AppBar(title: const Text(S.inventory)),
      body: data.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 110),
              children: [
                SoftCard(
                  color: AppColors.blueSoft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sack == null
                            ? 'No active sack cycle.'
                            : 'Sack ${sack.number ?? ''} active since ${Fmt.date(from)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        sack == null
                            ? 'Activate a sack in business settings before tracking stock.'
                            : 'Opening potato stock value: ${Fmt.money(opening)}',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _StockCard(
                        title: 'Potatoes',
                        main: Fmt.number(potatoBalance),
                        caption: 'movements balance',
                        icon: Icons.agriculture_outlined,
                        color: AppColors.success,
                        rows: [
                          ['Opening value', Fmt.money(opening)],
                          ['Purchased', Fmt.number(potato.purchased)],
                          ['Used', Fmt.number(potato.used)],
                          ['Wasted', Fmt.number(potato.wasted)],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StockCard(
                        title: 'Eggs',
                        main: '${egg.stockEggs}',
                        caption: 'eggs in stock',
                        icon: Icons.egg_outlined,
                        color: AppColors.accent,
                        rows: [
                          ['Reserved', '${reserve.round()}'],
                          ['Available', '${available.round()}'],
                          ['Used', '${egg.usedEggs}'],
                          ['Purchase spend', Fmt.money(egg.purchaseCost)],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: sack == null ? null : _potatoMovement,
                      icon: const Icon(Icons.swap_vert),
                      label: const Text('Potato movement'),
                    ),
                    OutlinedButton.icon(
                      onPressed: sack == null ? null : _eggPurchase,
                      icon: const Icon(Icons.shopping_cart_outlined),
                      label: const Text('Buy eggs'),
                    ),
                    OutlinedButton.icon(
                      onPressed: sack == null ? null : _eggMovement,
                      icon: const Icon(Icons.egg_alt_outlined),
                      label: const Text('Use / adjust eggs'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const SectionTitle(title: 'Egg ledger'),
                const SizedBox(height: 8),
                if (data.eggLedger.isEmpty)
                  const SoftCard(
                    child: Text(
                      'No egg purchases or usage recorded yet.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                else
                  ...data.eggLedger.take(12).map(
                        (entry) => _LedgerRow(
                          icon: entry.type == 'purchase'
                              ? Icons.add_shopping_cart
                              : entry.type == 'usage'
                                  ? Icons.remove_circle_outline
                                  : Icons.tune,
                          color: entry.type == 'purchase'
                              ? AppColors.accent
                              : entry.type == 'usage'
                                  ? AppColors.primaryDark
                                  : AppColors.muted,
                          title: switch (entry.type) {
                            'purchase' =>
                              'Purchased ${entry.trays} trays + ${entry.eggs} eggs',
                            'usage' => 'Used ${entry.eggs} eggs',
                            'reserve' => 'Reserved ${Fmt.money(entry.cost)}',
                            _ => 'Adjusted ${entry.eggs} eggs',
                          },
                          subtitle:
                              '${Fmt.dateTime(entry.date)}${entry.note.isEmpty ? '' : ' • ${entry.note}'}',
                          trailing: entry.cost > 0 ? Fmt.money(entry.cost) : '',
                        ),
                      ),
                const SizedBox(height: 18),
                const SectionTitle(title: 'Potato movements'),
                const SizedBox(height: 8),
                if (data.stockMovements.isEmpty)
                  const SoftCard(
                    child: Text(
                      'Opening stock is shown from the active sack. Log purchases, usage or wastage here.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                else
                  ...data.stockMovements.take(12).map(
                        (movement) => _LedgerRow(
                          icon: switch (movement.type) {
                            'purchase' => Icons.add_box_outlined,
                            'usage' => Icons.local_fire_department_outlined,
                            'wastage' => Icons.delete_outline,
                            _ => Icons.tune,
                          },
                          color: switch (movement.type) {
                            'purchase' => AppColors.success,
                            'usage' => AppColors.primaryDark,
                            'wastage' => AppColors.danger,
                            _ => AppColors.muted,
                          },
                          title:
                              '${movement.type} • ${Fmt.number(movement.quantity)} ${movement.unit}',
                          subtitle:
                              '${Fmt.dateTime(movement.date)}${movement.note.isEmpty ? '' : ' • ${movement.note}'}',
                          trailing:
                              movement.amount > 0 ? Fmt.money(movement.amount) : '',
                        ),
                      ),
              ],
            ),
    );
  }
}

class _StockCard extends StatelessWidget {
  final String title;
  final String main;
  final String caption;
  final IconData icon;
  final Color color;
  final List<List<String>> rows;

  const _StockCard({
    required this.title,
    required this.main,
    required this.caption,
    required this.icon,
    required this.color,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) => SoftCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 19),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              main,
              style: TextStyle(
                color: color,
                fontSize: 25,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              caption,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
            const Divider(height: 18),
            ...rows.map(
              (row) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        row[0],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        row[1],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

class _LedgerRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String trailing;

  const _LedgerRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SoftCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: color.withValues(alpha: 0.13),
                child: Icon(icon, color: color, size: 17),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing.isNotEmpty)
                Text(
                  trailing,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
            ],
          ),
        ),
      );
}

class _PotatoMovementSheet extends StatefulWidget {
  const _PotatoMovementSheet();

  @override
  State<_PotatoMovementSheet> createState() => _PotatoMovementSheetState();
}

class _PotatoMovementSheetState extends State<_PotatoMovementSheet> {
  final _formKey = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _amount = TextEditingController();
  final _unit = TextEditingController(text: 'kg');
  final _note = TextEditingController();
  String _type = 'purchase';
  bool _saving = false;

  @override
  void dispose() {
    _quantity.dispose();
    _amount.dispose();
    _unit.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final data = context.read<DataProvider>();
      final store = context.read<DataStore>();
      final now = DateTime.now();
      final amount = double.tryParse(_amount.text.trim()) ?? 0;
      final quantity = double.parse(_quantity.text.trim());
      await store.saveStockMovement(
        StockMovement(
          id: newId(),
          date: now,
          dayKey: Fmt.dayKey(now),
          type: _type,
          quantity: quantity,
          unit: _unit.text.trim().isEmpty ? 'kg' : _unit.text.trim(),
          amount: _type == 'purchase' ? amount : 0,
          note: _note.text.trim(),
          sackId: data.settings.activeSackId,
        ),
      );
      if (_type == 'purchase' && amount > 0) {
        await store.saveExpense(
          Expense(
            id: newId(),
            date: now,
            dayKey: Fmt.dayKey(now),
            name: 'Potato purchase',
            amount: amount,
            note: _note.text.trim(),
            category: 'Stock',
            sackId: data.settings.activeSackId,
          ),
        );
      }
      if (mounted) {
        showSuccess(context);
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => _SheetScaffold(
        title: 'Potato movement',
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Movement type'),
                items: const [
                  DropdownMenuItem(value: 'purchase', child: Text('Purchase')),
                  DropdownMenuItem(value: 'usage', child: Text('Usage')),
                  DropdownMenuItem(value: 'wastage', child: Text('Wastage')),
                  DropdownMenuItem(value: 'adjustment', child: Text('Adjustment')),
                ],
                onChanged: (value) => setState(() => _type = value ?? 'purchase'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantity,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: S.quantity),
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
                      controller: _unit,
                      decoration: const InputDecoration(labelText: 'Unit'),
                    ),
                  ),
                ],
              ),
              if (_type == 'purchase') ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Purchase amount (TSh)'),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(labelText: S.note),
              ),
              const SizedBox(height: 18),
              _saving
                  ? const Center(child: CircularProgressIndicator())
                  : PrimaryButton(label: S.save, onPressed: _save),
            ],
          ),
        ),
      );
}

class _EggPurchaseSheet extends StatefulWidget {
  const _EggPurchaseSheet();

  @override
  State<_EggPurchaseSheet> createState() => _EggPurchaseSheetState();
}

class _EggPurchaseSheetState extends State<_EggPurchaseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _trays = TextEditingController();
  final _eggs = TextEditingController();
  final _cost = TextEditingController();
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _trays.dispose();
    _eggs.dispose();
    _cost.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final data = context.read<DataProvider>();
      final store = context.read<DataStore>();
      final now = DateTime.now();
      final cost = double.tryParse(_cost.text.trim()) ?? 0;
      final expenseId = newId();
      if (cost > 0) {
        await store.saveExpense(
          Expense(
            id: expenseId,
            date: now,
            dayKey: Fmt.dayKey(now),
            name: 'Egg purchase',
            amount: cost,
            note: _note.text.trim(),
            category: 'Eggs',
            sackId: data.settings.activeSackId,
            stockCounted: true,
          ),
        );
      }
      await store.saveEggEntry(
        EggEntry(
          id: newId(),
          date: now,
          dayKey: Fmt.dayKey(now),
          type: 'purchase',
          trays: int.tryParse(_trays.text.trim()) ?? 0,
          eggs: int.tryParse(_eggs.text.trim()) ?? 0,
          cost: cost,
          note: _note.text.trim(),
          sackId: data.settings.activeSackId,
          expenseId: cost > 0 ? expenseId : null,
        ),
      );
      if (mounted) {
        showSuccess(context);
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => _SheetScaffold(
        title: 'Buy eggs',
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Record the tray purchase here only. It is saved as stock and as a single expense.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _trays,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Trays'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _eggs,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Loose eggs'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cost,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Total cost (TSh)'),
                validator: (value) {
                  final amount = double.tryParse(value ?? '');
                  if (amount == null || amount < 0) return 'Enter cost.';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(labelText: S.note),
              ),
              const SizedBox(height: 18),
              _saving
                  ? const Center(child: CircularProgressIndicator())
                  : PrimaryButton(label: S.save, onPressed: _save),
            ],
          ),
        ),
      );
}

class _EggMovementSheet extends StatefulWidget {
  const _EggMovementSheet();

  @override
  State<_EggMovementSheet> createState() => _EggMovementSheetState();
}

class _EggMovementSheetState extends State<_EggMovementSheet> {
  final _formKey = GlobalKey<FormState>();
  final _eggs = TextEditingController();
  final _note = TextEditingController();
  String _type = 'usage';
  bool _saving = false;

  @override
  void dispose() {
    _eggs.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final data = context.read<DataProvider>();
      final now = DateTime.now();
      await context.read<DataStore>().saveEggEntry(
            EggEntry(
              id: newId(),
              date: now,
              dayKey: Fmt.dayKey(now),
              type: _type,
              eggs: int.parse(_eggs.text.trim()),
              note: _note.text.trim(),
              sackId: data.settings.activeSackId,
            ),
          );
      if (mounted) {
        showSuccess(context);
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => _SheetScaffold(
        title: 'Use / adjust eggs',
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Entry type'),
                items: const [
                  DropdownMenuItem(value: 'usage', child: Text('Used in cooking')),
                  DropdownMenuItem(value: 'adjustment', child: Text('Stock adjustment')),
                ],
                onChanged: (value) => setState(() => _type = value ?? 'usage'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _eggs,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Eggs'),
                validator: (value) {
                  final count = int.tryParse(value ?? '');
                  if (count == null || count == 0) return 'Enter eggs.';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(labelText: S.note),
              ),
              const SizedBox(height: 18),
              _saving
                  ? const Center(child: CircularProgressIndicator())
                  : PrimaryButton(label: S.save, onPressed: _save),
            ],
          ),
        ),
      );
}

class _SheetScaffold extends StatelessWidget {
  final String title;
  final Widget child;

  const _SheetScaffold({required this.title, required this.child});

  @override
  Widget build(BuildContext context) => Container(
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      );
}
