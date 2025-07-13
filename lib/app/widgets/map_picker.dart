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

    // Update textController with the new location address if needed
    // You can fetch and display the address here using Geocoder
    // For demonstration, updating with a placeholder address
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

  // _buildPolygons() {
  //   final List<List<LatLng>> calbayogCoordinates = [
  //     [
  //       [124.6056, 12.0623],
  //       [124.5956, 12.0653],
  //       [124.5924, 12.0639],
  //       [124.5852, 12.0658],
  //       [124.5788, 12.0645],
  //       [124.566, 12.0665],
  //       [124.5519, 12.06],
  //       [124.5423, 12.0576],
  //       [124.5354, 12.0576],
  //       [124.5381, 12.0672],
  //       [124.5368, 12.0707],
  //       [124.5368, 12.0663],
  //       [124.5307, 12.0615],
  //       [124.5267, 12.0643],
  //       [124.5222, 12.0751],
  //       [124.5181, 12.077],
  //       [124.514, 12.0754],
  //       [124.512, 12.0764],
  //       [124.5133, 12.079],
  //       [124.512, 12.0827],
  //       [124.5079, 12.0818],
  //       [124.5053, 12.0839],
  //       [124.5008, 12.0833],
  //       [124.5041, 12.0917],
  //       [124.4855, 12.1033],
  //       [124.4823, 12.1005],
  //       [124.4824, 12.1049],
  //       [124.4809, 12.1075],
  //       [124.4731, 12.1128],
  //       [124.4744, 12.1148],
  //       [124.4716, 12.1199],
  //       [124.4717, 12.1236],
  //       [124.4664, 12.1283],
  //       [124.4667, 12.1314],
  //       [124.4585, 12.1387],
  //       [124.4536, 12.1378],
  //       [124.4525, 12.135],
  //       [124.4514, 12.1361],
  //       [124.4505, 12.1378],
  //       [124.4533, 12.1397],
  //       [124.4542, 12.1431],
  //       [124.4512, 12.1464],
  //       [124.452, 12.1486],
  //       [124.45, 12.1542],
  //       [124.4402, 12.1625],
  //       [124.4344, 12.1621],
  //       [124.4276, 12.1694],
  //       [124.4238, 12.1698],
  //       [124.4222, 12.1663],
  //       [124.4181, 12.1669],
  //       [124.4199, 12.1732],
  //       [124.4165, 12.1799],
  //       [124.4135, 12.1826],
  //       [124.4111, 12.1822],
  //       [124.4105, 12.1839],
  //       [124.4046, 12.1857],
  //       [124.4011, 12.1906],
  //       [124.3934, 12.1926],
  //       [124.3897, 12.1959],
  //       [124.382, 12.2204],
  //       [124.3775, 12.2257],
  //       [124.378, 12.2291],
  //       [124.3706, 12.2437],
  //       [124.3667, 12.2558],
  //       [124.3654, 12.258],
  //       [124.3633, 12.258],
  //       [124.3629, 12.264],
  //       [124.3603, 12.2667],
  //       [124.3567, 12.2828],
  //       [124.3596, 12.2816],
  //       [124.4279, 12.2836],
  //       [124.4829, 12.3353],
  //       [124.641, 12.2425],
  //       [124.7139, 12.2909],
  //       [124.7532, 12.2628],
  //       [124.7908, 12.2422],
  //       [124.8426, 12.219],
  //       [124.8308, 12.1757],
  //       [124.7647, 12.1574],
  //       [124.716, 12.1219],
  //       [124.6549, 12.0642],
  //       [124.6443, 12.0517],
  //       [124.6403, 12.0491],
  //       [124.6369, 12.0519],
  //       [124.6309, 12.0517],
  //       [124.6258, 12.055],
  //       [124.6175, 12.0563],
  //       [124.6056, 12.0623],
  //     ].map((e) => LatLng(e[1], e[0])).toList(),
  //     [
  //       [124.4738, 12.1038],
  //       [124.4766, 12.1043],
  //       [124.4767, 12.1039],
  //       [124.4752, 12.1032],
  //       [124.4738, 12.1038]
  //     ].map((e) => LatLng(e[1], e[0])).toList()
  //   ];

  //

  //   // setState(() {
  //   //   _polygons = {
  //   //     Polygon(
  //   //       polygonId: PolygonId("CALBAYOG"),
  //   //       points: calbayogCoordinates.first,
  //   //       strokeColor: ColorPalette.orange,
  //   //       fillColor: ColorPalette.orange.hasOpacity(
  //   //         .15,
  //   //       ),
  //   //       strokeWidth: 1,
  //   //     )
  //   //   };
  //   // _polygons = calbayogCoordinates
  //   //     .map(
  //   //       (e) => Polygon(
  //   //         polygonId: PolygonId(
  //   //           DateTime.now().microsecondsSinceEpoch.toString(),
  //   //         ),
  //   //         points: e,
  //   // strokeColor: ColorPalette.orange,
  //   // fillColor: ColorPalette.orange.hasOpacity(
  //   //   .15,
  //   // ),
  //   // strokeWidth: 1,
  //   //       ),
  //   //     )
  //   //     .toSet();
  //   // });
  //   //
  //   // ],
  //   // [
  //   // [
  //   //     [
  //   //         124.4738,
  //   //         12.1038
  //   //     ],
  //   //     [
  //   //         124.4766,
  //   //         12.1043
  //   //     ],
  //   //     [
  //   //         124.4767,
  //   //         12.1039
  //   //     ],
  //   //     [
  //   //         124.4752,
  //   //         12.1032
  //   //     ],
  //   //     [
  //   //         124.4738,
  //   //         12.1038
  //   //     ]
  //   // ]
  //   // ];
  //   // final whitelist = ref.read(whiteListStateProvider);
  //   // if (whitelist.isNotEmpty) {
  //   //   _polygons = whitelist
  //   //       .map(
  //   //         (e) => Polygon(
  //   //             polygonId: PolygonId(
  //   //               e.id.toString(),
  //   //             ),
  //   // points: e.coordinates,
  //   // strokeColor: ColorPalette.orange,
  //   // fillColor: ColorPalette.orange.hasOpacity(
  //   //   .15,
  //   // ),
  //   // strokeWidth: 1),
  //   //       )
  //   //       .toSet();
  //   //   return;
  //   // }
  //   _polygons = calbayogCoordinates
  //       .map(
  //         (e) => Polygon(
  //           polygonId: PolygonId(
  //             "CALBAYOG-${calbayogCoordinates.indexOf(e)}",
  //           ),
  //           points: e,
  //           strokeColor: ColorPalette.orange,
  //           fillColor: ColorPalette.orange.hasOpacity(
  //             .15,
  //           ),
  //           strokeWidth: 1,
  //         ),
  //       )
  //       .toSet()
  //     ..addAll({
  //       Polygon(
  //         polygonId: PolygonId(
  //           "PAYAHAN",
  //         ),
  //         points: [
  //           [124.5731, 12.094],
  //           [124.5747, 12.092],
  //           [124.5832, 12.0886],
  //           [124.5847, 12.0823],
  //           [124.5725, 12.0836],
  //           [124.5731, 12.094]
  //         ].map((e) => LatLng(e[1], e[0])).toList(),
  //         strokeColor: ColorPalette.orange.darken(),
  //         fillColor: ColorPalette.orange.darken().hasOpacity(
  //               .15,
  //             ),
  //         strokeWidth: 1,
  //       )
  //     });

  //   //
  //   // return polyGons;

  //   // if(whitelist.)
  // }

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

    // final Position? userLoc = ref.watch(coordinateProvider.notifier).state;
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
              // compassEnabled: true,
              // hide location button
              // minMaxZoomPreference: MinMaxZoomPreference.unbounded,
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
                // if (_polygons == null) {
                //   _buildPolygons();
                // }
              },
              onCameraMoveStarted: () {
                // notify map is moving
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
                // notify map stopped moving
                mapPickerController.mapFinishedMoving!();
                //get address name from camera position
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
                // update the ui with the address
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
