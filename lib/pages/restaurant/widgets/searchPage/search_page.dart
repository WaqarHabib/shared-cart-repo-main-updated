import 'dart:async';
import 'package:flutter/material.dart';
import 'package:jidlopodnos/core/config/constants.dart';
import 'package:jidlopodnos/features/restaurants/data/models/meal_model.dart';
import 'package:jidlopodnos/features/restaurants/data/models/restaurant_model.dart';
import 'package:jidlopodnos/pages/restaurant/widgets/restaurant_cart.dart';
import 'package:jidlopodnos/pages/restaurant/widgets/restaurant_meals_item.dart';
import 'package:jidlopodnos/pages/restaurant/widgets/searchPage/search_field.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/features/restaurants/data/services/restaurant_service.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_snack_bar.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_text.dart';
import 'package:provider/provider.dart';

class SearchPage extends StatefulWidget {
  final RestaurantModel restaurant;

  const SearchPage({super.key, required this.restaurant});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<bool> _isLoading = ValueNotifier(false);
  final ValueNotifier<List<Meal>> _matchedMeals = ValueNotifier([]);
  final RestaurantService _restaurantService = RestaurantService();
  final FocusNode _focusNode = FocusNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _search(query);
    });
  }

  Future<void> _search(String query) async {
    if (query.isEmpty) {
      _matchedMeals.value = [];
      return;
    }

    _isLoading.value = true;

    try {
      final meals = await _restaurantService.searchMealsInRestaurant(
          widget.restaurant.id, query);
      _matchedMeals.value = meals;
    } catch (e) {
      if (mounted) {
        JpnSnackbar.showError(context, 'Chyba při načítání dat: $e');
      }
    } finally {
      _isLoading.value = false;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    _isLoading.dispose();
    _matchedMeals.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final cartData = cartProvider.currentRestaurantData;
    final hasItemsInCart = cartData.itemCount > 0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildSearchAppBar(),
      body: ValueListenableBuilder<bool>(
        valueListenable: _isLoading,
        builder: (context, isLoading, _) {
          if (isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return ValueListenableBuilder<List<Meal>>(
            valueListenable: _matchedMeals,
            builder: (context, matchedMeals, _) {
              if (_searchController.text.isEmpty) {
                return const Center(
                    child: JpnText(
                        text: 'Zadejte, co chcete vyhledat', type: "title3"));
              }
              if (matchedMeals.isEmpty) {
                return const Center(
                    child: JpnText(text: 'Žádné výsledky', type: "title3"));
              }

              return Padding(
                padding: const EdgeInsets.all(16.0),
                child: ListView.builder(
                  itemCount: matchedMeals.length,
                  itemBuilder: (context, index) {
                    final meal = matchedMeals[index];
                    return Column(
                      children: [
                        MealItem(meal: meal),
                        const SizedBox(
                          height: 16,
                        )
                      ],
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    bottomNavigationBar: hasItemsInCart
      ? RestaurantCart(restaurant: widget.restaurant)
      : const SizedBox(),
    );
  }

  PreferredSizeWidget _buildSearchAppBar() {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppColors.primaryColor,
      toolbarHeight: 80,
      title: Hero(
        tag: 'searchHero',
        child: Material(
          color: Colors.transparent,
          child: SearchTextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            focusNode: _focusNode,
            onClear: () => Navigator.pop(context),
          ),
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(20),
        child: Container(
          height: 20,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(15),
            ),
          ),
        ),
      ),
    );
  }
}
