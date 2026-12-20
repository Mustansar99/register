import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/account_type.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';

/// Shows a dialog to reset/adjust a concrete account's balance without
/// modifying or deleting any historical ledger entries.
Future<void> showResetBalanceDialog(
  BuildContext context, {
  required RegisterController controller,
  AccountType? initialAccount,
}) {
  final startAccount = (initialAccount == null || initialAccount == AccountType.all)
      ? AccountType.cash
      : initialAccount;

  return showDialog<void>(
    context: context,
    builder: (ctx) => _ResetBalanceDialog(
      controller: controller,
      initialAccount: startAccount,
    ),
  );
}

class _ResetBalanceDialog extends StatefulWidget {
  const _ResetBalanceDialog({
    required this.controller,
    required this.initialAccount,
  });

  final RegisterController controller;
  final AccountType initialAccount;

  @override
  State<_ResetBalanceDialog> createState() => _ResetBalanceDialogState();
}

class _ResetBalanceDialogState extends State<_ResetBalanceDialog> {
  late AccountType _account;
  late TextEditingController _amountCtrl;
  final TextEditingController _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _account = widget.initialAccount;
    final cur = widget.controller.balanceFor(_account);
    _amountCtrl = TextEditingController(
      text: cur == cur.roundToDouble()
          ? cur.round().toString()
          : cur.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _selectAccount(AccountType acc) {
    final cur = widget.controller.balanceFor(acc);
    setState(() {
      _account = acc;
      _amountCtrl.text = cur == cur.roundToDouble()
          ? cur.round().toString()
          : cur.toStringAsFixed(2);
    });
  }

  String _fmtPlain(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(2);

  Future<void> _save() async {
    final parsed = double.tryParse(_amountCtrl.text.trim());
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid balance amount.')),
      );
      return;
    }

    final changed = await widget.controller.resetAccountBalance(
      account: _account,
      newBalance: parsed,
      note: _noteCtrl.text.trim(),
    );

    if (!mounted) return;
    Navigator.of(context).pop();
    if (!changed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_account.label} balance is already ${_fmtPlain(parsed)}.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;
    final current = widget.controller.balanceFor(_account);
    final typed = double.tryParse(_amountCtrl.text.trim());
    final preview = typed != null && (typed - current).abs() >= 0.005
        ? '${_account.label}: Changed from ${_fmtPlain(current)} to ${_fmtPlain(typed)}'
        : null;

    return AlertDialog(
      backgroundColor: rc.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(spec.cardRadius),
        side: BorderSide(color: spec.borderColor, width: spec.borderWidth),
      ),
      title: Row(
        children: [
          Icon(Icons.tune_rounded, color: rc.accentBlue, size: 22),
          const SizedBox(width: 8),
          Text(
            'Reset Account Balance',
            style: TextStyle(
              color: rc.inkPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Updates the current balance by adding an adjustment entry—past records stay untouched.',
              style: TextStyle(fontSize: 12, color: rc.inkSecondary),
            ),
            const SizedBox(height: 12),
            Row(
              children: AccountType.concreteAccounts.map((acc) {
                final selected = acc == _account;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2.5),
                    child: InkWell(
                      onTap: () => _selectAccount(acc),
                      borderRadius: BorderRadius.circular(spec.buttonRadius),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: selected ? rc.accentBlue : rc.paperBg,
                          borderRadius:
                              BorderRadius.circular(spec.buttonRadius),
                          border: Border.all(
                            color: selected ? rc.accentBlue : rc.ruledLine,
                          ),
                        ),
                        child: Text(
                          acc.label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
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
            Text(
              'Current: ${widget.controller.formatAmount(current)}',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: rc.inkSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountCtrl,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d{0,2}')),
              ],
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: rc.inkPrimary,
              ),
              decoration: InputDecoration(
                labelText: 'New Balance',
                prefixText: '${widget.controller.currencySymbol} ',
                filled: true,
                fillColor: rc.paperBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(spec.buttonRadius),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Reason / Note (optional)',
                filled: true,
                fillColor: rc.paperBg,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(spec.buttonRadius),
                ),
              ),
            ),
            if (preview != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: rc.tabBarBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: rc.ruledLine),
                ),
                child: Text(
                  preview,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: rc.accentBlue,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save Adjustment'),
        ),
      ],
    );
  }
}
