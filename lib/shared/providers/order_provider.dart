import 'package:flutter/material.dart';
import 'package:jidlopodnos/models/order_model.dart';
import 'package:jidlopodnos/shared/models/user_model.dart';
import 'package:jidlopodnos/shared/providers/addresses_provider.dart';
import 'package:jidlopodnos/shared/services/auth_service.dart';
import 'package:jidlopodnos/shared/services/fcm_service.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:provider/provider.dart';

class OrderProvider with ChangeNotifier {
  Order? _currentOrder;

  Order? get currentOrder => _currentOrder;

  void createOrder({
    String? userId,
    required String deviceId,
    required String deviceOS,
    String? notifyToken,
    bool? deliveryNow,
    String? laterDelivery,
    required int payment,
    required String paymentText,
    required int tip,
    required String name,
    required String phone,
    required String email,
    required String address,
    String? note1,
    String? note2,
    required bool newsletter,
    required double gpsx,
    required double gpsy,
    required List<Map<String, dynamic>> items,
    required int surcharge,
  }) {
    _currentOrder = Order(
      userId: userId,
      deviceId: deviceId,
      deviceOS: deviceOS,
      notifyToken: notifyToken,
      deliveryNow: deliveryNow,
      laterDelivery: laterDelivery,
      payment: payment,
      paymentText: paymentText,
      tip: tip,
      credits: 0,
      name: name,
      phone: phone,
      email: email,
      address: address,
      note1: note1,
      note2: note2,
      newsletter: newsletter,
      gpsx: gpsx,
      gpsy: gpsy,
      items: items,
      surcharge: surcharge,
    );

    notifyListeners();
  }

  Future<void> createOrderFromCart(
      BuildContext context, CartProvider cartProvider) async {
    final items = _transformCartItems(cartProvider);
    final activeAddress =
        Provider.of<AddressProvider>(context, listen: false).activeAddress;
    final user = context.read<UserModel>();

    if (activeAddress == null) {
      debugPrint("No active address selected. Please select an address.");
      return;
    }

    final authService = context.read<AuthService>();
    final userId = user.id;
    final deviceId = await authService.getDeviceId();
    final deviceOS = authService.getDeviceOS();
    if (!context.mounted) return;
    final userData = context.read<UserModel>();

    // Order notifications are always enabled (transactional)
    const notifOrder = true;
    String? notifyToken;

    if (notifOrder) {
      // Use FCM service for just-in-time initialization and token retrieval
      notifyToken = await FCMService.getToken();
      debugPrint('FCM token použito pro objednávku: $notifyToken');
    }

    createOrder(
      userId: userId,
      deviceId: deviceId,
      deviceOS: deviceOS,
      notifyToken: notifyToken,
      deliveryNow: true,
      laterDelivery: null,
      payment: 1, // Placeholder
      paymentText: "Platba u řidiče", // Placeholder
      tip: 0, // Placeholder
      name: userData.name ?? '',
      phone: userData.phone ?? '',
      email: userData.email ?? '',
      address: activeAddress.address,
      note1: "", // Placeholder
      note2: "", // Placeholder
      newsletter: false, // Placeholder
      gpsx: activeAddress.gpsX,
      gpsy: activeAddress.gpsY,
      items: items,
      surcharge: cartProvider.currentRestaurantData.cart.surcharge,
    );
  }

  List<Map<String, dynamic>> _transformCartItems(CartProvider cartProvider) {
    return Order.transformCartItems(cartProvider.currentRestaurantData.items);
  }

  void setUser(String userId, String name, String phone, String email,
      String? note1, String? note2) {
    if (_currentOrder == null) {
      debugPrint("No current order to set delivery time for.");
      return;
    }
    _currentOrder!.userId = userId;
    _currentOrder!.name = name;
    _currentOrder!.phone = phone;
    _currentOrder!.email = email;
    _currentOrder!.note1 = note1;
    _currentOrder!.note2 = note2;
  }

  void setCredits(int value) {
    if (_currentOrder == null) {
      debugPrint("No current order to set Credits for.");
      return;
    }
    _currentOrder!.credits = value;

    notifyListeners();
  }

  void setTip(int value) {
    if (_currentOrder == null) {
      debugPrint("No current order to set tip for.");
      return;
    }
    _currentOrder!.tip = value;

    notifyListeners();
  }

  void setDeliveryTime(String? time) {
    if (_currentOrder == null) return;

    // pokud není žádný čas nebo je explicitně '0', je to doručení ihned
    if (time == null || time == '0') {
      _currentOrder!.deliveryNow = true;
      _currentOrder!.laterDelivery = null;
    } else {
      _currentOrder!.deliveryNow = false;
      _currentOrder!.laterDelivery = time;
    }

    notifyListeners();
  }

  void setPayment(int paymentId) {
    if (_currentOrder == null) {
      debugPrint("No current order to set payment for.");
      return;
    }

    const paymentNames = {
      1: 'Hotově',
      2: 'Kartou u kurýra',
      3: 'Stravenkami',
      4: 'Kartou Ihned',
      5: 'Stravenkovou kartou ihned',
      6: 'Až jindy'
    };

    _currentOrder!.payment = [1, 2, 3].contains(paymentId) ? 1 : 2;
    _currentOrder!.paymentText = paymentNames[paymentId] ?? 'Neznámá platba';

    notifyListeners();
  }

  void clearOrder() {
    _currentOrder = null;
    notifyListeners();
  }

  void updateOrderItems(CartProvider cartProvider) {
    if (_currentOrder == null) {
      debugPrint("No current order to update items for.");
      return;
    }

    final updatedItems = _transformCartItems(cartProvider);
    _currentOrder!.items = updatedItems;
    notifyListeners();
  }

  void printCurrentOrder() {
    if (_currentOrder == null) {
      debugPrint("No current order to print.");
      return;
    }

    debugPrint("Current Order Details:\n${_currentOrder!.toJson()}");
  }
}
