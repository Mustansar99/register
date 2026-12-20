import 'package:flutter/material.dart';

import '../services/pdf_report_service.dart';
import '../services/widget_sync_service.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import '../widgets/calendar_menu_modal.dart';
import 'category_budgets_screen.dart';
import 'home_screen.dart';
import 'scratch_book_screen.dart';
import 'settings_screen.dart';
import '../widgets/live_tutorial_overlay.dart';

/// Top-level shell hosting the persistent full-width Top Navigation Bar
/// (Ledger, Scratch, Budgets, Calendar, PDF, Settings) above all windows.
class RegisterShellScreen extends StatefulWidget {
  const RegisterShellScreen({super.key, required this.controller});
  final RegisterController controller;

  @override
  State<RegisterShellScreen> createState() => _RegisterShellScreenState();
}

class _RegisterShellScreenState extends State<RegisterShellScreen>
    with WidgetsBindingObserver {
  bool _generatingPdf = false;
  bool _tutorialLaunched = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkLaunchWindow();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.drainPendingWidgetEntries();
      _checkLaunchWindow();
    }
  }

  Future<void> _checkLaunchWindow() async {
    final win = await WidgetSyncService.instance.consumeLaunchWindow();
    if (!mounted || win == null) return;
    if (win == 'scratch_book') {
      widget.controller.setActiveWindow(RegisterWindow.scratchBook);
    }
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
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        if (!c.isLoading && !c.hasSeenTutorial && !_tutorialLaunched) {
          _tutorialLaunched = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              runLiveRegisterTutorial(context, controller: c);
            }
          });
        }

        final rc = Theme.of(context).extension<RegisterColors>()!;
        final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

        return Scaffold(
          backgroundColor: rc.paperBg,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Full-width persistent Top Navigation Bar
                Container(
                  key: c.keyTopNav,
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  decoration: BoxDecoration(
                    color: rc.tabBarBg,
                    border: Border(
                      bottom: BorderSide(
                        color: spec.borderColor,
                        width: spec.borderWidth,
                      ),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _TopNavTab(
                        label: 'Ledger',
                        icon: Icons.menu_book_rounded,
                        selected: c.activeWindow == RegisterWindow.ledger,
                        onTap: () {
                          c.hapticSelection();
                          c.setActiveWindow(RegisterWindow.ledger);
                        },
                      ),
                      _TopNavTab(
                        label: 'Scratch',
                        icon: Icons.edit_note_rounded,
                        selected: c.activeWindow == RegisterWindow.scratchBook,
                        onTap: () {
                          c.hapticSelection();
                          c.setActiveWindow(RegisterWindow.scratchBook);
                        },
                      ),
                      _TopNavTab(
                        label: 'Budgets',
                        icon: Icons.pie_chart_outline_rounded,
                        selected: c.activeWindow == RegisterWindow.budgets,
                        onTap: () {
                          c.hapticSelection();
                          c.setActiveWindow(RegisterWindow.budgets);
                        },
                      ),
                      _TopNavTab(
                        label: 'Calendar',
                        icon: Icons.calendar_month_rounded,
                        selected: false,
                        onTap: () {
                          c.hapticLight();
                          showCalendarMenuModal(context, controller: c);
                        },
                      ),
                      _TopNavTab(
                        label: _generatingPdf ? '...' : 'PDF',
                        icon: Icons.picture_as_pdf_rounded,
                        selected: false,
                        onTap: _sharePdf,
                      ),
                      _TopNavTab(
                        label: 'Settings',
                        icon: Icons.settings_rounded,
                        selected: c.activeWindow == RegisterWindow.settings,
                        onTap: () {
                          c.hapticSelection();
                          c.setActiveWindow(RegisterWindow.settings);
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: c.activeWindow.index,
                    children: [
                      HomeScreen(controller: c, embedded: true),
                      ScratchBookScreen(controller: c, embedded: true),
                      CategoryBudgetsScreen(controller: c, embedded: true),
                      SettingsScreen(
                        controller: c,
                        embedded: true,
                        onReplayTutorial: () =>
                            runLiveRegisterTutorial(context, controller: c),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TopNavTab extends StatelessWidget {
  const _TopNavTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    final spec = Theme.of(context).extension<RegisterThemeSpec>()!;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.fromLTRB(
              2,
              selected ? 9 : 6,
              2,
              selected ? 8 : 6,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? rc.cardBg
                  : rc.paperBg.withValues(alpha: 0.72),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(spec.tabRadius),
              ),
              border: Border(
                top: BorderSide(
                  color: selected ? spec.borderColor : rc.ruledLine,
                  width: spec.borderWidth,
                ),
                left: BorderSide(
                  color: selected ? spec.borderColor : rc.ruledLine,
                  width: spec.borderWidth,
                ),
                right: BorderSide(
                  color: selected ? spec.borderColor : rc.ruledLine,
                  width: spec.borderWidth,
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? rc.accentBlue : rc.inkSecondary,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? rc.inkPrimary : rc.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
