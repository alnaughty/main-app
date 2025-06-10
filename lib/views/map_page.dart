import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/maps/custom_marker.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:widget_to_marker/widget_to_marker.dart';

class UserAddressMapPage extends ConsumerStatefulWidget {
  const UserAddressMapPage({
    super.key,
    this.height = 150,
    this.radius = 6,
    required this.address,
  });
  final double height;
  final double radius;
  final UserAddress address;

  @override
  ConsumerState<UserAddressMapPage> createState() => _UserAddressMapPageState();
}

class _UserAddressMapPageState extends ConsumerState<UserAddressMapPage> {
  BitmapDescriptor? marker;
  Future<BitmapDescriptor> createMarker(
      String picture, String name, Color color) async {
    return await CustomMarkerNom(
      size: 60,
      avatar: picture,
      fullname: name,
      color: color,
    ).toBitmapDescriptor();
  }

  Future<void> initializeMarkerCreator() async {
    final currentUser = ref.watch(currentUserProvider);
    if (currentUser == null) return;
    marker = await createMarker(
      currentUser.profilePic,
      widget.address.stringify(),
      ColorPalette.orange,
    );
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await initializeMarkerCreator();
    });
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    if (marker == null) return Container();
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: GoogleMap(
          myLocationButtonEnabled: false,
          myLocationEnabled: false,
          scrollGesturesEnabled: false,
          zoomControlsEnabled: false,
          zoomGesturesEnabled: false,
          mapToolbarEnabled: false,
          initialCameraPosition: CameraPosition(
            target: LatLng(
              widget.address.coordinates.latitude,
              widget.address.coordinates.longitude,
            ),
            zoom: 20,
          ),
          markers: {
            Marker(
              position: LatLng(widget.address.coordinates.latitude,
                  widget.address.coordinates.longitude),
              markerId: MarkerId("rider-marker"),
              infoWindow: InfoWindow(
                title: widget.address.title,
              ),
              icon: marker!,
            ),
          },
        ),
      ),
    );
  }
}
