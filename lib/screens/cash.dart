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

class CashScreen extends StatefulWidget {
  const CashScreen({super.key});

  @override
  State<CashScreen> createState() => _CashScreenState();
}

class _CashScreenState extends State<CashScreen> {
  String _range = 'today';

  (DateTime, DateTime) _dates() {
    final now = DateTime.now();
    return switch (_range) {
      'week' => (Fmt.startOfWeek(now), Fmt.endOfWeek(now)),
      'all' => (DateTime(2020), now.add(const Duration(days: 1))),
      _ => (
          Fmt.startOfDay(now),
          Fmt.startOfDay(now).add(const Duration(days: 1)),
        ),
    };
  }

  Future<void> _openEntry({String type = 'in'}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CashEntrySheet(initialType: type),
    );
  }

  Future<void> _reconcile(Map<String, double> byMethod) async {
    final expected = byMethod['cash'] ?? 0;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ReconcileSheet(expectedCash: expected),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataProvider>();
    final (from, to) = _dates();
    final summary = cashSummary(
      transactions: data.cashTransactions,
      from: from,
      to: to,
    );
    final entries = data.cashTransactions
        .where((entry) => !entry.date.isBefore(from) && entry.date.isBefore(to))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text(S.cash)),
      floatingActionButton: FloatingActionButton(
        heroTag: 'cash-add',
        onPressed: () => _openEntry(),
        child: const Icon(Icons.add),
      ),
      body: data.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'today', label: Text('Today')),
                    ButtonSegment(value: 'week', label: Text('This week')),
                    ButtonSegment(value: 'all', label: Text('All')),
                  ],
                  selected: {_range},
                  onSelectionChanged: (value) =>
                      setState(() => _range = value.first),
                ),
                const SizedBox(height: 14),
                SoftCard(
                  color: AppColors.blueSoft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cash balance',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        Fmt.money(summary.balance),
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 29,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _Value(
                              label: 'Cash in',
                              value: Fmt.money(summary.totalIn),
                              color: AppColors.success,
                            ),
                          ),
                          Expanded(
                            child: _Value(
                              label: 'Cash out',
                              value: Fmt.money(summary.totalOut),
                              color: AppColors.danger,
                            ),
                          ),
                          Expanded(
                            child: _Value(
                              label: 'Entries',
                              value: '${entries.length}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MethodCard(
                        label: 'Cash',
                        value: summary.byMethod['cash'] ?? 0,
                        icon: Icons.payments_outlined,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MethodCard(
                        label: 'Mobile',
                        value: summary.byMethod['mobile'] ?? 0,
                        icon: Icons.phone_android_outlined,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MethodCard(
                        label: 'Bank',
                        value: summary.byMethod['bank'] ?? 0,
                        icon: Icons.account_balance_outlined,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _openEntry(type: 'in'),
                      icon: const Icon(Icons.south_west),
                      label: const Text(S.cashIn),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openEntry(type: 'out'),
                      icon: const Icon(Icons.north_east),
                      label: const Text(S.cashOut),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _reconcile(summary.byMethod),
                      icon: const Icon(Icons.fact_check_outlined),
                      label: const Text('Reconcile'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const SectionTitle(title: 'Cash transactions'),
                const SizedBox(height: 8),
                if (entries.isEmpty)
                  const SoftCard(
                    child: Text(
                      'No cash entries in this period.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                else
                  ...entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SoftCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundColor: (entry.type == 'in'
                                      ? AppColors.success
                                      : AppColors.danger)
                                  .withValues(alpha: 0.13),
                              child: Icon(
                                entry.type == 'in'
                                    ? Icons.south_west
                                    : Icons.north_east,
                                size: 17,
                                color: entry.type == 'in'
                                    ? AppColors.success
                                    : AppColors.danger,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${entry.category} • ${entry.method}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  Text(
                                    '${Fmt.dateTime(entry.date)}'
                                    '${entry.note.isEmpty ? '' : ' • ${entry.note}'}',
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${entry.type == 'in' ? '+' : '-'}${Fmt.money(entry.amount)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: entry.type == 'in'
                                        ? AppColors.success
                                        : AppColors.danger,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () async {
                                    final confirm = await confirmAction(
                                      context,
                                      title: S.confirmDelete,
                                      message: 'Delete this cash transaction?',
                                    );
                                    if (confirm && context.mounted) {
                                      await context
                                          .read<DataStore>()
                                          .deleteCashTransaction(entry.id);
                                    }
                                  },
                                  child: const Text(
                                    S.delete,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: AppColors.muted,
                                    ),
                                  ),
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

class _Value extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _Value({
    required this.label,
    required this.value,
    this.color = AppColors.ink,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      );
}

class _MethodCard extends StatelessWidget {
  final String label;
  final double value;
  final IconData icon;
  final Color color;

  const _MethodCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => SoftCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 6),
            Text(
              Fmt.money(value),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 10),
            ),
          ],
        ),
      );
}

class _CashEntrySheet extends StatefulWidget {
  final String initialType;

  const _CashEntrySheet({required this.initialType});

  @override
  State<_CashEntrySheet> createState() => _CashEntrySheetState();
}

class _CashEntrySheetState extends State<_CashEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _category = TextEditingController();
  final _note = TextEditingController();
  late String _type;
  String _method = 'cash';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _category.text = _type == 'in' ? 'Sales' : 'Expense';
  }

  @override
  void dispose() {
    _amount.dispose();
    _category.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final data = context.read<DataProvider>();
      final now = DateTime.now();
      await context.read<DataStore>().saveCashTransaction(
            CashTransaction(
              id: newId(),
              date: now,
              dayKey: Fmt.dayKey(now),
              type: _type,
              amount: double.parse(_amount.text.trim()),
              category: _category.text.trim().isEmpty
                  ? 'General'
                  : _category.text.trim(),
              method: _method,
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
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _type == 'in' ? S.cashIn : S.cashOut,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 16),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'in', label: Text('Cash in')),
                    ButtonSegment(value: 'out', label: Text('Cash out')),
                  ],
                  selected: {_type},
                  onSelectionChanged: (value) =>
                      setState(() => _type = value.first),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount (TSh)'),
                  validator: (value) {
                    final amount = double.tryParse(value ?? '');
                    if (amount == null || amount <= 0) return 'Enter amount.';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _method,
                  decoration: const InputDecoration(labelText: 'Method'),
                  items: const [
                    DropdownMenuItem(value: 'cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'mobile', child: Text('Mobile money')),
                    DropdownMenuItem(value: 'bank', child: Text('Bank')),
                  ],
                  onChanged: (value) => setState(() => _method = value ?? 'cash'),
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
        ),
      );
}

class _ReconcileSheet extends StatefulWidget {
  final double expectedCash;

  const _ReconcileSheet({required this.expectedCash});

  @override
  State<_ReconcileSheet> createState() => _ReconcileSheetState();
}

class _ReconcileSheetState extends State<_ReconcileSheet> {
  final _formKey = GlobalKey<FormState>();
  final _counted = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _counted.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final data = context.read<DataProvider>();
      final now = DateTime.now();
      final counted = double.parse(_counted.text.trim());
      final difference = counted - widget.expectedCash;
      if (difference != 0) {
        await context.read<DataStore>().saveCashTransaction(
              CashTransaction(
                id: newId(),
                date: now,
                dayKey: Fmt.dayKey(now),
                type: difference > 0 ? 'in' : 'out',
                amount: difference.abs(),
                category: 'Reconciliation',
                method: 'cash',
                note: difference > 0 ? 'Cash overage' : 'Cash shortage',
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
  Widget build(BuildContext context) {
    final difference =
        (double.tryParse(_counted.text.trim()) ?? widget.expectedCash) -
            widget.expectedCash;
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
                'Reconcile cash',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Expected cash: ${Fmt.money(widget.expectedCash)}',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _counted,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Counted cash (TSh)'),
                onChanged: (_) => setState(() {}),
                validator: (value) {
                  final amount = double.tryParse(value ?? '');
                  if (amount == null || amount < 0) return 'Enter counted cash.';
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Text(
                difference == 0
                    ? 'Cash matches.'
                    : difference > 0
                        ? 'Overage: ${Fmt.money(difference)}'
                        : 'Shortage: ${Fmt.money(difference.abs())}',
                style: TextStyle(
                  color: difference == 0
                      ? AppColors.success
                      : difference > 0
                          ? AppColors.accent
                          : AppColors.danger,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              _saving
                  ? const Center(child: CircularProgressIndicator())
                  : PrimaryButton(label: 'Save reconciliation', onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
