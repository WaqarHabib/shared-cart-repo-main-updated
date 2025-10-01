import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:jidlopodnos/core/config/constants.dart';
import 'package:jidlopodnos/core/services/http_service.dart';
import 'package:jidlopodnos/pages/OrderStatus/order_status.dart';
import 'package:jidlopodnos/pages/PaymentPage/payment_page.dart';
import 'package:jidlopodnos/providers/orders_provider.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/shared/providers/order_provider.dart';
import 'package:jidlopodnos/core/widgets/buttons/jpn_button.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_app_bar.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_background.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_snack_bar.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_text.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';

class PaymentFailedPage extends StatefulWidget {
  final String orderHash;
  const PaymentFailedPage({Key? key, required this.orderHash})
      : super(key: key);

  @override
  State<PaymentFailedPage> createState() => _PaymentFailedPageState();
}

class _PaymentFailedPageState extends State<PaymentFailedPage> {
  bool loading = true;
  bool allowCash = false;
  bool allowCardDriver = false;
  bool allowCard = false;
  bool allowVouchers = false;

  @override
  void initState() {
    super.initState();
    _fetchPaymentOptions();
  }

  Future<void> _fetchPaymentOptions() async {
    if (!mounted) return;
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);
  final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final order = orderProvider.currentOrder;

    if (order != null) {
      final response = await HttpService.put('/payment',
          body: {
            'restaurant': cartProvider.currentRestaurantId,
            'email': order.email,
            'phone': order.phone,
          },
          tag: "fetch_payment_options");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          allowCash = data['cash'] ?? false;
          allowCardDriver = data['card_driver'] ?? false;
          allowCard = data['card'] ?? false;
          allowVouchers = data['vouchers'] ?? false;
          loading = false;
        });
      } else {
        setState(() => loading = false);
      }
    } else {
      setState(() => loading = false);
    }
  }

  // New function for retrying payment with repayment URL
  Future<void> _retryPayment() async {
    try {
      final orderDetail =
          await OrdersProvider().fetchOrderByHash(widget.orderHash);

      if (!mounted) return;

      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => PaymentPage(
          orderHash: widget.orderHash,
          isRepayment: true,
          orderId: orderDetail.orderId,
        ),
      ));
    } catch (e) {
      if (mounted) {
        JpnSnackbar.showError(context, 'Nepodařilo se načíst objednávku.');
      }
    }
  }

  // New function for changing payment method
  Future<void> _changePaymentMethod(int paymentType) async {
    try {
      if (!mounted) return;

      // Map payment type to payment text according to OrderProvider.setPayment
      const paymentNames = {
        1: 'Hotově',
        2: 'Kartou u kurýra',
        3: 'Stravenkami',
        4: 'Kartou Ihned',
        5: 'Stravenkovou kartou ihned',
        6: 'Až jindy'
      };

      final paymentText = paymentNames[paymentType] ?? 'Neznámá platba';

      final response = await HttpService.put(
        '/order/${widget.orderHash}/change-payment',
        body: {'payment_text': paymentText},
        tag: 'change_payment_method',
      );

      if (!mounted) return;

      final responseData = json.decode(response.body);
      if (responseData['status'] == 'ok') {
        JpnSnackbar.showSuccess(context, 'Platební metoda byla změněna.');
        Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => OrderStatus(orderHash: widget.orderHash),
        ));
      } else {
        JpnSnackbar.showError(context, 'Změna platební metody se nezdařila.');
      }
    } catch (e) {
      if (mounted) {
        JpnSnackbar.showError(context, 'Nepodařilo se změnit platební metodu.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().currentOrder;
    final reasons = [
      'Vaše karta nemá povolené internetové platby',
      'Překročili jste limit na vaší kartě',
      'Nemáte dostatek financí na vaší kartě',
      'Vaše karta expirovala',
      'Platíte kartou vydanou v cizím regionu',
      'Zadali jste špatný ověřovací kód nebo kód 3D Secure',
      'Platbu blokují cookies nebo rozšíření ve vašem prohlížeči',
      'Nevybrali jste platební metodu ve formuláři platební brány',
      'Zmáčkli jste tlačítko Zpět',
      'Nepodporované telefonní číslo u mobilní platby',
      'Platba má časové omezení',
      'Chyba na straně e-shopu',
      'Došlo k výpadku platební brány nebo probíhá její odstávka',
    ];
    return Scaffold(
      appBar: const JpnAppBar(title: "Chyba platby"),
      backgroundColor: Colors.white,
      body: JpnBackground(
        backgroundColor: Colors.white,
        scroll: false,
        padding: 0,
        child: SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Lottie.asset(
                      "assets/lotties/neuspech.json",
                      height: 250,
                      width: 250,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    const JpnText(
                        text: 'Ups, platba neproběhla.',
                        type: "title2",
                        height: 1,
                        color: AppColors.primaryColor),
                    const JpnText(
                      text: 'Co můžete udělat?',
                      color: AppColors.primaryColor,
                    ),
                    const SizedBox(height: 40),
                    if (loading)
                      const Center(child: CircularProgressIndicator())
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (allowCard) ...[
                            JpnButton(
                              text: 'Zkusit to znovu',
                              type: 'greyBorder',
                              onPressed: _retryPayment,
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (allowCash && order != null) ...[
                            JpnButton(
                              text: 'Zaplatit hotově',
                              type: 'light',
                              onPressed: () => _changePaymentMethod(1),
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (allowCardDriver && order != null) ...[
                            JpnButton(
                              text: 'Zaplatit kartou u kurýra',
                              type: 'light',
                              onPressed: () => _changePaymentMethod(2),
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (allowVouchers && order != null)
                            JpnButton(
                              text: 'Zaplatit stravenkami',
                              type: 'light',
                              onPressed: () => _changePaymentMethod(3),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(
                height: 16,
              ),
              Container(
                color: AppColors.greyBackground,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const JpnText(
                          text:
                              'Proč se to nepovedlo?\nPodívejte se na časté důvody.',
                          type: "title2"),
                      const SizedBox(
                        height: 16,
                      ),
                      ...reasons.map(
                        (reason) => Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: JpnText(
                            text: reason,
                            softWrap: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
