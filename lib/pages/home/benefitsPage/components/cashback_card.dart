import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:jidlopodnos/core/config/constants.dart';
import 'package:jidlopodnos/pages/restaurant/restaurant.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/core/utils/price_formatter.dart';
import 'package:jidlopodnos/core/widgets/modals/info_modal.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_card.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_icon.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_list_tile.dart';
import 'package:jidlopodnos/core/widgets/modals/show_jpn_bottom_sheet.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_text.dart';
import 'package:provider/provider.dart';

class CashbackWidget extends StatefulWidget {
  final List<dynamic> credits;

  const CashbackWidget({super.key, required this.credits});

  @override
  State<CashbackWidget> createState() => _CashbackWidgetState();
}

class _CashbackWidgetState extends State<CashbackWidget> {
  void _showCashbackInfo() {
    InfoModal.show(
        context: context,
        title: 'Co je to Cashback?',
        content: RichText(
          text: TextSpan(
            style: DefaultTextStyle.of(context).style,
            children: const <TextSpan>[
              TextSpan(
                text:
                    'Pokud má restaurace, ze které objednáváte, aktivovaný Cashback, znamená to, že Vám z každé objednávky (z této restaurace) vrací určité procento (stanovuje si restaurace) z celkové částky zpět.\n\n',
              ),
              TextSpan(
                text:
                    'Tyto kredity můžete využít pouze v restauraci, ze které Vám byly připsány stejným způsobem, jako běžné kredity.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ));
  }

  void _useCredits(RestaurantCredit credit) {
    if (kDebugMode) {
      print('Využití kreditů pro restauraci: ${credit.restaurantName}');
    }
  final cart = Provider.of<CartProvider>(context, listen: false);
    cart.setCurrentRestaurant(credit.id, credit.restaurantName);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RestaurantPage(restaurantId: credit.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<RestaurantCredit> credits = widget.credits.map((credit) {
      final Map<String, dynamic> creditMap = credit as Map<String, dynamic>;
      return RestaurantCredit(
        restaurantName: creditMap['nazev'] as String,
        amount: creditMap['pocet'] as int,
        id: creditMap['id'] as int,
      );
    }).toList();

    return Column(
      children: [
        const SizedBox(
          height: 8,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const JpnIcon(
                name: 'cashback',
                color: AppColors.blue,
                size: 32,
              ),
              const SizedBox(
                width: 10,
              ),
              const JpnText(text: 'Cashback', type: "title2"),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: IconButton(
                  alignment: Alignment.topCenter,
                  icon: const JpnIcon(
                      name: "info", color: AppColors.primaryColor, size: 24),
                  onPressed: () => _showCashbackInfo(),
                ),
              ),
            ],
          ),
        ),
        JpnCard(
          color: AppColors.lightGrey,
          borderColor: Colors.transparent,
          padding: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCreditsList(credits),
              if (credits.length > 5)
                MoreCreditsList(
                  credits: credits,
                  onUseCredit: _useCredits,
                ),
              if (credits.isEmpty)
                const JpnText(
                  text: "Zatím nečerpáte Cashback z žádného podniku.",
                  softWrap: true,
                )
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCreditsList(List<RestaurantCredit> credits) {
    final visibleCredits = credits.take(5).toList();

    return Column(
      children: visibleCredits.map((credit) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: JpnText(
                  text: credit.restaurantName,
                ),
              ),
              JpnText(
                text: PriceFormatter.format(credit.amount),
                color: AppColors.primaryColor,
                fontWeight: FontWeight.bold,
              ),
              TextButton(
                onPressed: () => _useCredits(credit),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryColor,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8.0, vertical: 4.0),
                ),
                child: const JpnText(
                    text: 'Využít', color: AppColors.primaryColor),
              )
            ],
          ),
        );
      }).toList(),
    );
  }
}

class MoreCreditsList extends StatelessWidget {
  final List<RestaurantCredit> credits;
  final Function(RestaurantCredit) onUseCredit;

  const MoreCreditsList({
    super.key,
    required this.credits,
    required this.onUseCredit,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xffe6e2dd),
          foregroundColor: AppColors.grey,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 16, fontFamily: 'Mplus'),
        ),
        onPressed: () {
          showJpnBottomSheet(
            context: context,
            isScrollControlled: false,
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: credits
                  .map((credit) => JpnListTile(
                        title: credit.restaurantName,
                        iconName: "city",
                        subtitle: PriceFormatter.format(credit.amount),
                        onTap: () {
                          Navigator.pop(context);
                          onUseCredit(credit);
                        },
                      ))
                  .toList(),
            ),
          );
        },
        child: const JpnText(
          text: "Zobrazit vše",
          color: AppColors.grey,
        ),
      ),
    );
  }
}

class RestaurantCredit {
  final String restaurantName;
  final int amount;
  final int id;

  RestaurantCredit({
    required this.restaurantName,
    required this.amount,
    required this.id,
  });
}
