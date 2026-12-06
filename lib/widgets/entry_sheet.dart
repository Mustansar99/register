import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/account_type.dart';
import '../models/category_item.dart';
import '../models/ledger_entry.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import 'register_decorations.dart';

/// Bottom sheet for adding or editing a '+' (Income) or '-' (Spending) entry.
Future<void> showEntrySheet(
  BuildContext context, {
  required RegisterController controller,
  required bool isIncome,
  DateTime? targetDate,
  LedgerEntry? existingEntry,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: false,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => LongSwipeDismissSheet(
      child: _EntrySheet(
        controller: controller,
        isIncome: isIncome,
        targetDate: targetDate ?? DateTime.now(),
        existingEntry: existingEntry,
      ),
    ),
  );
}

/// Suggests the most relevant Material icon from [selectableCategoryIcons]
/// based on keywords in the typed category name.
IconData suggestIconForCategoryName(String rawName, {required bool isIncome}) {
  final q = rawName.toLowerCase();
  const keywordMap = <List<String>, IconData>{
    ['coffee', 'tea', 'chai', 'latte', 'cafe', 'espresso']:
        Icons.local_cafe_rounded,
    ['breakfast', 'morning', 'egg', 'toast', 'pancake']:
        Icons.free_breakfast_rounded,
    ['lunch', 'burger', 'pizza', 'biryani', 'meal']: Icons.lunch_dining_rounded,
    ['dinner', 'supper', 'steak', 'pasta', 'restaurant']:
        Icons.dinner_dining_rounded,
    ['snack', 'chips', 'cookie', 'cake', 'ice cream', 'sweet']:
        Icons.cookie_rounded,
    ['grocery', 'groceries', 'market', 'mart', 'supermarket']:
        Icons.shopping_cart_rounded,
    ['bag', 'essential', 'supplies']: Icons.shopping_bag_rounded,
    ['medicine', 'doctor', 'hospital', 'pharmacy', 'health', 'med']:
        Icons.medical_services_rounded,
    ['bus', 'uber', 'ride', 'taxi', 'train', 'metro', 'commute', 'transport']:
        Icons.directions_bus_rounded,
    ['fuel', 'gas', 'petrol', 'diesel', 'car']: Icons.local_gas_station_rounded,
    ['bill', 'receipt', 'tax', 'fee', 'subscription']:
        Icons.receipt_long_rounded,
    ['rent', 'home', 'house', 'apartment', 'maintenance']: Icons.home_rounded,
    ['electric', 'power', 'bolt', 'utility']: Icons.bolt_rounded,
    ['wifi', 'internet', 'broadband', 'data']: Icons.wifi_rounded,
    ['phone', 'mobile', 'recharge', 'sim']: Icons.phone_android_rounded,
    ['school', 'tuition', 'college', 'uni', 'course']: Icons.school_rounded,
    ['book', 'study', 'notebook', 'stationery']: Icons.book_rounded,
    ['movie', 'netflix', 'cinema', 'game', 'gaming', 'fun']:
        Icons.movie_rounded,
    ['gym', 'fitness', 'workout', 'sport', 'yoga']: Icons.fitness_center_rounded,
    ['pet', 'dog', 'cat', 'vet']: Icons.pets_rounded,
    ['clothes', 'shirt', 'shoes', 'fashion', 'shopping']:
        Icons.checkroom_rounded,
    ['flight', 'travel', 'trip', 'vacation', 'hotel']: Icons.flight_rounded,
    ['salary', 'pay', 'job', 'work', 'freelance', 'client']: Icons.work_rounded,
    ['gift', 'present', 'birthday']: Icons.card_giftcard_rounded,
    ['refund', 'return', 'cashback']: Icons.replay_rounded,
    ['bonus', 'prize', 'reward', 'tip']: Icons.star_rounded,
    ['saving', 'savings', 'vault', 'stash']: Icons.savings_rounded,
    ['budget', 'allowance', 'pocket']: Icons.account_balance_wallet_rounded,
  };

  for (final entry in keywordMap.entries) {
    for (final kw in entry.key) {
      if (q.contains(kw)) return entry.value;
    }
  }
  return isIncome ? Icons.attach_money_rounded : Icons.category_rounded;
}

class _EntrySheet extends StatefulWidget {
  const _EntrySheet({
    required this.controller,
    required this.isIncome,
    required this.targetDate,
    this.existingEntry,
  });

  final RegisterController controller;
  final bool isIncome;
  final DateTime targetDate;
  final LedgerEntry? existingEntry;

  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  late AccountType _account;
  late DateTime _selectedDateTime;
  String? _selectedCategoryId;
  bool _showAllCategories = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEntry;
    if (existing != null) {
      final hasDecimals =
          (existing.amount - existing.amount.truncateToDouble()).abs() > 0.001;
      _amountCtrl = TextEditingController(
        text: hasDecimals
            ? existing.amount.toStringAsFixed(2)
            : existing.amount.toStringAsFixed(0),
      );
      _noteCtrl = TextEditingController(text: existing.note);
      _account = existing.account;
      _selectedDateTime = existing.timestamp;
      _selectedCategoryId = existing.categoryId;
    } else {
      _amountCtrl = TextEditingController();
      _noteCtrl = TextEditingController();
      _account = widget.controller.selectedTab == AccountType.all
          ? AccountType.cash
          : widget.controller.selectedTab;
      final now = DateTime.now();
      _selectedDateTime = DateTime(
        widget.targetDate.year,
        widget.targetDate.month,
        widget.targetDate.day,
        now.hour,
        now.minute,
      );
      final top =
          widget.controller.topCategories(isIncome: widget.isIncome, limit: 5);
      if (top.isNotEmpty) {
        _selectedCategoryId = top.first.id;
      }
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    widget.controller.hapticLight();
    final now = DateTime.now();
    final minDate = DateTime(now.year, 1, 1);
    final initial = _selectedDateTime.isBefore(minDate)
        ? minDate
        : (_selectedDateTime.isAfter(now) ? now : _selectedDateTime);

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: now,
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (!mounted) return;

    final time = pickedTime ?? TimeOfDay.fromDateTime(_selectedDateTime);
    setState(() {
      _selectedDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _openCustomCategoryDialog() async {
    widget.controller.hapticLight();
    final nameCtrl = TextEditingController();
    IconData pickedIcon =
        suggestIconForCategoryName('', isIncome: widget.isIncome);
    bool userOverrodeIcon = false;

    final created = await showDialog<CategoryItem>(
      context: context,
      builder: (ctx) {
        final rc = Theme.of(ctx).extension<RegisterColors>()!;
        final spec = Theme.of(ctx).extension<RegisterThemeSpec>()!;
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              backgroundColor: rc.cardBg,
              title: Text(
                'Custom Category',
                style: TextStyle(
                  color: rc.inkPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: rc.accentBlue.withValues(alpha: 0.14),
                            borderRadius:
                                BorderRadius.circular(spec.buttonRadius),
                            border: Border.all(color: rc.accentBlue),
                          ),
                          child: Icon(pickedIcon, color: rc.accentBlue),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: nameCtrl,
                            autofocus: true,
                            textCapitalization: TextCapitalization.words,
                            onChanged: (val) {
                              if (!userOverrodeIcon) {
                                setDlgState(() {
                                  pickedIcon = suggestIconForCategoryName(
                                    val,
                                    isIncome: widget.isIncome,
                                  );
                                });
                              }
                            },
                            decoration: const InputDecoration(
                              labelText: 'What is it?',
                              hintText: 'e.g. Gym, Uber, Coffee',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Auto-picked icon · tap any below to reselect',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: rc.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 210,
                      child: GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemCount: selectableCategoryIcons.length,
                        itemBuilder: (_, idx) {
                          final icon = selectableCategoryIcons[idx];
                          final selected =
                              icon.codePoint == pickedIcon.codePoint;
                          return InkWell(
                            onTap: () {
                              widget.controller.hapticSelection();
                              setDlgState(() {
                                pickedIcon = icon;
                                userOverrodeIcon = true;
                              });
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              decoration: BoxDecoration(
                                color: selected
                                    ? rc.accentBlue.withValues(alpha: 0.16)
                                    : rc.paperBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color:
                                      selected ? rc.accentBlue : rc.ruledLine,
                                ),
                              ),
                              child: Icon(
                                icon,
                                color: selected
                                    ? rc.accentBlue
                                    : rc.inkSecondary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) return;
                    widget.controller.hapticMedium();
                    final cat = await widget.controller.addCustomCategory(
                      name: name,
                      iconCodePoint: pickedIcon.codePoint,
                      isIncome: widget.isIncome,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop(cat);
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );

    if (created != null && mounted) {
      setState(() => _selectedCategoryId = created.id);
    }
  }

  Future<void> _submit() async {
    final raw = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (raw <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter an amount greater than 0.')),
      );
      return;
    }

    widget.controller.hapticMedium();
    final cats = widget.controller.categoriesFor(isIncome: widget.isIncome);
    final selectedCat = cats.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => cats.first,
    );

    final entry = LedgerEntry(
      id: widget.existingEntry?.id,
      type: widget.isIncome ? EntryType.income : EntryType.expense,
      amount: raw,
      account: _account,
      categoryId: selectedCat.id,
      categoryName: selectedCat.name,
      iconCodePoint: selectedCat.iconCodePoint,
      note: _noteCtrl.text.trim(),
      timestamp: _selectedDateTime,
    );

    if (widget.existingEntry != null) {
      await widget.controller.updateEntry(entry);
    } else {
      await widget.controller.addEntry(entry);
    }

    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.existingEntry;
    if (existing?.id == null) return;
    widget.controller.hapticMedium();
    await widget.controller.deleteEntry(existing!.id!);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    final c = widget.controller;
    final accent = widget.isIncome ? rc.incomeGreen : rc.expenseRed;
    final allCats = c.categoriesFor(isIncome: widget.isIncome);
    final top5 = c.topCategories(isIncome: widget.isIncome, limit: 5);

    // Ensure currently selected category is always visible even before "More".
    final visibleCats = _showAllCategories ? allCats : List<CategoryItem>.of(top5);
    if (!_showAllCategories && _selectedCategoryId != null) {
      final hasSel = visibleCats.any((cat) => cat.id == _selectedCategoryId);
      if (!hasSel) {
        final match = allCats.where((cat) => cat.id == _selectedCategoryId);
        if (match.isNotEmpty) {
          visibleCats.add(match.first);
        }
      }
    }

    final isEditing = widget.existingEntry != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: rc.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: spec.borderColor, width: 1.5)),
      ),
      padding: EdgeInsets.fromLTRB(18, 12, 18, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: rc.ruledLine,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Text(
                  isEditing
                      ? (widget.isIncome ? 'Edit ${spec.addLabel}' : 'Edit ${spec.spendLabel}')
                      : (widget.isIncome ? 'Add Money' : 'Spend Money'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    fontFamily: spec.useSerifDisplay ? 'Georgia' : null,
                    color: rc.inkPrimary,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: _pickDateTime,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: rc.paperBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: rc.ruledLine),
                    ),
                    child: Text(
                      DateFormat('MMM d, h:mm a').format(_selectedDateTime),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: rc.inkSecondary,
                      ),
                    ),
                  ),
                ),
                if (isEditing) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Delete entry',
                    onPressed: _delete,
                    icon: Icon(Icons.delete_outline_rounded, color: rc.expenseRed),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),

            // Amount Input
            TextField(
              controller: _amountCtrl,
              autofocus: !isEditing,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 12, right: 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CurrencyBadge(
                        symbol: c.currencySymbol,
                        size: CurrencyBadgeSize.lg,
                        color: accent,
                      ),
                    ],
                  ),
                ),
                prefixIconConstraints:
                    const BoxConstraints(minWidth: 0, minHeight: 0),
                hintText: '0',
                filled: true,
                fillColor: rc.paperBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(spec.buttonRadius),
                  borderSide: BorderSide(color: rc.ruledLine),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(spec.buttonRadius),
                  borderSide: BorderSide(color: rc.ruledLine),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(spec.buttonRadius),
                  borderSide: BorderSide(color: accent, width: 1.8),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Account Selector (Cash / Card / Savings)
            Row(
              children: AccountType.concreteAccounts.map((acc) {
                final selected = _account == acc;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      onTap: () {
                        c.hapticSelection();
                        setState(() => _account = acc);
                      },
                      borderRadius: BorderRadius.circular(spec.buttonRadius),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? rc.accentBlue.withValues(alpha: 0.16)
                              : rc.paperBg,
                          borderRadius:
                              BorderRadius.circular(spec.buttonRadius),
                          border: Border.all(
                            color: selected ? rc.accentBlue : rc.ruledLine,
                            width: selected ? 1.6 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              acc.icon,
                              size: 16,
                              color: selected ? rc.accentBlue : rc.inkSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              acc.label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color:
                                    selected ? rc.accentBlue : rc.inkPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Clean Category Picker: 5 Frequent + More + Custom
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...visibleCats.map((cat) {
                  final selected = cat.id == _selectedCategoryId;
                  return InkWell(
                    onTap: () {
                      c.hapticSelection();
                      setState(() => _selectedCategoryId = cat.id);
                    },
                    borderRadius: BorderRadius.circular(spec.buttonRadius),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? accent : rc.paperBg,
                        borderRadius: BorderRadius.circular(spec.buttonRadius),
                        border: Border.all(
                          color: selected ? accent : rc.ruledLine,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            cat.icon,
                            size: 16,
                            color: selected ? Colors.white : rc.inkPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            cat.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: selected ? Colors.white : rc.inkPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                if (allCats.length > 5)
                  InkWell(
                    onTap: () {
                      c.hapticLight();
                      setState(
                        () => _showAllCategories = !_showAllCategories,
                      );
                    },
                    borderRadius: BorderRadius.circular(spec.buttonRadius),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: rc.tabBarBg,
                        borderRadius: BorderRadius.circular(spec.buttonRadius),
                        border: Border.all(color: rc.ruledLine),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _showAllCategories
                                ? Icons.expand_less_rounded
                                : Icons.more_horiz_rounded,
                            size: 16,
                            color: rc.inkSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _showAllCategories ? 'Less' : 'More',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: rc.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                InkWell(
                  onTap: _openCustomCategoryDialog,
                  borderRadius: BorderRadius.circular(spec.buttonRadius),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: rc.accentBlue.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(spec.buttonRadius),
                      border: Border.all(
                        color: rc.accentBlue.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: rc.accentBlue,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Custom',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: rc.accentBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Optional Note
            TextField(
              controller: _noteCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Note (optional)',
                isDense: true,
                filled: true,
                fillColor: rc.paperBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(spec.buttonRadius),
                  borderSide: BorderSide(color: rc.ruledLine),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(spec.buttonRadius),
                  borderSide: BorderSide(color: rc.ruledLine),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Save Button
            FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(spec.buttonRadius),
                ),
              ),
              child: Text(
                isEditing
                    ? 'Save Changes'
                    : (widget.isIncome
                        ? '+ ${spec.addLabel} to Register'
                        : '- Record ${spec.spendLabel}'),
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
