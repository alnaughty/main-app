import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/models/user/user_model.dart';
import 'package:nomnom/services/data_cacher.dart';
import 'package:nomnom/services/network.dart';

class UserEx<T, X> {
  final Object value;
  const UserEx({required this.value});
  Object get() => value;

  @override
  String toString() => 'UserEx($value)';

  R fold<R>(R Function(T val) onT, R Function(X val) onX) {
    if (value is T) {
      return onT(value as T);
    } else {
      return onX(value as X);
    }
  }
}

class AuthApi extends Network {
  static final DataCacher _cacher = DataCacher.instance;
  String? accessToken = _cacher.getUserToken();

  Future<bool> deleteAccount() async {
    try {
      if (accessToken == null) {
        Fluttertoast.showToast(
          msg: "Unrecognized login",
          gravity: ToastGravity.CENTER,
        );
        return false;
      }
      final response = await http.delete(
        "${endpoint}client/delete".toUri,
        headers: {
          "Accept": "application/json",
          HttpHeaders.authorizationHeader: "Bearer $accessToken",
        },
      );

      return response.statusCode == 200;
    } catch (e, s) {
      return false;
    }
  }

  Future<void> useReferralCode(String code, int id) async {
    try {
      String? aTok = _cacher.getUserToken();
      if (aTok != null) {
        final response = await http.post(
          "${endpoint}client/firestore/points-update".toUri,
          headers: {
            "Accept": "application/json",
            HttpHeaders.authorizationHeader: "Bearer $aTok",
          },
          body: {"referral_code": code, "customer_id": "$id"},
        );
        if (response.statusCode == 200) {
          Fluttertoast.showToast(
            msg: "Used $code successfully!",
            gravity: ToastGravity.CENTER,
          );
          return;
        }
        Fluttertoast.showToast(
          msg: "Failed to use $code",
          gravity: ToastGravity.CENTER,
        );
        return;
      }
    } catch (e) {
      return;
    }
  }

  Future<bool> logout() async {
    try {
      if (accessToken == null) {
        Fluttertoast.showToast(
          msg: "Unrecognized login",
          gravity: ToastGravity.CENTER,
        );
        return false;
      }
      return await http
          .get(
            "${endpoint}auth/logout".toUri,
            headers: {
              "Accept": "application/json",
              HttpHeaders.authorizationHeader: "Bearer $accessToken",
            },
          )
          .then((response) {
            return response.statusCode == 200;
          });
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateDefaultAddressint(int addressID) async {
    try {
      accessToken = _cacher.getUserToken();
      return await http
          .post(
            "${endpoint}client/profile/update".toUri,
            body: {"default_address": "$addressID"},
            headers: {
              "Accept": "application/json",
              HttpHeaders.authorizationHeader: "Bearer $accessToken",
            },
          )
          .then((response) => response.statusCode == 200);
    } catch (e) {
      return false;
    }
  }

  Future<String?> signIn(String firebaseToken, [String? email]) async {
    try {
      final Map<String, dynamic> body = {"firebase_token": firebaseToken};
      if (email != null) {
        body.addAll({"email": email});
      }
      return http.post("${endpoint}auth/login".toUri, body: body).then((
        response,
      ) {
        if (response.statusCode == 200) {
          final data = json.decode(response.body);

          _cacher.setUserToken(data['access_token']);
          if (email != null) {
            _cacher.setLoginTypeValue(email);
          }

          return data['access_token'];
        } else if (response.statusCode == 404) {
          Fluttertoast.showToast(
            msg: "Token expired, please relogin",
            gravity: ToastGravity.CENTER,
          );
          return null;
        }
        return null;
      });
    } on FormatException {
      return null;
    } catch (e) {
      Fluttertoast.showToast(
        msg: "An unexpected error occurred while trying to authenticate",
        gravity: ToastGravity.CENTER,
      );
      return null;
    }
  }

  Future<bool> updatePicture(File file) async {
    try {
      accessToken = _cacher.getUserToken();
      List<int> imageBytes = await file.readAsBytes();
      String base64String = base64Encode(imageBytes);
      // Determine the MIME type based on the file extension
      String mimeType = 'image/jpeg'; // Default to JPEG
      if (file.path.endsWith('.png')) {
        mimeType = 'image/png';
      } else if (file.path.endsWith('.gif')) {
        mimeType = 'image/gif';
      } else if (file.path.endsWith('.bmp')) {
        mimeType = 'image/bmp';
      }
      final String image = 'data:$mimeType;base64,$base64String';
      return await http
          .post(
            "${endpoint}client/profile/update-image".toUri,
            body: {"image": image},
            headers: {
              "Accept": "application/json",
              HttpHeaders.authorizationHeader: "Bearer $accessToken",
            },
          )
          .then((response) {
            return response.statusCode == 200;
          });
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateProfile(UserModel user) async {
    try {
      accessToken = _cacher.getUserToken();
      return await http
          .post(
            "${endpoint}client/profile/update".toUri,
            body: user.toJson2(),
            headers: {
              "Accept": "application/json",
              HttpHeaders.authorizationHeader: "Bearer $accessToken",
            },
          )
          .then((response) {
            return response.statusCode == 200;
          });
    } catch (e, s) {
      return false;
    }
  }

  Future<String?> createUserProfile(
    UserModel user,
    String? referralCode,
  ) async {
    try {
      final String? firebaseToken = _cacher.firebaseToken();
      if (firebaseToken == null) {
        Fluttertoast.showToast(
          msg: "No Firebase Token Found",
          gravity: ToastGravity.CENTER,
        );
        return null;
      }
      final body = {
        'firebase_token': firebaseToken,
        if (referralCode != null) ...{"referral_code": referralCode},
        'email': user.email,
      };

      // return null;
      accessToken ??= _cacher.getUserToken();
      return await http
          .post(
            "${endpoint}client/register".toUri,
            body: body,
            headers: {
              "Accept": "application/json",
              HttpHeaders.authorizationHeader: "Bearer $accessToken",
            },
          )
          .then((response) async {
            if (response.statusCode == 200) {
              final data = json.decode(response.body);
              await _cacher.setUserToken(data['access_token']);
              await updateProfile(user);

              // await _cacher.setUserToken(data['access_token']);
              return data['access_token'];
            }

            return null;
          });
    } catch (e, s) {
      return null;
    }
  }
  // Future<Either<String, int>> getUser(bool shouldFail) async {
  //   try {
  //     await Future.delayed(Duration(seconds: 2)); // Simulating network delay
  //     if (shouldFail) throw Exception("User not found");

  //     return Right(User("John Doe")); // Success
  //   } catch (e) {
  //     return Left(Failure(e.toString())); // Failure
  //   }
  // }
  // Future<Either<Exception, UserModel?>> getUserDetails() async {
  //   try {
  //     accessToken = _cacher.getUserToken();
  //     return await http.get("${endpoint}client/profile/get".toUri, headers: {
  //       "Accept": "application/json",
  //       HttpHeaders.authorizationHeader: "Bearer $accessToken",
  //     }).then((response) {
  //       final data = json.decode(response.body);
  //       if (response.statusCode == 200) {
  //         final UserModel user = UserModel.fromJson(data['result']);
  //         _cacher.setUserID(user.id);
  //         return Right(user);
  //       }
  //       return Left(null);
  //     });
  //   } on FormatException catch (e) {
  //
  //     return Left(null);
  //   } on SocketException {
  //     return Right(SocketException);
  //   } catch (e, s) {
  //
  //     return Left(null);
  //   }
  // }
  Future<UserEx<UserModel, Exception>> getUserDetails() async {
    try {
      String? accessToken = _cacher.getUserToken();
      final response = await http.get(
        Uri.parse("${endpoint}client/profile/get"),
        headers: {
          "Accept": "application/json",
          HttpHeaders.authorizationHeader: "Bearer $accessToken",
        },
      );

      final data = json.decode(response.body);
      if (response.statusCode == 200) {
        final UserModel user = UserModel.fromJson(data['result']);
        _cacher.setUserID(user.id);
        return UserEx<UserModel, Exception>(value: user);
      }

      return UserEx(
        value: Exception("No Details"),
      ); // ✅ Correct: Left<Exception>
    } on FormatException catch (e) {
      return UserEx(
        value: Exception("No Details"),
      ); // ✅ Correct: Left<Exception>
    } on SocketException catch (e) {
      return UserEx<UserModel, Exception>(
        value: SocketException("No internet"),
      ); // ✅ Correct: Left<Exception>
    } catch (e, s) {
      return UserEx(
        value: Exception("No Details"),
      ); // ✅ Correct: Left<Exception>
    }
  }

  Future<bool> updateAddress(UserAddress address) async {
    try {
      final response = await http.put(
        "${endpoint}client/address/${address.id}/update".toUri,
        body: {
          "address": address.addressLine,
          "state": address.state,
          "city": address.city,
          "country": address.country,
          "coordinates":
              "${address.coordinates.latitude},${address.coordinates.longitude}",
          "title": address.title,
          "barangay": address.barangay,
          "region": address.region,
          "street": address.pinned,
          "state_id": address.stateID.toString(),
          "city_id": address.cityID.toString(),
          "barangay_id": address.brgyID.toString(),
        },
        headers: {
          "Accept": "application/json",
          HttpHeaders.authorizationHeader: "Bearer $accessToken",
        },
      );
      if (response.statusCode == 200) {
        Fluttertoast.showToast(
          msg: "Address updated successfully",
          gravity: ToastGravity.CENTER,
        );
      }
      return response.statusCode == 200;
    } catch (e, s) {
      return false;
    }
  }

  Future<bool> delete(int id) async {
    try {
      // /client/address/4/delete
      final response = await http.delete(
        "${endpoint}client/address/$id/delete".toUri,
        headers: {
          "Accept": "application/json",
          HttpHeaders.authorizationHeader: "Bearer $accessToken",
        },
      );
      if (response.statusCode == 200) {
        Fluttertoast.showToast(
          msg: "Address deleted",
          gravity: ToastGravity.CENTER,
        );
      }
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<UserAddress?> saveNewAddress({
    required String landmark,
    required String address,
    required String brgy,
    required String state,
    required String city,
    required String country,
    required GeoPoint coordinates,
    required String title,
    required String region,
    required String pinned,
    required UserAddress uAddress,
  }) async {
    try {
      accessToken = _cacher.getUserToken();
      final response = await http.post(
        "${endpoint}client/address/add".toUri,
        headers: {
          "Accept": "application/json",
          HttpHeaders.authorizationHeader: "Bearer $accessToken",
        },
        body: {
          "address": address,
          "state": state,
          "city": city,
          "country": country,
          "coordinates": "${coordinates.latitude},${coordinates.longitude}",
          "title": title,
          "barangay": brgy,
          "region": region,
          "street": pinned,
          "state_id": uAddress.stateID.toString(),
          "city_id": uAddress.cityID.toString(),
          "barangay_id": uAddress.brgyID.toString(),
          if (landmark.isNotEmpty) ...{"landmark": landmark},
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        Fluttertoast.showToast(
          msg: "New address saved",
          gravity: ToastGravity.CENTER,
        );
        return UserAddress.fromJson(data['result']);
      }
      return null;
    } catch (e, s) {
      return null;
    }
  }

  Future<bool> addFCMToken(String token) async {
    try {
      final response = await http.post(
        "${endpoint}client/fcm/add".toUri,
        headers: {
          "Accept": "application/json",
          HttpHeaders.authorizationHeader: "Bearer $accessToken",
        },
        body: {"token": token},
      );
      return response.statusCode == 200;
    } catch (e, s) {
      return false;
    }
  }

  Future<double> getPoints() async {
    try {
      final response = await http.get(
        "${endpoint}client/points".toUri,
        headers: {
          "Accept": "application/json",
          HttpHeaders.authorizationHeader: "Bearer $accessToken",
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return double.tryParse(data['points'].toString()) ?? 0.0;
      }
      return 0;
    } catch (e, s) {
      return 0.0;
    }
  }
}
