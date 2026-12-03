import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mzumbefood/core/format.dart';
import 'package:mzumbefood/core/logic.dart';
import 'package:mzumbefood/core/strings.dart';
import 'package:mzumbefood/core/theme.dart';
import 'package:mzumbefood/data/store.dart';
import 'package:mzumbefood/models/models.dart';
import 'package:mzumbefood/providers.dart';
import 'package:mzumbefood/widgets/common.dart';
import 'package:provider/provider.dart';

class BusinessSettingsScreen extends StatefulWidget {
  const BusinessSettingsScreen({super.key});

  @override
  State<BusinessSettingsScreen> createState() => _BusinessSettingsScreenState();
}

class _BusinessSettingsScreenState extends State<BusinessSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<DataProvider>().settings;
    _controllers = {
      'potato': TextEditingController(
        text: settings.potatoStartingStock.toStringAsFixed(0),
      ),
      'buckets': TextEditingController(text: '${settings.bucketsPerSack}'),
      'platesMin':
          TextEditingController(text: '${settings.platesPerBucketMin}'),
      'platesMax':
          TextEditingController(text: '${settings.platesPerBucketMax}'),
      'oilLitres':
          TextEditingController(text: '${settings.oilLitresPerBucket}'),
      'oilCost': TextEditingController(
        text: settings.oilCostPerLitre.toStringAsFixed(0),
      ),
      'foil':
          TextEditingController(text: settings.foilCostPerSack.toStringAsFixed(0)),
      'tomato': TextEditingController(
        text: settings.tomatoCostPerSack.toStringAsFixed(0),
      ),
      'electricity': TextEditingController(
        text: settings.electricityPerDay.toStringAsFixed(0),
      ),
      'employeeCount': TextEditingController(text: '${settings.employeeCount}'),
      'wages': TextEditingController(
        text: settings.employeeDailyWageTotal.toStringAsFixed(0),
      ),
      'gas': TextEditingController(
        text: settings.gasRefillCost.toStringAsFixed(0),
      ),
      'gasMin': TextEditingController(text: '${settings.gasSacksMin}'),
      'gasMax': TextEditingController(text: '${settings.gasSacksMax}'),
      'eggSize': TextEditingController(text: '${settings.eggTraySize}'),
      'eggCost': TextEditingController(
        text: settings.eggTrayCost.toStringAsFixed(0),
      ),
      'eggsPerOrder':
          TextEditingController(text: '${settings.eggsPerChipsMayai}'),
      'eggReserve': TextEditingController(
        text: settings.eggReservePerOrder.toStringAsFixed(2),
      ),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  double _number(String key) =>
      double.tryParse(_controllers[key]!.text.trim()) ?? 0;

  int _integer(String key) => _number(key).round();

  BusinessSettings _fromForm(BusinessSettings current) => current.copyWith(
        potatoStartingStock: _number('potato'),
        bucketsPerSack: _integer('buckets'),
        platesPerBucketMin: _integer('platesMin'),
        platesPerBucketMax: _integer('platesMax'),
        oilLitresPerBucket: _number('oilLitres'),
        oilCostPerLitre: _number('oilCost'),
        foilCostPerSack: _number('foil'),
        tomatoCostPerSack: _number('tomato'),
        electricityPerDay: _number('electricity'),
        employeeCount: _integer('employeeCount'),
        employeeDailyWageTotal: _number('wages'),
        gasRefillCost: _number('gas'),
        gasSacksMin: _integer('gasMin'),
        gasSacksMax: _integer('gasMax'),
        eggTraySize: _integer('eggSize'),
        eggTrayCost: _number('eggCost'),
        eggsPerChipsMayai: _integer('eggsPerOrder'),
        eggReservePerOrder: _number('eggReserve'),
      );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final data = context.read<DataProvider>();
      final store = context.read<DataStore>();
      final updated = _fromForm(data.settings);
      await store.saveSettings(updated);
      await store.ensureDefaultEmployees(updated);
      if (mounted) showSuccess(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save settings: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _activate() async {
    if (!_formKey.currentState!.validate()) return;
    final data = context.read<DataProvider>();
    final store = context.read<DataStore>();
    final updated = _fromForm(data.settings);
    final confirm = await confirmAction(
      context,
      title: S.activateSack,
      message: 'Start a fresh cycle at sack ${updated.activeSackNumber}. '
          'Previous sacks stay in history and are not imported into the new cycle.',
      confirmLabel: S.activateSack,
    );
    if (!confirm || !mounted) return;
    setState(() => _saving = true);
    try {
      await store.saveSettings(updated);
      await store.activateSackCycle(updated);
      await store.ensureDefaultEmployees(updated);
      if (mounted) showSuccess(context, 'Sack ${updated.activeSackNumber} activated');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _closeSack(DataProvider data) async {
    final sack = data.sacks
        .where((item) => item.id == data.settings.activeSackId)
        .firstOrNull;
    if (sack == null) return;
    final summary = buildSackCycle(
      sack: sack,
      sales: data.sales,
      expenses: data.expenses,
      attendance: data.attendance,
    );
    final confirm = await confirmAction(
      context,
      title: S.closeSack,
      message: 'Close sack ${sack.number ?? ''} with confirmed profit '
          '${Fmt.money(summary.estimatedProfit)} and open the next sack?',
      confirmLabel: S.closeSack,
    );
    if (!confirm || !mounted) return;
    setState(() => _saving = true);
    try {
      final next = await context.read<DataStore>().closeActiveSack(
            confirmedProfit: summary.estimatedProfit,
            current: data.settings,
          );
      if (mounted) showSuccess(context, 'Sack ${next.number} opened');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataProvider>();
    final settings = data.settings;
    final activeSack = data.sacks
        .where((item) => item.id == settings.activeSackId)
        .firstOrNull;
    final summary = activeSack == null
        ? null
        : buildSackCycle(
            sack: activeSack,
            sales: data.sales,
            expenses: data.expenses,
            attendance: data.attendance,
          );

    return Scaffold(
      appBar: AppBar(title: const Text(S.businessSettings)),
      body: data.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
                children: [
                  SoftCard(
                    color: AppColors.blueSoft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          settings.activated
                              ? 'Sack ${activeSack?.number ?? settings.activeSackNumber} is active'
                              : 'Business cycle not activated',
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          settings.activated
                              ? 'New sales and expenses are tagged to the active sack. '
                                  'Close the sack when it is finished to lock confirmed profit.'
                              : 'Activate to start at sack 8. Old records are kept, '
                                  'but they are not imported into the new cycle.',
                          style: const TextStyle(color: AppColors.muted, height: 1.4),
                        ),
                        if (summary != null) ...[
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _Metric(
                                  label: S.estimatedProfit,
                                  value: Fmt.money(summary.estimatedProfit),
                                  color: AppColors.success,
                                ),
                              ),
                              Expanded(
                                child: _Metric(
                                  label: S.confirmedProfit,
                                  value: Fmt.money(summary.confirmedProfit),
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _Metric(
                                  label: S.revenue,
                                  value: Fmt.money(summary.revenue),
                                ),
                              ),
                              Expanded(
                                child: _Metric(
                                  label: S.eggReserve,
                                  value: Fmt.money(summary.eggReserve),
                                  color: AppColors.accent,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 16),
                        PrimaryButton(
                          label: settings.activated ? S.closeSack : S.activateSack,
                          color: settings.activated
                              ? AppColors.primaryDark
                              : AppColors.accent,
                          onPressed: _saving
                              ? null
                              : settings.activated
                                  ? () => _closeSack(data)
                                  : _activate,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const SectionTitle(title: 'Starting figures'),
                  const SizedBox(height: 10),
                  _numberField('potato', 'Potato starting stock (TSh)'),
                  _numberField('buckets', 'Buckets per sack'),
                  _numberField('platesMin', 'Plates per bucket minimum'),
                  _numberField('platesMax', 'Plates per bucket maximum'),
                  _numberField('oilLitres', 'Oil litres per bucket'),
                  _numberField('oilCost', 'Oil cost per litre (TSh)'),
                  _numberField('foil', 'Foil cost per sack (TSh)'),
                  _numberField('tomato', 'Tomato cost per sack (TSh)'),
                  _numberField('electricity', 'Electricity per day (TSh)'),
                  _numberField('employeeCount', 'Number of employees'),
                  _numberField('wages', 'Combined wages per worked day (TSh)'),
                  _numberField('gas', 'Gas refill cost (TSh)'),
                  _numberField('gasMin', 'Gas refill lasts minimum sacks'),
                  _numberField('gasMax', 'Gas refill lasts maximum sacks'),
                  _numberField('eggSize', 'Eggs per tray'),
                  _numberField('eggCost', 'Egg tray cost (TSh)'),
                  _numberField('eggsPerOrder', 'Eggs per chips mayai order'),
                  _numberField('eggReserve', 'Egg reserve per order (TSh)'),
                  const SizedBox(height: 16),
                  _saving
                      ? const Center(child: CircularProgressIndicator())
                      : OutlinedButton.icon(
                          onPressed: _save,
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Save settings'),
                        ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/sacks'),
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: const Text('Open sack history'),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _numberField(String key, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: _controllers[key],
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: label),
          validator: (value) {
            final parsed = double.tryParse((value ?? '').trim());
            if (parsed == null || parsed < 0) return 'Enter a valid number.';
            return null;
          },
        ),
      );
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _Metric({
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
              fontSize: 16,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      );
}
