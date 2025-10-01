import 'dart:async';
import 'package:flutter/material.dart';
import 'package:jidlopodnos/core/config/constants.dart';
import 'package:jidlopodnos/core/services/analytics_service.dart';
import 'package:jidlopodnos/core/utils/logger.dart';
import 'package:jidlopodnos/features/restaurants/data/models/restaurant_model.dart';
import 'package:jidlopodnos/pages/restaurant/skeletons/restaurant_category_slider_skeleton.dart';
import 'package:jidlopodnos/pages/restaurant/skeletons/restaurant_info_bar_skeleton.dart';
import 'package:jidlopodnos/pages/restaurant/skeletons/restaurant_meal_list.dart';
import 'package:jidlopodnos/pages/restaurant/widgets/restaurant_cart.dart';
import 'package:jidlopodnos/pages/restaurant/widgets/restaurant_head.dart';
import 'package:jidlopodnos/pages/restaurant/widgets/restaurant_meals_list.dart';
import 'package:jidlopodnos/pages/restaurant/widgets/restaurant_info_bar.dart';
import 'package:jidlopodnos/pages/restaurant/widgets/restaurant_category_slider.dart';
import 'package:jidlopodnos/pages/restaurant/widgets/same_delivery.dart';
import 'package:jidlopodnos/features/restaurants/data/services/fetch_restaurant.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_app_bar.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_background.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_divider.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_error_page.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_refresh_indicator.dart';
import 'package:provider/provider.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/core/utils/time_utils.dart';

class RestaurantPage extends StatefulWidget {
  final int restaurantId;
  final String? initialCategory;

  const RestaurantPage({
    Key? key,
    required this.restaurantId,
    this.initialCategory,
  }) : super(key: key);

  @override
  RestaurantPageState createState() => RestaurantPageState();
}

class RestaurantPageState extends State<RestaurantPage> {
  late Future<RestaurantModel> _restaurantFuture;
  late Map<String, GlobalKey> categoryKeys;
  String? activeCategory;
  late ScrollController _scrollController;
  bool _isRefreshing = false;
  bool _isUserScrolling = false;
  bool _analyticsTracked = false; // Flag to prevent multiple analytics calls

  @override
  void initState() {
    super.initState();

    _restaurantFuture = fetchRestaurantDetail(widget.restaurantId, context);
    categoryKeys = {};
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);

    // Nastavíme aktuální restauraci, pokud ještě není nastaven currentRestaurantId
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      try {
        // Zkusíme získat aktuální košík
        cartProvider.currentRestaurantData;
      } catch (e) {
        // Pokud currentRestaurantId není nastaven, nastavíme ho
        cartProvider.setCurrentRestaurant(widget.restaurantId, '');
      }
    });

    // Nastavíme callback pro zpracování restaurant dat
    _restaurantFuture.then((restaurant) {
      if (!mounted) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _setupCartProviderWithRestaurantData(restaurant);
        _trackAnalytics(restaurant);
      });
    }).catchError((error) {
      // Handle error if needed
    });
  }

  void _setupCartProviderWithRestaurantData(RestaurantModel restaurant) {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    // Zkontrolujeme, jestli už není nastavena správná restaurace
    try {
      if (cartProvider.currentRestaurantId == widget.restaurantId) {
        return; // Už je nastaveno, nemusíme znovu
      }
    } catch (e) {
      // currentRestaurantId není nastaven, pokračujeme
    }

    // Prepare samedelivery restaurant data
    final sameDeliveryRestaurants = restaurant.samedelivery ?? [];

    // Set current restaurant with merged restaurant data
    cartProvider.setCurrentRestaurant(
      widget.restaurantId,
      restaurant.name,
      sameDeliveryRestaurants: sameDeliveryRestaurants,
    );
  }

  void _trackAnalytics(RestaurantModel restaurant) {
    if (!_analyticsTracked) {
      _analyticsTracked = true;
      try {
        AnalyticsService.trackViewRestaurant(
          restaurantId: restaurant.id.toString(),
          restaurantName: restaurant.name,
        );
      } catch (e, stackTrace) {
        Logger.e("restaurant detail", "Error tracking restaurant view", e,
            stackTrace);
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    _checkActiveCategory();
  }

  void _checkActiveCategory() {
    // Skip auto-detection if user is manually scrolling
    if (_isUserScrolling) return;

    String? newActiveCategory;
    for (var entry in categoryKeys.entries) {
      final context = entry.value.currentContext;
      if (context != null) {
        final renderBox = context.findRenderObject() as RenderBox?;
        if (renderBox != null) {
          final position = renderBox.localToGlobal(Offset.zero);
          final height = renderBox.size.height;

          if (position.dy >= 0 && position.dy < height) {
            newActiveCategory = entry.key;
            break;
          }
        }
      }
    }

    if (newActiveCategory != null && newActiveCategory != activeCategory) {
      setState(() {
        activeCategory = newActiveCategory;
      });
    }
  }

  void setActiveCategory(String categoryName) {
    // Disable auto-detection during manual scroll
    _isUserScrolling = true;

    setState(() {
      activeCategory = categoryName;
    });

    scrollToCategory(categoryName);

    // Re-enable auto-detection after scroll animation completes
    Future.delayed(const Duration(milliseconds: 500), () {
      _isUserScrolling = false;
    });
  }

  Future<void> _refreshRestaurant() async {
    setState(() {
      _isRefreshing = true;
      _restaurantFuture = fetchRestaurantDetail(widget.restaurantId, context);
    });

    try {
      // Wait for the future to complete
      await _restaurantFuture;
      // Add minimum delay for visible feedback
      await Future.delayed(const Duration(milliseconds: 500));
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final cartData = cartProvider.currentRestaurantData;

    final hasItemsInCart = (cartData.itemCount) > 0;

    return FutureBuilder<RestaurantModel>(
      future: _restaurantFuture,
      builder: (context, snapshot) {
        // Handle error states
        if (snapshot.hasError) {
          final error = snapshot.error;
          String title;
          String? message;
          String? icon;

          if (error is RestaurantNotFoundException) {
            title = "Restaurace nenalezena";
            message = "Tato restaurace již není dostupná nebo byla odstraněna.";
            icon = "error";
          } else if (error is RestaurantApiException) {
            title = "Chyba při načítání";
            message = DebugConfig.debugMode ? error.message : null;
            icon = "error";
          } else {
            title = "Něco se pokazilo";
            message =
                "Nepodařilo se načíst restauraci. Zkuste to prosím znovu.";
            icon = "error";
          }

          return Scaffold(
            appBar: const JpnAppBar(
              title: "Restaurace",
            ),
            body: JpnBackground(
              scroll: false,
              child: JpnErrorWidget(
                title: title,
                message: message,
                icon: icon,
                buttonText: "Zpět",
                onButtonPressed: () {
                  Navigator.pop(context);
                },
              ),
            ),
          );
        }

        // Handle loading state
        if (!snapshot.hasData) {
          return const Scaffold(
            body: JpnBackground(
              scroll: false,
              padding: 0,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: RestaurantInfoBarSkeleton(),
                  ),
                  RestaurantCategorySliderSkeleton(),
                  SliverToBoxAdapter(
                    child: RestaurantMealsListSkeleton(),
                  ),
                ],
              ),
            ),
          );
        }

        final restaurant = snapshot.data!;
        final combinedCategories = _buildCombinedCategories(restaurant);
        categoryKeys = {
          for (var cat in combinedCategories) cat.name: GlobalKey()
        };

        // Auto-scroll to initial category if specified
        if (widget.initialCategory != null &&
            categoryKeys.containsKey(widget.initialCategory)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Future.delayed(const Duration(milliseconds: 500), () {
              setActiveCategory(widget.initialCategory!);
            });
          });
        }

        return Scaffold(
          extendBody: true,
          backgroundColor: Colors.white,
          body: JpnRefreshIndicator(
            onRefresh: _refreshRestaurant,
            ensureScrollable: true,
            child: _isRefreshing
                ? const CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: RestaurantInfoBarSkeleton(),
                      ),
                      RestaurantCategorySliderSkeleton(),
                      SliverToBoxAdapter(
                        child: RestaurantMealsListSkeleton(),
                      ),
                    ],
                  )
                : CustomScrollView(
                    controller: _scrollController,
                    slivers: <Widget>[
                      RestaurantHead(restaurant: restaurant),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: RestaurantInfoBar(restaurant: restaurant),
                        ),
                      ),
                      if (restaurant.samedelivery != null &&
                          restaurant.samedelivery!.isNotEmpty)
                        SliverToBoxAdapter(
                          child: SameDeliveryList(
                              sameDeliveryRestaurants:
                                  restaurant.samedelivery!),
                        ),
                      const SliverToBoxAdapter(
                        child: JpnDivider(
                            type: JpnDividerType.dashed,
                            height: 32,
                            indent: 16,
                            endIndent: 16,
                            color: AppColors.blue),
                      ),
                      RestaurantCategorySlider(
                        categories: combinedCategories,
                        onCategoryTap: setActiveCategory,
                        activeCategory: activeCategory,
                      ),
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, index) => RestaurantMealsList(
                            categories: combinedCategories,
                            categoryKeys: categoryKeys,
                            underPrep: restaurant.underPrep,
                          ),
                          childCount: 1,
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(
                          height: 150,
                        ),
                      ),
                    ],
                  ),
          ),
      bottomNavigationBar: hasItemsInCart
        ? RestaurantCart(restaurant: restaurant)
        : null,
        );
      },
    );
  }

  void scrollToCategory(String categoryName) {
    final key = categoryKeys[categoryName];
    if (key != null && key.currentContext != null) {
      final context = key.currentContext!;
      Scrollable.ensureVisible(context,
          duration: const Duration(milliseconds: 300));
    }
  }

  /// Combines lunch menu items with regular menu categories
  List<Category> _buildCombinedCategories(RestaurantModel restaurant) {
    List<Category> allCategories = [];

    // Add lunch menu first if available
    if (TimeUtils.shouldDisplayLunchMenu(restaurant)) {
      // Add lunch menu subcategories with modified names
      for (var lunchCategory in restaurant.lunchmenuItems!) {
        final modifiedCategory = Category(
          name: "Polední menu - ${lunchCategory.name}",
          top: true, // Mark as lunch menu category for special styling
          meals: lunchCategory.meals,
        );
        allCategories.add(modifiedCategory);
      }
    }

    // Add regular categories
    if (restaurant.menu != null) {
      allCategories.addAll(restaurant.menu!);
    }

    return allCategories;
  }
}
