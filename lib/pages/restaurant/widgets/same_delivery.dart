import 'package:flutter/material.dart';
import 'package:jidlopodnos/core/config/constants.dart';
import 'package:jidlopodnos/features/restaurants/data/models/restaurant_model.dart';
import 'package:jidlopodnos/pages/restaurant/restaurant.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/core/utils/price_formatter.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_icon.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_text.dart';
import 'package:provider/provider.dart';

class SameDeliveryList extends StatelessWidget {
  final List<SameDelivery> sameDeliveryRestaurants;

  const SameDeliveryList({
    Key? key,
    required this.sameDeliveryRestaurants,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (sameDeliveryRestaurants.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AppColors.primaryColor,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(7),
                topRight: Radius.circular(7),
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                JpnText(
                    text: "Sdílená doprava",
                    color: Colors.white,
                    type: "title2"),
                SizedBox(height: 16),
                JpnText(
                  text:
                      "Z těchto podniků si můžete přiobjednat za jednu dopravu.",
                  color: Colors.white,
                  softWrap: true,
                ),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: AppColors.primaryColorLight,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(7),
                topRight: Radius.circular(7),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  ...sameDeliveryRestaurants.asMap().entries.map((entry) {
                    final index = entry.key;
                    final restaurant = entry.value;
                    return Padding(
                      padding: EdgeInsets.only(
                          bottom: index < sameDeliveryRestaurants.length - 1
                              ? 12
                              : 0),
                      child: SharedDeliveryCard(
                        restaurant: restaurant,
                        highlighted: index == 0,
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SharedDeliveryCard extends StatelessWidget {
  final SameDelivery restaurant;
  final bool highlighted;

  const SharedDeliveryCard({
    super.key,
    required this.restaurant,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Při přechodu ze sdílené dopravy nenastavujeme nový currentRestaurantId
        // pokud už existuje košík s položkami - tím zachováme původní košík
  final cartProvider = Provider.of<CartProvider>(context, listen: false);
        final activeCarts = cartProvider.getAllActiveCartsData();

        // Pouze pokud je košík prázdný, nastavíme novou restauraci jako aktuální
        if (activeCarts.isEmpty) {
          cartProvider.setCurrentRestaurant(restaurant.id, restaurant.name);
        }
        // Jinak necháme currentRestaurantId tak, jak je - košík se zobrazí správně

        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => RestaurantPage(restaurantId: restaurant.id),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color:
              highlighted ? AppColors.primaryColorMedium : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        padding: const EdgeInsets.all(8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                restaurant.img,
                width: 100,
                height: 100,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 60,
                  height: 60,
                  color: Colors.grey[300],
                  child: const Icon(Icons.restaurant, color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  JpnText(
                    text: restaurant.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    fontWeight: FontWeight.bold,
                  ),
                  const SizedBox(height: 4),
                  _iconTextGrid()
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _iconTextGrid() {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 5,
                child: _iconText('delivery-price',
                    PriceFormatter.format(restaurant.deliveryPrice)),
              ),
              Expanded(
                  flex: 5,
                  child: _iconText('time',
                      '${restaurant.minDelTime} – ${restaurant.maxDelTime} min')),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                  flex: 4,
                  child: _iconText('min-order',
                      PriceFormatter.format(restaurant.minimalorder))),
              Expanded(
                  flex: 4,
                  child: _iconText(
                      'rating', restaurant.score?.toStringAsFixed(1) ?? 'N/A')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _iconText(String iconName, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          JpnIcon(name: iconName, size: 18, color: AppColors.primaryColor),
          const SizedBox(width: 4),
          JpnText(text: text, type: "label", color: AppColors.blue),
        ],
      ),
    );
  }
}
