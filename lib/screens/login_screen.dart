import 'package:flutter/foundation.dart'; // Required for kIsWeb
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math' as math;

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  // Storage variables for verification
  String? _verificationId;          // Used for Android/iOS
  ConfirmationResult? _confirmationResult; // Used for Web

  bool _otpSent = false;
  String _message = "";

  Future<void> _sendOtp() async {
    if (_phoneController.text.length < 10) {
      setState(() => _message = "Mobile number is incorrect. Please enter 10 digits.");
      return;
    }

    String phoneNumber = "+91${_phoneController.text}";

    try {
      if (kIsWeb) {
        // --- WEB PLATFORM FLOW ---
        // signInWithPhoneNumber automatically triggers the reCAPTCHA widget on web
        _confirmationResult = await FirebaseAuth.instance.signInWithPhoneNumber(phoneNumber);
        setState(() {
          _otpSent = true;
          _message = "OTP sent to your mobile. Please check and verify.";
        });
      } else {
        // --- NATIVE MOBILE PLATFORM FLOW (Android / iOS) ---
        await FirebaseAuth.instance.verifyPhoneNumber(
          phoneNumber: phoneNumber,
          verificationCompleted: (PhoneAuthCredential credential) async {
            UserCredential userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
            await _checkUser(userCredential.user?.uid);
          },
          verificationFailed: (FirebaseAuthException e) {
            setState(() => _message = "Verification failed: ${e.message}");
          },
          codeSent: (String verificationId, int? resendToken) {
            setState(() {
              _verificationId = verificationId;
              _otpSent = true;
              _message = "OTP sent to your mobile. Please check and verify.";
            });
          },
          codeAutoRetrievalTimeout: (String verificationId) {
            _verificationId = verificationId;
          },
        );
      }
    } catch (e) {
      setState(() => _message = "Failed to send OTP: ${e.toString()}");
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpController.text.length != 6) {
      setState(() => _message = "Please enter a valid 6-digit OTP.");
      return;
    }

    try {
      UserCredential userCredential;

      if (kIsWeb) {
        // --- WEB PLATFORM VERIFICATION ---
        if (_confirmationResult == null) {
          setState(() => _message = "Session expired. Please request OTP again.");
          return;
        }
        userCredential = await _confirmationResult!.confirm(_otpController.text);
      } else {
        // --- NATIVE MOBILE PLATFORM VERIFICATION ---
        if (_verificationId == null) {
          setState(() => _message = "Verification ID is missing. Please request OTP again.");
          return;
        }
        PhoneAuthCredential credential = PhoneAuthProvider.credential(
          verificationId: _verificationId!,
          smsCode: _otpController.text,
        );
        userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      }

      await _checkUser(userCredential.user?.uid);
    } catch (e) {
      setState(() => _message = "OTP verification failed. Please try again.");
    }
  }

  Future<void> _checkUser([String? uid]) async {
    final userId = uid ?? FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      var userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      if (!mounted) return;
      if (userDoc.exists) {
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        setState(() => _message = "You are not registered yet. Please sign up first.");
        await FirebaseAuth.instance.signOut();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.purple,
        centerTitle: true,
        toolbarHeight: 70,
        title: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Text(
              "స్వయంవికాసం",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              "మెరుగైన భవిష్యత్తు కోసం",
              style: TextStyle(
                fontSize: 12,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Login with Mobile Number",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Text("+91 | ", style: TextStyle(fontSize: 18)),
                Expanded(
                  child: TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(hintText: "Enter Mobile Number"),
                  ),
                ),
              ],
            ),

            SizedBox(height: 20),
            !_otpSent
                ? Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _sendOtp,
                    child: const Text("Send OTP"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, '/register'),
                    child: const Text("Register"),
                  ),
                ),
              ],
            )
                : Column(
              children: [
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: "Enter 6-digit OTP",
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _verifyOtp,
                    child: const Text("Verify OTP"),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Text(
              _message,
              style: const TextStyle(
                color: Colors.red,
              ),
            ),

        Transform.rotate(
          angle: 20 * math.pi / 180,
          child: Image.asset(
              'assets/images/ap_map.png',
              height: 350,
              width: double.infinity,
              fit: BoxFit.contain,
            ),
        ),

          ],
        ),
      ),
    );
  }
}