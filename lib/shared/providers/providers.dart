import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jidlopodnos/shared/models/user_model.dart';
import 'package:jidlopodnos/shared/providers/cart_notifier.dart';
import 'package:jidlopodnos/shared/providers/order_notifier.dart';
import 'package:jidlopodnos/shared/providers/addresses_notifier.dart';
// 'user_notifier.dart' is not used here; keep imports minimal to avoid analyzer warnings

final cartNotifierProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier();
});

final orderNotifierProvider = StateNotifierProvider<OrderNotifier, OrderState>((ref) {
  return OrderNotifier();
});

final addressesProvider = StateNotifierProvider<AddressesNotifier, AddressesState>((ref) {
  return AddressesNotifier();
});

final userProvider = StateProvider<UserModel>((ref) {
  return UserModel(); // Initialize with default/guest user
});