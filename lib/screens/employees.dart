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

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  Future<void> _openEditor({Employee? employee}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _EmployeeEditor(employee: employee),
    );
  }

  Future<void> _toggleWorked(Employee employee, bool worked) async {
    final data = context.read<DataProvider>();
    final store = context.read<DataStore>();
    final today = Fmt.dayKey(DateTime.now());
    final existing = data.attendance
        .where((entry) =>
            entry.employeeId == employee.id && entry.dayKey == today)
        .firstOrNull;
    if (!worked) {
      if (existing != null) await store.deleteAttendance(existing.id);
      return;
    }
    final now = DateTime.now();
    await store.saveAttendance(
      EmployeeAttendance(
        id: existing?.id ?? newId(),
        employeeId: employee.id,
        employeeName: employee.name,
        date: now,
        dayKey: Fmt.dayKey(now),
        wage: employee.dailyWage,
        worked: true,
        sackId: data.settings.activeSackId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataProvider>();
    final today = payrollSummary(
      attendance: data.attendance,
      from: Fmt.startOfDay(DateTime.now()),
      to: Fmt.startOfDay(DateTime.now()).add(const Duration(days: 1)),
    );
    final week = payrollSummary(
      attendance: data.attendance,
      from: Fmt.startOfWeek(DateTime.now()),
      to: Fmt.endOfWeek(DateTime.now()),
    );
    final todayKey = Fmt.dayKey(DateTime.now());
    final active = data.employees.where((employee) => employee.active).toList();

    return Scaffold(
      appBar: AppBar(title: const Text(S.employees)),
      floatingActionButton: FloatingActionButton(
        heroTag: 'employee-add',
        onPressed: () => _openEditor(),
        child: const Icon(Icons.person_add),
      ),
      body: data.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
              children: [
                SoftCard(
                  color: AppColors.blueSoft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Wages are counted only on days an employee is marked as worked.',
                        style: TextStyle(color: AppColors.ink, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _Value(
                              label: 'Today wages',
                              value: Fmt.money(today.wages),
                              color: AppColors.accent,
                            ),
                          ),
                          Expanded(
                            child: _Value(
                              label: 'Week wages',
                              value: Fmt.money(week.wages),
                              color: AppColors.primaryDark,
                            ),
                          ),
                          Expanded(
                            child: _Value(
                              label: 'Worked days',
                              value: '${today.workedDays}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (active.isEmpty)
                  SoftCard(
                    child: EmptyState(
                      icon: Icons.badge_outlined,
                      title: 'No employees yet',
                      message:
                          'Add the two employees and their daily wages. Only worked days count.',
                      actionLabel: 'Add employee',
                      onAction: () => _openEditor(),
                    ),
                  )
                else
                  ...active.map(
                    (employee) {
                      final workedToday = data.attendance.any(
                        (entry) =>
                            entry.employeeId == employee.id &&
                            entry.dayKey == todayKey &&
                            entry.worked,
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: SoftCard(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.blueSoft,
                                child: Text(
                                  Fmt.initials(employee.name),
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
                                      employee.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    Text(
                                      '${Fmt.money(employee.dailyWage)} / worked day'
                                      '${employee.phone.isEmpty ? '' : ' • ${employee.phone}'}',
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                children: [
                                  Switch(
                                    value: workedToday,
                                    activeThumbColor: AppColors.accent,
                                    onChanged: (value) =>
                                        _toggleWorked(employee, value),
                                  ),
                                  const Text(
                                    S.worked,
                                    style: TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                              PopupMenuButton<String>(
                                onSelected: (value) async {
                                  if (value == 'edit') {
                                    await _openEditor(employee: employee);
                                  } else if (value == 'delete') {
                                    final confirm = await confirmAction(
                                      context,
                                      title: S.confirmDelete,
                                      message: 'Delete this employee?',
                                    );
                                    if (confirm && context.mounted) {
                                      await context
                                          .read<DataStore>()
                                          .deleteEmployee(employee.id);
                                    }
                                  }
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(value: 'edit', child: Text(S.edit)),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text(S.delete),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                if (active.isEmpty && data.employees.isEmpty) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final store = context.read<DataStore>();
                      await store.ensureDefaultEmployees(data.settings);
                      if (context.mounted) showSuccess(context);
                    },
                    icon: const Icon(Icons.groups),
                    label: const Text('Create default employees'),
                  ),
                ],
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

class _EmployeeEditor extends StatefulWidget {
  final Employee? employee;

  const _EmployeeEditor({this.employee});

  @override
  State<_EmployeeEditor> createState() => _EmployeeEditorState();
}

class _EmployeeEditorState extends State<_EmployeeEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _wage;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final employee = widget.employee;
    _name = TextEditingController(text: employee?.name ?? '');
    _phone = TextEditingController(text: employee?.phone ?? '');
    _wage = TextEditingController(
      text: employee == null
          ? context.read<DataProvider>().settings.employeeDailyWagePerPerson
              .toStringAsFixed(0)
          : employee.dailyWage.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _wage.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final existing = widget.employee;
      final employee = Employee(
        id: existing?.id ?? newId(),
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        dailyWage: double.parse(_wage.text.trim()),
        active: existing?.active ?? true,
        createdAt: existing?.createdAt ?? DateTime.now(),
      );
      await context.read<DataStore>().saveEmployee(employee);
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
                  widget.employee == null ? 'Add employee' : 'Edit employee',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Employee name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a name.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: S.phone),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _wage,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Daily wage (TSh)'),
                  validator: (value) {
                    final amount = double.tryParse(value ?? '');
                    if (amount == null || amount < 0) return 'Enter a wage.';
                    return null;
                  },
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
