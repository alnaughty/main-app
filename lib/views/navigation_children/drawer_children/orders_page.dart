import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/login_button.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/views/navigation_children/drawer_children/order_listing.dart';

class OrdersPage extends ConsumerStatefulWidget {
  const OrdersPage({super.key, this.returnable = true, this.changeNav});
  final bool returnable;
  final ValueChanged<int>? changeNav;
  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _OrdersPageState();
}

class _OrdersPageState extends ConsumerState<OrdersPage> with ColorPalette {
  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      backgroundColor: subScaffoldColor,
      body: user == null
          ? Column(
              children: [
                Container(
                  color: orangePalette,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Image.asset(
                          "assets/images/vector_background.png",
                          fit: BoxFit.cover,
                          color: Colors.white.withOpacity(.5),
                        ),
                      ),
                      Column(
                        children: [
                          PreferredSize(
                            preferredSize: Size.fromHeight(56),
                            child: AppBar(
                              automaticallyImplyLeading: widget.returnable,
                              iconTheme: IconThemeData(color: Colors.white),
                              elevation: 0,
                              backgroundColor: Colors.transparent,
                              centerTitle: true,
                              title: Text(
                                "My Orders",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          )
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: LoginButton(),
                  ),
                )
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  color: orangePalette,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Image.asset(
                          "assets/images/vector_background.png",
                          fit: BoxFit.cover,
                          color: Colors.white.withOpacity(.5),
                        ),
                      ),
                      Column(
                        children: [
                          PreferredSize(
                            preferredSize: Size.fromHeight(56),
                            child: AppBar(
                              automaticallyImplyLeading: widget.returnable,
                              iconTheme: IconThemeData(color: Colors.white),
                              elevation: 0,
                              backgroundColor: Colors.transparent,
                              centerTitle: true,
                              title: Text(
                                "My Orders",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          )
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: OrderListingPage(
                    returnable: widget.returnable,
                    changeNav: widget.changeNav,
                  ),
                ),
              ],
            ),
    );
  }
}
