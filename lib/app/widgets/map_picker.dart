import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:map_picker/map_picker.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/picker_pin.dart';
import 'package:nomnom/app/widgets/search_map.dart';
import 'package:nomnom/models/geocoder/geoaddress.dart';
import 'package:nomnom/models/location/whitelist_location_model.dart';
import 'package:nomnom/services/geocoder_services/geocoder.dart';

class PickedLocation {
  final GeoPoint geoPoint;
  final WhitelistLocationModel? location;
  const PickedLocation({required this.geoPoint, required this.location});
}

class NomNomMapPicker extends ConsumerStatefulWidget {
  const NomNomMapPicker({
    super.key,
    required this.locationCallback,
    this.initLocation = const GeoPoint(13.4100, 122.5600),
  });
  final GeoPoint initLocation;
  final ValueChanged<PickedLocation> locationCallback;
  @override
  ConsumerState<NomNomMapPicker> createState() => _NomNomMapPickerState();
}

class _NomNomMapPickerState extends ConsumerState<NomNomMapPicker>
    with ColorPalette {
  bool showLocation = true;
  final _controller = Completer<GoogleMapController>();
  MapPickerController mapPickerController = MapPickerController();
  final TextEditingController textController = TextEditingController();
  GoogleMapController? mapController;
  CameraPosition? cameraPosition;
  Future<Position?> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Test if location services are enabled.
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      Fluttertoast.showToast(
        msg: "Please enable location service",
        gravity: ToastGravity.CENTER,
      );
      return null;
      // return Future.error('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        Fluttertoast.showToast(
          msg: "Location permissions are denied",
          gravity: ToastGravity.CENTER,
        );
        return null;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      Fluttertoast.showToast(
        msg:
            "Location permissions are permanently denied, we cannot request permissions.",
        gravity: ToastGravity.CENTER,
      );
      return null;
    }
    return await Geolocator.getCurrentPosition();
  }

  void _showMyLocation() async {
    final Position? position = await _determinePosition();
    if (position == null) return;

    final GoogleMapController controller = await _controller.future;
    setState(() {
      cameraPosition = CameraPosition(
        target: LatLng(position.latitude, position.longitude),
        zoom: widget.initLocation == GeoPoint(13.4100, 122.5600) ? 5 : 15,
      );
    });

    controller.animateCamera(CameraUpdate.newCameraPosition(cameraPosition!));

    textController.text =
        "Current Location: ${position.latitude}, ${position.longitude}";
  }

  // late String _mapStyleString;
  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((s) {
      // _buildPolygons();
    });
    // TODO: implement initState
    // _places = ;

    super.initState();
  }

  Set<Polygon>? _polygons;

  bool isPointInPolygon(LatLng point, List<LatLng> polygon) {
    int intersectCount = 0;
    for (int j = 0; j < polygon.length - 1; j++) {
      LatLng a = polygon[j];
      LatLng b = polygon[j + 1];

      if (((a.latitude > point.latitude) != (b.latitude > point.latitude)) &&
          (point.longitude <
              (b.longitude - a.longitude) *
                      (point.latitude - a.latitude) /
                      (b.latitude - a.latitude) +
                  a.longitude)) {
        intersectCount++;
      }
    }
    return (intersectCount % 2) == 1;
  }

  @override
  Widget build(BuildContext context) {
    final Color bgColor = scaffoldColor;
    final Color textColor = darkGrey;
    return Scaffold(
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          MapPicker(
            // pass icon widget
            iconWidget: PickerPin(size: 50),

            //add map picker controller
            mapPickerController: mapPickerController,
            child: GoogleMap(
              polygons: _polygons ?? {},
              myLocationEnabled: false,
              zoomControlsEnabled: true,
              myLocationButtonEnabled: false,
              // mapToolbarEnabled: true,
              mapType: MapType.normal,
              //  camera position
              initialCameraPosition: CameraPosition(
                target: LatLng(
                  widget.initLocation.latitude,
                  widget.initLocation.longitude,
                ),
                zoom: widget.initLocation == GeoPoint(13.4100, 122.5600)
                    ? 5
                    : 15,
              ),
              onMapCreated: (GoogleMapController controller) async {
                setState(() {
                  mapController = controller;
                });
                _controller.complete(controller);
                setState(() {
                  cameraPosition = CameraPosition(
                    target: LatLng(
                      widget.initLocation.latitude,
                      widget.initLocation.longitude,
                    ),
                    zoom: widget.initLocation == GeoPoint(13.4100, 122.5600)
                        ? 5
                        : 15,
                  );
                });
              },
              onCameraMoveStarted: () {
                mapPickerController.mapMoving!();
                textController.text = "checking ...";
                setState(() {
                  showLocation = false;
                });
              },
              onCameraMove: (c) {
                cameraPosition = c;
              },
              onCameraIdle: () async {
                mapPickerController.mapFinishedMoving!();
                List<GeoAddress> placemarks = await Geocoder.google()
                    .findAddressesFromGeoPoint(
                      GeoPoint(
                        cameraPosition!.target.latitude,
                        cameraPosition!.target.longitude,
                      ),
                    );
                setState(() {
                  showLocation = true;
                });
                textController.text =
                    '${placemarks.first.featureName}, ${placemarks.first.locality}, ${placemarks.first.countryName}';
              },
            ),
          ),
          Positioned(
            top: 0,
            left: 15,
            right: 15,
            child: SafeArea(
              child: Container(
                height: 55,
                decoration: BoxDecoration(
                  color: scaffoldColor,
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 55,
                      height: 55,
                      child: Center(
                        child: IconButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          icon: Center(
                            child: Icon(
                              Platform.isIOS
                                  ? Icons.arrow_back_ios
                                  : Icons.arrow_back,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Gap(5),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => SearchMap(
                                initLocation: textController.text,
                                callback: (callback) async {
                                  Navigator.of(context).pop();

                                  final GoogleMapController controller =
                                      await _controller.future;
                                  setState(() {
                                    cameraPosition = CameraPosition(
                                      target: LatLng(
                                        callback.latitude,
                                        callback.longitude,
                                      ),
                                      zoom:
                                          widget.initLocation ==
                                              GeoPoint(13.4100, 122.5600)
                                          ? 15
                                          : 20,
                                    );
                                  });

                                  controller.animateCamera(
                                    CameraUpdate.newCameraPosition(
                                      cameraPosition!,
                                    ),
                                  );

                                  // Update textController with the new location address if needed
                                  // You can fetch and display the address here using Geocoder
                                  // For demonstration, updating with a placeholder address
                                  textController.text =
                                      "Current Location: ${callback.latitude}, ${callback.longitude}";
                                },
                              ),
                            ),
                          );
                        },
                        child: Text("Search here (e.g. Calbayog City Hall)"),
                      ),
                    ),
                    const Gap(5),
                    SizedBox(
                      width: 55,
                      height: 55,
                      child: Center(
                        child: IconButton(
                          onPressed: _showMyLocation,
                          icon: Center(child: Icon(CupertinoIcons.location)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 24,
            left: 24,
            right: 24,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Card(
                    color: bgColor.lighten(),
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: SizedBox(
                        width: double.infinity,
                        child: Row(
                          children: [
                            // if (showLocation) ...{
                            //   // Image.asset(
                            //   //   "assets/images/mockup_vectors/location.png",
                            //   //   width: 50,
                            //   // ),
                            //   // const Gap(10)
                            // },
                            Expanded(
                              child: Text(
                                textController.text.isEmpty
                                    ? "No location pinned"
                                    : textController.text,
                                style: TextStyle(color: textColor),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Container(
                  //   padding: const EdgeInsets.all(15),
                  //   decoration: BoxDecoration(
                  //     color: Colors.white
                  //   ),
                  // ),
                  MaterialButton(
                    height: 60,
                    color: orangePalette,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    onPressed: () {
                      widget.locationCallback(
                        PickedLocation(
                          geoPoint: GeoPoint(
                            cameraPosition!.target.latitude,
                            cameraPosition!.target.longitude,
                          ),
                          location: null,
                        ),
                      );
                      Navigator.of(context).pop();
                      // if (_polygons == null) return;
                      // bool isInside = _polygons!.any(
                      //   (polygon) => isPointInPolygon(
                      //     cameraPosition!.target,
                      //     polygon.points,
                      //   ),
                      // );
                      // if (isInside) {
                      //   widget.locationCallback(
                      //     PickedLocation(
                      //       geoPoint: GeoPoint(
                      //         cameraPosition!.target.latitude,
                      //         cameraPosition!.target.longitude,
                      //       ),
                      //       location: null,
                      //     ),
                      //   );
                      //   Navigator.of(context).pop();
                      // } else {
                      //   Fluttertoast.showToast(
                      //       msg: "We are not operating in this area yet.");
                      // }
                      //
                      // final whiteList = MapServices.getWhitelist(
                      //     cameraPosition!.target,
                      //     ref.read(whiteListStateProvider));
                      //
                      // if (whiteList == null) {
                      // Fluttertoast.showToast(
                      //     msg: "We do not deliver on this area");
                      //   return;
                      // }

                      // Navigator.of(context).pop();
                      // widget.geoPointCallback(

                      // );
                      // widget.locationCallback(PickedLocation(
                      //   geoPoint: GeoPoint(
                      // cameraPosition!.target.latitude,
                      // cameraPosition!.target.longitude,
                      //   ),
                      //   location: whiteList,
                      // ));
                    },
                    child: const Center(
                      child: Text(
                        "Submit",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // child: SizedBox(
            //   height: 50,
            //   child: TextButton(
            //     onPressed: () {
            //       // print(
            //       //     "Location ${cameraPosition.target.latitude} ${cameraPosition.target.longitude}");
            //       //
            //     },
            //     style: ButtonStyle(
            //       backgroundColor:
            //           MaterialStateProperty.all<Color>(const Color(0xFFA3080C)),
            //       shape: MaterialStateProperty.all<RoundedRectangleBorder>(
            //         RoundedRectangleBorder(
            //           borderRadius: BorderRadius.circular(15.0),
            //         ),
            //       ),
            //     ),
            //     child: const Text(
            //       "Submit",
            //       style: TextStyle(
            //         fontWeight: FontWeight.w400,
            //         fontStyle: FontStyle.normal,
            //         color: Color(0xFFFFFFFF),
            //         fontSize: 19,
            //         // height: 19/19,
            //       ),
            //     ),
            //   ),
            // ),
          ),
        ],
      ),
    );
  }

  // late final plc.FlutterGooglePlacesSdk _places = plc.FlutterGooglePlacesSdk(
  //   _env.mapApiKey,
  //   locale: const Locale('en', 'AU'),
  // );
  // final List<plc.PlaceField> _placeFields = const [
  //   plc.PlaceField.Address,
  //   plc.PlaceField.AddressComponents,
  //   plc.PlaceField.BusinessStatus,
  //   plc.PlaceField.Id,
  //   plc.PlaceField.Location,
  //   plc.PlaceField.Name,
  //   plc.PlaceField.OpeningHours,
  //   plc.PlaceField.PhoneNumber,
  //   plc.PlaceField.PhotoMetadatas,
  //   plc.PlaceField.PlusCode,
  //   plc.PlaceField.PriceLevel,
  //   plc.PlaceField.Rating,
  //   plc.PlaceField.Types,
  //   plc.PlaceField.UserRatingsTotal,
  //   plc.PlaceField.UTCOffset,
  //   plc.PlaceField.Viewport,
  //   plc.PlaceField.WebsiteUri,
  // ];
  Future<void> showPredictions() async {
    // await _places.
    // await _places.isInitialized().then((value) {
    //
    // });
    // final Prediction?
  }
}
