import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/default_categories.dart';
import '../core/utils/formatters.dart';
import '../core/utils/recurring_date_helper.dart';
import '../models/category_model.dart';
import '../models/recurring_model.dart';
import '../models/savings_entry_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';
import '../models/user_settings_model.dart';
import 'finance_repository.dart';

class SupabaseFinanceRepository implements FinanceRepository {
  SupabaseFinanceRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String get _userId {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) {
      throw StateError('Pengguna belum login.');
    }
    return uid;
  }

  @override
  Future<List<CategoryModel>> fetchCategories() async {
    final rows = await _client
        .from('categories')
        .select()
        .eq('user_id', _userId)
        .order('created_at', ascending: true);

    final list = (rows as List)
        .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();

    // Fallback seeding jika akun lama dibuat sebelum trigger database aktif
    if (list.isEmpty) {
      final defaults = DefaultCategories.createDefaults();
      final payload = defaults
          .map(
            (c) => {
              'user_id': _userId,
              'name': c.name,
              'type': c.type.dbValue,
              'icon_key': c.iconKey,
              'color_hex': c.colorHex,
              'is_archived': false,
            },
          )
          .toList();

      final inserted = await _client
          .from('categories')
          .insert(payload)
          .select()
          .order('created_at', ascending: true);

      return (inserted as List)
          .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    // Backfill otomatis sekali jalan untuk akun lama agar memiliki
    // 12 kategori Pengeluaran & 12 kategori Pemasukan bawaan yang lengkap.
    final seedKey = 'payocatet_cat_defaults_v2_$_userId';
    var alreadySeededV2 = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      alreadySeededV2 = prefs.getBool(seedKey) ?? false;
    } catch (_) {}

    if (!alreadySeededV2) {
      final existingKeys = list
          .map((c) => '${c.type.dbValue}:${c.name.trim().toLowerCase()}')
          .toSet();
      final missingPayload = <Map<String, dynamic>>[];
      for (final def in DefaultCategories.createDefaults()) {
        final key = '${def.type.dbValue}:${def.name.trim().toLowerCase()}';
        if (!existingKeys.contains(key)) {
          missingPayload.add({
            'user_id': _userId,
            'name': def.name,
            'type': def.type.dbValue,
            'icon_key': def.iconKey,
            'color_hex': def.colorHex,
            'is_archived': false,
          });
        }
      }

      if (missingPayload.isNotEmpty) {
        try {
          final insertedMissing = await _client
              .from('categories')
              .insert(missingPayload)
              .select();
          list.addAll(
            (insertedMissing as List)
                .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>)),
          );
        } catch (_) {
          // Tetap tampilkan kategori yang ada bila insert gagal
        }
      }

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(seedKey, true);
      } catch (_) {}
    }

    return DefaultCategories.sortWithOtherLast(list);
  }

  @override
  Future<CategoryModel> saveCategory(CategoryModel category) async {
    if (category.id.isEmpty) {
      final inserted = await _client
          .from('categories')
          .insert({
            'user_id': _userId,
            'name': category.name,
            'type': category.type.dbValue,
            'icon_key': category.iconKey,
            'color_hex': category.colorHex,
            'is_archived': category.isArchived,
          })
          .select()
          .single();
      return CategoryModel.fromJson(inserted);
    }

    final updated = await _client
        .from('categories')
        .update({
          'name': category.name,
          'type': category.type.dbValue,
          'icon_key': category.iconKey,
          'color_hex': category.colorHex,
          'is_archived': category.isArchived,
        })
        .eq('id', category.id)
        .select()
        .single();
    return CategoryModel.fromJson(updated);
  }

  @override
  Future<CategoryDeleteOutcome> deleteOrArchiveCategory(
    String categoryId,
  ) async {
    final txUsed = await _client
        .from('transactions')
        .select('id')
        .eq('category_id', categoryId)
        .limit(1);

    final recUsed = await _client
        .from('recurring_transactions')
        .select('id')
        .eq('category_id', categoryId)
        .limit(1);

    if ((txUsed as List).isNotEmpty || (recUsed as List).isNotEmpty) {
      await _client
          .from('categories')
          .update({'is_archived': true})
          .eq('id', categoryId);
      return CategoryDeleteOutcome.archived;
    }

    try {
      await _client.from('categories').delete().eq('id', categoryId);
      return CategoryDeleteOutcome.deleted;
    } on PostgrestException catch (e) {
      // Kode 23503: foreign_key_violation -> fallback aman ke soft delete
      if (e.code == '23503') {
        await _client
            .from('categories')
            .update({'is_archived': true})
            .eq('id', categoryId);
        return CategoryDeleteOutcome.archived;
      }
      rethrow;
    }
  }

  @override
  Future<CategoryModel> restoreCategory(String categoryId) async {
    final updated = await _client
        .from('categories')
        .update({'is_archived': false})
        .eq('id', categoryId)
        .select()
        .single();
    return CategoryModel.fromJson(updated);
  }

  @override
  Future<List<TransactionModel>> fetchTransactionsForMonth(
    int year,
    int month,
  ) {
    final start = DateTime(year, month, 1);
    final lastDay = RecurringDateHelper.daysInMonth(year, month);
    final end = DateTime(year, month, lastDay);
    return fetchTransactionsByDateRange(start, end);
  }

  @override
  Future<List<TransactionModel>> fetchTransactionsByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final startStr = Formatters.dateOnly(startDate);
    final endStr = Formatters.dateOnly(endDate);

    final rows = await _client
        .from('transactions')
        .select()
        .eq('user_id', _userId)
        .gte('date', startStr)
        .lte('date', endStr)
        .order('date', ascending: false)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<TransactionModel> saveTransaction(TransactionModel transaction) async {
    final data = <String, dynamic>{
      'user_id': _userId,
      'category_id': transaction.categoryId,
      'recurring_id': transaction.recurringId,
      'type': transaction.type.dbValue,
      'amount': transaction.amount,
      'note': transaction.note,
      'payment_method': transaction.paymentMethod,
      'date': Formatters.dateOnly(transaction.date),
    };

    if (transaction.id.isEmpty) {
      final inserted =
          await _client.from('transactions').insert(data).select().single();
      return TransactionModel.fromJson(inserted);
    }

    // Menggunakan upsert agar mendukung Edit maupun Urungkan (Undo) setelah hapus
    data['id'] = transaction.id;
    if (transaction.createdAt != null) {
      data['created_at'] = transaction.createdAt!.toUtc().toIso8601String();
    }
    final upserted =
        await _client.from('transactions').upsert(data).select().single();
    return TransactionModel.fromJson(upserted);
  }

  @override
  Future<void> deleteTransaction(String transactionId) async {
    await _client.from('transactions').delete().eq('id', transactionId);
  }

  @override
  Future<List<RecurringTransaction>> fetchRecurringTransactions() async {
    final rows = await _client
        .from('recurring_transactions')
        .select()
        .eq('user_id', _userId)
        .order('next_run_date', ascending: true);

    return (rows as List)
        .map((e) => RecurringTransaction.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<RecurringTransaction> saveRecurringTransaction(
    RecurringTransaction recurring,
  ) async {
    final data = <String, dynamic>{
      'user_id': _userId,
      'category_id': recurring.categoryId,
      'type': recurring.type.dbValue,
      'amount': recurring.amount,
      'note': recurring.note,
      'payment_method': recurring.paymentMethod,
      'frequency': recurring.frequency.dbValue,
      'start_date': Formatters.dateOnly(recurring.startDate),
      'next_run_date': Formatters.dateOnly(recurring.nextRunDate),
      'is_active': recurring.isActive,
    };

    if (recurring.id.isEmpty) {
      final inserted = await _client
          .from('recurring_transactions')
          .insert(data)
          .select()
          .single();
      return RecurringTransaction.fromJson(inserted);
    }

    final updated = await _client
        .from('recurring_transactions')
        .update(data)
        .eq('id', recurring.id)
        .select()
        .single();
    return RecurringTransaction.fromJson(updated);
  }

  @override
  Future<void> deleteRecurringTransaction(String recurringId) async {
    await _client.from('recurring_transactions').delete().eq('id', recurringId);
  }

  @override
  Future<int> processRecurringTransactions(DateTime today) async {
    final result = await _client.rpc(
      'process_recurring_transactions',
      params: {'p_today': Formatters.dateOnly(today)},
    );
    return (result as num?)?.toInt() ?? 0;
  }

  @override
  Future<UserSettingsModel> fetchUserSettings() async {
    final row = await _client
        .from('user_settings')
        .select()
        .eq('user_id', _userId)
        .maybeSingle();

    if (row == null) {
      return const UserSettingsModel(monthlyBudget: 0);
    }
    return UserSettingsModel.fromJson(row);
  }

  @override
  Future<UserSettingsModel> updateMonthlyBudget(int monthlyBudget) async {
    final safeBudget = monthlyBudget < 0 ? 0 : monthlyBudget;
    final row = await _client
        .from('user_settings')
        .upsert({
          'user_id': _userId,
          'monthly_budget': safeBudget,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .select()
        .single();
    return UserSettingsModel.fromJson(row);
  }

  bool _isMissingSavingsSchemaError(PostgrestException e) {
    final code = e.code ?? '';
    final msg = e.message.toLowerCase();
    return code == '42P01' ||
        code == 'PGRST205' ||
        code == 'PGRST202' ||
        msg.contains('savings_goals') ||
        msg.contains('record_savings_entry');
  }

  @override
  Future<List<SavingsGoalModel>> fetchSavingsGoals() async {
    try {
      final rows = await _client
          .from('savings_goals')
          .select()
          .eq('user_id', _userId)
          .order('is_completed', ascending: true)
          .order('created_at', ascending: false);

      return (rows as List)
          .map((e) => SavingsGoalModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      // Fallback aman bila migrasi SQL tabungan belum dijalankan di Supabase
      if (_isMissingSavingsSchemaError(e)) {
        return const [];
      }
      rethrow;
    }
  }

  @override
  Future<SavingsGoalModel> saveSavingsGoal(SavingsGoalModel goal) async {
    final payload = <String, dynamic>{
      'name': goal.name.trim(),
      'target_amount': goal.targetAmount,
      'icon_key': goal.iconKey,
      'color_hex': goal.colorHex,
      'deadline':
          goal.deadline != null ? Formatters.dateOnly(goal.deadline!) : null,
      'is_completed': goal.currentAmount >= goal.targetAmount,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    try {
      if (goal.id.isEmpty) {
        final inserted = await _client
            .from('savings_goals')
            .insert({
              ...payload,
              'user_id': _userId,
              'current_amount': goal.currentAmount,
            })
            .select()
            .single();
        return SavingsGoalModel.fromJson(inserted);
      }

      final updated = await _client
          .from('savings_goals')
          .update(payload)
          .eq('id', goal.id)
          .eq('user_id', _userId)
          .select()
          .single();
      return SavingsGoalModel.fromJson(updated);
    } on PostgrestException catch (e) {
      if (_isMissingSavingsSchemaError(e)) {
        throw StateError(
          'Tabel tabungan belum dibuat di Supabase. Jalankan skrip supabase/migrations_savings.sql di SQL Editor Supabase terlebih dahulu.',
        );
      }
      rethrow;
    }
  }

  @override
  Future<void> deleteSavingsGoal(String goalId) async {
    await _client
        .from('savings_goals')
        .delete()
        .eq('id', goalId)
        .eq('user_id', _userId);
  }

  @override
  Future<List<SavingsEntryModel>> fetchSavingsEntries(String goalId) async {
    try {
      final rows = await _client
          .from('savings_entries')
          .select()
          .eq('user_id', _userId)
          .eq('goal_id', goalId)
          .order('date', ascending: false)
          .order('created_at', ascending: false);

      return (rows as List)
          .map((e) => SavingsEntryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      if (_isMissingSavingsSchemaError(e)) {
        return const [];
      }
      rethrow;
    }
  }

  @override
  Future<SavingsGoalModel> recordSavingsEntry({
    required String goalId,
    required SavingsEntryType type,
    required int amount,
    String note = '',
    DateTime? date,
    String? linkedTransactionId,
  }) async {
    try {
      final result = await _client.rpc(
        'record_savings_entry',
        params: {
          'p_goal_id': goalId,
          'p_type': type.dbValue,
          'p_amount': amount,
          'p_note': note.trim(),
          'p_date': Formatters.dateOnly(date ?? DateTime.now()),
          'p_linked_transaction_id': linkedTransactionId,
        },
      );
      return SavingsGoalModel.fromJson(Map<String, dynamic>.from(result as Map));
    } on PostgrestException catch (e) {
      if (_isMissingSavingsSchemaError(e)) {
        throw StateError(
          'Fungsi tabungan belum aktif di Supabase. Jalankan skrip supabase/migrations_savings.sql di SQL Editor Supabase terlebih dahulu.',
        );
      }
      rethrow;
    }
  }
}
