import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:jidlopodnos/core/config/constants.dart';
import 'package:jidlopodnos/core/services/analytics_service.dart';
import 'package:jidlopodnos/core/services/http_service.dart';
import 'package:jidlopodnos/core/utils/logger.dart';
import 'package:jidlopodnos/models/cart_model.dart';
import 'package:jidlopodnos/models/order_model.dart';
import 'package:jidlopodnos/pages/OrderPage/widgets/order_meal_item.dart';
import 'package:jidlopodnos/pages/OrderPage/widgets/order_row.dart';
import 'package:jidlopodnos/pages/OrderStatus/order_status.dart';
import 'package:jidlopodnos/pages/PaymentPage/payment_page.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/shared/providers/order_provider.dart';
import 'package:jidlopodnos/core/utils/date_formatter.dart';
import 'package:jidlopodnos/core/utils/price_formatter.dart';
import 'package:jidlopodnos/core/widgets/buttons/jpn_bottom_button.dart';

import 'package:jidlopodnos/core/widgets/common/jpn_app_bar.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_background.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_divider.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_error_page.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_snack_bar.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_text.dart';
import 'package:jidlopodnos/core/widgets/misc/consent_widget.dart';
import 'package:provider/provider.dart';

class OrderPage extends StatefulWidget {
  const OrderPage({Key? key}) : super(key: key);

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final ScrollController scrollController = ScrollController();
  bool _isLoading = false;
  bool _vopConsent = false;
  bool _gdprConsent = false;
  bool _newsletterConsent = false;
  bool _showConsentErrors = false;

  Future<void> _sendOrderToApi(Order order) async {
    Logger.i('OrderPage', 'Sending order to API: ${order.toJson()}');

    final response = await HttpService.post(
      '/order',
      body: order.toJson(),
      tag: 'send_order',
    );

    if (!mounted) return;

    Logger.i('OrderPage',
        'Order API response: ${response.statusCode} - ${response.body.length > 200 ? "${response.body.substring(0, 200)}..." : response.body}');

    // Bezpečné parsování JSON odpovědi
    Map<String, dynamic>? responseData;
    try {
      responseData = json.decode(response.body) as Map<String, dynamic>;
    } catch (e) {
      Logger.e(
          'OrderPage',
          'Failed to parse response JSON - API returned non-JSON content (likely HTML error page)',
          e);
      // Pro non-JSON odpovědi (HTML 500 stránky apod.)
      final errorMessage = response.statusCode >= 500
          ? 'Chyba serveru (${response.statusCode}). Zkuste to prosím později.'
          : 'Neplatná odpověď serveru (${response.statusCode})';

      if (mounted) {
        JpnSnackbar.showError(context, errorMessage);
      }
      return;
    }

    if (response.statusCode == 200 && responseData['error'] == null) {
      // Vymazat aktuální košík po úspěšné objednávce
  final cartProvider = Provider.of<CartProvider>(context, listen: false);
      cartProvider.clear();

      if (mounted) {
        JpnSnackbar.showSuccess(context, "Objednávka byla odeslána.");
      }
      final hash = responseData['hash'];
      final page = order.payment == 2
          ? PaymentPage(orderHash: hash)
          : OrderStatus(orderHash: hash);

      try {
        AnalyticsService.trackOrder(
            transactionId: hash,
            value: (responseData['price_total'] as num).toDouble());
      } catch (e, stackTrace) {
        Logger.e(
            'OrderPage',
            'Analytics tracking failed, but order was successful',
            e,
            stackTrace);
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => page),
        (route) => route.settings.name == '/home' || route.isFirst,
      );
    } else {
      final errorMessage =
          responseData['error'] ?? 'Odeslání selhalo (${response.statusCode})';
      Logger.w('OrderPage', 'Order submission failed: $errorMessage');
      if (mounted) {
        JpnSnackbar.showError(context, errorMessage);
      }
    }
  }

  bool _canSubmitOrder(Cart cart) {
    // Pokud je potřeba VOP souhlas a není zaškrtnutý
    if (cart.showVop && !_vopConsent) return false;
    // Pokud je potřeba GDPR souhlas a není zaškrtnutý
    if (cart.showGdpr && !_gdprConsent) return false;
    return true;
  }

  void _handleInvalidSubmit() {
    setState(() {
      _showConsentErrors = true;
    });
    JpnSnackbar.showError(
        context, "Musíte souhlasit s požadovanými podmínkami.");

    // Scrollnout dolů k ConsentWidget
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _submit(Order order) async {
    setState(() => _isLoading = true);
    try {
      // Nastavit newsletter souhlas do order objektu
      order.newsletter = _newsletterConsent;

      if (DebugConfig.debugMode) {
        await Future.delayed(const Duration(seconds: 2));
        final jsonString =
            const JsonEncoder.withIndent('  ').convert(order.toJson());
        debugPrint(
            '🧪 DEBUG MODE: Objednávka se NEODESÍLÁ na API:\n$jsonString');
        if (!mounted) return;
        JpnSnackbar.showSuccess(
            context, "Debug: Objednávka vypsána do konzole.");
      } else {
        await _sendOrderToApi(order);
      }
    } catch (e, stackTrace) {
      Logger.e(
          'OrderPage', 'Order submission failed completely', e, stackTrace);
      if (mounted) {
        String errorMessage = "Chyba při odesílání objednávky";

        // Specifické zprávy pro různé typy chyb
        if (e is FormatException) {
          errorMessage =
              "Chyba serveru - neplatná odpověď. Zkuste to prosím později.";
        } else if (e.toString().contains('SocketException')) {
          errorMessage =
              "Problém s připojením k internetu. Zkontrolujte připojení.";
        } else if (e.toString().contains('TimeoutException')) {
          errorMessage = "Vypršel časový limit. Zkuste to prosím znovu.";
        }

        JpnSnackbar.showError(context, errorMessage);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().currentOrder;
  final cartData = context.watch<CartProvider>().currentRestaurantData;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const JpnAppBar(title: 'Rekapitulace objednávky'),
      body: JpnBackground(
        scroll: false,
        child: SingleChildScrollView(
          controller: scrollController,
          child: order == null
              ? const JpnErrorWidget(
                  title: "Jejda, něco se pokazilo",
                )
              : Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildOrderHeader(order, cartData.cart.restaurantName),
                      const JpnDivider(height: 48, type: JpnDividerType.thick),
                      _buildCustomerSection(order),
                      const JpnDivider(height: 48, type: JpnDividerType.thick),
                      const JpnText(text: 'Položky', type: "title3"),
                      const SizedBox(height: 16),
                      _buildItemList(cartData.items),
                      const JpnDivider(
                        type: JpnDividerType.dashed,
                        color: AppColors.blue,
                        height: 32,
                        indent: 8,
                        endIndent: 8,
                      ),
                      _buildPriceSummary(order, cartData.cart),
                      const SizedBox(height: 8),
                      _buildDiscountBox(cartData.cart),
                      const JpnDivider(
                          type: JpnDividerType.dashed,
                          height: 48,
                          color: AppColors.blue),

                      // Zobrazit ConsentWidget pouze pokud je potřeba
                      if (cartData.cart.showVop ||
                          cartData.cart.showGdpr ||
                          cartData.cart.showNL) ...[
                        ConsentWidget(
                          vop: _vopConsent,
                          onVopChanged: (value) {
                            setState(() {
                              _vopConsent = value;
                              if (_showConsentErrors) {
                                _showConsentErrors = false;
                              }
                            });
                          },
                          gdpr: _gdprConsent,
                          onGdprChanged: (value) {
                            setState(() {
                              _gdprConsent = value;
                              if (_showConsentErrors) {
                                _showConsentErrors = false;
                              }
                            });
                          },
                          newsletter: _newsletterConsent,
                          onNewsletterChanged: (value) {
                            setState(() {
                              _newsletterConsent = value;
                            });
                          },
                          showErrors: _showConsentErrors,
                          vopError: _showConsentErrors &&
                                  cartData.cart.showVop &&
                                  !_vopConsent
                              ? 'Musíte souhlasit s VOP'
                              : null,
                          gdprError: _showConsentErrors &&
                                  cartData.cart.showGdpr &&
                                  !_gdprConsent
                              ? 'Musíte souhlasit se zpracováním osobních údajů'
                              : null,
                          showVop: cartData.cart.showVop,
                          showGdpr: cartData.cart.showGdpr,
                          showNewsletter: cartData.cart.showNL,
                        ),
                        const JpnDivider(
                            type: JpnDividerType.dashed,
                            height: 48,
                            color: AppColors.blue),
                      ],

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const JpnText(text: "Celkem", type: "title2"),
                          JpnText(
                            text: PriceFormatter.format(
                                cartData.cart.totalPrice -
                                    order.credits +
                                    order.tip),
                            type: "title2",
                            color: AppColors.primaryColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
        ),
      ),
      bottomNavigationBar: JpnBottomButton(
        text: "Objednat s povinností platby",
        onPressed: _canSubmitOrder(cartData.cart)
            ? () => _submit(order!)
            : _handleInvalidSubmit,
        isLoading: _isLoading,
      ),
    );
  }

  Widget _buildOrderHeader(Order order, String restaurantName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const JpnText(text: 'Objednávka', type: "title3"),
        OrderRow(title: "Podnik", text: restaurantName),
        OrderRow(title: "Způsob platby", text: order.paymentText),
        OrderRow(title: "Adresa doručení", text: order.address),
        if (order.laterDelivery != null)
          OrderRow(
              title: "Přivést",
              text: DateFormatter.format(order.laterDelivery)),
        if (order.note1 != null && order.note1 != "")
          OrderRow(title: "Poznámka pro podnik", text: order.note1),
        if (order.note2 != null && order.note2 != "")
          OrderRow(title: "Poznámka pro kurýra", text: order.note2),
      ],
    );
  }

  Widget _buildItemList(Map<String, CartItem> items) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (ctx, i) {
        final item = items.values.toList()[i];
        return OrderDetailItem(item: item);
      },
    );
  }

  Widget _buildPriceSummary(Order order, Cart cart) {
    return Column(
      children: [
        OrderRow(title: "Obaly", value: cart.packagesPrice),
        OrderRow(title: "Recyklovatelná taška", value: cart.bagsPrice),
        OrderRow(title: "Podpora služby", value: cart.priceFee),
        OrderRow(title: "Doprava", value: cart.deliveryPrice),
        OrderRow(title: "Spropitné kurýrovi", value: order.tip),
        OrderRow(title: "Použité kredity", value: order.credits),
        OrderRow(
            title: "Doplatek minimální objednávky", value: order.surcharge),
      ],
    );
  }

  Widget _buildCustomerSection(Order order) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const JpnText(text: 'Zákazník', type: "title3"),
        const SizedBox(height: 16),
        OrderRow(
          title: "Jméno",
          text: order.name,
        ),
        OrderRow(
          title: "Email",
          text: order.email,
        ),
        OrderRow(
          title: "Telefon",
          text: order.phone,
        ),
      ],
    );
  }

  Widget _buildDiscountBox(Cart cart) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.greenLight,
        borderRadius: BorderRadius.circular(4),
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          if (cart.totalDiscount > 0)
            OrderRow(
              title: "Z této obj. ušetříte",
              value: cart.totalDiscount,
              valueColor: AppColors.darkGreen,
              height: 1,
            ),
          if (cart.totalDiscount > 0 && cart.cashback > 0)
            const SizedBox(height: 8),
          if (cart.cashback > 0)
            OrderRow(
              title: "Získáte Cashback",
              value: cart.cashback,
              valueColor: AppColors.darkGreen,
              height: 1,
            ),
        ],
      ),
    );
  }
}
