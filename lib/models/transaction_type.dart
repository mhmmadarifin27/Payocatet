enum TransactionType {
  expense,
  income;

  String get dbValue => name;

  String get label => switch (this) {
        TransactionType.expense => 'Pengeluaran',
        TransactionType.income => 'Pemasukan',
      };

  static TransactionType fromDb(String? value) {
    return value == 'income' ? TransactionType.income : TransactionType.expense;
  }
}

enum RecurringFrequency {
  daily,
  weekly,
  monthly,
  yearly;

  String get dbValue => name;

  String get label => switch (this) {
        RecurringFrequency.daily => 'Harian',
        RecurringFrequency.weekly => 'Mingguan',
        RecurringFrequency.monthly => 'Bulanan',
        RecurringFrequency.yearly => 'Tahunan',
      };

  static RecurringFrequency fromDb(String? value) {
    return RecurringFrequency.values.firstWhere(
      (f) => f.name == value,
      orElse: () => RecurringFrequency.monthly,
    );
  }
}
