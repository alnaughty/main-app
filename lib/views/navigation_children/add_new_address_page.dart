import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:nomnom/app/extensions/geo_point_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/custom_loader.dart';
import 'package:nomnom/app/widgets/debounced_switch.dart';
import 'package:nomnom/app/widgets/map_picker.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/models/user/user_model.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/providers/whitelist_provider.dart';
import 'package:nomnom/services/api/auth.dart';
import 'package:nomnom/services/api/location.dart';
import 'package:nomnom/services/app_service/location_permission.dart';
import 'package:nomnom/services/app_service/map_services.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/views/navigation_children/location_selector.dart';
import 'package:permission_handler/permission_handler.dart';

class AddNewAddressPage extends ConsumerStatefulWidget {
  const AddNewAddressPage({
    super.key,
    this.toUpdate,
    required this.onSubmit,
    this.createdAddress,
    this.userCurrent = false,
    this.disableDefault = false,
  });
  final UserAddress? toUpdate;
  final VoidCallback onSubmit;
  final ValueChanged<UserAddress>? createdAddress;
  final bool userCurrent;
  final bool disableDefault;
  @override
  ConsumerState<AddNewAddressPage> createState() => _AddNewAddressPageState();
}

class _AddNewAddressPageState extends ConsumerState<AddNewAddressPage>
    with ColorPalette {
  final FirebaseFirestoreSupport _firebase = FirebaseFirestoreSupport();
  final GlobalKey<FormState> _kForm = GlobalKey<FormState>();
  final NomnomLocationPermission _perm = NomnomLocationPermission.instance;
  final AuthApi _api = AuthApi();
  final LocationApi _lApi = LocationApi();

  late GeoPoint? coordinates = widget.toUpdate?.coordinates;
  // late final TextEditingController _pinned = TextEditingController()..text = widget.toUpdate?.;

  int selectedTitleID = 1;
  late String selectedTitle = widget.toUpdate?.title ?? "Home";

  Future<void> delete(bool wasDefault) async {
    final bool isGranted = await _perm.locationIsGranted;
    setState(() {
      isLoading = true;
    });
    final bool isDeleted = await _api.delete(widget.toUpdate!.id);
    if (isDeleted) {
      final List<UserAddress> prvAddresses =
          ref.read(addressChoiceProvider) ?? [];
      prvAddresses.removeWhere((e) => e.id == widget.toUpdate!.id);

      ref.read(addressChoiceProvider.notifier).update((r) => prvAddresses);
      if (prvAddresses.isNotEmpty) {
        final UserModel? currentuser = ref.watch(currentUserProvider);
        if (currentuser == null) return;
        if (prvAddresses.length == 1) {
          await _api.updateDefaultAddressint(prvAddresses.first.id);
          ref
              .read(defaultAddressIdProvider.notifier)
              .update((r) => prvAddresses.first.id);
          ref
              .read(currentLocationProvider.notifier)
              .update((r) => prvAddresses.first);
        } else {
          await _api.updateDefaultAddressint(prvAddresses.last.id);
          ref
              .read(defaultAddressIdProvider.notifier)
              .update((r) => prvAddresses.last.id);
          ref
              .read(currentLocationProvider.notifier)
              .update((r) => prvAddresses.last);
        }
      } else {
        ref.read(defaultAddressIdProvider.notifier).update((r) => null);
        ref.read(currentLocationProvider.notifier).update((r) => null);
      }
    }
    setState(() {
      isLoading = false;
    });
    Navigator.of(context).pop();
    widget.onSubmit();
  }

  UserAddress? newXAddress;
  bool setAsDefault = true;
  late UserAddress? selectedAddress = widget.toUpdate;
  Future<void> saveAndUpdate(UserAddress nAddress) async {
    setState(() {
      isLoading = true;
    });

    final f = await _lApi.getCityByName(nAddress.city);
    if (f == null) {
      setState(() {
        isLoading = false;
      });
      Fluttertoast.showToast(
        msg: "Failed to save/update address, please try again.",
        gravity: ToastGravity.CENTER,
      );
      return;
    }
    UserAddress? newAddress;
    // return;
    if (widget.toUpdate == null) {
      newAddress = await _api.saveNewAddress(
        landmark: nAddress.landmark ?? "",
        address: nAddress.addressLine,
        brgy: nAddress.barangay,
        state: nAddress.state,
        city: nAddress.city,
        country: nAddress.country,
        coordinates: nAddress.coordinates,
        title: selectedTitle,
        region: nAddress.region,
        pinned: nAddress.pinned,
        uAddress: nAddress,
      );
      if (newAddress != null) {
        final List<UserAddress> prvAddresses =
            ref.read(addressChoiceProvider) ?? [];
        prvAddresses.add(newAddress);
        ref.read(addressChoiceProvider.notifier).update((r) => prvAddresses);
        widget.onSubmit();
        if (widget.createdAddress != null) {
          widget.createdAddress!(newAddress); //
        }
        if (setAsDefault) {
          final bool updatedDefaultAddress = await _api.updateDefaultAddressint(
            newAddress.id,
          );
          if (updatedDefaultAddress) {
            ref
                .read(defaultAddressIdProvider.notifier)
                .update((r) => newAddress!.id);
            await _firebase.getActiveRiders(cityID: f.id).then((onValue) {
              ref
                  .read(currentLocationProvider.notifier)
                  .update((state) => newAddress);
              ref
                  .read(currentActiveRidersStateProvider.notifier)
                  .update((r) => onValue);
            });
            // _firebase.listenToActiveRiders(cityName: newAddress.city).listen((
            //   ondata,
            // ) {
            // ref
            //     .read(currentLocationProvider.notifier)
            //     .update((state) => newAddress);
            // ref
            //     .read(currentActiveRidersStateProvider.notifier)
            //     .update((r) => ondata);
            // });
            ref
                .read(currentUserProvider.notifier)
                .updateDefaultAddress(newAddress.id);
          }
        }
        Navigator.of(context).pop();

        return;
      }
    } else {
      newAddress = widget.toUpdate!.copyWith(
        landmark: nAddress.landmark,
        addressLine: nAddress.addressLine,
        barangay: nAddress.barangay,
        state: nAddress.state,
        city: nAddress.city,
        country: nAddress.country,
        coordinates: nAddress.coordinates,
        title: selectedTitle,
        region: nAddress.region,
        pinned: nAddress.pinned,
      );
      await _api.updateAddress(newAddress);
      final List<UserAddress> prvAddresses =
          ref.read(addressChoiceProvider) ?? [];
      prvAddresses.removeWhere((e) => e.id == widget.toUpdate!.id);
      prvAddresses.add(newAddress);

      ref.read(addressChoiceProvider.notifier).update((r) => prvAddresses);
      widget.onSubmit();
      if (widget.createdAddress != null) {
        widget.createdAddress!(newAddress); //
      }
      if (setAsDefault) {
        final bool updatedDefaultAddress = await _api.updateDefaultAddressint(
          newAddress.id,
        );
        if (updatedDefaultAddress) {
          ref
              .read(defaultAddressIdProvider.notifier)
              .update((r) => newAddress!.id);
          await _firebase.getActiveRiders(cityID: f.id).then((onValue) {
            ref
                .read(currentLocationProvider.notifier)
                .update((state) => newAddress);
            ref
                .read(currentActiveRidersStateProvider.notifier)
                .update((r) => onValue);
          });
          ref
              .read(currentUserProvider.notifier)
              .updateDefaultAddress(newAddress.id);
        }
      }
      Navigator.of(context).pop();
      return;
    }

    setState(() {
      isLoading = false;
    });

    // Navigator.of(context).pop();
    widget.onSubmit();
    // final UserModel? user = await _api.getUserDetails();
    //
    // if (user != null) {
    //   ref.read(addressChoiceProvider.notifier).update((r) => user.addresses);
    //   ref.read(currentUserProvider.notifier).update((r) => user);
    // }
  }

  bool isLoading = false;

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((s) async {
      if (widget.userCurrent) {
        //
        setAsDefault = true;
        if (await _perm.locationIsGranted) {
          setState(() {
            isLoading = true;
          });
          await _perm.onGrantedCallback(
            addressCallback: (address) async {
              final whiteList = MapServices.getWhitelist(
                LatLng(
                  address.coordinates.latitude,
                  address.coordinates.longitude,
                ),
                ref.read(whiteListStateProvider),
              );
              if (whiteList == null) {
                Fluttertoast.showToast(msg: "We do not delivery in this area");
                return;
              }
              newXAddress = address;
              selectedAddress = address;
              await _kSelector.currentState!.checkLocation(
                PickedLocation(
                  geoPoint: address.coordinates,
                  location: whiteList,
                ),
                true,
              );

              if (mounted) setState(() {});
            },
          );
        } else {
          setState(() {
            isLoading = true;
          });
          final state = await Permission.location.request();
          if (state == PermissionStatus.granted ||
              state == PermissionStatus.limited) {
            await _perm.onGrantedCallback(
              addressCallback: (address) async {
                final whiteList = MapServices.getWhitelist(
                  LatLng(
                    address.coordinates.latitude,
                    address.coordinates.longitude,
                  ),
                  ref.read(whiteListStateProvider),
                );
                if (whiteList == null) {
                  Fluttertoast.showToast(
                    msg: "We do not delivery in this area",
                  );
                  return;
                }
                newXAddress = address;
                selectedAddress = address;
                await _kSelector.currentState!.checkLocation(
                  PickedLocation(
                    geoPoint: address.coordinates,
                    location: whiteList,
                  ),
                  true,
                );
              },
            );
          }
        }
        setState(() {
          isLoading = false;
        });
      }
    });
    // TODO: implement initState
    super.initState();
  }

  final GlobalKey<LocationSelectorState> _kSelector = GlobalKey();
  @override
  Widget build(BuildContext context) {
    final UserAddress? myLocation = ref.watch(currentLocationProvider);
    final List<UserAddress> addresses = ref.watch(addressChoiceProvider) ?? [];

    final bool isDefault =
        ref.watch(defaultAddressIdProvider) == widget.toUpdate?.id;
    late final List<Map<String, dynamic>> titleChoice = [
      {
        "id": 1,
        "name": "Home",
        "value": "Home",
        "icon": ImageIcon(
          AssetImage("assets/icons/home.png"),
          color: selectedTitleID == 1 ? Colors.white : grey,
          size: 15,
        ),
      },
      {
        "id": 2,
        "name": "Work",
        "value": "Work",
        "icon": ImageIcon(
          AssetImage("assets/icons/work.png"),
          color: selectedTitleID == 2 ? Colors.white : grey,
          size: 15,
        ),
      },
      {
        "id": 3,
        "name": "Other",
        "value": "Other",
        "icon": Icon(
          Icons.add,
          color: selectedTitleID == 3 ? Colors.white : grey,
          size: 15,
        ),
      },
    ];

    final UserModel? currentUser = ref.watch(currentUserProvider);
    return PopScope(
      canPop: !isLoading,
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Stack(
          children: [
            Positioned.fill(
              child: Scaffold(
                appBar: AppBar(
                  centerTitle: true,
                  title: Hero(
                    tag: "add-address",
                    child: Text(
                      widget.toUpdate != null
                          ? "Update/Edit address"
                          : "Add new address",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  backgroundColor: Colors.white,
                ),
                body: Column(
                  children: [
                    Expanded(
                      child: Form(
                        key: _kForm,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 15,
                          ),
                          child: Column(
                            children: [
                              LocationSelector(
                                useCurrentLocation: newXAddress?.coordinates,
                                key: _kSelector,
                                toUpdate: widget.userCurrent
                                    ? newXAddress
                                    : widget.toUpdate,
                                onAddressCreated: (d) async {
                                  // await saveAndUpdate(d);
                                  setState(() {
                                    selectedAddress = d;
                                  });
                                },
                                title: selectedTitle,
                              ),
                              // if (coordinates != null) ...{
                              //   // const Gap(5),
                              //   // Text(
                              //   //   "${coordinates!.latitude}, ${coordinates!.longitude}",
                              //   //   style: TextStyle(
                              //   //       color: grey,
                              //   //       fontSize: 12,
                              //   //       fontStyle: FontStyle.italic),
                              //   // ),
                              //   const Gap(15),
                              // },
                              const Gap(20),
                              if (addresses.isNotEmpty) ...{
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Set as default address",
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    DebouncedSwitch(
                                      size: 30,
                                      valueCallback: (bool onChange) {
                                        setState(() {
                                          setAsDefault = onChange;
                                        });
                                      },
                                      initState: isDefault,
                                    ),
                                  ],
                                ),
                                const Gap(10),
                              },
                              Row(
                                children: [
                                  ...titleChoice.map(
                                    (e) => Row(
                                      children: [
                                        InkWell(
                                          onTap: () {
                                            setState(() {
                                              selectedTitleID = e['id'];
                                              selectedTitle = e['value'];
                                            });
                                          },
                                          child: Column(
                                            children: [
                                              Container(
                                                width: 50,
                                                height: 50,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color:
                                                      selectedTitleID == e['id']
                                                      ? orangePalette
                                                      : textField,
                                                ),
                                                padding: const EdgeInsets.all(
                                                  13,
                                                ),
                                                child: Center(child: e['icon']),
                                              ),
                                              const Gap(5),
                                              Text(
                                                e['name'],
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color:
                                                      selectedTitleID == e['id']
                                                      ? Colors.black
                                                      : grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if ((e['id']) < titleChoice.length) ...{
                                          const Gap(10),
                                        },
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const Gap(20),
                              SizedBox(
                                width: double.infinity,
                                child: Text(
                                  """Please note that Nom Nom Delivery Services does not use your location and trusts that you input your location as accurately as possible. This is to protect the privacy of your exact physical location from internal or external abuse. We are always committed to protect your privacy.""",
                                  textAlign: TextAlign.justify,
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            MaterialButton(
                              elevation: 0,
                              onPressed: () async {
                                FocusScope.of(context).unfocus();
                                if (_kForm.currentState!.validate()) {
                                  if (selectedAddress == null) {
                                    await Fluttertoast.showToast(
                                      msg:
                                          "Please select location from the map",
                                      gravity: ToastGravity.CENTER,
                                      toastLength: Toast.LENGTH_LONG,
                                    );
                                    return;
                                  }
                                  await saveAndUpdate(selectedAddress!);
                                  // setState(() {
                                  //   isLoading = false;
                                  // });
                                }
                              },
                              color: orangePalette,
                              height: 50,
                              child: Center(
                                child: Text(
                                  "Confirm",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                            if (widget.toUpdate != null) ...{
                              const Gap(10),
                              MaterialButton(
                                elevation: 0,
                                onPressed: () async {
                                  FocusScope.of(context).unfocus();
                                  await delete(isDefault);
                                  setState(() {
                                    isLoading = false;
                                  });
                                  // if (_kForm.currentState!.validate() &&
                                  //     selectedAddress != null) {
                                  //   await saveAndUpdate(selectedAddress!);
                                  // }
                                },
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  side: BorderSide(color: red),
                                ),
                                color: Colors.transparent,
                                height: 50,
                                child: Center(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.delete, color: red),
                                      const Gap(10),
                                      Text(
                                        "Delete Address",
                                        style: TextStyle(
                                          color: red,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            },
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (isLoading) ...{
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(.5),
                  child: Center(
                    child: CustomLoader(
                      // color: darkGrey,
                      label: "",
                    ),
                  ),
                ),
              ),
            },
          ],
        ),
      ),
    );
  }
}
