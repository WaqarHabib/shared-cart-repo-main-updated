import 'package:flutter/material.dart';
import 'package:jidlopodnos/core/config/constants.dart';
import 'package:jidlopodnos/models/cart_model.dart';
import 'package:jidlopodnos/features/restaurants/data/models/ingredient_item_model.dart';
import 'package:jidlopodnos/features/restaurants/data/models/meal_model.dart';
import 'package:jidlopodnos/shared/models/user_model.dart';
import 'package:jidlopodnos/pages/mealPage/widgets/meal_bottom_bar.dart';
import 'package:jidlopodnos/pages/mealPage/widgets/meal_head.dart';
import 'package:jidlopodnos/pages/mealPage/widgets/meal_info.dart';
import 'package:jidlopodnos/pages/restaurant/widgets/ingredients.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/features/restaurants/data/services/fetch_ingredients.dart';
import 'package:jidlopodnos/features/restaurants/data/services/fetch_meal.dart';
import 'package:jidlopodnos/core/widgets/buttons/jpn_button.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_divider.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_error_page.dart';
import 'package:jidlopodnos/core/widgets/modals/jpn_modal.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_snack_bar.dart';
import 'package:provider/provider.dart';

class MealPage extends StatefulWidget {
  final Meal? meal;
  final String? cartItemKey;
  final CartItem? cartItem;
  final bool underPrep;

  const MealPage(
      {super.key,
      this.meal,
      this.cartItemKey,
      this.cartItem,
      this.underPrep = false});

  @override
  State<MealPage> createState() => _MealPageState();
}

class _MealPageState extends State<MealPage> {
  int _selectedQuantity = 1;
  List<IngredientItem> _selectedAdditions = [];
  List<IngredientGroup> _ingredientGroups = [];
  late Future<List<IngredientGroup>> _ingredientsFuture;
  Future<Meal>? _mealFuture;
  Meal? _meal;

  bool get isEdit => widget.cartItem != null && widget.cartItemKey != null;

  @override
  void initState() {
    super.initState();

    if (isEdit) {
      final mealId = int.parse(widget.cartItemKey!.split('-').first);
      _selectedQuantity = widget.cartItem!.quantity;
      _selectedAdditions = List.from(widget.cartItem!.additions);
      _mealFuture = fetchMeal(mealId);
      _ingredientsFuture = fetchIngredients(mealId).then((groups) {
        _ingredientGroups = groups;
        return groups;
      });
    } else {
      _meal = widget.meal!;
      _ingredientsFuture = fetchIngredients(_meal!.id).then((groups) {
        _ingredientGroups = groups;
        return groups;
      });
    }
  }

  void _incrementQuantity() => setState(() => _selectedQuantity++);
  void _decrementQuantity() {
    if (_selectedQuantity > 1) {
      setState(() => _selectedQuantity--);
    } else if (isEdit) {
      showJpnModal(
          context, 'Odebrat položku', 'Chcete tuto položku odebrat z košíku?',
          actions: [
            JpnButton(
                type: 'secondary',
                text: 'Zrušit',
                onPressed: () => Navigator.of(context).pop()),
            JpnButton(
                type: 'danger',
                text: 'Odebrat',
                onPressed: () {
                  Provider.of<CartProvider>(context, listen: false)
                      .removeItem(widget.cartItemKey!);
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                  JpnSnackbar.showSuccess(
                      context, 'Položka byla odebrána z košíku');
                }),
          ]);
    }
  }

  bool _validateSelections() {
    for (var group in _ingredientGroups) {
      if (group.type == 'p') {
        final hasSelected =
            _selectedAdditions.any((item) => group.items.contains(item));
        if (!hasSelected) return false;
      }
    }
    return true;
  }

  void _onSelectionChanged(List<IngredientItem> newSelectedAdditions) {
    setState(() => _selectedAdditions = newSelectedAdditions);
  }

  void _saveChanges() {
    if (!_validateSelections()) {
      JpnSnackbar.showError(context, 'Je nutné vybrat povinné ingredience');
      return;
    }

    if (!widget.underPrep) {
  final cartProvider = Provider.of<CartProvider>(context, listen: false);
      if (isEdit) {
        cartProvider.updateCartItem(
          widget.cartItemKey!,
          quantity: _selectedQuantity,
          additions: _selectedAdditions,
        );
        JpnSnackbar.showSuccess(context, 'Položka byla upravena');
      } else {
        final user = Provider.of<UserModel>(context, listen: false);
        final isLoggedIn = user.isLoggedIn && !user.isGuest;
        final applyDiscount = _meal!.discountForReg ? isLoggedIn : true;

        cartProvider.addItem(
          productId: _meal!.id.toString(),
          price: applyDiscount && _meal!.discount != 0
              ? _meal!.price
              : _meal!.priceOriginal!.toDouble(),
          title: _meal!.name,
          quantity: _selectedQuantity,
          additions: _selectedAdditions,
          imgSmall: _meal!.imgSmall,
          priceOriginal: applyDiscount && _meal!.discount != 0
              ? (_meal!.priceOriginal ?? 0)
              : null,
          alcohol: _meal!.alcohol,
          eshop: _meal!.eshop,
        );
        JpnSnackbar.showSuccess(context, 'Přidáno do košíku');
      }
    } else {
      JpnSnackbar.showError(context,
          'Odsud zatím nejde objednat. Tato provozovna je v přípravě, již brzy bude aktivní.');
    }

    Navigator.pop(context);
  }

  double _calculateTotalPrice() {
    if (_meal == null) return 0;

    final user = Provider.of<UserModel>(context, listen: false);
    final isLoggedIn = user.isLoggedIn && !user.isGuest;
    final applyDiscount = _meal!.discountForReg ? isLoggedIn : true;

    final basePrice = applyDiscount && _meal!.discount != 0
        ? _meal!.price
        : _meal!.priceOriginal!.toDouble();
    final additionsTotal =
        _selectedAdditions.fold<double>(0, (sum, item) => sum + item.price);
    return (basePrice + additionsTotal) * _selectedQuantity;
  }

  @override
  Widget build(BuildContext context) {
    if (isEdit && _mealFuture != null) {
      return FutureBuilder<Meal>(
        future: _mealFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          if (snapshot.hasError) {
            return Scaffold(
                body: JpnErrorWidget(
              title: "Jejda, něco se pokazilo",
              message: DebugConfig.debugMode ? snapshot.error.toString() : null,
            ));
          }
          _meal = snapshot.data!;
          return _buildMealPage(context);
        },
      );
    } else {
      return _buildMealPage(context);
    }
  }

  Widget _buildMealPage(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          MealHead(meal: _meal),
          MealInfo(meal: _meal),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const JpnDivider(
                    type: JpnDividerType.dashed,
                    color: AppColors.blue,
                    height: 0,
                    indent: 0,
                    endIndent: 0,
                  ),
                  IngredientsWidget(
                    ingredientsFuture: _ingredientsFuture,
                    selectedAdditions: _selectedAdditions,
                    onSelectionChanged: _onSelectionChanged,
                  ),
                ],
              ),
            ),
          )
        ],
      ),
      bottomNavigationBar: MealBottomBar(
        quantity: _selectedQuantity,
        onIncrement: _incrementQuantity,
        onDecrement: _decrementQuantity,
        onSave: _saveChanges,
        isEdit: isEdit,
        totalPrice: _calculateTotalPrice(),
      ),
    );
  }
}
