import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/map_picker.dart';
import 'package:nomnom/models/geocoder/geoaddress.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/services/api/location.dart';
import 'package:nomnom/services/geocoder_services/geocoder.dart';
import 'package:nomnom/views/navigation_children/drawer_display.dart';

class LocationSelector extends ConsumerStatefulWidget {
  const LocationSelector({
    super.key,
    required this.onAddressCreated,
    this.showDetails = true,
    required this.toUpdate,
    this.useCurrentLocation,
    this.cityIDValidator,
    required this.title,
  });
  final ValueChanged<UserAddress> onAddressCreated;
  final UserAddress? toUpdate;
  final bool showDetails;
  final GeoPoint? useCurrentLocation;
  final String title;
  final int? cityIDValidator;
  @override
  ConsumerState<LocationSelector> createState() => LocationSelectorState();
}

class LocationSelectorState extends ConsumerState<LocationSelector> {
  final LocationApi _api = LocationApi();
  late TextEditingController _address;
  late TextEditingController _city;
  late TextEditingController _state;
  late TextEditingController _country;
  late TextEditingController _region;
  late TextEditingController _pinned;
  late TextEditingController _landmark;
  late GeoPoint? coordinates = widget.toUpdate?.coordinates;
  late bool editableField = widget.toUpdate != null;
  List<CityBrgyLocationModel> brgys = [];
  CityBrgyLocationModel? selectedBrgy;
  Future<void> getCityID(String city) async {
    final CityLocationModel? res = await _api.getCityByName(city);

    if (res != null) {
      if (widget.cityIDValidator != null) {
        if (widget.cityIDValidator != res.id) {
          current = null;
          setState(() {
            selectedCity = null;
            selectedBrgy = null;
            // _address.text = first.addressLine ?? "";
            // _brgy.text = first.subLocality ?? "";
            // _city.text = first.locality ?? "";
            _country.text = "";
            _city.text = "";
            _state.text = "";
            _region.text = '';
            _pinned.text = "";
            editableField = true;
            removeState = _state.text.isEmpty;
            coordinates = null;
          });
          await showGeneralDialog(
            context: context,
            barrierColor: Colors.black12,
            transitionBuilder: (context, a1, a2, child) => FadeTransition(
              opacity: a1,
              child: ScaleTransition(scale: a1, child: child),
            ),
            barrierDismissible: true,
            barrierLabel: "",
            transitionDuration: 300.ms,
            pageBuilder: (context, a1, a2) => AlertDialog.adaptive(
              backgroundColor: Colors.white,
              title: Text("Address Mismatch!"),
              contentTextStyle: TextStyle(
                fontFamily: "Poppins",
                color: Colors.black,
                fontWeight: FontWeight.w500,
              ),
              content: Text(
                "Merchant and your selected address are in different cities. Kindly update your selected address and make sure it matches with merchant's city.",
              ),
              actions: [
                AdaptiveDialogButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: Text("OK"),
                ),
              ],
            ),
          );
          return;
        }
      }
      selectedCity = res;
      brgys = await _api.getBrgys(res.id);
      //
      setState(() {});
    }
  }

  CityLocationModel? selectedCity;
  bool removeState = false;
  late UserAddress? current = widget.toUpdate;
  Future<void> checkLocation(
    PickedLocation model, [
    bool useNew = false,
  ]) async {
    coordinates = model.geoPoint;
    final List<GeoAddress> addresses = await Geocoder.google()
        .findAddressesFromGeoPoint(model.geoPoint);

    final GeoAddress first = addresses.first;
    setState(() {
      // _address.text = first.addressLine ?? "";
      // _brgy.text = first.subLocality ?? "";
      _city.text = first.locality ?? "";
      _country.text = first.countryName ?? "";
      _state.text = first.subAdminArea ?? "";
      _region.text = first.adminArea ?? '';
      _pinned.text = first.addressLine ?? "";
      editableField = true;
      removeState = _state.text.isEmpty;
    });
    if (selectedCity?.name.toLowerCase() != _city.text.toLowerCase()) {
      selectedBrgy = null;
      setState(() {});

      await getCityID(first.locality ?? "");
    }
    selectedBrgy = brgys.where((e) => e.id == model.location?.id).firstOrNull;
    if (useNew) {
      current = UserAddress(
        addressLine: _address.text,
        stateID: selectedCity?.stateID ?? -1,
        cityID: selectedCity?.id ?? -1,
        brgyID: selectedBrgy?.id ?? -1,
        city: _city.text,
        coordinates: model.geoPoint,
        locality: "",
        countryCode: "PH",
        id: -1,
        title: widget.title,
        country: _country.text,
        barangay: selectedBrgy?.name ?? "",
        region: _region.text,
        state: _state.text,
        pinned: _pinned.text,
      );
      setState(() {});
    }
    _city.text = selectedCity?.name ?? first.locality ?? "";
    buildAddress(model.geoPoint, first.countryCode ?? "PH", useNew);
    // await getCityID(_city.text);
  }

  buildAddress(GeoPoint point, String countryCode, [bool useNew = false]) {
    setState(() {
      if (widget.toUpdate == null || useNew) {
        current = UserAddress(
          addressLine: _address.text,
          stateID: selectedCity?.stateID ?? -1,
          cityID: selectedCity?.id ?? -1,
          brgyID: selectedBrgy?.id ?? -1,
          city: _city.text,
          coordinates: point,
          locality: "",
          countryCode: countryCode,
          id: -1,
          title: widget.title,
          country: _country.text,
          barangay: selectedBrgy?.name ?? "",
          region: _region.text,
          state: _state.text,
          pinned: _pinned.text,
        );
      } else {
        current = current!.copyWith(
          stateID: selectedCity?.stateID ?? -1,
          cityID: selectedCity?.id ?? -1,
          brgyID: selectedBrgy?.id ?? -1,
          city: _city.text,
          coordinates: point,
          locality: "",
          countryCode: countryCode,
          title: widget.title,
          country: _country.text,
          barangay: selectedBrgy?.name ?? "",
          region: _region.text,
          state: _state.text,
          pinned: _pinned.text,
        );
      }
    });
    if (selectedBrgy != null) {
      widget.onAddressCreated(current!);
    }
  }

  @override
  void initState() {
    _address = TextEditingController()
      ..text = widget.toUpdate?.addressLine ?? "";
    _city = TextEditingController()..text = widget.toUpdate?.city ?? "";
    // _brgy = TextEditingController()..text = widget.toUpdate?.barangay ?? "";
    _state = TextEditingController()..text = widget.toUpdate?.state ?? "";
    _country = TextEditingController()..text = widget.toUpdate?.country ?? "";
    _region = TextEditingController()..text = widget.toUpdate?.region ?? "";
    _pinned = TextEditingController()..text = widget.toUpdate?.pinned ?? "";
    _landmark = TextEditingController()..text = widget.toUpdate?.landmark ?? "";
    // TODO: implement initState
    WidgetsBinding.instance.addPostFrameCallback((s) async {
      if (widget.toUpdate != null) {
        await getCityID(widget.toUpdate!.city);

        selectedBrgy = brgys
            .where(
              (e) =>
                  e.name.toLowerCase() ==
                  widget.toUpdate!.barangay.toLowerCase(),
            )
            .firstOrNull;
        setState(() {});
      }
    });
    super.initState();
  }

  @override
  void dispose() {
    _address.dispose();
    _city.dispose();
    // _brgy.dispose();
    _state.dispose();
    _country.dispose();
    _region.dispose();
    _pinned.dispose();
    _landmark.dispose();
    // TODO: implement dispose
    super.dispose();
  }

  titlerAndSubtitler(String title, String subtitle) => Column(
    spacing: 0,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title.isEmpty ? "N/A" : title.capitalizeWords(),
        style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      ),
      Text(subtitle, style: TextStyle(fontSize: 12, color: ColorPalette.sgrey)),
    ],
  );
  addressBuilder(UserAddress address, [bool isDefault = false]) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 15,
    children: [
      Column(
        children: [
          Text(
            "New address",
            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          ),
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
      // TextButton(
      //   style:
      //       ButtonStyle(padding: WidgetStatePropertyAll(EdgeInsets.all(0))),
      //   onPressed: () {},
      //   child: Text("Edit"),
      // ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    // final UserAddress? myLocation = ref.watch(currentLocationProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (coordinates == null) ...{
          Text(
            "You need to choose or pinpoint the location from the map first.",
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: ColorPalette.sred,
            ),
          ),
          const Gap(10),
        },
        if (widget.showDetails) ...{
          if (current != null) ...{
            Text(
              "Preview",
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const Gap(10),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: ColorPalette.sgrey.hasOpacity(.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: addressBuilder(current!),
            ),
            const Gap(20),
          },
          MaterialButton(
            height: 50,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
              side: BorderSide(color: ColorPalette.orange, width: 1.5),
            ),
            onPressed: () async {
              await Navigator.push(
                context,
                PageRouteBuilder(
                  pageBuilder: (context, a1, a2) => NomNomMapPicker(
                    locationCallback: (whitelisted) async {
                      await checkLocation(whitelisted);
                      // setState(() {
                      //   coordinates = whitelisted.geoPoint;
                      // });
                      // await checkLocation(whitelisted.geoPoint);
                      // setState(() {
                      //   selectedBrgy = whitelisted.location.toBrgyModel();
                      // });
                    },
                    initLocation:
                        current?.coordinates ??
                        widget.toUpdate?.coordinates ??
                        GeoPoint(13.4100, 122.5600),
                    // geoPointCallback: (geo) async {
                    //   setState(() {
                    //     coordinates = geo;
                    //     selectedBrgy = null;
                    //   });
                    //   await checkLocation(geo);
                    // },
                  ),
                ),
              );
            },
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ImageIcon(
                    AssetImage("assets/icons/location.png"),
                    color: ColorPalette.orange,
                  ),
                  const Gap(10),
                  Text(
                    coordinates == null
                        ? "Select location"
                        : "Re-select location",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: ColorPalette.orange,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Gap(15),
        },
        if (coordinates != null) ...{
          Column(
            spacing: 15,
            children: [
              if (widget.showDetails) ...{
                TextFormField(
                  enabled: false,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  validator: (text) {
                    if (text == null || text.isEmpty) {
                      return "This field is required";
                    }
                    return null;
                  },
                  controller: _pinned,
                  decoration: const InputDecoration(
                    labelText: "Pinned address",
                    hintText: "Pinned address",
                    filled: true,
                  ),
                ),
              },
              TextFormField(
                enabled: true,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                onChanged: (text) {
                  setState(() {
                    current = current?.copyWith(landmark: text);
                  });
                  if (selectedBrgy != null) {
                    widget.onAddressCreated(current!);
                  }
                },
                // validator: (text) {
                //   if (text == null || text.isEmpty) {
                //     return "This field is required";
                //   }
                //   return null;
                // },
                controller: _landmark,
                decoration: const InputDecoration(
                  labelText: "Landmark (optional)",
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              TextFormField(
                enabled: editableField,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                validator: (text) {
                  if (text == null || text.isEmpty) {
                    return "This field is required";
                  }
                  return null;
                },
                onChanged: (text) {
                  //
                  current = current?.copyWith(addressLine: text);
                  setState(() {});
                  if (selectedBrgy != null) {
                    widget.onAddressCreated(current!);
                  }
                },
                controller: _address,
                decoration: const InputDecoration(
                  labelText: "Address Line",
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                  hintText: "Street, Building, House/Floor/Unit No.",
                ),
              ),
              DropdownButtonHideUnderline(
                key: Key(selectedCity?.name ?? ""),
                child: DropdownButtonFormField<CityBrgyLocationModel?>(
                  validator: (text) =>
                      text == null ? "This field is required" : null,
                  hint: Text(
                    "Select Barangay",
                    style: TextStyle(fontSize: 13, color: ColorPalette.sgrey),
                  ),
                  value: selectedBrgy,
                  items: brgys
                      .map(
                        (e) => DropdownMenuItem<CityBrgyLocationModel?>(
                          value: e,
                          child: Text(e.name, style: TextStyle(fontSize: 13)),
                        ),
                      )
                      .toList(),
                  onChanged: (selected) {
                    setState(() {
                      selectedBrgy = selected;
                      current = current?.copyWith(
                        barangay: selected?.name,
                        brgyID: selected?.id,
                      );
                    });
                    if (selectedBrgy != null) {
                      widget.onAddressCreated(current!);
                    }

                    // buildAddress(point, countryCode);
                  },
                ),
              ),
              // TextFormField(
              //   enabled: editableField,
              //   style: TextStyle(
              //     fontSize: 13,
              //     fontWeight: FontWeight.w500,
              //   ),
              //   validator: (text) {
              //     if (text == null || text.isEmpty) {
              //       return "This field is required";
              //     }
              //     return null;
              //   },
              //   controller: _brgy,
              //   decoration: const InputDecoration(
              //     labelText: "Barangay",
              //     // hintText: "Barangay",
              //   ),
              // ),
              if (widget.showDetails) ...{
                TextFormField(
                  enabled: false,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  validator: (text) {
                    if (text == null || text.isEmpty) {
                      return "This field is required";
                    }
                    return null;
                  },
                  controller: _city,
                  decoration: const InputDecoration(
                    labelText: "City",
                    filled: true,
                    // hintText: "City",
                  ),
                ),
                if (!removeState) ...{
                  TextFormField(
                    enabled: false,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    validator: (text) {
                      if (text == null || text.isEmpty) {
                        return "This field is required";
                      }
                      return null;
                    },
                    controller: _state,
                    decoration: const InputDecoration(
                      labelText: "Province",
                      filled: true,
                      // hintText: "Province",
                    ),
                  ),
                },
                TextFormField(
                  enabled: false,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  validator: (text) {
                    if (text == null || text.isEmpty) {
                      return "This field is required";
                    }
                    return null;
                  },
                  controller: _region,
                  decoration: const InputDecoration(
                    labelText: "Region",
                    filled: true,
                    // hintText: "Region",
                  ),
                ),
                TextFormField(
                  enabled: false,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  validator: (text) {
                    if (text == null || text.isEmpty) {
                      return "This field is required";
                    }
                    return null;
                  },
                  controller: _country,
                  decoration: const InputDecoration(
                    labelText: "Country",
                    filled: true,
                    // hintText: "Country",
                  ),
                ),
              },
            ],
          ),
        },
      ],
    );
  }
}


// Column(
//                                   spacing: 15,
//                                   children: [

//                                   ],
//                                 ),