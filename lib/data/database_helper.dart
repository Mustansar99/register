import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/account_type.dart';
import '../models/category_budget.dart';
import '../models/category_item.dart';
import '../models/ledger_entry.dart';
import '../models/scratch_note.dart';

/// Local-first SQLite persistence for Register.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _dbName = 'register_ledger.db';
  static const _dbVersion = 2;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _openDb();
    return _db!;
  }

  Future<Database> _openDb() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    return openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            amount REAL NOT NULL,
            account TEXT NOT NULL,
            to_account TEXT,
            category_id TEXT NOT NULL,
            category_name TEXT NOT NULL,
            icon_code_point INTEGER NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            timestamp INTEGER NOT NULL
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_entries_timestamp ON entries (timestamp DESC)',
        );

        await db.execute('''
          CREATE TABLE categories (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            icon_code_point INTEGER NOT NULL,
            is_income INTEGER NOT NULL,
            is_custom INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE monthly_budgets (
            year_month TEXT PRIMARY KEY,
            limit_amount REAL NOT NULL
          )
        ''');

        await _createV2Tables(db);

        final batch = db.batch();
        for (final cat in defaultCategories) {
          batch.insert('categories', cat.toMap());
        }
        await batch.commit(noResult: true);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createV2Tables(db);
        }
      },
    );
  }

  Future<void> _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS scratch_notes (
        date_key TEXT PRIMARY KEY,
        content TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS category_budgets (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        category_name TEXT NOT NULL,
        period TEXT NOT NULL,
        limit_amount REAL NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  // ---- Entries ----

  Future<int> insertEntry(LedgerEntry entry) async {
    final db = await database;
    return db.insert('entries', entry.toMap());
  }

  Future<void> updateEntry(LedgerEntry entry) async {
    if (entry.id == null) return;
    final db = await database;
    await db.update(
      'entries',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<void> deleteEntry(int id) async {
    final db = await database;
    await db.delete('entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<LedgerEntry>> getEntriesForMonth(int year, int month) async {
    final db = await database;
    final start = DateTime(year, month, 1).millisecondsSinceEpoch;
    final end = DateTime(year, month + 1, 1).millisecondsSinceEpoch;
    final rows = await db.query(
      'entries',
      where: 'timestamp >= ? AND timestamp < ?',
      whereArgs: [start, end],
      orderBy: 'timestamp DESC, id DESC',
    );
    return rows.map(LedgerEntry.fromMap).toList();
  }

  Future<List<LedgerEntry>> getEntriesInRange(
    DateTime start,
    DateTime endExclusive,
  ) async {
    final db = await database;
    final rows = await db.query(
      'entries',
      where: 'timestamp >= ? AND timestamp < ?',
      whereArgs: [
        start.millisecondsSinceEpoch,
        endExclusive.millisecondsSinceEpoch,
      ],
      orderBy: 'timestamp DESC, id DESC',
    );
    return rows.map(LedgerEntry.fromMap).toList();
  }

  /// Computes net balances for Cash, Card, and Savings across all time.
  Future<Map<AccountType, double>> getAccountBalances() async {
    final db = await database;
    final rows = await db.query('entries');
    final balances = <AccountType, double>{
      AccountType.cash: 0.0,
      AccountType.card: 0.0,
      AccountType.savings: 0.0,
    };

    for (final row in rows) {
      final entry = LedgerEntry.fromMap(row);
      switch (entry.type) {
        case EntryType.income:
          balances[entry.account] =
              (balances[entry.account] ?? 0.0) + entry.amount;
        case EntryType.expense:
          balances[entry.account] =
              (balances[entry.account] ?? 0.0) - entry.amount;
        case EntryType.transfer:
          balances[entry.account] =
              (balances[entry.account] ?? 0.0) - entry.amount;
          if (entry.toAccount != null) {
            balances[entry.toAccount!] =
                (balances[entry.toAccount!] ?? 0.0) + entry.amount;
          }
      }
    }
    return balances;
  }

  // ---- Categories ----

  Future<List<CategoryItem>> getCategories() async {
    final db = await database;
    final rows = await db.query('categories');
    return rows.map(CategoryItem.fromMap).toList();
  }

  Future<void> insertCategory(CategoryItem category) async {
    final db = await database;
    await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---- Monthly Budgets ----

  static String monthKey(int year, int month) =>
      '$year-${month.toString().padLeft(2, '0')}';

  Future<double> getMonthlyBudget(int year, int month) async {
    final db = await database;
    final rows = await db.query(
      'monthly_budgets',
      where: 'year_month = ?',
      whereArgs: [monthKey(year, month)],
      limit: 1,
    );
    if (rows.isEmpty) return 0.0;
    return (rows.first['limit_amount']! as num).toDouble();
  }

  Future<void> setMonthlyBudget(int year, int month, double amount) async {
    final db = await database;
    await db.insert(
      'monthly_budgets',
      {'year_month': monthKey(year, month), 'limit_amount': amount},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---- Backup & Restore ----

  Future<String> exportBackupJson() async {
    final db = await database;
    final entries = await db.query('entries', orderBy: 'timestamp ASC');
    final categories = await db.query('categories');
    final budgets = await db.query('monthly_budgets');

    return jsonEncode({
      'app': 'Register',
      'schema_version': _dbVersion,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'entries': entries,
      'categories': categories,
      'monthly_budgets': budgets,
    });
  }

  // ---- Scratch Book ----

  Future<List<ScratchNote>> getScratchNotes() async {
    final db = await database;
    final rows = await db.query(
      'scratch_notes',
      orderBy: 'date_key DESC',
    );
    return rows.map(ScratchNote.fromMap).toList();
  }

  Future<void> upsertScratchNote(String dateKey, String content) async {
    final db = await database;
    if (content.trim().isEmpty) {
      await db.delete(
        'scratch_notes',
        where: 'date_key = ?',
        whereArgs: [dateKey],
      );
      return;
    }
    await db.insert(
      'scratch_notes',
      ScratchNote(
        dateKey: dateKey,
        content: content,
        updatedAt: DateTime.now(),
      ).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---- Category Budgets ----

  Future<List<CategoryBudget>> getCategoryBudgets() async {
    final db = await database;
    final rows = await db.query(
      'category_budgets',
      orderBy: 'created_at ASC',
    );
    return rows.map(CategoryBudget.fromMap).toList();
  }

  Future<void> upsertCategoryBudget(CategoryBudget budget) async {
    final db = await database;
    await db.insert(
      'category_budgets',
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCategoryBudget(String id) async {
    final db = await database;
    await db.delete(
      'category_budgets',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> importBackupJson(String jsonString) async {
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    final entries = (decoded['entries'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final categories = (decoded['categories'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final budgets = (decoded['monthly_budgets'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();

    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('entries');
      await txn.delete('categories');
      await txn.delete('monthly_budgets');

      for (final c in categories) {
        await txn.insert('categories', c,
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      if (categories.isEmpty) {
        for (final cat in defaultCategories) {
          await txn.insert('categories', cat.toMap());
        }
      }
      for (final e in entries) {
        await txn.insert('entries', e);
      }
      for (final b in budgets) {
        await txn.insert('monthly_budgets', b,
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
