import 'package:flutter/material.dart';
import 'package:nomnom/models/cart/checkout_data.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/for_a_friend_page.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/place_order_page.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key, required this.data});
  final CheckoutData data;
  // final ValueChanged<UserAddress> onAddressChanged;
  @override
  State<CheckoutPage> createState() => CheckoutPageState();
}

class CheckoutPageState extends State<CheckoutPage> {
  // final GlobalKey<PlaceOrderPageState> _k = GlobalKey<PlaceOrderPageState>();
  // void update(CheckoutData n) {
  //   if (_k.currentState != null) {
  //     _k.currentState!.updateCheckoutData(n);
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    if (widget.data.isForFriend) {
      return PlaceOrderForFriendPage(data: widget.data);
    } else {
      return PlaceOrderPage(
        // key: _k,
        data: widget.data,
      );
    }
    // return Padding(
    //   padding: const EdgeInsets.all(20),
    //   child: Column(
    //     children: [],
    //   ),
    // );
  }
}
