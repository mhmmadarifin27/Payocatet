import 'package:material_ui/material_ui.dart';

class CategoryIconGroup {
  const CategoryIconGroup({
    required this.title,
    required this.shortLabel,
    required this.keys,
  });

  final String title;
  final String shortLabel;
  final List<String> keys;
}

class AppIcons {
  AppIcons._();

  static const String emojiPrefix = 'emoji:';

  static String emojiKey(String emoji) => '$emojiPrefix$emoji';

  static bool isEmojiKey(String key) =>
      key.startsWith(emojiPrefix) && key.length > emojiPrefix.length;

  static String? extractEmoji(String key) =>
      isEmojiKey(key) ? key.substring(emojiPrefix.length) : null;

  static const Map<String, IconData> registry = {
    'restaurant': Icons.restaurant_rounded,
    'local_cafe': Icons.local_cafe_rounded,
    'fastfood': Icons.fastfood_rounded,
    'local_grocery_store': Icons.local_grocery_store_rounded,
    'directions_car': Icons.directions_car_rounded,
    'two_wheeler': Icons.two_wheeler_rounded,
    'local_gas_station': Icons.local_gas_station_rounded,
    'flight': Icons.flight_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'checkroom': Icons.checkroom_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'home': Icons.home_rounded,
    'bolt': Icons.bolt_rounded,
    'wifi': Icons.wifi_rounded,
    'phone_android': Icons.phone_android_rounded,
    'subscriptions': Icons.subscriptions_rounded,
    'movie': Icons.movie_rounded,
    'sports_esports': Icons.sports_esports_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'medical_services': Icons.medical_services_rounded,
    'school': Icons.school_rounded,
    'pets': Icons.pets_rounded,
    'redeem': Icons.redeem_rounded,
    'volunteer_activism': Icons.volunteer_activism_rounded,
    'payments': Icons.payments_rounded,
    'work': Icons.work_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'savings': Icons.savings_rounded,
    'trending_up': Icons.trending_up_rounded,
    'storefront': Icons.storefront_rounded,
    'account_balance': Icons.account_balance_rounded,
    'monetization_on': Icons.monetization_on_rounded,
    'laptop_mac': Icons.laptop_mac_rounded,
    'sell': Icons.sell_rounded,
    'more_horiz': Icons.more_horiz_rounded,
  };

  /// Kumpulan 90+ emoji & ikon ilustrasi PayoCatet dikelompokkan per tema
  /// agar mudah dipilih saat membuat atau mengedit kategori.
  static const List<CategoryIconGroup> pickerGroups = [
    CategoryIconGroup(
      title: 'Makanan & Minuman',
      shortLabel: 'Makanan',
      keys: [
        'emoji:🍔',
        'emoji:🍜',
        'emoji:🍚',
        'emoji:🍗',
        'emoji:🍣',
        'emoji:🍕',
        'emoji:🍟',
        'emoji:🌮',
        'emoji:🥐',
        'emoji:🍩',
        'emoji:🍰',
        'emoji:🍦',
        'emoji:🍫',
        'emoji:🍎',
        'emoji:🥗',
        'emoji:🍱',
        'emoji:🧋',
        'emoji:☕',
        'emoji:🥤',
        'emoji:🧃',
      ],
    ),
    CategoryIconGroup(
      title: 'Transportasi',
      shortLabel: 'Transport',
      keys: [
        'emoji:🚗',
        'emoji:🛵',
        'emoji:⛽',
        'emoji:🚌',
        'emoji:🚆',
        'emoji:✈️',
        'emoji:🚕',
        'emoji:🚲',
        'emoji:🅿️',
        'emoji:🛣️',
        'emoji:🚢',
        'emoji:🚀',
      ],
    ),
    CategoryIconGroup(
      title: 'Belanja & Gaya Hidup',
      shortLabel: 'Belanja',
      keys: [
        'emoji:🛍️',
        'emoji:👕',
        'emoji:👗',
        'emoji:👟',
        'emoji:💄',
        'emoji:🧴',
        'emoji:👜',
        'emoji:🎒',
        'emoji:⌚',
        'emoji:👓',
        'emoji:💍',
        'emoji:📱',
        'emoji:💻',
        'emoji:🎧',
        'emoji:🧢',
        'emoji:🕶️',
      ],
    ),
    CategoryIconGroup(
      title: 'Rumah & Tagihan',
      shortLabel: 'Tagihan',
      keys: [
        'emoji:🏠',
        'emoji:⚡',
        'emoji:💧',
        'emoji:📶',
        'emoji:📺',
        'emoji:🧹',
        'emoji:🛋️',
        'emoji:🛏️',
        'emoji:🔧',
        'emoji:🔑',
        'emoji:📦',
        'emoji:🧾',
      ],
    ),
    CategoryIconGroup(
      title: 'Hiburan & Hobi',
      shortLabel: 'Hiburan',
      keys: [
        'emoji:🎬',
        'emoji:🎮',
        'emoji:🎵',
        'emoji:🎤',
        'emoji:⚽',
        'emoji:🏸',
        'emoji:🏋️',
        'emoji:🏖️',
        'emoji:🏕️',
        'emoji:📷',
        'emoji:🎨',
        'emoji:📖',
      ],
    ),
    CategoryIconGroup(
      title: 'Kesehatan & Edukasi',
      shortLabel: 'Kesehatan',
      keys: [
        'emoji:💊',
        'emoji:🏥',
        'emoji:🩺',
        'emoji:🦷',
        'emoji:🩹',
        'emoji:📚',
        'emoji:🎓',
        'emoji:✏️',
        'emoji:🐶',
        'emoji:🐱',
        'emoji:🍼',
        'emoji:🧸',
      ],
    ),
    CategoryIconGroup(
      title: 'Keuangan & Hadiah',
      shortLabel: 'Keuangan',
      keys: [
        'emoji:💰',
        'emoji:💵',
        'emoji:💳',
        'emoji:🏦',
        'emoji:🪙',
        'emoji:📈',
        'emoji:💼',
        'emoji:🏆',
        'emoji:🎁',
        'emoji:💐',
        'emoji:🕌',
        'emoji:🤝',
        'emoji:🎯',
        'emoji:⭐',
        'emoji:🔥',
        'emoji:✨',
      ],
    ),
    CategoryIconGroup(
      title: 'Ilustrasi PayoCatet',
      shortLabel: 'Ilustrasi',
      keys: [
        'restaurant',
        'local_cafe',
        'directions_car',
        'shopping_bag',
        'receipt_long',
        'movie',
        'medical_services',
        'payments',
        'work',
        'card_giftcard',
        'savings',
        'more_horiz',
      ],
    ),
  ];

  static List<String> get keys => registry.keys.toList(growable: false);

  static IconData resolve(String iconKey) {
    return registry[iconKey] ?? Icons.category_rounded;
  }
}
