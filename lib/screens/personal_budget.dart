import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mzumbefood/core/format.dart';
import 'package:mzumbefood/core/logic.dart';
import 'package:mzumbefood/core/strings.dart';
import 'package:mzumbefood/core/theme.dart';
import 'package:mzumbefood/data/repository.dart';
import 'package:mzumbefood/data/store.dart';
import 'package:mzumbefood/models/models.dart';
import 'package:mzumbefood/providers.dart';
import 'package:mzumbefood/widgets/common.dart';

class PersonalBudgetScreen extends StatefulWidget {
  const PersonalBudgetScreen({super.key});

  @override
  State<PersonalBudgetScreen> createState() => _PersonalBudgetScreenState();
}

class _PersonalBudgetScreenState extends State<PersonalBudgetScreen> {
  Future<void> _openBudgetEditor(double current) async {
    final store = context.read<DataStore>();
    final profile = context.read<DataProvider>().profile;
    final controller = TextEditingController(text: current > 0 ? current.toStringAsFixed(0) : '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(S.dailyBudget),
        content: TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(labelText: S.amount, prefixText: 'TSh '),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text(S.cancel)),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text(S.save)),
        ],
      ),
    );
    final text = controller.text.trim();
    controller.dispose();
    if (saved != true) return;
    await store.saveProfile(profile.copyWith(dailyBudget: double.tryParse(text) ?? 0));
    if (mounted) showSuccess(context);
  }

  Future<void> _openEditor({PersonalExpense? expense, double? amount}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ExpenseEditor(expense: expense, initialAmount: amount),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataProvider>();
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));
    final today = personalSummary(income: data.personalIncome, expenses: data.personalExpenses, from: Fmt.startOfDay(now), to: Fmt.startOfDay(tomorrow));
    final week = personalSummary(income: data.personalIncome, expenses: data.personalExpenses, from: Fmt.startOfWeek(now), to: Fmt.endOfWeek(now));
    final month = personalSummary(income: data.personalIncome, expenses: data.personalExpenses, from: Fmt.startOfMonth(now), to: Fmt.endOfMonth(now));
    final budget = data.profile.dailyBudget;
    final progress = budget <= 0 ? 0.0 : (today.spending / budget).clamp(0.0, 1.0);
    final overBudget = budget > 0 && today.spending > budget;
    final remaining = budget - today.spending;
    final todayItems = data.personalExpenses.where((e) => Fmt.sameDay(e.date, now)).length;

    return Scaffold(
      body: data.isLoading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: GradientHeader(
                  title: S.personalBudget,
                  subtitle: 'Your money, separate from business',
                  actions: [IconButton(onPressed: () => _openBudgetEditor(budget), icon: const Icon(Icons.tune))],
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF173B6C), Color(0xFF2E7DB8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [BoxShadow(color: Color(0x2A173B6C), blurRadius: 18, offset: Offset(0, 10))],
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.account_balance_wallet_outlined, color: Colors.white)),
                        const SizedBox(width: 12),
                        const Expanded(child: Text('Today\'s spending', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700))),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)), child: Text('$todayItems items', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700))),
                      ]),
                      const SizedBox(height: 14),
                      CountUpText(value: today.spending, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white)),
                      const SizedBox(height: 6),
                      Text(
                        budget <= 0 ? 'Set a daily limit to track your spending.' : (overBudget ? '${Fmt.money(remaining.abs())} over budget' : '${Fmt.money(remaining)} left of ${Fmt.money(budget)}'),
                        style: TextStyle(color: overBudget ? const Color(0xFFFFD4C9) : Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: progress, minHeight: 10, color: overBudget ? const Color(0xFFFF8A65) : const Color(0xFF7EE0A3), backgroundColor: Colors.white.withValues(alpha: 0.18))),
                      const SizedBox(height: 16),
                      Row(children: [
                        Expanded(child: _HeroStat(label: 'Budget', value: budget <= 0 ? 'Not set' : Fmt.money(budget))),
                        const SizedBox(width: 10),
                        Expanded(child: _HeroStat(label: overBudget ? 'Over' : 'Remaining', value: budget <= 0 ? '—' : Fmt.money(remaining.abs()))),
                      ]),
                    ]),
                  ),
                ),
              ),
              SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 0), child: Column(children: [
                Row(children: [
                  Expanded(child: SummaryCard(label: 'This week', value: week.spending, icon: Icons.date_range, color: AppColors.primaryDark)),
                  const SizedBox(width: 12),
                  Expanded(child: SummaryCard(label: S.thisMonth, value: month.spending, icon: Icons.calendar_month, color: AppColors.accent)),
                ]),
                const SizedBox(height: 14),
                SoftCard(color: Colors.white, padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Quick add', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final amount in [500, 1000, 2000, 5000, 10000])
                      ActionChip(label: Text(Fmt.money(amount.toDouble())), onPressed: () => _openEditor(amount: amount.toDouble())),
                    ActionChip(avatar: const Icon(Icons.edit, size: 16), label: const Text('Custom'), onPressed: () => _openEditor()),
                  ]),
                ])),
                const SizedBox(height: 12),
                SoftCard(color: AppColors.blueSoft, padding: const EdgeInsets.all(14), child: const Row(children: [
                  Icon(Icons.shield_outlined, color: AppColors.primaryDark),
                  SizedBox(width: 10),
                  Expanded(child: Text('Personal spending stays private from business profit and reports.', style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700))),
                ])),
              ]))),
              if (data.personalExpenses.isEmpty)
                const SliverFillRemaining(hasScrollBody: false, child: EmptyState(icon: Icons.receipt_long, title: 'No personal spending yet', message: S.noBudget))
              else ...[
                SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(18, 22, 18, 8), child: SectionTitle(title: 'Recent spending', action: Text('${data.personalExpenses.length} records', style: const TextStyle(color: AppColors.muted, fontSize: 12))))),
                SliverList(delegate: SliverChildBuilderDelegate((context, index) {
                  final expense = data.personalExpenses[index];
                  return Padding(padding: const EdgeInsets.fromLTRB(18, 0, 18, 10), child: SoftCard(padding: const EdgeInsets.all(14), child: Dismissible(
                    key: ValueKey(expense.id),
                    direction: DismissDirection.endToStart,
                    confirmDismiss: (_) async => _deleteWithConfirm(expense),
                    background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 18), decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(22)), child: const Icon(Icons.delete, color: Colors.white)),
                    child: Row(children: [
                      Container(width: 44, height: 44, decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(14)), child: Center(child: Text(Fmt.initials(expense.name), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w900)))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(expense.name, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                        const SizedBox(height: 2),
                        Text(Fmt.date(expense.date), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(Fmt.money(expense.amount), style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.accent)),
                        InkWell(onTap: () => _openEditor(expense: expense), child: const Padding(padding: EdgeInsets.only(top: 6), child: Icon(Icons.edit_outlined, size: 18, color: AppColors.primaryDark))),
                      ]),
                    ]),
                  )));
                }, childCount: data.personalExpenses.length)),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ]),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _openEditor(), icon: const Icon(Icons.add), label: const Text('Add spending')),
    );
  }

  Future<bool> _deleteWithConfirm(PersonalExpense expense) async {
    final store = context.read<DataStore>();
    final confirm = await confirmAction(context, title: S.confirmDelete, message: 'Delete personal expense "${expense.name}"?');
    if (!confirm) return false;
    if (!mounted) return false;
    await store.deletePersonalExpense(expense.id);
    return true;
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  const _HeroStat({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withValues(alpha: 0.12))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
        ]),
      );
}

class _ExpenseEditor extends StatefulWidget {
  final PersonalExpense? expense;
  final double? initialAmount;
  const _ExpenseEditor({this.expense, this.initialAmount});
  @override
  State<_ExpenseEditor> createState() => _ExpenseEditorState();
}

class _ExpenseEditorState extends State<_ExpenseEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late DateTime _date;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.expense?.name ?? '');
    final initial = widget.expense?.amount ?? widget.initialAmount;
    _amount = TextEditingController(text: initial == null ? '' : initial.toStringAsFixed(0));
    _date = widget.expense?.date ?? DateTime.now();
  }

  @override
  void dispose() { _name.dispose(); _amount.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final expense = PersonalExpense(id: widget.expense?.id ?? newId(), date: _date, dayKey: Fmt.dayKey(_date), name: _name.text.trim(), amount: double.parse(_amount.text.trim()));
    await context.read<DataStore>().savePersonalExpense(expense);
    if (mounted) { showSuccess(context); Navigator.of(context).pop(); }
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
        child: SingleChildScrollView(child: Form(key: _formKey, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.expense == null ? 'Add personal spending' : S.edit, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: AppColors.ink)),
          const SizedBox(height: 16),
          TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'What did you buy?'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter a name.' : null),
          const SizedBox(height: 12),
          TextFormField(controller: _amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: S.amount, prefixText: 'TSh '), validator: (v) { final a = double.tryParse(v ?? ''); if (a == null || a <= 0) return 'Enter an amount.'; return null; }),
          const SizedBox(height: 12),
          InkWell(onTap: () async { final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2035)); if (picked != null) setState(() => _date = picked); }, child: InputDecorator(decoration: const InputDecoration(labelText: 'Date'), child: Text(Fmt.date(_date)))),
          const SizedBox(height: 18),
          _saving ? const Center(child: CircularProgressIndicator()) : PrimaryButton(label: S.save, onPressed: _save),
        ]))),
      );
}
