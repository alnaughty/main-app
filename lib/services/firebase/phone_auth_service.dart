import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

class PhoneAuthService {
  PhoneAuthService._pr();
  static final PhoneAuthService _instance = PhoneAuthService._pr();
  static PhoneAuthService get instance => _instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  Future<void> logout() async {
    await _auth.signOut();
  }

  Future<void> verifyPhone(
    String phone,
    ValueChanged<String> onIDCreated,
  ) async {
    try {
      if (phone[0] == "0") {
        phone.replaceFirst("0", "");
      }
      await _auth.verifyPhoneNumber(
        phoneNumber: "+63$phone",
        verificationCompleted: (credential) async {
          //
          await _auth.signInWithCredential(credential);
        },
        verificationFailed: (err) {
          onIDCreated("");
          Fluttertoast.showToast(msg: err.message!);
          print("FIREBASE VERIFICATION FAILED! $err");
          throw Exception(err.message);
        },
        codeSent: (String verificationId, forceResendingToken) {
          onIDCreated(verificationId);
        },
        codeAutoRetrievalTimeout: (String verfiicationId) {
          onIDCreated(verfiicationId);
        },
      );
    } catch (e) {
      onIDCreated("");
      return;
    }
  }

  Future<User?> verifyOTP({
    required String verificationID,
    required String otp,
  }) async {
    try {
      final PhoneAuthCredential creds = PhoneAuthProvider.credential(
        verificationId: verificationID,
        smsCode: otp,
      );
      final authResult = await _auth.signInWithCredential(creds);
      return authResult.user;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        Fluttertoast.showToast(msg: "User not found");
      } else if (e.code == 'wrong-password') {
        Fluttertoast.showToast(msg: "Incorrect password");
      } else if (e.code == 'invalid-verification-code') {
        Fluttertoast.showToast(msg: "You have entered an incorrect code");
      } else if (e.code == "") {
      } else {}

      return null;
    } on SocketException {
      Fluttertoast.showToast(msg: "No internet connection");
      return null;
    } on HttpException {
      Fluttertoast.showToast(
        msg: "An error occured while processing your request",
      );
      return null;
    } on FormatException catch (e) {
      Fluttertoast.showToast(msg: "Format error : $e");
      return null;
    } on TimeoutException {
      Fluttertoast.showToast(msg: "Connection timeout");
      return null;
    } catch (e) {
      return null;
    }
  }
}
