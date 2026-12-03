import '../../models/category_model.dart';
import '../../models/transaction_type.dart';

class DefaultCategories {
  DefaultCategories._();

  // 12 Kategori Pengeluaran Bawaan
  static const String expFoodId = 'cat-exp-food';
  static const String expCoffeeId = 'cat-exp-coffee';
  static const String expTransportId = 'cat-exp-transport';
  static const String expShoppingId = 'cat-exp-shopping';
  static const String expBillsId = 'cat-exp-bills';
  static const String expEntertainmentId = 'cat-exp-entertainment';
  static const String expHealthId = 'cat-exp-health';
  static const String expEducationId = 'cat-exp-education';
  static const String expFuelId = 'cat-exp-fuel';
  static const String expSelfCareId = 'cat-exp-selfcare';
  static const String expCharityId = 'cat-exp-charity';
  static const String expOtherId = 'cat-exp-other';

  // 12 Kategori Pemasukan Bawaan
  static const String incSalaryId = 'cat-inc-salary';
  static const String incFreelanceId = 'cat-inc-freelance';
  static const String incBonusId = 'cat-inc-bonus';
  static const String incDailyId = 'cat-inc-daily';
  static const String incBusinessId = 'cat-inc-business';
  static const String incInvestId = 'cat-inc-invest';
  static const String incCashbackId = 'cat-inc-cashback';
  static const String incScholarshipId = 'cat-inc-scholarship';
  static const String incThrId = 'cat-inc-thr';
  static const String incRefundId = 'cat-inc-refund';
  static const String incSavingsOutId = 'cat-inc-savings-out';
  static const String incOtherId = 'cat-inc-other';

  static bool isOtherCategory(CategoryModel cat) {
    final lower = cat.name.trim().toLowerCase();
    return cat.iconKey == 'more_horiz' ||
        lower == 'lainnya' ||
        lower == 'pemasukan lainnya';
  }

  /// Mengurutkan kategori agar "Lainnya" / "Pemasukan Lainnya" selalu berada
  /// di posisi paling akhir dan tidak menyelip di halaman pertama.
  static List<CategoryModel> sortWithOtherLast(
    Iterable<CategoryModel> categories,
  ) {
    final regular = <CategoryModel>[];
    final others = <CategoryModel>[];
    for (final cat in categories) {
      if (isOtherCategory(cat)) {
        others.add(cat);
      } else {
        regular.add(cat);
      }
    }
    return [...regular, ...others];
  }

  static List<CategoryModel> createDefaults() {
    final now = DateTime.now();
    return [
      // 12 Kategori Pengeluaran
      CategoryModel(
        id: expFoodId,
        name: 'Makan & Minum',
        type: TransactionType.expense,
        iconKey: 'restaurant',
        colorHex: '#EF4444',
        createdAt: now,
      ),
      CategoryModel(
        id: expCoffeeId,
        name: 'Ngopi & Jajan',
        type: TransactionType.expense,
        iconKey: 'local_cafe',
        colorHex: '#F59E0B',
        createdAt: now,
      ),
      CategoryModel(
        id: expTransportId,
        name: 'Transportasi',
        type: TransactionType.expense,
        iconKey: 'directions_car',
        colorHex: '#3B82F6',
        createdAt: now,
      ),
      CategoryModel(
        id: expShoppingId,
        name: 'Belanja',
        type: TransactionType.expense,
        iconKey: 'shopping_bag',
        colorHex: '#EC4899',
        createdAt: now,
      ),
      CategoryModel(
        id: expBillsId,
        name: 'Tagihan & Pulsa',
        type: TransactionType.expense,
        iconKey: 'receipt_long',
        colorHex: '#8B5CF6',
        createdAt: now,
      ),
      CategoryModel(
        id: expEntertainmentId,
        name: 'Hiburan',
        type: TransactionType.expense,
        iconKey: 'movie',
        colorHex: '#10B981',
        createdAt: now,
      ),
      CategoryModel(
        id: expHealthId,
        name: 'Kesehatan',
        type: TransactionType.expense,
        iconKey: 'medical_services',
        colorHex: '#14B8A6',
        createdAt: now,
      ),
      CategoryModel(
        id: expEducationId,
        name: 'Pendidikan',
        type: TransactionType.expense,
        iconKey: 'emoji:📚',
        colorHex: '#4F46E5',
        createdAt: now,
      ),
      CategoryModel(
        id: expFuelId,
        name: 'Bensin & Parkir',
        type: TransactionType.expense,
        iconKey: 'emoji:⛽',
        colorHex: '#F97316',
        createdAt: now,
      ),
      CategoryModel(
        id: expSelfCareId,
        name: 'Perawatan Diri',
        type: TransactionType.expense,
        iconKey: 'emoji:🧴',
        colorHex: '#EC4899',
        createdAt: now,
      ),
      CategoryModel(
        id: expCharityId,
        name: 'Sedekah & Hadiah',
        type: TransactionType.expense,
        iconKey: 'emoji:🎁',
        colorHex: '#84CC16',
        createdAt: now,
      ),
      CategoryModel(
        id: expOtherId,
        name: 'Lainnya',
        type: TransactionType.expense,
        iconKey: 'more_horiz',
        colorHex: '#64748B',
        createdAt: now,
      ),

      // 12 Kategori Pemasukan
      CategoryModel(
        id: incSalaryId,
        name: 'Gaji / Uang Saku',
        type: TransactionType.income,
        iconKey: 'payments',
        colorHex: '#10B981',
        createdAt: now,
      ),
      CategoryModel(
        id: incFreelanceId,
        name: 'Freelance / Usaha',
        type: TransactionType.income,
        iconKey: 'work',
        colorHex: '#0EA5E9',
        createdAt: now,
      ),
      CategoryModel(
        id: incBonusId,
        name: 'Bonus / Hadiah',
        type: TransactionType.income,
        iconKey: 'card_giftcard',
        colorHex: '#8B5CF6',
        createdAt: now,
      ),
      CategoryModel(
        id: incDailyId,
        name: 'Uang Harian',
        type: TransactionType.income,
        iconKey: 'emoji:💵',
        colorHex: '#F5B800',
        createdAt: now,
      ),
      CategoryModel(
        id: incBusinessId,
        name: 'Jualan',
        type: TransactionType.income,
        iconKey: 'emoji:🏪',
        colorHex: '#F97316',
        createdAt: now,
      ),
      CategoryModel(
        id: incInvestId,
        name: 'Investasi',
        type: TransactionType.income,
        iconKey: 'emoji:📈',
        colorHex: '#14B8A6',
        createdAt: now,
      ),
      CategoryModel(
        id: incCashbackId,
        name: 'Cashback',
        type: TransactionType.income,
        iconKey: 'emoji:🪙',
        colorHex: '#3B82F6',
        createdAt: now,
      ),
      CategoryModel(
        id: incScholarshipId,
        name: 'Beasiswa',
        type: TransactionType.income,
        iconKey: 'emoji:🎓',
        colorHex: '#4F46E5',
        createdAt: now,
      ),
      CategoryModel(
        id: incThrId,
        name: 'THR / Angpao',
        type: TransactionType.income,
        iconKey: 'emoji:🧧',
        colorHex: '#EF4444',
        createdAt: now,
      ),
      CategoryModel(
        id: incRefundId,
        name: 'Refund',
        type: TransactionType.income,
        iconKey: 'emoji:🔄',
        colorHex: '#0EA5E9',
        createdAt: now,
      ),
      CategoryModel(
        id: incSavingsOutId,
        name: 'Tabungan Cair',
        type: TransactionType.income,
        iconKey: 'emoji:🏦',
        colorHex: '#10B981',
        createdAt: now,
      ),
      CategoryModel(
        id: incOtherId,
        name: 'Pemasukan Lainnya',
        type: TransactionType.income,
        iconKey: 'savings',
        colorHex: '#64748B',
        createdAt: now,
      ),
    ];
  }
}
