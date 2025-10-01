import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:jidlopodnos/core/config/constants.dart';
import 'package:jidlopodnos/core/services/http_service.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/shared/providers/order_provider.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_card.dart';
import 'package:jidlopodnos/core/widgets/common/jpn_text.dart';
import 'package:provider/provider.dart';

class ChoosePayment extends StatefulWidget {
  final int selectedOption;
  final ValueChanged<int> onPaymentSelected;

  const ChoosePayment({
    required this.selectedOption,
    required this.onPaymentSelected,
    Key? key,
  }) : super(key: key);

  @override
  ChoosePaymentState createState() => ChoosePaymentState();
}

class ChoosePaymentState extends State<ChoosePayment> {
  int selectedOption = 0;
  bool loading = true;

  bool allowCash = false;
  bool allowCardDriver = false;
  bool allowCard = false;
  bool allowVouchers = false;

  @override
  void initState() {
    super.initState();
    selectedOption = widget.selectedOption;
    _fetchPaymentOptions();
  }

  Future<void> _fetchPaymentOptions() async {
    if (!mounted) return;
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);
  final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final currentOrder = orderProvider.currentOrder;

    final response = await HttpService.put('/payment',
        body: {
          'restaurant': cartProvider.currentRestaurantId,
          'email': currentOrder!.email,
          'phone': currentOrder.phone,
        },
        tag: "fetch_payments_options");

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
  }

  void _selectPayment(int paymentId) {
    setState(() => selectedOption = paymentId);
    widget.onPaymentSelected(paymentId);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: <Widget>[
        if (allowCash) ...[
          PaymentOptionTile(
              id: 1,
              title: 'Hotově',
              subTitle: '',
              active: selectedOption == 1,
              onTap: () => _selectPayment(1)),
          const SizedBox(height: 16),
        ],
        if (allowCardDriver) ...[
          PaymentOptionTile(
              id: 2,
              title: 'Kartou u kurýra',
              subTitle: '',
              active: selectedOption == 2,
              onTap: () => _selectPayment(2)),
          const SizedBox(height: 16),
        ],
        if (allowVouchers) ...[
          PaymentOptionTile(
              id: 3,
              title: 'Stravenkami',
              subTitle: '',
              active: selectedOption == 3,
              onTap: () => _selectPayment(3)),
          const SizedBox(height: 16),
        ],
        if (allowCard) ...[
          PaymentOptionTile(
              id: 4,
              title: 'Kartou ihned',
              subTitle: '',
              active: selectedOption == 4,
              onTap: () => _selectPayment(4)),
          const SizedBox(height: 16),
          PaymentOptionTile(
              id: 5,
              title: 'Stravenkovou kartou ihned',
              subTitle: '(Edenred, Upcz, Naše stravenka)',
              active: selectedOption == 5,
              onTap: () => _selectPayment(5)),
          const SizedBox(height: 16),
          PaymentOptionTile(
              id: 6,
              title: 'Až jindy',
              subTitle: '(Twisto, Skip Pay, PlatímPak)',
              active: selectedOption == 6,
              onTap: () => _selectPayment(6)),
        ],
      ],
    );
  }
}

class PaymentOptionTile extends StatelessWidget {
  final int id;
  final String title;
  final String subTitle;
  final VoidCallback onTap;
  final bool active;

  const PaymentOptionTile({
    Key? key,
    required this.id,
    required this.title,
    required this.onTap,
    required this.subTitle,
    required this.active,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: JpnCard(
        color: active ? AppColors.primaryColorLight : Colors.white,
        borderColor: active ? AppColors.primaryColor : AppColors.grey,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              JpnText(
                  text: title,
                  type: "title3",
                  textAlign: TextAlign.left,
                  color: active ? AppColors.primaryColor : AppColors.blue),
              if (subTitle.isNotEmpty)
                const SizedBox(
                  height: 5,
                ),
              if (subTitle.isNotEmpty)
                JpnText(
                  text: subTitle,
                  type: "label",
                  color: active ? AppColors.primaryColor : AppColors.grey,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
