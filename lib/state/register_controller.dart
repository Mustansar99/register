import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database_helper.dart';
import '../models/account_type.dart';
import '../models/category_item.dart';
import '../models/ledger_entry.dart';
import '../services/app_icon_service.dart';
import '../services/drive_backup_service.dart';
import '../services/notification_service.dart';
import '../services/widget_sync_service.dart';
import '../theme/register_theme.dart';

/// Top-level windows reachable from the persistent top navigation bar.
enum RegisterWindow {
  ledger('Ledger'),
  scratchBook('Scratch'),
  budgets('Budgets'),
  settings('Settings');

  const RegisterWindow(this.label);
  final String label;
}

/// Filter for entry types shown in the ledger feed.
enum EntryFilter {
  all('All'),
  expense('Spending'),
  income('Addition'),
  transfer('Transfer');

  const EntryFilter(this.label);
  final String label;
}

/// Central state controller for Register.
class RegisterController extends ChangeNotifier {
  RegisterController();

  final DatabaseHelper _db = DatabaseHelper.instance;

  bool isLoading = true;
  RegisterWindow activeWindow = RegisterWindow.ledger;
  AccountType selectedTab = AccountType.all;
  EntryFilter entryFilter = EntryFilter.all;

  // Keys used by the live spotlight tutorial.
  final GlobalKey keyTopNav = GlobalKey();
  final GlobalKey keyNavScratch = GlobalKey();
  final GlobalKey keyNavBudgets = GlobalKey();
  final GlobalKey keyNavSettings = GlobalKey();
  final GlobalKey keyBalance = GlobalKey();
  final GlobalKey keyCalendarBtn = GlobalKey();
  final GlobalKey keyAccountTabs = GlobalKey();
  final GlobalKey keyBudgetCard = GlobalKey();
  final GlobalKey keyTotals = GlobalKey();
  final GlobalKey keyFilterBar = GlobalKey();
  final GlobalKey keyAddBtn = GlobalKey();
  final GlobalKey keyTransferBtn = GlobalKey();
  final GlobalKey keySpendBtn = GlobalKey();
  final GlobalKey keyScratchCombine = GlobalKey();
  final GlobalKey keyScratchToolbar = GlobalKey();
  final GlobalKey keyBudgetNewBtn = GlobalKey();
  final GlobalKey keySettingsPdf = GlobalKey();
  DateTime selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime selectedDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  List<LedgerEntry> monthEntries = [];
  List<LedgerEntry> todayEntries = [];
  List<CategoryItem> categories = [];
  Map<AccountType, double> accountBalances = {
    AccountType.cash: 0,
    AccountType.card: 0,
    AccountType.savings: 0,
  };
  double monthlyBudget = 0;

  String currencySymbol = 'Rs';
  RegisterThemeId themeId = RegisterThemeId.system;
  bool showDecimals = false;
  bool hapticsEnabled = true;
  bool reminderEnabled = false;
  bool hasSeenTutorial = true;
  TimeOfDay reminderTime = const TimeOfDay(hour: 21, minute: 0);
  String? lastBackupIso;

  static const List<String> supportedCurrencies = [
    'Rs',
    '\$',
    '€',
    '£',
    '¥',
    '₹',
    'AED',
  ];

  /// Earliest allowed day: January 1 of the current year.
  DateTime get minAllowedDate => DateTime(DateTime.now().year, 1, 1);

  /// Latest allowed day: today.
  DateTime get maxAllowedDate {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Earliest allowed month: January of the current year.
  DateTime get minAllowedMonth => DateTime(DateTime.now().year, 1);

  /// Latest allowed month: current calendar month.
  DateTime get maxAllowedMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  bool get canGoPreviousMonth => selectedMonth.isAfter(minAllowedMonth);
  bool get canGoNextMonth => selectedMonth.isBefore(maxAllowedMonth);
  bool get canGoPreviousDay => selectedDate.isAfter(minAllowedDate);
  bool get canGoNextDay => selectedDate.isBefore(maxAllowedDate);
  bool get isSelectedToday {
    final now = DateTime.now();
    return selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;
  }

  Future<void> init() async {
    isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    var savedCurrency = prefs.getString('currency_symbol') ?? 'Rs';
    if (savedCurrency == 'Rs.') savedCurrency = 'Rs';
    currencySymbol = savedCurrency;
    themeId = RegisterThemeId.fromId(prefs.getString('theme_id'));
    showDecimals = prefs.getBool('show_decimals') ?? false;
    hapticsEnabled = prefs.getBool('haptics_enabled') ?? true;
    reminderEnabled = prefs.getBool('reminder_enabled') ?? false;
    hasSeenTutorial = prefs.getBool('tutorial_seen') ?? false;
    final remHour = prefs.getInt('reminder_hour') ?? 21;
    final remMin = prefs.getInt('reminder_minute') ?? 0;
    reminderTime = TimeOfDay(hour: remHour, minute: remMin);
    lastBackupIso = prefs.getString('last_backup_iso');

    await _reloadData();
    await drainPendingWidgetEntries();

    if (reminderEnabled) {
      await NotificationService.instance.scheduleDailyReminder(reminderTime);
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> _reloadData() async {
    categories = List.of(await _db.getCategories());
    accountBalances = Map.of(await _db.getAccountBalances());
    monthEntries = List.of(
      await _db.getEntriesForMonth(
        selectedMonth.year,
        selectedMonth.month,
      ),
    );
    monthlyBudget = await _db.getMonthlyBudget(
      selectedMonth.year,
      selectedMonth.month,
    );
    final now = DateTime.now();
    if (selectedMonth.year == now.year && selectedMonth.month == now.month) {
      todayEntries = monthEntries.where((e) {
        return e.timestamp.year == now.year &&
            e.timestamp.month == now.month &&
            e.timestamp.day == now.day;
      }).toList();
    } else {
      final curMonthEntries = await _db.getEntriesForMonth(now.year, now.month);
      todayEntries = curMonthEntries.where((e) {
        return e.timestamp.year == now.year &&
            e.timestamp.month == now.month &&
            e.timestamp.day == now.day;
      }).toList();
    }
    await WidgetSyncService.instance.sync(this);
  }

  Future<void> drainPendingWidgetEntries() async {
    final pending = await WidgetSyncService.instance.drainPendingEntries();
    if (pending.isEmpty) return;
    for (final entry in pending) {
      await _db.insertEntry(entry);
    }
    await _reloadData();
    notifyListeners();
  }

  void setActiveWindow(RegisterWindow window) {
    if (activeWindow == window) return;
    activeWindow = window;
    notifyListeners();
  }

  void setTab(AccountType tab) {
    if (selectedTab == tab) return;
    selectedTab = tab;
    notifyListeners();
  }

  void setEntryFilter(EntryFilter filter) {
    if (entryFilter == filter) return;
    entryFilter = filter;
    notifyListeners();
  }

  Future<void> changeMonth(int delta) async {
    final target = DateTime(selectedMonth.year, selectedMonth.month + delta);
    if (target.isBefore(minAllowedMonth) || target.isAfter(maxAllowedMonth)) {
      return;
    }
    selectedMonth = target;
    await _reloadData();
    notifyListeners();
  }

  Future<void> jumpToMonth(DateTime date) async {
    var target = DateTime(date.year, date.month);
    if (target.isBefore(minAllowedMonth)) target = minAllowedMonth;
    if (target.isAfter(maxAllowedMonth)) target = maxAllowedMonth;
    selectedMonth = target;
    await _reloadData();
    notifyListeners();
  }

  Future<void> setSelectedDate(DateTime date) async {
    var target = DateTime(date.year, date.month, date.day);
    if (target.isBefore(minAllowedDate)) target = minAllowedDate;
    if (target.isAfter(maxAllowedDate)) target = maxAllowedDate;
    final monthChanged = target.year != selectedMonth.year ||
        target.month != selectedMonth.month;
    selectedDate = target;
    if (monthChanged) {
      selectedMonth = DateTime(target.year, target.month);
      await _reloadData();
    }
    notifyListeners();
  }

  Future<void> stepDay(int delta) async {
    final target = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day + delta,
    );
    if (target.isBefore(minAllowedDate) || target.isAfter(maxAllowedDate)) {
      return;
    }
    await setSelectedDate(target);
  }

  Future<void> jumpToToday() => setSelectedDate(DateTime.now());

  /// Entries visible in [tab] for the currently selected single day.
  List<LedgerEntry> entriesForSelectedDay(
    AccountType tab, {
    EntryFilter? filter,
  }) {
    final activeFilter = filter ?? entryFilter;
    return entriesForTab(tab).where((e) {
      final sameDay = e.timestamp.year == selectedDate.year &&
          e.timestamp.month == selectedDate.month &&
          e.timestamp.day == selectedDate.day;
      if (!sameDay) return false;
      return switch (activeFilter) {
        EntryFilter.all => true,
        EntryFilter.expense => e.type == EntryType.expense,
        EntryFilter.income => e.type == EntryType.income,
        EntryFilter.transfer => e.type == EntryType.transfer,
      };
    }).toList();
  }

  /// Day numbers in [year]/[month] that have at least one entry.
  Future<Set<int>> datesWithEntriesInMonth(int year, int month) async {
    final entries = (year == selectedMonth.year && month == selectedMonth.month)
        ? monthEntries
        : await _db.getEntriesForMonth(year, month);
    return entries.map((e) => e.timestamp.day).toSet();
  }

  double get activeBalance => balanceFor(selectedTab);

  double balanceFor(AccountType tab) {
    if (tab == AccountType.all) {
      return (accountBalances[AccountType.cash] ?? 0) +
          (accountBalances[AccountType.card] ?? 0) +
          (accountBalances[AccountType.savings] ?? 0);
    }
    return accountBalances[tab] ?? 0;
  }

  /// Entries visible in the specified tab for the selected month.
  List<LedgerEntry> entriesForTab(AccountType tab) {
    if (tab == AccountType.all) return monthEntries;
    return monthEntries.where((e) => e.involvesAccount(tab)).toList();
  }

  /// Total spent for a tab in the selected month (excludes transfers & balance adjustments).
  double monthlySpentForTab(AccountType tab) {
    double total = 0;
    for (final e in entriesForTab(tab)) {
      if (e.type == EntryType.expense && !e.isBalanceAdjustment) {
        total += e.amount;
      }
    }
    return total;
  }

  /// Total money added for a tab in the selected month (excludes transfers & balance adjustments).
  double monthlyIncomeForTab(AccountType tab) {
    double total = 0;
    for (final e in entriesForTab(tab)) {
      if (e.type == EntryType.income && !e.isBalanceAdjustment) {
        total += e.amount;
      }
    }
    return total;
  }

  /// Total additions for [tab] on the currently selected day (excludes transfers & adjustments).
  double selectedDayIncomeForTab(AccountType tab) {
    double total = 0;
    for (final e in entriesForSelectedDay(tab, filter: EntryFilter.all)) {
      if (e.type == EntryType.income && !e.isBalanceAdjustment) {
        total += e.amount;
      }
    }
    return total;
  }

  /// Total spending for [tab] on the currently selected day (excludes transfers & adjustments).
  double selectedDaySpentForTab(AccountType tab) {
    double total = 0;
    for (final e in entriesForSelectedDay(tab, filter: EntryFilter.all)) {
      if (e.type == EntryType.expense && !e.isBalanceAdjustment) {
        total += e.amount;
      }
    }
    return total;
  }

  /// Today's entries for [tab].
  List<LedgerEntry> todayEntriesForTab(AccountType tab) {
    if (tab == AccountType.all) return todayEntries;
    return todayEntries.where((e) => e.involvesAccount(tab)).toList();
  }

  /// Today's total spending for [tab] (excludes transfers & balance adjustments).
  double todaySpentForTab(AccountType tab) {
    double total = 0;
    for (final e in todayEntriesForTab(tab)) {
      if (e.type == EntryType.expense && !e.isBalanceAdjustment) {
        total += e.amount;
      }
    }
    return total;
  }

  /// Today's total additions for [tab] (excludes transfers & balance adjustments).
  double todayIncomeForTab(AccountType tab) {
    double total = 0;
    for (final e in todayEntriesForTab(tab)) {
      if (e.type == EntryType.income && !e.isBalanceAdjustment) {
        total += e.amount;
      }
    }
    return total;
  }

  List<CategoryItem> categoriesFor({required bool isIncome}) {
    return categories.where((c) => c.isIncome == isIncome).toList();
  }

  /// Returns up to [limit] categories sorted by usage frequency this month.
  List<CategoryItem> topCategories({required bool isIncome, int limit = 5}) {
    final all = categoriesFor(isIncome: isIncome);
    if (all.length <= limit) return all;

    final counts = <String, int>{};
    for (final e in monthEntries) {
      counts[e.categoryId] = (counts[e.categoryId] ?? 0) + 1;
    }

    final sorted = List<CategoryItem>.of(all)
      ..sort((a, b) {
        final ca = counts[a.id] ?? 0;
        final cb = counts[b.id] ?? 0;
        return cb.compareTo(ca);
      });
    return sorted.take(limit).toList();
  }

  Future<void> addEntry(LedgerEntry entry) async {
    await _db.insertEntry(entry);
    // If user added an old record in another month, switch to that month so
    // they immediately see it; otherwise reload current month cleanly.
    final entryMonth = DateTime(entry.timestamp.year, entry.timestamp.month);
    if (!entryMonth.isBefore(minAllowedMonth) &&
        !entryMonth.isAfter(maxAllowedMonth)) {
      selectedMonth = entryMonth;
    }
    await _reloadData();
    notifyListeners();
  }

  Future<void> updateEntry(LedgerEntry entry) async {
    await _db.updateEntry(entry);
    await _reloadData();
    notifyListeners();
  }

  Future<void> deleteEntry(int id) async {
    await _db.deleteEntry(id);
    await _reloadData();
    notifyListeners();
  }

  /// Builds a balance adjustment entry without altering past entries.
  /// Returns null if [newBalance] equals the current balance.
  LedgerEntry? buildBalanceResetEntry({
    required AccountType account,
    required double newBalance,
    String note = '',
    DateTime? timestamp,
  }) {
    if (account == AccountType.all) return null;
    final current = balanceFor(account);
    final delta = newBalance - current;
    if (delta.abs() < 0.005) return null;

    String fmtPlain(double v) =>
        v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(2);

    return LedgerEntry(
      type: delta > 0 ? EntryType.income : EntryType.expense,
      amount: delta.abs(),
      account: account,
      categoryId: 'balance_reset',
      categoryName:
          '${account.label}: Changed from ${fmtPlain(current)} to ${fmtPlain(newBalance)}',
      iconCodePoint: Icons.tune_rounded.codePoint,
      note: note.trim(),
      timestamp: timestamp ?? DateTime.now(),
    );
  }

  Future<bool> resetAccountBalance({
    required AccountType account,
    required double newBalance,
    String note = '',
    DateTime? timestamp,
  }) async {
    final entry = buildBalanceResetEntry(
      account: account,
      newBalance: newBalance,
      note: note,
      timestamp: timestamp,
    );
    if (entry == null) return false;
    await addEntry(entry);
    return true;
  }

  Future<CategoryItem> addCustomCategory({
    required String name,
    required int iconCodePoint,
    required bool isIncome,
  }) async {
    final item = CategoryItem(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      iconCodePoint: iconCodePoint,
      isIncome: isIncome,
      isCustom: true,
    );
    await _db.insertCategory(item);
    categories = List.of(await _db.getCategories());
    notifyListeners();
    return item;
  }

  Future<void> setMonthlyBudget(double amount) async {
    await _db.setMonthlyBudget(
      selectedMonth.year,
      selectedMonth.month,
      amount,
    );
    monthlyBudget = amount;
    notifyListeners();
  }

  Future<void> setCurrency(String symbol) async {
    currencySymbol = symbol;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency_symbol', symbol);
    await WidgetSyncService.instance.sync(this);
    notifyListeners();
  }

  Future<void> setTheme(RegisterThemeId id) async {
    themeId = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_id', id.id);
    final systemBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    await AppIconService.instance.syncForTheme(id, systemBrightness);
    await WidgetSyncService.instance.sync(this);
    notifyListeners();
  }

  Future<void> setShowDecimals(bool value) async {
    showDecimals = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('show_decimals', value);
    await WidgetSyncService.instance.sync(this);
    notifyListeners();
  }

  Future<void> setHapticsEnabled(bool value) async {
    hapticsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('haptics_enabled', value);
    notifyListeners();
  }

  Future<void> markTutorialSeen() async {
    hasSeenTutorial = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutorial_seen', true);
    notifyListeners();
  }

  void hapticLight() {
    if (hapticsEnabled) HapticFeedback.lightImpact();
  }

  void hapticMedium() {
    if (hapticsEnabled) HapticFeedback.mediumImpact();
  }

  void hapticSelection() {
    if (hapticsEnabled) HapticFeedback.selectionClick();
  }

  Future<void> setReminder({
    required bool enabled,
    TimeOfDay? time,
  }) async {
    reminderEnabled = enabled;
    if (time != null) reminderTime = time;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('reminder_enabled', reminderEnabled);
    await prefs.setInt('reminder_hour', reminderTime.hour);
    await prefs.setInt('reminder_minute', reminderTime.minute);

    if (reminderEnabled) {
      await NotificationService.instance.requestPermissions();
      await NotificationService.instance.scheduleDailyReminder(reminderTime);
    } else {
      await NotificationService.instance.cancelDailyReminder();
    }
    notifyListeners();
  }

  Future<void> backupToDrive() async {
    final json = await _db.exportBackupJson();
    await DriveBackupService.instance.uploadBackup(json);
    lastBackupIso = DateTime.now().toIso8601String();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_backup_iso', lastBackupIso!);
    notifyListeners();
  }

  Future<bool> restoreFromDrive() async {
    final json = await DriveBackupService.instance.downloadBackup();
    if (json == null) return false;
    await _db.importBackupJson(json);
    await _reloadData();
    notifyListeners();
    return true;
  }

  String formatNumber(double amount) {
    final absVal = amount.abs();
    final formatter = showDecimals
        ? NumberFormat('#,##0.00')
        : NumberFormat('#,##0');
    return formatter.format(showDecimals ? absVal : absVal.round());
  }

  String formatAmount(double amount) {
    final isNeg = amount < 0;
    return '${isNeg ? '-' : ''}$currencySymbol ${formatNumber(amount)}';
  }
}
