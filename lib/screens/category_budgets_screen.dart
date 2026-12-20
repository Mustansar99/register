import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../data/database_helper.dart';
import '../models/category_budget.dart';
import '../models/category_item.dart';
import '../models/ledger_entry.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import '../widgets/entry_sheet.dart';
import '../widgets/register_decorations.dart';

/// Category Budgets window supporting Weekly (Mon-Sun) and Monthly budgets,
/// Total/Cash/Card breakdown, remaining/overspent status, and daily allowance.
class CategoryBudgetsScreen extends StatefulWidget {
  const CategoryBudgetsScreen({
    super.key,
    required this.controller,
    this.embedded = false,
  });
  final RegisterController controller;
  final bool embedded;

  @override
  State<CategoryBudgetsScreen> createState() => _CategoryBudgetsScreenState();
}

class _CategoryBudgetsScreenState extends State<CategoryBudgetsScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  bool _loading = true;
  List<CategoryBudgetStats> _stats = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    List<CategoryBudget> budgets = const [];
    List<LedgerEntry> entries = const [];
    try {
      budgets = await _db.getCategoryBudgets();
      final (wStart, wEnd) =
          CategoryBudgetStats.periodBounds(BudgetPeriod.weekly, now);
      final (mStart, mEnd) =
          CategoryBudgetStats.periodBounds(BudgetPeriod.monthly, now);
      final minStart = wStart.isBefore(mStart) ? wStart : mStart;
      final maxEnd = wEnd.isAfter(mEnd) ? wEnd : mEnd;
      entries = await _db.getEntriesInRange(minStart, maxEnd);
    } catch (_) {}

    final computed = budgets
        .map((b) => CategoryBudgetStats.compute(budget: b, entries: entries, now: now))
        .toList();

    if (!mounted) return;
    setState(() {
      _stats = computed;
      _loading = false;
    });
  }

  Future<void> _openEditor({CategoryBudget? existing}) async {
    widget.controller.hapticLight();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BudgetEditorSheet(
        controller: widget.controller,
        existing: existing,
      ),
    );
    if (saved == true) {
      await _load();
    }
  }

  Future<void> _deleteBudget(CategoryBudget budget) async {
    widget.controller.hapticMedium();
    await _db.deleteCategoryBudget(budget.id);
    await _load();
  }

  CategoryItem? _findCategory(String categoryId) {
    for (final c in widget.controller.categories) {
      if (c.id == categoryId) return c;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    final c = widget.controller;

    final body = RegisterPatternBackground(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: rc.cardBg,
              border: Border(
                bottom: BorderSide(
                  color: rc.ruledLine,
                  width: spec.borderWidth,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.pie_chart_outline_rounded,
                    color: rc.accentBlue, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Category Budgets',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: rc.inkPrimary,
                    ),
                  ),
                ),
                TextButton.icon(
                  key: widget.controller.keyBudgetNewBtn,
                  onPressed: () => _openEditor(),
                  icon: Icon(Icons.add_rounded, color: rc.accentBlue),
                  label: Text(
                    'New',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: rc.accentBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _stats.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: TactileLedgerCard(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.pie_chart_outline_rounded,
                                    size: 40,
                                    color: rc.accentBlue,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No Category Budgets Yet',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: rc.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Track Weekly (Mon–Sun) or Monthly limits per category with clear spent totals and daily allowance.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: rc.inkSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  FilledButton.icon(
                                    onPressed: () => _openEditor(),
                                    icon: const Icon(Icons.add_rounded),
                                    label: const Text('Create Budget'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
                        itemCount: _stats.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, idx) {
                          final s = _stats[idx];
                          final b = s.budget;
                          final cat = _findCategory(b.categoryId);
                          final ratio = b.limitAmount > 0
                              ? (s.totalSpent / b.limitAmount).clamp(0.0, 1.0)
                              : 0.0;
                          final periodRange = b.period == BudgetPeriod.weekly
                              ? '${DateFormat('MMM d').format(s.periodStart)} – ${DateFormat('MMM d').format(s.periodEndExclusive.subtract(const Duration(days: 1)))}'
                              : DateFormat('MMMM yyyy').format(s.periodStart);

                          return TactileLedgerCard(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: rc.accentBlue
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          cat?.icon ?? Icons.category_rounded,
                                          size: 19,
                                          color: rc.accentBlue,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              b.categoryName,
                                              style: TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w800,
                                                color: rc.inkPrimary,
                                              ),
                                            ),
                                            Text(
                                              '${b.period.label} · $periodRange',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: rc.inkSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () =>
                                            _openEditor(existing: b),
                                        icon: Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                          color: rc.inkSecondary,
                                        ),
                                        tooltip: 'Edit',
                                      ),
                                      IconButton(
                                        onPressed: () => _deleteBudget(b),
                                        icon: Icon(
                                          Icons.delete_outline_rounded,
                                          size: 18,
                                          color: rc.expenseRed,
                                        ),
                                        tooltip: 'Delete',
                                      ),
                                    ],
                                  ),
                                  if (s.isOverspent) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: rc.expenseRed
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: rc.expenseRed
                                              .withValues(alpha: 0.5),
                                        ),
                                      ),
                                      child: Text(
                                        'Out of budget for ${b.categoryName}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: rc.expenseRed,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: ratio,
                                      minHeight: 8,
                                      backgroundColor: rc.tabBarBg,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        s.isOverspent
                                            ? rc.expenseRed
                                            : (ratio > 0.8
                                                ? rc.transferAmber
                                                : rc.incomeGreen),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Spent: ${c.formatAmount(s.totalSpent)}',
                                        style: TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: s.isOverspent
                                              ? rc.expenseRed
                                              : rc.inkPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Limit: ${c.formatAmount(b.limitAmount)}',
                                        style: TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: rc.inkSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: rc.tabBarBg,
                                      borderRadius: BorderRadius.circular(
                                          spec.buttonRadius),
                                      border: Border.all(color: rc.ruledLine),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              s.isOverspent
                                                  ? 'OVERSPENT BY'
                                                  : 'REMAINING',
                                              style: TextStyle(
                                                fontFamily: 'monospace',
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                                color: s.isOverspent
                                                    ? rc.expenseRed
                                                    : rc.inkSecondary,
                                              ),
                                            ),
                                            Text(
                                              c.formatAmount(
                                                  s.remaining.abs()),
                                              style: TextStyle(
                                                fontFamily: 'monospace',
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                                color: s.isOverspent
                                                    ? rc.expenseRed
                                                    : rc.incomeGreen,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              'DAILY ALLOWANCE (${s.daysRemaining}d left)',
                                              style: TextStyle(
                                                fontFamily: 'monospace',
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                                color: rc.inkSecondary,
                                              ),
                                            ),
                                            Text(
                                              '${c.formatAmount(s.dailyAllowance)} / day',
                                              style: TextStyle(
                                                fontFamily: 'monospace',
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                                color: s.isOverspent
                                                    ? rc.expenseRed
                                                    : rc.accentBlue,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: rc.paperBg,
      appBar: AppBar(
        backgroundColor: rc.tabBarBg,
        foregroundColor: rc.inkPrimary,
        elevation: 0,
        title: const Text(
          'Category Budgets',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: body,
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: rc.inkSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _BudgetEditorSheet extends StatefulWidget {
  const _BudgetEditorSheet({required this.controller, this.existing});
  final RegisterController controller;
  final CategoryBudget? existing;

  @override
  State<_BudgetEditorSheet> createState() => _BudgetEditorSheetState();
}

class _BudgetEditorSheetState extends State<_BudgetEditorSheet> {
  late BudgetPeriod _period;
  String? _selectedCategoryId;
  String? _selectedCategoryName;
  late TextEditingController _limitCtrl;

  bool _creatingCategory = false;
  final TextEditingController _newCatCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _period = ex?.period ?? BudgetPeriod.monthly;
    _selectedCategoryId = ex?.categoryId;
    _selectedCategoryName = ex?.categoryName;
    _limitCtrl = TextEditingController(
      text: ex != null ? ex.limitAmount.toStringAsFixed(0) : '',
    );

    if (_selectedCategoryId == null) {
      final expCats = widget.controller.categoriesFor(isIncome: false);
      if (expCats.isNotEmpty) {
        _selectedCategoryId = expCats.first.id;
        _selectedCategoryName = expCats.first.name;
      }
    }
  }

  @override
  void dispose() {
    _limitCtrl.dispose();
    _newCatCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final limit = double.tryParse(_limitCtrl.text.trim()) ?? 0;
    if (limit <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a budget limit greater than 0.')),
      );
      return;
    }

    String catId = _selectedCategoryId ?? '';
    String catName = _selectedCategoryName ?? '';

    if (_creatingCategory) {
      final name = _newCatCtrl.text.trim();
      if (name.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a category name.')),
        );
        return;
      }
      final icon = suggestIconForCategoryName(name, isIncome: false);
      final created = await widget.controller.addCustomCategory(
        name: name,
        iconCodePoint: icon.codePoint,
        isIncome: false,
      );
      catId = created.id;
      catName = created.name;
    }

    if (catId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select or create a category.')),
      );
      return;
    }

    final budget = CategoryBudget(
      id: widget.existing?.id ??
          'cb_${catId}_${_period.id}_${DateTime.now().millisecondsSinceEpoch}',
      categoryId: catId,
      categoryName: catName,
      period: _period,
      limitAmount: limit,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );

    await DatabaseHelper.instance.upsertCategoryBudget(budget);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    final mq = MediaQuery.of(context);
    final expenseCategories = widget.controller.categoriesFor(isIncome: false);

    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
        decoration: BoxDecoration(
          color: rc.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: spec.borderColor, width: spec.borderWidth),
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing != null ? 'Edit Budget' : 'New Category Budget',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: rc.inkPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Recommended Categories',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: rc.inkSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ...expenseCategories.map((cat) {
                    final selected =
                        !_creatingCategory && _selectedCategoryId == cat.id;
                    return ChoiceChip(
                      avatar: Icon(
                        cat.icon,
                        size: 16,
                        color: selected ? Colors.white : rc.inkPrimary,
                      ),
                      label: Text(cat.name),
                      selected: selected,
                      selectedColor: rc.accentBlue,
                      backgroundColor: rc.paperBg,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : rc.inkPrimary,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _creatingCategory = false;
                          _selectedCategoryId = cat.id;
                          _selectedCategoryName = cat.name;
                        });
                      },
                    );
                  }),
                  ActionChip(
                    avatar: Icon(Icons.add_rounded, size: 16, color: rc.accentBlue),
                    label: Text(
                      'New Category',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: rc.accentBlue,
                      ),
                    ),
                    backgroundColor: rc.tabBarBg,
                    onPressed: () {
                      setState(() => _creatingCategory = !_creatingCategory);
                    },
                  ),
                ],
              ),
              if (_creatingCategory) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _newCatCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'New Category Name',
                    filled: true,
                    fillColor: rc.paperBg,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(spec.buttonRadius),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: BudgetPeriod.values.map((p) {
                  final selected = _period == p;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: InkWell(
                        onTap: () => setState(() => _period = p),
                        borderRadius: BorderRadius.circular(spec.buttonRadius),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected ? rc.accentBlue : rc.paperBg,
                            borderRadius:
                                BorderRadius.circular(spec.buttonRadius),
                            border: Border.all(
                              color: selected ? rc.accentBlue : rc.ruledLine,
                            ),
                          ),
                          child: Text(
                            p == BudgetPeriod.weekly
                                ? 'Weekly (Mon–Sun)'
                                : 'Monthly',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: selected ? Colors.white : rc.inkPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _limitCtrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText: 'Budget Limit',
                  prefixText: '${widget.controller.currencySymbol} ',
                  filled: true,
                  fillColor: rc.paperBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(spec.buttonRadius),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _save,
                child: const Text('Save Budget'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
