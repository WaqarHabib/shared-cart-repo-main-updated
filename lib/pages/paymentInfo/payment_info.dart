import 'package:flutter/material.dart';
import 'package:jidlopodnos/pages/OrderPage/order_page.dart';
import 'package:jidlopodnos/pages/paymentInfo/widgets/choose_payment.dart';
import 'package:jidlopodnos/pages/paymentInfo/widgets/credit_selector.dart';
import 'package:jidlopodnos/pages/paymentInfo/widgets/tip_selector.dart';
import 'package:jidlopodnos/shared/services/auth_service.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/shared/providers/order_provider.dart';
import 'package:jidlopodnos/core/widgets/buttons/jpn_bottom_button.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_app_bar.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_background.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_snack_bar.dart';
import 'package:provider/provider.dart';

class PaymentInfo extends StatefulWidget {
  const PaymentInfo({Key? key}) : super(key: key);

  @override
  State<PaymentInfo> createState() => _PaymentInfoState();
}

class _PaymentInfoState extends State<PaymentInfo> {
  int selectedOption = 0;
  int selectedCredits = 0;
  int selectedTip = 0;
  bool isGuest = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkGuestStatus();
  }

  Future<void> _checkGuestStatus() async {
    final authService = AuthService();
    bool guestStatus = await authService.isGuest();
    setState(() {
      isGuest = guestStatus;
      _isLoading = false;
    });
  }

  void _selectPayment(int paymentId) {
    setState(() {
      selectedOption = paymentId;
    });
  }

  void _updateSelectedCredits(int credits) {
    debugPrint('aktualizase kreditu na $credits');
    setState(() {
      selectedCredits = credits;
    });
  }

  void _updateSelectedTip(int tip) {
    setState(() {
      selectedTip = tip;
    });
  }

  @override
  Widget build(BuildContext context) {
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);
  final cartProvider = Provider.of<CartProvider>(context);
    final cartData = cartProvider.currentRestaurantData;

    void proceedToNextStep() {
      if (selectedOption == 0) {
        JpnSnackbar.showError(context, 'Prosím, vyberte způsob platby.');
        return;
      }

      orderProvider.setPayment(selectedOption);
      final tip = [4, 5, 6].contains(selectedOption) ? selectedTip : 0;
      orderProvider.setCredits(selectedCredits);
      orderProvider.setTip(tip);

      // Aktualizace položek objednávky podle aktuálního stavu košíku
      orderProvider.updateOrderItems(cartProvider);

      orderProvider.printCurrentOrder();
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const OrderPage()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const JpnAppBar(
        title: 'Informace o platbě',
      ),
      body: JpnBackground(
        padding: 0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChoosePayment(
                    selectedOption: selectedOption,
                    onPaymentSelected: _selectPayment,
                  ),
                  const SizedBox(height: 16),
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator()),
                  if (!_isLoading && !isGuest && cartData.cart.credits > 0)
                    CreditSelector(
                      restaurantId: cartData.cart.restarantId,
                      totalPrice: cartData.cart.totalPrice.toInt(),
                      maxCredits: cartData.cart.credits,
                      onCreditsChanged: _updateSelectedCredits,
                      onPromoCodeSubmitted: (int acceptedCredits) {
                        debugPrint(
                            'Promo kód přidal: $acceptedCredits kreditů');
                      },
                    ),
                  if ([4, 5, 6].contains(selectedOption))
                    TipSelector(
                      selectedTip: selectedTip,
                      onTipChanged: _updateSelectedTip,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: JpnBottomButton(
          text: "Pokračovat k rekapitulaci", onPressed: proceedToNextStep),
    );
  }
}
