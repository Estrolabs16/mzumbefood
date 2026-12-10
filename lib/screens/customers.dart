import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mzumbefood/core/format.dart';
import 'package:mzumbefood/core/strings.dart';
import 'package:mzumbefood/core/theme.dart';
import 'package:mzumbefood/data/store.dart';
import 'package:mzumbefood/models/models.dart';
import 'package:mzumbefood/providers.dart';
import 'package:mzumbefood/services/contact_service.dart';
import 'package:mzumbefood/widgets/common.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String _query = '';

  Future<void> _openEditor({String? name, String? phone}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CustomerEditor(initialName: name, initialPhone: phone),
    );
  }

  Future<void> _importFromContacts() async {
    try {
      final contacts = await ContactService.getContacts();
      if (!mounted) return;
      if (contacts.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No contacts found or permission denied.')));
        return;
      }
      final picked = await showModalBottomSheet<ContactPick>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => _ContactPicker(contacts: contacts),
      );
      if (picked == null) return;
      await _openEditor(name: picked.name, phone: picked.phone);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Contact import failed: $e')));
    }
  }

  Future<void> _copyNumbers(List<Customer> customers) async {
    final numbers = customers.map((c) => c.phone.trim()).where((p) => p.isNotEmpty).toSet().join('\n');
    if (numbers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No customer phone numbers yet.')));
      return;
    }
    await Clipboard.setData(ClipboardData(text: numbers));
    if (!mounted) return;
    showSuccess(context, 'Copied ${numbers.split('\n').length} numbers');
  }

  Future<void> _bulkSms(List<Customer> customers) async {
    final numbers = customers.map((c) => c.phone.trim()).where((p) => p.isNotEmpty).toSet().toList();
    if (numbers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No customer phone numbers yet.')));
      return;
    }
    final uri = Uri(scheme: 'sms', path: numbers.join(','), queryParameters: {'body': 'Habari! Karibu MU Food Delivery. Leo tuna menu nzuri kwa ajili yako.'});
    if (!await launchUrl(uri)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open SMS app.')));
    }
  }

  Future<void> _saveToContacts(Customer customer) async {
    if (customer.phone.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a phone number first.')));
      return;
    }
    try {
      await ContactService.saveCustomerContact(name: customer.name, phone: customer.phone);
      if (!mounted) return;
      showSuccess(context, 'Saved to contacts');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save contact: $e')));
    }
  }

  void _openPromotionList(List<Customer> customers) {
    final withPhone = customers.where((c) => c.phone.trim().isNotEmpty).toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.82,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text(S.promotionList, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.ink))),
            TextButton.icon(onPressed: () => _copyNumbers(withPhone), icon: const Icon(Icons.copy), label: const Text('Copy')),
          ]),
          Text('${withPhone.length} customers with phone numbers', style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              itemCount: withPhone.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final c = withPhone[i];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${c.phone} • ${c.orderCount} orders • ${Fmt.money(c.totalSpend)}'),
                  trailing: IconButton(icon: const Icon(Icons.sms_outlined), onPressed: () => launchUrl(Uri(scheme: 'sms', path: c.phone))),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          PrimaryButton(label: S.sendBulkSms, icon: Icons.sms, onPressed: () => _bulkSms(withPhone)),
        ]),
      ),
    );
  }

  void _openHistory(Customer customer) {
    final data = context.read<DataProvider>();
    final orders = data.orders.where((order) => order.customerId == customer.id).toList();
    final sales = data.sales.where((sale) => sale.customerId == customer.id).toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        child: SafeArea(top: false, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(customer.name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: AppColors.ink))),
            IconButton(tooltip: S.saveToContacts, onPressed: () => _saveToContacts(customer), icon: const Icon(Icons.contact_phone_outlined)),
            if (customer.phone.isNotEmpty) IconButton(onPressed: () => launchUrl(Uri(scheme: 'tel', path: customer.phone)), icon: const Icon(Icons.call_outlined)),
          ]),
          if (customer.phone.isNotEmpty) Text(customer.phone, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _Value(label: S.orders, value: '${orders.length}', color: AppColors.primaryDark)),
            Expanded(child: _Value(label: S.sales, value: '${sales.length}', color: AppColors.accent)),
            Expanded(child: _Value(label: 'Spend', value: Fmt.money(customer.totalSpend), color: AppColors.success)),
          ]),
          const SizedBox(height: 8),
          Text('Last order: ${customer.lastOrderAt == null ? '—' : Fmt.dateTime(customer.lastOrderAt!)}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 16),
          if (orders.isEmpty && sales.isEmpty)
            const Text('No orders or sales linked yet.', style: TextStyle(color: AppColors.muted))
          else
            ConstrainedBox(constraints: const BoxConstraints(maxHeight: 360), child: ListView(shrinkWrap: true, children: [
              ...orders.take(20).map((order) => ListTile(dense: true, leading: const Icon(Icons.shopping_bag_outlined), title: Text(order.items.map((item) => '${Fmt.number(item.qty)}x ${item.name}').join(', ')), subtitle: Text('${order.status} • ${Fmt.dateTime(order.createdAt)}'), trailing: Text(Fmt.money(order.total)))),
              ...sales.take(20).map((sale) => ListTile(dense: true, leading: const Icon(Icons.point_of_sale_outlined), title: Text(sale.itemSummary), subtitle: Text(Fmt.dateTime(sale.date)), trailing: Text(Fmt.money(sale.total)))),
            ])),
        ])),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataProvider>();
    final customers = data.customers.where((c) {
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) || c.phone.toLowerCase().contains(q);
    }).toList();
    final withPhone = data.customers.where((c) => c.phone.trim().isNotEmpty).length;
    final repeat = data.customers.where((c) => c.orderCount > 1).length;
    final top = [...data.customers]..sort((a, b) => b.totalSpend.compareTo(a.totalSpend));

    return Scaffold(
      appBar: AppBar(title: const Text(S.customers), actions: [
        IconButton(tooltip: S.importContacts, onPressed: _importFromContacts, icon: const Icon(Icons.contact_phone)),
        IconButton(tooltip: S.copyNumbers, onPressed: () => _copyNumbers(data.customers), icon: const Icon(Icons.copy_all)),
      ]),
      floatingActionButton: FloatingActionButton(heroTag: 'customer-add', onPressed: () => _openEditor(), child: const Icon(Icons.person_add)),
      body: data.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 120), children: [
              SoftCard(color: AppColors.blueSoft, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Customer CRM & promotions', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink, fontSize: 16)),
                const SizedBox(height: 6),
                Text('Register walk-ins, import contacts, save customers to contacts, copy numbers, and send bulk SMS.', style: TextStyle(color: AppColors.ink.withValues(alpha: 0.75), height: 1.4)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _StatChip(label: 'Customers', value: '${data.customers.length}'),
                  _StatChip(label: 'With phone', value: '$withPhone'),
                  _StatChip(label: 'Repeat', value: '$repeat'),
                  _StatChip(label: 'Orders', value: '${data.customers.fold<int>(0, (s, c) => s + c.orderCount)}'),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: OutlinedButton.icon(onPressed: () => _openPromotionList(data.customers), icon: const Icon(Icons.campaign_outlined), label: const Text(S.promotionList))),
                  const SizedBox(width: 8),
                  Expanded(child: PrimaryButton(label: S.sendBulkSms, icon: Icons.sms, onPressed: () => _bulkSms(data.customers))),
                ]),
              ])),
              const SizedBox(height: 14),
              TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search name or phone'), onChanged: (v) => setState(() => _query = v)),
              if (top.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text('Top customers', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink)),
                const SizedBox(height: 8),
                SizedBox(height: 92, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: top.take(8).length, separatorBuilder: (_, _) => const SizedBox(width: 10), itemBuilder: (context, i) {
                  final c = top[i];
                  return SizedBox(width: 170, child: SoftCard(padding: const EdgeInsets.all(12), onTap: () => _openHistory(c), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                    const SizedBox(height: 4),
                    Text('${c.orderCount} orders', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    const Spacer(),
                    Text(Fmt.money(c.totalSpend), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w900)),
                  ])));
                })),
              ],
              const SizedBox(height: 14),
              if (customers.isEmpty)
                SoftCard(child: EmptyState(icon: Icons.people_outline, title: 'No customers found', message: 'Add a walk-in customer, import from contacts, or create an order.', actionLabel: S.addCustomer, onAction: () => _openEditor()))
              else
                ...customers.map((customer) => Padding(padding: const EdgeInsets.only(bottom: 10), child: SoftCard(padding: const EdgeInsets.all(14), onTap: () => _openHistory(customer), child: Row(children: [
                  CircleAvatar(backgroundColor: AppColors.blueSoft, child: Text(Fmt.initials(customer.name), style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w900))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(customer.name, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink)),
                    Text('${customer.source == 'online' ? S.online : S.walkIn} • ${customer.orderCount} orders${customer.phone.isEmpty ? '' : ' • ${customer.phone}'}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    Text('Last: ${customer.lastOrderAt == null ? 'No order yet' : Fmt.shortDate(customer.lastOrderAt!)}', style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                  ])),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(Fmt.money(customer.totalSpend), style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.accent)),
                    const SizedBox(height: 4),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      if (customer.phone.isNotEmpty) InkWell(onTap: () => launchUrl(Uri(scheme: 'sms', path: customer.phone)), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.sms_outlined, size: 18, color: AppColors.primaryDark))),
                      InkWell(onTap: () => _saveToContacts(customer), child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.contact_phone_outlined, size: 18, color: AppColors.primaryDark))),
                    ]),
                  ]),
                ])))),
            ]),
    );
  }
}

class ContactPick {
  final String name;
  final String phone;
  const ContactPick(this.name, this.phone);
}

class _ContactPicker extends StatefulWidget {
  final List<dynamic> contacts;
  const _ContactPicker({required this.contacts});
  @override
  State<_ContactPicker> createState() => _ContactPickerState();
}

class _ContactPickerState extends State<_ContactPicker> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final items = widget.contacts.where((c) {
      final name = (c.displayName as String? ?? '').toLowerCase();
      final phones = (c.phones as List).map((p) => (p.number as String).toLowerCase()).join(' ');
      final q = _q.toLowerCase().trim();
      return q.isEmpty || name.contains(q) || phones.contains(q);
    }).take(200).toList();
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(children: [
        const Text('Pick a contact', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.ink)),
        const SizedBox(height: 10),
        TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search contacts'), onChanged: (v) => setState(() => _q = v)),
        const SizedBox(height: 10),
        Expanded(child: ListView.builder(itemCount: items.length, itemBuilder: (context, i) {
          final c = items[i];
          final phones = (c.phones as List);
          if (phones.isEmpty) return const SizedBox.shrink();
          final phone = (phones.first.number as String);
          final name = (c.displayName as String?)?.trim();
          return ListTile(
            title: Text((name == null || name.isEmpty) ? phone : name),
            subtitle: Text(phone),
            onTap: () => Navigator.of(context).pop(ContactPick((name == null || name.isEmpty) ? phone : name, phone)),
          );
        })),
      ]),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  const _StatChip({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: Text('$value $label', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink, fontSize: 12)));
}

class _Value extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Value({required this.label, required this.value, this.color = AppColors.ink});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 16)), Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11))]);
}

class _CustomerEditor extends StatefulWidget {
  final String? initialName;
  final String? initialPhone;
  const _CustomerEditor({this.initialName, this.initialPhone});
  @override
  State<_CustomerEditor> createState() => _CustomerEditorState();
}

class _CustomerEditorState extends State<_CustomerEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  final _notes = TextEditingController();
  String _source = 'walkIn';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName ?? '');
    _phone = TextEditingController(text: widget.initialPhone ?? '');
  }

  @override
  void dispose() { _name.dispose(); _phone.dispose(); _notes.dispose(); super.dispose(); }

  Future<void> _pickContact() async {
    try {
      final contacts = await ContactService.getContacts();
      if (!mounted) return;
      final picked = await showModalBottomSheet<ContactPick>(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (context) => _ContactPicker(contacts: contacts));
      if (picked == null) return;
      setState(() { if (_name.text.trim().isEmpty) _name.text = picked.name; _phone.text = picked.phone; });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not read contact: $e')));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<DataStore>().upsertCustomer(name: _name.text.trim(), phone: _phone.text.trim(), source: _source, notes: _notes.text.trim());
      if (mounted) { showSuccess(context); Navigator.of(context).pop(); }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save customer: $error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
        child: SingleChildScrollView(child: Form(key: _formKey, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [const Expanded(child: Text(S.addCustomer, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: AppColors.ink))), TextButton.icon(onPressed: _pickContact, icon: const Icon(Icons.contacts), label: const Text('Pick contact'))]),
          const SizedBox(height: 16),
          TextFormField(controller: _name, decoration: const InputDecoration(labelText: S.customer), validator: (v) => v == null || v.trim().isEmpty ? 'Enter a customer name.' : null),
          const SizedBox(height: 12),
          TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: S.phone)),
          const SizedBox(height: 12),
          Row(children: [Expanded(child: ChoiceChip(label: const Text(S.walkIn), selected: _source == 'walkIn', onSelected: (_) => setState(() => _source = 'walkIn'))), const SizedBox(width: 10), Expanded(child: ChoiceChip(label: const Text(S.online), selected: _source == 'online', onSelected: (_) => setState(() => _source = 'online')))]),
          const SizedBox(height: 12),
          TextFormField(controller: _notes, decoration: const InputDecoration(labelText: S.note)),
          const SizedBox(height: 18),
          _saving ? const Center(child: CircularProgressIndicator()) : PrimaryButton(label: S.save, onPressed: _save),
        ]))),
      );
}
