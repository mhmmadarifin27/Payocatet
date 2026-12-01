import 'package:material_ui/material_ui.dart';

class AppIcons {
  AppIcons._();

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

  static List<String> get keys => registry.keys.toList(growable: false);

  static IconData resolve(String iconKey) {
    return registry[iconKey] ?? Icons.category_rounded;
  }
}
