import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/models/user/user_model.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/api/app.dart';
import 'package:nomnom/services/api/location.dart';
import 'package:nomnom/services/app_service/location_permission.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/views/map_page.dart';
import 'package:nomnom/views/navigation_children/add_new_address_page.dart';

class ShowAddresses extends ConsumerStatefulWidget {
  const ShowAddresses({super.key, this.onSelect, this.isAutoUpdate = true});
  final ValueChanged<UserAddress>? onSelect;
  final bool isAutoUpdate;

  // final ValueChanged<UserAddress>? newlyCreatedValue;
  @override
  ConsumerState<ShowAddresses> createState() => _ShowAddressesState();
}

class _ShowAddressesState extends ConsumerState<ShowAddresses>
    with ColorPalette {
  static final FirebaseFirestoreSupport _firebase = FirebaseFirestoreSupport();
  static final AppApi _appApi = AppApi();
  final LocationApi _api = LocationApi();
  late final NomnomLocationPermission _locationPermission =
      NomnomLocationPermission.instance;
  // Container(
  //                           decoration: BoxDecoration(
  //                               borderRadius: BorderRadius.circular(10),
  //                               border: Border.all(
  //                                   width: 1.5,
  //                                   color: myLocation?.id == address.id
  //                                       ? orangePalette
  //                                       : Colors.transparent),
  //                               color: myLocation?.id == address.id
  //                                   ? orangePalette.withOpacity(.3)
  //                                   : Colors.transparent),
  //                           padding: const EdgeInsets.symmetric(
  //                               vertical: 20, horizontal: 20),
  //                           child: Row(
  //                             children: [
  //                               // CustomRadioButton(
  //                               //   currentState: myLocation?.id == address.id,
  //                               //   callback: (state) {
  //                               //     if (state) {
  //                               //       ref
  //                               //           .read(
  //                               //               currentLocationProvider.notifier)
  //                               //           .update((r) => address);
  //                               //       if (widget.onSelect != null) {
  //                               //         ref.invalidate(currentActiveRiders);
  //                               //         widget.onSelect!(address);
  //                               //       }
  //                               //     } else {
  //                               //       ref
  //                               //           .read(
  //                               //               currentLocationProvider.notifier)
  //                               //           .update((r) => myLocation);
  //                               //       if (widget.onSelect != null) {
  //                               //         ref.invalidate(currentActiveRiders);
  //                               //         widget.onSelect!(myLocation!);
  //                               //       }
  //                               //     }
  //                               //
  //                               //     // selectedLocation = address;
  //                               //     Navigator.of(context).pop();
  //                               //   },
  //                               //   label: "",
  //                               // ),
  //                               // const Gap(10),
  //                               // Column(
  //                               //   mainAxisAlignment: MainAxisAlignment.start,
  //                               //   crossAxisAlignment: CrossAxisAlignment.start,
  //                               //   children: [
  //                               //     Row(
  //                               //       mainAxisAlignment:
  //                               //           MainAxisAlignment.spaceBetween,
  //                               //       children: [
  //                               //         Text(
  //                               //           address.title.capitalize(),
  //                               //           style: TextStyle(
  //                               //             fontSize: 14,
  //                               //             fontWeight: FontWeight.w500,
  //                               //           ),
  //                               //         ),
  //                               //         const Gap(10),
  //                               //         GestureDetector(
  //                               //           onTap: () async {
  //                               //             await Navigator.of(context).push(
  //                               //               MaterialPageRoute(
  //                               //                 builder: (_) =>
  //                               //                     AddNewAddressPage(
  //                               //                   onSubmit: () {
  //                               //                     setState(() {});
  //                               //                   },
  //                               //                   toUpdate: address,
  //                               //                   createdAddress:
  //                               //                       widget.newlyCreatedValue,
  //                               //                 ),
  //                               //               ),
  //                               //             );
  //                               //           },
  //                               //           child: Text(
  //                               //             "Edit",
  //                               //             style: TextStyle(
  //                               //               fontSize: 12,
  //                               //               color: ColorPalette.sgrey,
  //                               //             ),
  //                               //           ),
  //                               //         ),
  //                               //         // TextButton(
  //                               //         //   onPressed: () async {
  //                               //         // await Navigator.of(context).push(
  //                               //         //   MaterialPageRoute(
  //                               //         //     builder: (_) =>
  //                               //         //         AddNewAddressPage(
  //                               //         //       onSubmit: () {
  //                               //         //         setState(() {});
  //                               //         //       },
  //                               //         //       toUpdate: address,
  //                               //         //       createdAddress:
  //                               //         //           widget.newlyCreatedValue,
  //                               //         //     ),
  //                               //         //   ),
  //                               //         // );
  //                               //         //   },
  //                               //         //   style: ButtonStyle(
  //                               //         //       foregroundColor:
  //                               //         //           WidgetStatePropertyAll(
  //                               //         //     ColorPalette.sgrey,
  //                               //         //   )),
  //                               //         //   child: Text(
  //                               //         //     "Edit",
  //                               //         // style: TextStyle(
  //                               //         //   fontSize: 12,
  //                               //         // ),
  //                               //         //   ),
  //                               //         // )
  //                               //       ],
  //                               //     ),
  //                               //     Text(
  //                               //       "${address.addressLine}, ${address.barangay}, ${address.city}"
  //                               //           .capitalizeWords(),
  //                               //       maxLines: 2,
  //                               //       style: TextStyle(
  //                               //         color: Colors.black,
  //                               //         fontSize: 12,
  //                               //       ),
  //                               //     )
  //                               //   ],
  //                               // ),
  //                             ],
  //                           ),
  //                         )
  Widget addressDisplayer(UserAddress address, [bool enabled = false]) => Row(
    children: [
      if (enabled) ...{
        Container(
          width: 20,
          height: 20,
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: orangePalette, width: 3),
          ),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: orangePalette,
            ),
          ),
        ),
      } else ...{
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: grey, width: 3),
          ),
        ),
      },
      const Gap(10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              address.title,
              style: TextStyle(
                fontSize: 14,
                height: 1,
                color: ColorPalette.orange,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              address.stringify(),
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            Text(
              address.city,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: ColorPalette.sgrey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      const Gap(10),
      GestureDetector(
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => AddNewAddressPage(
                onSubmit: () {
                  setState(() {});
                },
                toUpdate: address,
                createdAddress: widget.onSelect,
              ),
            ),
          );
        },
        child: Text(
          "Edit",
          style: TextStyle(fontSize: 12, color: ColorPalette.sgrey),
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final UserAddress? myLocation = ref.watch(currentLocationProvider);
    final UserModel? currentUser = ref.watch(currentUserProvider);
    if (currentUser == null) return Container();

    List<UserAddress> addresses;
    if (!widget.isAutoUpdate) {
      addresses = (ref.watch(addressChoiceProvider) ?? [])
          .where(
            (e) => e.cityID == myLocation?.cityID && e.id != myLocation?.id,
          )
          .toList();
    } else {
      addresses = (ref.watch(addressChoiceProvider) ?? [])
          .where((e) => e.id != myLocation?.id)
          .toList();
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      width: double.infinity,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 60,
                  height: 5,
                  decoration: BoxDecoration(
                    color: textField,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const Gap(15),
              Text(
                "Choose your delivery address to show nearby stores",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              if (widget.isAutoUpdate) ...{
                MaterialButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AddNewAddressPage(
                          disableDefault: true,
                          userCurrent: true,
                          onSubmit: () {},
                          createdAddress: (address) {
                            ref
                                .read(defaultAddressIdProvider.notifier)
                                .update((r) => address.id);
                            ref
                                .read(currentLocationProvider.notifier)
                                .update((state) => address);
                            _firebase
                                .getActiveRiders(
                                  cityName: address.city,
                                  cityID: address.cityID,
                                )
                                .then((v) {
                                  ref
                                      .read(
                                        currentActiveRidersStateProvider
                                            .notifier,
                                      )
                                      .update((r) => v);
                                });
                            ref
                                .read(currentUserProvider.notifier)
                                .updateDefaultAddress(address.id);
                            Navigator.of(context).pop();
                          },
                        ),
                      ),
                    );
                    // if (snapshot.data!) {

                    // } else {
                    //   openAppSettings();
                    // }
                  },
                  child: Row(
                    children: [
                      ImageIcon(
                        AssetImage("assets/icons/navigation.png"),
                        color: Colors.black,
                        size: 15,
                      ),
                      const Gap(10),
                      Text(
                        "Use my current location",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                MaterialButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AddNewAddressPage(
                          disableDefault: true,
                          onSubmit: () {},
                          createdAddress: (address) {
                            ref
                                .read(defaultAddressIdProvider.notifier)
                                .update((r) => address.id);
                            ref
                                .read(currentLocationProvider.notifier)
                                .update((state) => address);
                            _firebase
                                .getActiveRiders(
                                  cityName: address.city,
                                  cityID: address.cityID,
                                )
                                .then((v) {
                                  ref
                                      .read(
                                        currentActiveRidersStateProvider
                                            .notifier,
                                      )
                                      .update((r) => v);
                                });
                            // _firebase
                            //     .listenToActiveRiders(cityName: address.city)
                            //     .listen((ondata) {

                            // });
                            ref
                                .read(currentUserProvider.notifier)
                                .updateDefaultAddress(address.id);
                            Navigator.of(context).pop();
                          },
                        ),
                      ),
                    );
                    // if (snapshot.data!) {

                    // } else {
                    //   openAppSettings();
                    // }
                  },
                  child: Row(
                    children: [
                      Icon(Icons.add, color: Colors.black, size: 20),
                      const Gap(10),
                      Text(
                        "Add new address",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              },
              if (myLocation != null) ...{
                const Gap(15),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: ColorPalette.orange.hasOpacity(.1),
                  ),
                  child: Column(
                    children: [
                      UserAddressMapPage(address: myLocation),
                      const Gap(10),
                      addressDisplayer(myLocation, true),
                      // Cus
                    ],
                  ),
                ),
                const Gap(10),
              },
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 5,
                children: addresses
                    .map(
                      (address) => GestureDetector(
                        onTap: () {
                          ref
                              .read(currentLocationProvider.notifier)
                              .update((r) => address);
                          if (widget.onSelect != null) {
                            ref.invalidate(currentActiveRiders);
                            widget.onSelect!(address);
                            // ref.read(currentCityProvider.nmt)
                          }
                          Navigator.of(context).pop();
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: addressDisplayer(address),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
    // return Container(

    //   child: SafeArea(
    //     top: false,
    //     child: SingleChildScrollView(
    //       child: Column(
    //         crossAxisAlignment: CrossAxisAlignment.start,
    //         children: [

    //           if (widget.newlyCreatedValue == null) ...{
    //             const Gap(20),
    //             ListTile(
    //               onTap: () async {
    //                 final bool isGranted =
    //                     await _locationPermission.locationIsGranted;
    //                 if (!isGranted) {
    //                   Navigator.of(context).pop();
    //                   openAppSettings();
    //                   return;
    //                 }
    //                 if (myLocation == null) {
    //                   final LocationPermission permission =
    //                       await Geolocator.checkPermission();
    //                   if (permission == LocationPermission.always ||
    //                       permission == LocationPermission.whileInUse) {
    //                     await Geolocator.getCurrentPosition().then(
    //                       (v) async {
    //                         final List<GeoAddress> address =
    //                             await Geocoder.google()
    //                                 .findAddressesFromGeoPoint(v.toGeoPoint());
    //                         if (address.isNotEmpty) {
    //                           await _api
    //                               .getCityByName(address.first.locality ?? "")
    //                               .then((city) async {
    //                             if (city == null) return;
    //                             final myadd = CurrentAddress(
    //                               addressLine: address.first.thoroughfare ?? "",
    //                               city: address.first.locality ?? "",
    //                               coordinates: v.toGeoPoint(),
    //                               locality: address.first.subLocality ?? "",
    //                               countryCode: address.first.countryCode ?? "",
    //                               country: address.first.countryName ?? "",
    //                               barangay: address.first.subLocality ?? "",
    //                               region: address.first.adminArea ?? "",
    //                               state: address.first.subAdminArea ?? "",
    //                               pinned: address.first.addressLine ?? "",
    //                             ).toUserAddress(cityID: city.id);
    //                             ref
    //                                 .read(currentLocationProvider.notifier)
    //                                 .update(
    //                                   (state) => myadd,
    //                                 );
    //                             ref
    //                                 .read(defaultAddressIdProvider.notifier)
    //                                 .update(
    //                                   (state) => myadd.cityID,
    //                                 );
    //                             _firebase
    //                                 .listenToActiveRiders(cityName: myadd.city)
    //                                 .listen((ondata) {
    //
    //                               ref
    //                                   .read(currentActiveRidersStateProvider
    //                                       .notifier)
    //                                   .update((r) => ondata);
    //                             });
    //                             ref.invalidate(
    //                                 navigationRestaurantFutureProvider);

    //                             final user = ref.read(currentUserProvider);
    //                             if (user == null) return;
    //                             ref.invalidate(currentActiveRiders);
    //                             await _appApi
    //                                 .areaSettings(
    //                                     city: address.first.locality ?? "")
    //                                 .then(
    //                               (v) {
    //                                 ref
    //                                     .read(areaSettingsProvider.notifier)
    //                                     .update((r) => v);
    //                               },
    //                             );
    //                           });

    //                           // if (onCity != null) {
    //                           //   onCity(myadd.city);
    //                           // }
    //                         }
    //                       },
    //                     );
    //                   }
    //                 }
    //                 ref
    //                     .read(currentLocationProvider.notifier)
    //                     .update((r) => myLocation);
    //                 if (widget.onSelect != null) {
    //                   widget.onSelect!(myLocation!);
    //                   ref.invalidate(currentActiveRiders);
    //                 }
    //                 Navigator.of(context).pop();
    //               },
    // leading: ImageIcon(
    //   AssetImage("assets/icons/navigation.png"),
    //   color: orangePalette,
    // ),
    // title: Text(
    //   "Use my current location",
    //   style: TextStyle(
    //     fontSize: 14,
    //     fontWeight: FontWeight.w500,
    //   ),
    // ),
    //               subtitle: Text(
    //                 myLocation?.city ?? "Enable location Permission",
    //                 style: TextStyle(
    //                   color: Colors.black,
    //                   fontSize: 12,
    //                 ),
    //               ),
    //             ),
    //           },
    //           if (addresses == null) ...{
    //             SizedBox(
    //               height: 56,
    //               width: double.infinity,
    //               child: CustomLoader(
    //                 color: darkGrey,
    //                 label: "Loading addresses",
    //               ),
    //             )
    //           } else ...{
    //             if (addresses.isEmpty) ...{
    //               SizedBox(
    //                   height: 56,
    //                   width: double.infinity,
    //                   child: Row(
    //                     mainAxisAlignment: MainAxisAlignment.center,
    //                     children: [
    //                       Image.asset(
    //                         "assets/images/rider.png",
    //                         height: 40,
    //                       ),
    //                       const Gap(10),
    //                       Text(
    //                         "No saved address found",
    //                         style: TextStyle(
    //                             fontSize: 12, fontWeight: FontWeight.w500),
    //                       )
    //                     ],
    //                   ))
    //             } else ...{
    //               ListView.separated(
    //                 shrinkWrap: true,
    //                 physics: const NeverScrollableScrollPhysics(),
    //                 itemBuilder: (_, i) {
    //                   final UserAddress address = addresses[i];
    //                   return GestureDetector(
    //                     onTap: () {
    // ref
    //     .read(currentLocationProvider.notifier)
    //     .update((r) => address);
    // if (widget.onSelect != null) {
    //   ref.invalidate(currentActiveRiders);
    //   widget.onSelect!(address);
    //   // ref.read(currentCityProvider.nmt)
    // }
    // Navigator.of(context).pop();
    //                     },
    //                     child: Container(
    //                       decoration: BoxDecoration(
    //                           borderRadius: BorderRadius.circular(10),
    //                           border: Border.all(
    //                               width: 1.5,
    //                               color: myLocation?.id == address.id
    //                                   ? orangePalette
    //                                   : Colors.transparent),
    //                           color: myLocation?.id == address.id
    //                               ? orangePalette.withOpacity(.3)
    //                               : Colors.transparent),
    //                       padding: const EdgeInsets.symmetric(
    //                           vertical: 20, horizontal: 20),
    //                       child: Row(
    //                         children: [
    //                           CustomRadioButton(
    //                             currentState: myLocation?.id == address.id,
    //                             callback: (state) {
    //                               if (state) {
    //                                 ref
    //                                     .read(currentLocationProvider.notifier)
    //                                     .update((r) => address);
    //                                 if (widget.onSelect != null) {
    //                                   ref.invalidate(currentActiveRiders);
    //                                   widget.onSelect!(address);
    //                                 }
    //                               } else {
    //                                 ref
    //                                     .read(currentLocationProvider.notifier)
    //                                     .update((r) => myLocation);
    //                                 if (widget.onSelect != null) {
    //                                   ref.invalidate(currentActiveRiders);
    //                                   widget.onSelect!(myLocation!);
    //                                 }
    //                               }
    //
    //                               // selectedLocation = address;
    //                               Navigator.of(context).pop();
    //                             },
    //                             label: "",
    //                           ),
    //                           const Gap(10),
    //                           Expanded(
    //                             child: Column(
    //                               mainAxisAlignment: MainAxisAlignment.start,
    //                               crossAxisAlignment: CrossAxisAlignment.start,
    //                               children: [
    //                                 Row(
    //                                   children: [
    //                                     Expanded(
    //                                       child: Text(
    //                                         address.title.capitalize(),
    //                                         style: TextStyle(
    //                                           fontSize: 14,
    //                                           fontWeight: FontWeight.w500,
    //                                         ),
    //                                       ),
    //                                     ),
    // const Gap(10),
    // GestureDetector(
    //   onTap: () async {
    //     await Navigator.of(context).push(
    //       MaterialPageRoute(
    //         builder: (_) =>
    //             AddNewAddressPage(
    //           onSubmit: () {
    //             setState(() {});
    //           },
    //           toUpdate: address,
    //           createdAddress:
    //               widget.newlyCreatedValue,
    //         ),
    //       ),
    //     );
    //   },
    //   child: Text(
    //     "Edit",
    //     style: TextStyle(
    //       fontSize: 12,
    //       color: ColorPalette.sgrey,
    //     ),
    //   ),
    // ),
    //                                     // TextButton(
    //                                     //   onPressed: () async {
    //                                     // await Navigator.of(context).push(
    //                                     //   MaterialPageRoute(
    //                                     //     builder: (_) =>
    //                                     //         AddNewAddressPage(
    //                                     //       onSubmit: () {
    //                                     //         setState(() {});
    //                                     //       },
    //                                     //       toUpdate: address,
    //                                     //       createdAddress:
    //                                     //           widget.newlyCreatedValue,
    //                                     //     ),
    //                                     //   ),
    //                                     // );
    //                                     //   },
    //                                     //   style: ButtonStyle(
    //                                     //       foregroundColor:
    //                                     //           WidgetStatePropertyAll(
    //                                     //     ColorPalette.sgrey,
    //                                     //   )),
    //                                     //   child: Text(
    //                                     //     "Edit",
    //                                     // style: TextStyle(
    //                                     //   fontSize: 12,
    //                                     // ),
    //                                     //   ),
    //                                     // )
    //                                   ],
    //                                 ),
    //                                 Text(
    //                                   "${address.addressLine}, ${address.barangay}, ${address.city}"
    //                                       .capitalizeWords(),
    //                                   maxLines: 2,
    //                                   style: TextStyle(
    //                                     color: Colors.black,
    //                                     fontSize: 12,
    //                                   ),
    //                                 )
    //                               ],
    //                             ),
    //                           ),
    //                         ],
    //                       ),
    //                     ),
    //                   );
    //                 },
    //                 separatorBuilder: (_, i) => Container(
    //                   width: double.infinity,
    //                   height: 1,
    //                   color: Colors.black12,
    //                 ),
    //                 itemCount: addresses.length,
    //               ),
    //             },
    //             const Gap(10),
    //             MaterialButton(
    //               onPressed: () async {
    //                 await Navigator.of(context).push(
    //                   MaterialPageRoute(
    //                     builder: (_) => AddNewAddressPage(
    //                       onSubmit: () {
    //                         setState(() {});
    //                       },
    //                       createdAddress: widget.newlyCreatedValue,
    //                     ),
    //                   ),
    //                 );
    //               },
    //               height: 50,
    //               shape: RoundedRectangleBorder(
    //                 borderRadius: BorderRadius.circular(6),
    //                 side: BorderSide(color: orangePalette, width: 1.5),
    //               ),
    //               child: Center(
    //                 child: Hero(
    //                   tag: "add-address",
    //                   child: Text(
    //                     "Add new address",
    //                     style: TextStyle(
    //                         fontFamily: "Poppins",
    //                         color: orangePalette,
    //                         fontSize: 14,
    //                         fontWeight: FontWeight.w500),
    //                   ),
    //                 ),
    //               ),
    //             )
    //           },
    //         ],
    //       ),
    //     ),
    //   ),
    // );
  }
}
