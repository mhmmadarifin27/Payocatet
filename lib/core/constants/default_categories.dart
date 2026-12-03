import '../../models/category_model.dart';
import '../../models/transaction_type.dart';

class DefaultCategories {
  DefaultCategories._();

  static const String expFoodId = 'cat-exp-food';
  static const String expCoffeeId = 'cat-exp-coffee';
  static const String expTransportId = 'cat-exp-transport';
  static const String expShoppingId = 'cat-exp-shopping';
  static const String expBillsId = 'cat-exp-bills';
  static const String expEntertainmentId = 'cat-exp-entertainment';
  static const String expHealthId = 'cat-exp-health';
  static const String expOtherId = 'cat-exp-other';

  static const String incSalaryId = 'cat-inc-salary';
  static const String incFreelanceId = 'cat-inc-freelance';
  static const String incBonusId = 'cat-inc-bonus';
  static const String incOtherId = 'cat-inc-other';

  static List<CategoryModel> createDefaults() {
    final now = DateTime.now();
    return [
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
        id: expOtherId,
        name: 'Lainnya',
        type: TransactionType.expense,
        iconKey: 'more_horiz',
        colorHex: '#64748B',
        createdAt: now,
      ),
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
