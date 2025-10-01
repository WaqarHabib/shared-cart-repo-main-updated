import 'package:flutter_test/flutter_test.dart';
import 'package:jidlopodnos/features/restaurants/data/models/ingredient_item_model.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';

void main() {
  group('CartProvider', () {
    late CartProvider cartProvider;
    const restaurantId = 1;
    const restaurantName = 'Test Restaurant';

    setUp(() {
      cartProvider = CartProvider();
      cartProvider.setCurrentRestaurant(restaurantId, restaurantName);
    });

    test('setCurrentRestaurant should initialize cart for restaurant', () {
      expect(cartProvider.currentRestaurantId, restaurantId);
      expect(cartProvider.currentRestaurantData.cart.restaurantName,
          restaurantName);
    });

    test('setCartDetails should update cart details', () {
      cartProvider.setCartDetails(
        2, // busyness
        true, // showTerms
        false, // showNL
        100.0, // itemsPrice
        10, // totalDiscount
        20, // totalPossible
        5, // packagesPrice
        2, // bagsPrice
        3, // priceFee
        110.0, // priceTotalWithoutDelivery
        150, // freeDeliveryAmmount
        40, // freeDeliveryRemains
        50, // deliveryPrice
        false, // xFreeDelivery
        160.0, // totalPrice
        100, // minimalAmount
        5, // surcharge
        10.0, // cashback
        false, // lunchMenu
        0, // credits
        false, // alcohol
      );

      final cart = cartProvider.currentRestaurantData.cart;
      expect(cart.busyness, 2);
      expect(cart.showTerms, true);
      expect(cart.showNL, false);
      expect(cart.itemsPrice, 100.0);
      expect(cart.totalDiscount, 10);
      expect(cart.totalPossible, 20);
      expect(cart.packagesPrice, 5);
      expect(cart.bagsPrice, 2);
      expect(cart.priceFee, 3);
      expect(cart.priceTotalWithoutDelivery, 110.0);
      expect(cart.freeDeliveryAmmount, 150);
      expect(cart.freeDeliveryRemains, 40);
      expect(cart.deliveryPrice, 50);
      expect(cart.xFreeDelivery, false);
      expect(cart.totalPrice, 160.0);
      expect(cart.minimalAmount, 100);
      expect(cart.surcharge, 5);
      expect(cart.cashback, 10.0);
      expect(cart.lunchMenu, false);
      expect(cart.credits, 0);
      expect(cart.alcohol, false);
    });

    test('setCityId should update city id', () {
      cartProvider.setCityId(5);
      expect(cartProvider.currentRestaurantData.cart.cityId, 5);
    });

    test('paySurchange should add surcharge to total price when true', () {
      cartProvider.setCartDetails(
        0,
        false,
        false,
        100.0,
        0,
        0,
        0,
        0,
        0,
        100.0,
        0,
        0,
        0,
        false,
        100.0,
        0,
        10,
        0.0,
        false,
        0,
        false,
      );

      cartProvider.paySurchange(true);
      expect(cartProvider.currentRestaurantData.cart.totalPrice, 110.0);

      cartProvider.paySurchange(false);
      expect(cartProvider.currentRestaurantData.cart.totalPrice, 100.0);
    });

    test('addItem should add new item to cart', () {
      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item',
        quantity: 2,
      );

      final items = cartProvider.currentRestaurantData.items;
      expect(items.length, 1);
      expect(items.values.first.title, 'Test Item');
      expect(items.values.first.price, 10.0);
      expect(items.values.first.quantity, 2);
    });

    test('addItem should increment quantity for existing item', () {
      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item',
        quantity: 2,
      );

      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item',
        quantity: 3,
      );

      final items = cartProvider.currentRestaurantData.items;
      expect(items.length, 1);
      expect(items.values.first.quantity, 5);
    });

    test('addItem should create unique key for items with different additions',
        () {
      final additions1 = [
        IngredientItem(id: 1, name: 'Extra Cheese', price: 1.0),
      ];

      final additions2 = [
        IngredientItem(id: 2, name: 'Extra Sauce', price: 0.5),
      ];

      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item',
        additions: additions1,
      );

      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item',
        additions: additions2,
      );

      final items = cartProvider.currentRestaurantData.items;
      expect(items.length, 2);
    });

    test('changeItemQuantity should update item quantity', () {
      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item',
        quantity: 2,
      );

      final itemKey = cartProvider.currentRestaurantData.items.keys.first;
      cartProvider.changeItemQuantity(itemKey, 3);

      expect(cartProvider.currentRestaurantData.items[itemKey]!.quantity, 5);
    });

    test(
        'changeItemQuantity should remove item when quantity becomes zero or negative',
        () {
      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item',
        quantity: 2,
      );

      final itemKey = cartProvider.currentRestaurantData.items.keys.first;
      cartProvider.changeItemQuantity(itemKey, -2);

      expect(
          cartProvider.currentRestaurantData.items.containsKey(itemKey), false);
    });

    test('removeItem should remove item from cart', () {
      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item',
      );

      final itemKey = cartProvider.currentRestaurantData.items.keys.first;
      cartProvider.removeItem(itemKey);

      expect(cartProvider.currentRestaurantData.items.isEmpty, true);
    });

    test('getItem should return item by key', () {
      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item',
      );

      final itemKey = cartProvider.currentRestaurantData.items.keys.first;
      final item = cartProvider.getItem(itemKey);

      expect(item, isNotNull);
      expect(item!.title, 'Test Item');
    });

    test('getItem should return null for non-existent key', () {
      final item = cartProvider.getItem('non-existent-key');
      expect(item, isNull);
    });

    test('clear should remove all items from current restaurant cart', () {
      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item 1',
      );

      cartProvider.addItem(
        productId: '2',
        price: 15.0,
        title: 'Test Item 2',
      );

      cartProvider.clear();
      expect(cartProvider.currentRestaurantData.items.isEmpty, true);
    });

    test('clearAll should remove all restaurant carts', () {
      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item 1',
      );

      // Add item to another restaurant cart
      cartProvider.setCurrentRestaurant(2, 'Another Restaurant');
      cartProvider.addItem(
        productId: '2',
        price: 15.0,
        title: 'Test Item 2',
      );

      cartProvider.clearAll();

      // Should throw exception since no current restaurant is set
      expect(() => cartProvider.currentRestaurantId, throwsException);
    });

    test('transformCartItems should convert cart items to API format', () {
      final additions = [
        IngredientItem(id: 1, name: 'Extra Cheese', price: 1.0),
        IngredientItem(id: 2, name: 'Extra Sauce', price: 0.5),
      ];

      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item',
        quantity: 2,
        additions: additions,
      );

      final transformedItems = cartProvider.transformCartItems();

      expect(transformedItems.length, 1);
      expect(transformedItems[0]['id'], 1);
      expect(transformedItems[0]['quantity'], 2);
      expect(transformedItems[0]['additions'], [1, 2]);
    });

    test('updateCartItem should update existing item', () {
      cartProvider.addItem(
        productId: '1',
        price: 10.0,
        title: 'Test Item',
        quantity: 1,
      );

      final itemKey = cartProvider.currentRestaurantData.items.keys.first;
      final newAdditions = [
        IngredientItem(id: 1, name: 'Extra Cheese', price: 1.0),
      ];

      cartProvider.updateCartItem(
        itemKey,
        quantity: 3,
        additions: newAdditions,
      );

      final updatedItem = cartProvider.currentRestaurantData.items[itemKey]!;
      expect(updatedItem.quantity, 3);
      expect(updatedItem.additions.length, 1);
      expect(updatedItem.additions[0].id, 1);
    });
  });
}
