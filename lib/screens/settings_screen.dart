import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/drive_backup_service.dart';
import '../services/notification_service.dart';
import '../services/pdf_report_service.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import '../widgets/tutorial_dialog.dart';
import '../widgets/register_decorations.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    this.embedded = false,
    this.onReplayTutorial,
  });
  final RegisterController controller;
  final bool embedded;
  final VoidCallback? onReplayTutorial;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;
  bool _generatingPdf = false;
  bool _themeMenuOpen = false;
  String? _statusMsg;

  Future<void> _confirmAndSwitchTheme(RegisterThemeId target) async {
    final c = widget.controller;
    c.hapticSelection();
    if (c.themeId == target) {
      setState(() => _themeMenuOpen = false);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final rc = Theme.of(ctx).extension<RegisterColors>()!;
        return AlertDialog(
          backgroundColor: rc.cardBg,
          title: Text(
            'Switch to ${target.label}?',
            style: TextStyle(color: rc.inkPrimary, fontWeight: FontWeight.w800),
          ),
          content: Text(
            'Register will close to apply the new theme and update the app icon.',
            style: TextStyle(color: rc.inkSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('No'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      setState(() => _themeMenuOpen = false);
      await c.setTheme(target);
    }
  }

  Future<void> _pickReminderTime() async {
    widget.controller.hapticLight();
    final picked = await showTimePicker(
      context: context,
      initialTime: widget.controller.reminderTime,
    );
    if (picked != null) {
      await widget.controller.setReminder(enabled: true, time: picked);
    }
  }

  Future<void> _sendTestNotification() async {
    widget.controller.hapticLight();
    try {
      await NotificationService.instance.sendTestNotification();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Test notification sent.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Notification error: $e')),
        );
      }
    }
  }

  Future<void> _handleSignInAndBackup() async {
    widget.controller.hapticLight();
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      await DriveBackupService.instance.signIn();
      await widget.controller.backupToDrive();
      setState(() => _statusMsg = 'Backed up to your Google Drive.');
    } catch (e) {
      setState(() => _statusMsg = 'Backup failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleRestore() async {
    widget.controller.hapticLight();
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      await DriveBackupService.instance.signIn();
      final ok = await widget.controller.restoreFromDrive();
      setState(() {
        _statusMsg = ok
            ? 'Restored ledger from Google Drive.'
            : 'No Register backup found on this Google account.';
      });
    } catch (e) {
      setState(() => _statusMsg = 'Restore failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleSignOut() async {
    widget.controller.hapticLight();
    await DriveBackupService.instance.signOut();
    setState(() => _statusMsg = 'Signed out of Google Drive.');
  }

  Future<void> _sharePdf() async {
    if (_generatingPdf) return;
    widget.controller.hapticLight();
    setState(() => _generatingPdf = true);
    try {
      await PdfReportService.generateAndShareReport(widget.controller);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not generate report: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _generatingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final user = DriveBackupService.instance.currentUser;

        final listBody = RegisterPatternBackground(
          child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _SectionTitle(
                  label: 'Appearance & Ledger',
                  color: rc.inkSecondary,
                ),
                Card(
                  child: Column(
                    children: [
                      // Theme button that reveals the dropdown menu
                      ListTile(
                        leading: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: c.themeId.swatchColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: rc.ruledLine,
                              width: 1.5,
                            ),
                          ),
                        ),
                        title: const Text(
                          'Theme',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          c.themeId.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: rc.accentBlue,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        trailing: Icon(
                          _themeMenuOpen
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: rc.inkSecondary,
                        ),
                        onTap: () {
                          c.hapticLight();
                          setState(() => _themeMenuOpen = !_themeMenuOpen);
                        },
                      ),
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 200),
                        crossFadeState: _themeMenuOpen
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        firstChild: const SizedBox.shrink(),
                        secondChild: Container(
                          decoration: BoxDecoration(
                            color: rc.tabBarBg.withValues(alpha: 0.55),
                            border: Border(
                              top: BorderSide(color: rc.ruledLine),
                            ),
                          ),
                          child: Column(
                            children: RegisterThemeId.values.map((t) {
                              final selected = c.themeId == t;
                              return InkWell(
                                onTap: () => _confirmAndSwitchTheme(t),
                                child: Container(
                                  color: selected
                                      ? rc.accentBlue.withValues(alpha: 0.12)
                                      : null,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 11,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 22,
                                        height: 22,
                                        padding: const EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: rc.cardBg,
                                          border: Border.all(
                                            color: rc.inkPrimary
                                                .withValues(alpha: 0.45),
                                            width: 1.4,
                                          ),
                                        ),
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: t.swatchColor,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.black26,
                                              width: 0.6,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              t.label,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: rc.inkPrimary,
                                              ),
                                            ),
                                            Text(
                                              t.description,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: rc.inkSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (selected)
                                        Icon(
                                          Icons.check_rounded,
                                          size: 18,
                                          color: rc.accentBlue,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.currency_exchange_rounded),
                        title: const Text('Currency'),
                        trailing: DropdownButton<String>(
                          value: RegisterController.supportedCurrencies
                                  .contains(c.currencySymbol)
                              ? c.currencySymbol
                              : RegisterController.supportedCurrencies.first,
                          underline: const SizedBox.shrink(),
                          items: RegisterController.supportedCurrencies
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(
                                    s,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (s) {
                            if (s != null) {
                              c.hapticSelection();
                              c.setCurrency(s);
                            }
                          },
                        ),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(Icons.exposure_zero_rounded),
                        title: const Text('Show decimals (.00)'),
                        subtitle: const Text(
                          'Off by default for cleaner whole numbers',
                        ),
                        value: c.showDecimals,
                        onChanged: (val) {
                          c.hapticSelection();
                          c.setShowDecimals(val);
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(Icons.vibration_rounded),
                        title: const Text('Haptic feedback'),
                        subtitle: const Text(
                          'Tactile clicks on buttons, tabs & swipes',
                        ),
                        value: c.hapticsEnabled,
                        onChanged: (val) {
                          c.setHapticsEnabled(val);
                          if (val) c.hapticLight();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _SectionTitle(label: 'Daily Reminder', color: rc.inkSecondary),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary:
                            const Icon(Icons.notifications_active_outlined),
                        title: const Text('Remind me daily'),
                        subtitle: const Text(
                          'Sends an exact notification to log today\'s expenses',
                        ),
                        value: c.reminderEnabled,
                        onChanged: (val) {
                          c.hapticSelection();
                          c.setReminder(enabled: val);
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        enabled: c.reminderEnabled,
                        leading: const Icon(Icons.schedule_rounded),
                        title: const Text('Reminder time'),
                        trailing: Text(
                          c.reminderTime.format(context),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: c.reminderEnabled
                                ? rc.accentBlue
                                : rc.inkSecondary,
                          ),
                        ),
                        onTap: c.reminderEnabled ? _pickReminderTime : null,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.send_rounded, size: 20),
                        title: const Text('Test notification now'),
                        subtitle:
                            const Text('Verify permissions & alert sound'),
                        onTap: _sendTestNotification,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _SectionTitle(
                  label: 'Google Drive Backup',
                  color: rc.inkSecondary,
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.cloud_done_outlined,
                              color: rc.accentBlue,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user != null
                                        ? user.email
                                        : 'Personal Google Drive Backup',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: rc.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    c.lastBackupIso != null
                                        ? 'Last backup: ${DateFormat.yMMMd().add_jm().format(DateTime.parse(c.lastBackupIso!).toLocal())}'
                                        : 'Each user backs up to their own Google Drive.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: rc.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed:
                                    _busy ? null : _handleSignInAndBackup,
                                icon:
                                    const Icon(Icons.backup_rounded, size: 18),
                                label: const Text('Back up now'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _busy ? null : _handleRestore,
                                icon:
                                    const Icon(Icons.restore_rounded, size: 18),
                                label: const Text('Restore'),
                              ),
                            ),
                          ],
                        ),
                        if (user != null) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _busy ? null : _handleSignOut,
                              child: const Text('Sign out'),
                            ),
                          ),
                        ],
                        if (_statusMsg != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _statusMsg!,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: rc.inkSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _SectionTitle(label: 'Reports & Export', color: rc.inkSecondary),
                Card(
                  key: c.keySettingsPdf,
                  child: ListTile(
                    leading: Icon(
                      Icons.picture_as_pdf_rounded,
                      color: rc.accentBlue,
                    ),
                    title: const Text('Export PDF Report'),
                    subtitle: Text(
                      'Share monthly statement for ${DateFormat('MMMM yyyy').format(c.selectedMonth)}',
                    ),
                    trailing: _generatingPdf
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: _generatingPdf ? null : _sharePdf,
                  ),
                ),
                const SizedBox(height: 20),
                _SectionTitle(label: 'Help & Guide', color: rc.inkSecondary),
                Card(
                  child: ListTile(
                    leading: Icon(Icons.school_outlined, color: rc.accentBlue),
                    title: const Text('Replay Tutorial'),
                    subtitle: const Text(
                      'Walk through ledger, Scratch Book, Budgets & Widget',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      c.hapticLight();
                      if (widget.onReplayTutorial != null) {
                        widget.onReplayTutorial!();
                      } else {
                        showRegisterTutorial(context, controller: c);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: rc.cardBg,
                    borderRadius: BorderRadius.circular(spec.cardRadius),
                    border: Border.all(
                      color: rc.ruledLine,
                      width: spec.borderWidth,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Made by Must',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          fontFamily:
                              spec.useSerifDisplay ? 'Georgia' : null,
                          color: rc.inkPrimary,
                        ),
                      ),
                      Text(
                        'Alpha 0.5.2',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: rc.accentBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
        );

        if (widget.embedded) return listBody;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Settings',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontFamily: spec.useSerifDisplay ? 'Georgia' : null,
              ),
            ),
          ),
          body: listBody,
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: color,
        ),
      ),
    );
  }
}
