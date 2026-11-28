import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:math' as math;

class RegisterScreen extends StatefulWidget {
  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _emailController = TextEditingController();
  final _mandalController = TextEditingController();
  final _districtController = TextEditingController();
  final _villageController = TextEditingController();

  String? _verificationId;
  bool _otpSent = false;
  String _message = "";
  bool _otpVerified = false;
  ConfirmationResult? _webConfirmation;
  bool _sending = false;

  Future<void> _sendOtp() async {
    if (_phoneController.text.length < 10) {
      setState(() => _message = "Mobile number is incorrect. Please enter 10 digits.");
      return;
    }
    if (_sending) return; // ignore double taps (a common cause of the reCAPTCHA error)
    _sending = true;

    final phone = "+91${_phoneController.text.trim()}";

    try {
      if (kIsWeb) {
        // Web: reCAPTCHA is handled automatically
        _webConfirmation = await FirebaseAuth.instance.signInWithPhoneNumber(phone);
        if (!mounted) return;
        setState(() {
          _otpSent = true;
          _message = "OTP sent to your mobile. Please check and verify.";
        });
      } else {
        // Android / iOS: your existing flow, unchanged
        await FirebaseAuth.instance.verifyPhoneNumber(
          phoneNumber: phone,
          verificationCompleted: (PhoneAuthCredential credential) async {
            await FirebaseAuth.instance.signInWithCredential(credential);
            if (!mounted) return;
            setState(() {
              _otpVerified = true;
              _message = "OTP Auto Verified Successfully";
            });
          },
          verificationFailed: (FirebaseAuthException e) {
            if (!mounted) return;
            setState(() => _message = "Verification failed: ${e.code} ${e.message}");
          },
          codeSent: (String verificationId, int? resendToken) {
            if (!mounted) return;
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
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _message = "Verification failed: ${e.code} ${e.message}");
    } catch (e) {
      if (!mounted) return;
      setState(() => _message = "Could not send OTP. Please try again.");
    } finally {
      _sending = false;
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpController.text.length != 6) {
      setState(() => _message = "Please enter a valid 6-digit OTP.");
      return;
    }

    try {
      if (kIsWeb) {
        if (_webConfirmation == null) {
          setState(() => _message = "Please request an OTP first.");
          return;
        }
        await _webConfirmation!.confirm(_otpController.text.trim());
      } else {
        if (_verificationId == null) {
          setState(() => _message = "Please request an OTP first.");
          return;
        }
        final credential = PhoneAuthProvider.credential(
          verificationId: _verificationId!,
          smsCode: _otpController.text.trim(),
        );
        await FirebaseAuth.instance.signInWithCredential(credential);
      }

      if (!mounted) return;
      setState(() {
        _otpVerified = true;
        _message = "OTP Verified Successfully";
      });
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _message = "Verification failed: ${e.code}");
    } catch (e) {
      if (!mounted) return;
      setState(() => _message = "Registration failed. Please try again.");
    }
  }

  Future<void> _registerUser() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() {
        _message = "Please enter your name";
      });
      return;
    }

    await _saveUser();
    Navigator.pushReplacementNamed(context, '/home');
  }

  Future<void> _saveUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {

      String userId = await generateUserId();

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'phone': "+91${_phoneController.text}",
        'name': _nameController.text.trim(),
        'email': _emailController.text.isNotEmpty ? _emailController.text : null,
        'district': _districtController.text,
        'mandal': _mandalController.text,
        'village': _villageController.text,
        'user_id': userId,
        'role' : 'user',
        'created_at': Timestamp.now(),
        'last_login': Timestamp.now(),
      });
    }
  }

  Future<String> generateUserId() async {
    final random = math.Random();

    while (true) {
      String userD =
      (1000000000 + random.nextInt(900000000)).toString();

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .where('user_id', isEqualTo: userD)
          .get();

      if (doc.docs.isEmpty) {
        return userD;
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

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const Text(
              "Register with Mobile Number",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                const Text(
                  "+91 | ",
                  style: TextStyle(fontSize: 18),
                ),
                Expanded(
                  child: TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: "Enter Mobile Number",
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

          // STAGE 1
            if (!_otpSent)
              ElevatedButton(
                onPressed: _sendOtp,
                child: const Text("Send OTP"),
              ),

            // STAGE 2
            if (_otpSent && !_otpVerified)
              Column(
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

                  ElevatedButton(
                    onPressed: _verifyOtp,
                    child: const Text("Verify OTP"),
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

            const SizedBox(height: 20),

            // STAGE 3 - ONLY AFTER OTP VERIFIED
            if (_otpVerified)
              Column(
                children: [
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: "Full Name",
                    ),
                  ),

                  TextField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      labelText: "Optional Email",
                    ),
                  ),

                  TextField(
                    controller: _districtController,
                    decoration: const InputDecoration(
                      labelText: "District",
                    ),
                  ),

                  TextField(
                    controller: _mandalController,
                    decoration: const InputDecoration(
                      labelText: "Mandal",
                    ),
                  ),

                  TextField(
                    controller: _villageController,
                    decoration: const InputDecoration(
                      labelText: "Village/City",
                    ),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _registerUser,
                      child: const Text("Register"),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 20),

            // IMAGE ALWAYS VISIBLE BEFORE REGISTRATION FIELDS
            Center(
              child: Transform.rotate(
                angle: 20 * math.pi / 180,
                child: Image.asset(
                  'assets/images/ap_map.png',
                  height: 320,
                  fit: BoxFit.contain,
                ),
              ),
            ),

          ],
        ),
      ),
    );
  }
}
