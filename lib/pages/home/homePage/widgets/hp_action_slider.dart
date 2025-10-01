import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:jidlopodnos/features/restaurants/presentation/pages/restaurants.dart';
import 'package:jidlopodnos/models/homepage_content_model.dart';
import 'package:jidlopodnos/pages/restaurant/restaurant.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/core/utils/launcher_utils.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_shimmer.dart';
import 'package:provider/provider.dart';

class HpActionBanner extends StatefulWidget {
  final BannerAction? bannerAction;

  const HpActionBanner({super.key, this.bannerAction});

  @override
  State<HpActionBanner> createState() => _HpActionBannerState();

  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Curve animationCurve = Curves.easeInOut;
}

class _HpActionBannerState extends State<HpActionBanner> {
  @override
  Widget build(BuildContext context) {
    // If no data from API, don't show the widget
    if (widget.bannerAction == null || widget.bannerAction!.img.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: _buildActionBanner(widget.bannerAction!),
    );
  }

  Widget _buildActionBanner(BannerAction bannerAction) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: GestureDetector(
        onTap: () => _handleBannerTap(bannerAction),
        child: AspectRatio(
          aspectRatio: 2 / 1,
          child: CachedNetworkImage(
            imageUrl: bannerAction.img,
            fit: BoxFit.contain,
            progressIndicatorBuilder: (context, url, downloadProgress) =>
                Container(
              color: const Color(0xFFFAEFDE),
              child: Center(
                child: JpnShimmer(
                  child: Container(
                    width: double.infinity,
                    height: double.infinity,
                    color: Colors.grey[300],
                  ),
                ),
              ),
            ),
            errorWidget: (context, error, stackTrace) {
              return Container(
                color: const Color(0xFFFAEFDE),
                child: const Center(
                  child: Icon(
                    Icons.image_not_supported,
                    size: 50,
                    color: Colors.grey,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _handleBannerTap(BannerAction bannerAction) {
    switch (bannerAction.typ) {
      case 'r':
        // Navigate to restaurant
        _navigateToRestaurant(bannerAction.restaurantId);
        break;
      case 'm':
        // Navigate to city
        _navigateToCity(bannerAction.cityId);
        break;
      case 'o':
        // Open URL
        openUrl(bannerAction.url);
        break;
      case 'n':
      default:
        // Do nothing
        break;
    }
  }

  void _navigateToRestaurant(int restaurantId) {
    if (restaurantId > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
  final cart = Provider.of<CartProvider>(context, listen: false);
        cart.setCurrentRestaurant(restaurantId, '');
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RestaurantPage(restaurantId: restaurantId),
          ),
        );
      });
    }
  }

  void _navigateToCity(int cityId) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => Restaurants(
          cityId: cityId.toString(),
        ),
      ),
    );
  }
}
