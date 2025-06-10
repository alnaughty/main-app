import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page.dart';

class CartButton extends StatelessWidget with ColorPalette {
  CartButton(
      {super.key,
      this.isFilled = false,
      this.badgeColor,
      this.mainColor = Colors.white,
      this.textColor = const Color(0xffFF9E1B)});
  final Color mainColor;
  final bool isFilled;
  final Color textColor;
  final Color? badgeColor;

  late final TextStyle _style = TextStyle(
      fontWeight: FontWeight.bold, color: textColor, fontSize: 10, height: 1);
  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (_, ref, child) {
      final currentUser = ref.watch(currentUserProvider);
      final cart = ref.watch(currentUserCartProvider);
      final int itemCount = cart
          .map((e) => e.items.length) // Get the count of items in each cart
          .fold(0, (sum, count) => sum + count);
      if (isFilled) {
        return IconButton(
          onPressed: () async {
            if (currentUser == null) {
              context.push('/main-login-page');
              return;
            }
            await Navigator.push(
                context, MaterialPageRoute(builder: (_) => CartPage()));
          },
          // style: ButtonStyle(
          //     backgroundColor:
          //         WidgetStatePropertyAll(orangePalette.withOpacity(1))),
          icon: Badge.count(
            count: itemCount,
            // offset: Offset(1, 8),
            backgroundColor: Colors.white,
            textStyle: _style,
            textColor: orangePalette,
            child: Image.asset(
              "assets/icons/new_bag.png",
              width: 25,
            ),
          ),
        );
      }
      return IconButton(
          onPressed: () async {
            if (currentUser == null) {
              context.push('/main-login-page');
              return;
            }
            await Navigator.push(
                context, MaterialPageRoute(builder: (_) => CartPage()));
          },
          icon: Badge.count(
            backgroundColor: badgeColor ?? mainColor,
            count: itemCount,
            textColor: textColor,
            textStyle: _style,
            child: ImageIcon(
              AssetImage("assets/icons/bag.png"),
              color: mainColor,
            ),
          ));
    });
  }
}
