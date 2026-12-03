import 'package:flutter/material.dart';
import 'package:mzumbefood/core/format.dart';
import 'package:mzumbefood/core/strings.dart';
import 'package:mzumbefood/core/theme.dart';
import 'package:mzumbefood/data/store.dart';
import 'package:mzumbefood/models/models.dart';
import 'package:mzumbefood/providers.dart';
import 'package:mzumbefood/widgets/common.dart';
import 'package:provider/provider.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  Future<void> _openEditor() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _CustomerEditor(),
    );
  }

  void _openHistory(Customer customer) {
    final data = context.read<DataProvider>();
    final orders =
        data.orders.where((order) => order.customerId == customer.id).toList();
    final sales =
        data.sales.where((sale) => sale.customerId == customer.id).toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                customer.name,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              if (customer.phone.isNotEmpty)
                Text(
                  customer.phone,
                  style: const TextStyle(color: AppColors.muted),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _Value(
                      label: S.orders,
                      value: '${orders.length}',
                      color: AppColors.primaryDark,
                    ),
                  ),
                  Expanded(
                    child: _Value(
                      label: S.sales,
                      value: '${sales.length}',
                      color: AppColors.accent,
                    ),
                  ),
                  Expanded(
                    child: _Value(
                      label: 'Spend',
                      value: Fmt.money(customer.totalSpend),
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (orders.isEmpty && sales.isEmpty)
                const Text(
                  'No orders or sales linked yet.',
                  style: TextStyle(color: AppColors.muted),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      ...orders.take(20).map(
                            (order) => ListTile(
                              dense: true,
                              leading: const Icon(Icons.shopping_bag_outlined),
                              title: Text(order.items
                                  .map((item) => '${Fmt.number(item.qty)}x ${item.name}')
                                  .join(', ')),
                              subtitle: Text(
                                '${order.status} • ${Fmt.dateTime(order.createdAt)}',
                              ),
                              trailing: Text(Fmt.money(order.total)),
                            ),
                          ),
                      ...sales.take(20).map(
                            (sale) => ListTile(
                              dense: true,
                              leading: const Icon(Icons.point_of_sale_outlined),
                              title: Text(sale.itemSummary),
                              subtitle: Text(Fmt.dateTime(sale.date)),
                              trailing: Text(Fmt.money(sale.total)),
                            ),
                          ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text(S.customers)),
      floatingActionButton: FloatingActionButton(
        heroTag: 'customer-add',
        onPressed: _openEditor,
        child: const Icon(Icons.person_add),
      ),
      body: data.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
              children: [
                SoftCard(
                  color: AppColors.blueSoft,
                  child: const Text(
                    'Register walk-in customers and keep every order linked to one profile. '
                    'Online orders reuse the same phone/name match, so customers are not duplicated.',
                    style: TextStyle(color: AppColors.ink, height: 1.4),
                  ),
                ),
                const SizedBox(height: 18),
                if (data.customers.isEmpty)
                  SoftCard(
                    child: EmptyState(
                      icon: Icons.people_outline,
                      title: 'No customers yet',
                      message: 'Add a walk-in customer or create an order.',
                      actionLabel: S.addCustomer,
                      onAction: _openEditor,
                    ),
                  )
                else
                  ...data.customers.map(
                    (customer) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SoftCard(
                        padding: const EdgeInsets.all(14),
                        onTap: () => _openHistory(customer),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: AppColors.blueSoft,
                              child: Text(
                                Fmt.initials(customer.name),
                                style: const TextStyle(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    customer.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  Text(
                                    '${customer.source == 'online' ? S.online : S.walkIn}'
                                    ' • ${customer.orderCount} orders'
                                    '${customer.phone.isEmpty ? '' : ' • ${customer.phone}'}',
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              Fmt.money(customer.totalSpend),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: AppColors.accent,
                              ),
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

class _CustomerEditor extends StatefulWidget {
  const _CustomerEditor();

  @override
  State<_CustomerEditor> createState() => _CustomerEditorState();
}

class _CustomerEditorState extends State<_CustomerEditor> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _notes = TextEditingController();
  String _source = 'walkIn';
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<DataStore>().upsertCustomer(
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            source: _source,
            notes: _notes.text.trim(),
          );
      if (mounted) {
        showSuccess(context);
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save customer: $error')),
        );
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
                const Text(
                  S.addCustomer,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 16),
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
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notes,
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
