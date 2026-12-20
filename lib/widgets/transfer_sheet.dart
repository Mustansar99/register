import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/account_type.dart';
import '../models/ledger_entry.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import 'register_decorations.dart';

/// Bottom sheet for transferring money between Cash, Card, and Savings.
Future<void> showTransferSheet(
  BuildContext context, {
  required RegisterController controller,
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
      child: _TransferSheet(
        controller: controller,
        targetDate: targetDate ?? DateTime.now(),
        existingEntry: existingEntry,
      ),
    ),
  );
}

class _TransferSheet extends StatefulWidget {
  const _TransferSheet({
    required this.controller,
    required this.targetDate,
    this.existingEntry,
  });

  final RegisterController controller;
  final DateTime targetDate;
  final LedgerEntry? existingEntry;

  @override
  State<_TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends State<_TransferSheet> {
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();

  late AccountType _from;
  late AccountType _to;
  late DateTime _selectedDateTime;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEntry;
    if (existing != null) {
      _from = existing.account;
      _to = existing.toAccount ??
          (_from == AccountType.cash ? AccountType.savings : AccountType.cash);
      _amountCtrl.text = existing.amount == existing.amount.roundToDouble()
          ? existing.amount.toStringAsFixed(0)
          : existing.amount.toStringAsFixed(2);
      _noteCtrl.text = existing.note;
      _selectedDateTime = existing.timestamp;
    } else {
      final active = widget.controller.selectedTab;
      _from = active == AccountType.all ? AccountType.card : active;
      _to = _from == AccountType.cash ? AccountType.savings : AccountType.cash;
      final now = DateTime.now();
      _selectedDateTime = DateTime(
        widget.targetDate.year,
        widget.targetDate.month,
        widget.targetDate.day,
        now.hour,
        now.minute,
      );
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _swap() {
    setState(() {
      final tmp = _from;
      _from = _to;
      _to = tmp;
    });
  }

  Future<void> _pickDateTime() async {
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

  Future<void> _submit() async {
    if (_from == _to) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose two different accounts.')),
      );
      return;
    }

    final raw = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (raw <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter an amount greater than 0.')),
      );
      return;
    }

    final entry = LedgerEntry(
      id: widget.existingEntry?.id,
      type: EntryType.transfer,
      amount: raw,
      account: _from,
      toAccount: _to,
      categoryId: 'transfer',
      categoryName: '${_from.label} → ${_to.label}',
      iconCodePoint: Icons.swap_horiz_rounded.codePoint,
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
    final id = widget.existingEntry?.id;
    if (id == null) return;
    await widget.controller.deleteEntry(id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final mq = MediaQuery.of(context);
    final now = DateTime.now();
    final isToday = _selectedDateTime.year == now.year &&
        _selectedDateTime.month == now.month &&
        _selectedDateTime.day == now.day;
    final dateLabel = isToday
        ? 'Today · ${DateFormat('h:mm a').format(_selectedDateTime)}'
        : DateFormat('d MMM yyyy · h:mm a').format(_selectedDateTime);

    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: SafeArea(
        top: true,
        bottom: false,
        child: Container(
          constraints: BoxConstraints(maxHeight: mq.size.height * 0.78),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          decoration: BoxDecoration(
            color: rc.cardBg,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: rc.ruledLine,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Icon(Icons.swap_horiz_rounded, color: rc.transferAmber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Transfer',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: rc.inkPrimary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _pickDateTime,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: rc.paperBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: rc.ruledLine),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 13,
                              color: rc.accentBlue,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              dateLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: rc.accentBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // From -> To selector
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _AccountDropdown(
                            label: 'From (Source)',
                            value: _from,
                            onChanged: (val) {
                              setState(() {
                                _from = val;
                                if (_to == _from) {
                                  _to = AccountType.concreteAccounts
                                      .firstWhere((a) => a != _from);
                                }
                              });
                            },
                          ),
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              'Bal: ${widget.controller.formatAmount(widget.controller.balanceFor(_from))}',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                color: rc.inkSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                      child: IconButton.filledTonal(
                        onPressed: _swap,
                        icon: const Icon(Icons.swap_horiz_rounded),
                        tooltip: 'Swap',
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _AccountDropdown(
                            label: 'To (Recipient)',
                            value: _to,
                            onChanged: (val) {
                              setState(() {
                                _to = val;
                                if (_from == _to) {
                                  _from = AccountType.concreteAccounts
                                      .firstWhere((a) => a != _to);
                                }
                              });
                            },
                          ),
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              'Bal: ${widget.controller.formatAmount(widget.controller.balanceFor(_to))}',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                color: rc.inkSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Amount input with '0' placeholder
                TextField(
                  controller: _amountCtrl,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}')),
                  ],
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: rc.transferAmber,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    prefixText: '${widget.controller.currencySymbol} ',
                    prefixStyle: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: rc.inkSecondary,
                    ),
                    hintText: '0',
                    hintStyle: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: rc.inkSecondary.withValues(alpha: 0.45),
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    filled: true,
                    fillColor: rc.paperBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: rc.ruledLine),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: rc.ruledLine),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          BorderSide(color: rc.transferAmber, width: 1.6),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                TextField(
                  controller: _noteCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Note (optional, e.g. ATM withdrawal)',
                    filled: true,
                    fillColor: rc.paperBg,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: rc.ruledLine),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: rc.ruledLine),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (widget.existingEntry != null) ...[
                    OutlinedButton.icon(
                      onPressed: _delete,
                      icon: Icon(Icons.delete_outline_rounded,
                          color: rc.expenseRed, size: 18),
                      label: Text('Delete',
                          style: TextStyle(color: rc.expenseRed)),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                            color: rc.expenseRed.withValues(alpha: 0.45)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: rc.transferAmber,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        widget.existingEntry != null
                            ? 'Update ${_from.label} → ${_to.label}'
                            : 'Transfer ${_from.label} → ${_to.label}',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountDropdown extends StatelessWidget {
  const _AccountDropdown({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final AccountType value;
  final ValueChanged<AccountType> onChanged;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: rc.paperBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: rc.ruledLine),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: rc.ruledLine),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<AccountType>(
          value: value,
          isExpanded: true,
          items: AccountType.concreteAccounts.map((acc) {
            return DropdownMenuItem(
              value: acc,
              child: Row(
                children: [
                  Icon(acc.icon, size: 17, color: rc.inkPrimary),
                  const SizedBox(width: 6),
                  Text(acc.label),
                ],
              ),
            );
          }).toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}
