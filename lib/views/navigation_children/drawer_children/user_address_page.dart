import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/views/navigation_children/add_new_address_page.dart';

class UserAddressPage extends ConsumerStatefulWidget {
  const UserAddressPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _UserAddressPageState();
}

class _UserAddressPageState extends ConsumerState<UserAddressPage>
    with ColorPalette {
  Widget addNewAddressButton() => MaterialButton(
    onPressed: () async {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AddNewAddressPage(
            onSubmit: () async {
              final newAddresses = ref.read(addressChoiceProvider);

              if (newAddresses!.length == 1) {
                // final UserAddress? selectedLocation =
                ref
                    .read(currentLocationProvider.notifier)
                    .update((r) => newAddresses.first);
              }
              // ref.read(addressChoiceProvider.notifier).state = newAddresses;
              setState(() {});
            },
          ),
        ),
      );
    },
    height: 50,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
      side: BorderSide(color: orangePalette, width: 1.5),
    ),
    child: Center(
      child: Hero(
        tag: "add-address",
        child: Text(
          "Add new address",
          style: TextStyle(
            fontFamily: "Poppins",
            color: orangePalette,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ),
  );

  Widget addAndNote() => Column(
    children: [
      Text(
        """Please note that Nom Nom Delivery Services does not use your location and trusts that you input your location as accurately as possible. This is to protect the privacy of your exact physical location from internal or external abuse. We are always committed to protect your privacy.""",
        style: TextStyle(fontSize: 12, color: grey),
        textAlign: TextAlign.justify,
      ),
      const Gap(20),
      addNewAddressButton(),
    ],
  );
  final GlobalKey _kContainer = GlobalKey();
  double appBarHeight = 0.0;
  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      appbarSize();
    });
    // TODO: implement initState
    super.initState();
  }

  appbarSize() async {
    final renderBox =
        _kContainer.currentContext?.findRenderObject() as RenderBox?;
    print("APPBAR SIZE");
    print(renderBox?.size);
    setState(() {
      appBarHeight = renderBox?.size.height ?? 0;
    });
  }

  titlerAndSubtitler(String title, String subtitle) => Column(
    spacing: 0,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title.isEmpty ? "N/A" : title.capitalizeWords(),
        style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      ),
      Text(subtitle, style: TextStyle(fontSize: 12, color: grey)),
    ],
  );
  addressBuilder(
    int index,
    UserAddress address, [
    bool isDefault = false,
  ]) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 15,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Address $index",
            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          ),
          if (isDefault) ...{
            Text(
              "Default",
              style: TextStyle(
                fontSize: 12,
                color: ColorPalette.orange,
                fontWeight: FontWeight.w500,
              ),
            ),
          },
        ],
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 5,
          children: [
            if (address.landmark != null && address.landmark!.isNotEmpty) ...{
              titlerAndSubtitler(address.landmark ?? "", "Landmark"),
            },
            titlerAndSubtitler(address.addressLine, "Address Line"),
            titlerAndSubtitler(address.barangay, "Barangay"),
            titlerAndSubtitler(address.city, "City"),
          ],
        ),
      ),
      const Gap(10),
      GestureDetector(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddNewAddressPage(
                toUpdate: address,
                onSubmit: () {
                  setState(() {});
                },
              ),
            ),
          );
          print("EDIT ADDRESS");
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Text("Edit", style: TextStyle(color: orangePalette)),
        ),
      ),
      // TextButton(
      //   style:
      //       ButtonStyle(padding: WidgetStatePropertyAll(EdgeInsets.all(0))),
      //   onPressed: () {},
      //   child: Text("Edit"),
      // ),
    ],
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    print("Page rebuilt when returning!");
    // setState(() {}); // Forces rebuild
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final currentUser = ref.watch(currentUserProvider);
    final List<UserAddress> addresses = ref.watch(addressChoiceProvider) ?? [];
    addresses.sort((a, b) => b.id.compareTo(a.id));
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(0),
              child: Column(
                children: [
                  Container(
                    key: _kContainer,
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
                                iconTheme: IconThemeData(color: Colors.white),
                                elevation: 0,
                                backgroundColor: Colors.transparent,
                                centerTitle: true,
                                title: Text(
                                  "Address",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.all(addresses.isEmpty ? 0 : 20.0),
                    child: Column(
                      spacing: 10,
                      children: [
                        if (addresses.isEmpty) ...{
                          Container(
                            padding: const EdgeInsets.all(20),
                            width: double.infinity,
                            height: size.height - appBarHeight,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Image.asset(
                                  "assets/images/rider.png",
                                  height: 150,
                                ),
                                const Gap(10),
                                Text(
                                  "No addresses found, make sure you saved an address",
                                  textAlign: TextAlign.center,
                                ),
                                const Gap(30),
                                addAndNote(),
                              ],
                            ),
                          ),
                        } else ...{
                          ...addresses.map(
                            (e) => addressBuilder(
                              addresses.indexOf(e) + 1,
                              e,
                              currentUser!.defaultAddress == e.id,
                            ),
                          ),
                        },
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (addresses.isNotEmpty) ...{
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: addAndNote(),
              ),
            ),
          },
        ],
      ),
    );
  }
}
