import 'package:flutter/material.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/user/user_address.dart';

class EditAddressPage extends StatefulWidget {
  const EditAddressPage({super.key, required this.address});
  final UserAddress address;
  @override
  State<EditAddressPage> createState() => _EditAddressPageState();
}

class _EditAddressPageState extends State<EditAddressPage> with ColorPalette {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        title: Text("Edit address"),
        iconTheme: IconThemeData(color: Colors.white),
        backgroundColor: orangePalette,
      ),
    );
  }
}
