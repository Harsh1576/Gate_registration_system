import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:guest_registration_system/Authentication/login_screen.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

class ForgotPasswordScreen extends StatefulWidget {
  @override
  _ForgotPasswordScreenState createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool isOTPSent = false;
  bool isOTPVerified = false;
  bool showPassword = false;
  String? oldPassword;
  int generatedOTP = 0;
  String? userId;
  String? flatHolderId;
  Timer? _timer;
  int _secondsRemaining = 60;
  bool _otpExpired = false;
  bool _obscureNewPassword = true;


  void _sendOTP() async {
    String email = _emailController.text.trim();
    if (!email.endsWith("@gmail.com")) {
      _showPopup("Invalid Email", "Please enter a valid email address.");
      return;
    }

    bool userExists = false;
    List<String> collections = ["flatholders", "watchmans"];

    for (String collection in collections) {
      QuerySnapshot<Map<String, dynamic>> parentCollection =
      await _firestore.collection(collection).get();

      for (var doc in parentCollection.docs) {
        QuerySnapshot userSnapshot = await _firestore
            .collection(collection)
            .doc(doc.id)
            .collection("users")
            .where("email", isEqualTo: email)
            .get();

        if (userSnapshot.docs.isNotEmpty) {
          userExists = true;
          userId = userSnapshot.docs.first.id;
          flatHolderId = doc.id;
          oldPassword = userSnapshot.docs.first["password"];
          break;
        }
      }

      if (userExists) break; // Stop searching if user is found
    }

    if (!userExists) {
      _showPopup("Error", "Email not found in records");
      return;
    }

    generatedOTP = Random().nextInt(900000) + 100000;
    await _firestore.collection("otp_verifications").doc(userId).set({
      "otp": generatedOTP,
      "timestamp": Timestamp.now(),
    });

    await _sendEmail(email, generatedOTP);
    setState(() {
      isOTPSent = true;
      _secondsRemaining = 60;
      _otpExpired = false;
    });
    _startCountdown();
    _showPopup("Success", "OTP sent to your email");
  }


  void _startCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        setState(() => _otpExpired = true);
        timer.cancel();
      }
    });
  }

  Future<void> _sendEmail(String email, int otp) async {
    final smtpServer = gmail('mahakalcinema16@gmail.com', 'trcb nagw rvyu swnn');
    final message = Message()
      ..from = Address('mahakalcinema16@gmail.com', 'GuestRegistrationSystem')
      ..recipients.add(email)
      ..subject = 'Your OTP Code'
      ..text = 'Your OTP is: $otp';

    try {
      await send(message, smtpServer);
    } catch (e) {
      _showPopup("Error", "Failed to send OTP: $e");
    }
  }

  void _verifyOTP() async {
    int enteredOTP = int.tryParse(_otpController.text.trim()) ?? 0;
    if (enteredOTP == 0) {
      _showPopup("Invalid OTP", "Please enter a valid OTP");
      return;
    }

    if (_otpExpired) {
      _showPopup("Error", "OTP expired! Request a new one.");
      return;
    }

    QuerySnapshot otpSnapshot = await _firestore
        .collection("otp_verifications")
        .where("otp", isEqualTo: enteredOTP)
        .get();

    if (otpSnapshot.docs.isNotEmpty) {
      setState(() {
        isOTPVerified = true;
        isOTPSent = false;
      });
      _showPopup("Success", "OTP Verified! Enter a new password.");
    } else {
      _showPopup("Error", "Invalid OTP, try again!");
    }
  }

  void _updatePassword() async {
    String newPassword = _newPasswordController.text.trim();
    if (_newPasswordController.text.length < 8 ||
        !RegExp(r'[A-Z]').hasMatch(_newPasswordController.text) ||
        !RegExp(r'[0-9]').hasMatch(_newPasswordController.text) ||
        !RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(_newPasswordController.text)) {
      _showPopup("Note","Password must be at least 8 characters long with 1 uppercase letter, 1 number, and 1 special character.");
      return;
    }

    if (userId != null && flatHolderId != null) {
      List<String> collections = ["flatholders", "watchmans"];
      bool updated = false;

      for (String collection in collections) {
        DocumentReference userDoc = _firestore
            .collection(collection)
            .doc(flatHolderId)
            .collection("users")
            .doc(userId);

        DocumentSnapshot userSnapshot = await userDoc.get();
        if (userSnapshot.exists) {
          await userDoc.update({"password": newPassword});
          updated = true;
          break; // Stop searching once password is updated
        }
      }

      if (updated) {
        // After successful password update in database
        Future.delayed(Duration(seconds: 1), () {
          showDialog(
            context: context,
            barrierDismissible: false, // Prevent dismissing without tapping OK
            builder: (context) => AlertDialog(
              title: Text("Success"),
              content: Text("Password updated successfully!"),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Close dialog
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => LoginScreen()), // Navigate to login
                    );
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: Color(0xFF2A292F),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),

                  ),
                  child: Text("OK"),
                ),
              ],
            ),
          );
        });
      } else {
        _showPopup("Error", "Failed to update password. User not found.");
      }
    }
  }


  void _showPopup(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFF1B191E),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: Text("OK"),
              style: TextButton.styleFrom(
                backgroundColor: Color(0xFF2A292F),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Image.asset(
            'assets/images/LoginBack.png',
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),
          Center(
            child: Container(
              margin: EdgeInsets.all(15.w),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20.r),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: EdgeInsets.all(20.w),
                    width: 330.w,
                    height: 250.h,
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(
                          color: Color(0xFF003465).withOpacity(0.8),
                          width: 1.w),
                    ),
                    child: Column(
                      children: [
                        SizedBox(height: 10.h,),
                        Text("Forgot Password", style: TextStyle(color: Colors.white, fontSize: 24.sp, fontWeight: FontWeight.bold),),
                        SizedBox(height: 35.h,),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (!isOTPSent && !isOTPVerified) ...[
                              buildTextField(
                                _emailController,
                                "Enter Email to reset password",
                                keyboardType: TextInputType.emailAddress,
                              ),
                              SizedBox(height: 20),
                              ElevatedButton(
                                  onPressed: _sendOTP,
                                  child: Text("Send OTP", style: TextStyle(
                                    fontSize: 16.sp,
                                    color: Colors.white,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10.r)),
                                    backgroundColor: Color(0xFF003465),
                                    padding: EdgeInsets.symmetric(
                                        vertical: 8.h, horizontal: 20.w),
                                  )
                               ),
                            ],
                            if (isOTPSent && !isOTPVerified) ...[
                              buildTextField(
                                _otpController,
                                "OTP",
                                keyboardType: TextInputType.number,
                              ),
                              SizedBox(height: 10),
                              Text("Time remaining: $_secondsRemaining seconds", style: TextStyle(color: Color(0xFF003465))),
                              SizedBox(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  if (_otpExpired)
                                    InkWell(
                                      onTap: _sendOTP,
                                      child: Text("Resend OTP",
                                        style: TextStyle(
                                          fontSize: 16.sp,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ElevatedButton(
                                      onPressed: _verifyOTP,
                                      child: Text("Verify OTP",
                                        style: TextStyle(
                                          fontSize: 16.sp,
                                          color: Colors.white,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                      shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10.r)),
                                      backgroundColor: Color(0xFF003465),
                                      padding: EdgeInsets.symmetric(
                                        vertical: 8.h, horizontal: 20.w),
                                            )
                                  ),
                                ],
                              ),
                            ],
                            if (isOTPVerified) ...[
                              buildPasswordField(
                                _newPasswordController,
                                "New Password",
                                obscureText: _obscureNewPassword,
                                onTap: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
                              ),
                              SizedBox(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  ElevatedButton(
                                    onPressed: () => setState(() => showPassword = !showPassword),
                                    child: Text(showPassword ? "Hide Old Password" : "Show Old Password",
                                      style: TextStyle(
                                        fontSize: 16.sp,
                                        color: Colors.white,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10.r)),
                                      backgroundColor: Color(0xFF003465),
                                      padding: EdgeInsets.symmetric(
                                          vertical: 8.h, horizontal: 15.w),
                                    )
                                  ),
                                  ElevatedButton(
                                      onPressed: _updatePassword,
                                      child: Text("Reset Password",
                                        style: TextStyle(
                                          fontSize: 16.sp,
                                          color: Colors.white,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(10.r)),
                                        backgroundColor: Color(0xFF003465),
                                        padding: EdgeInsets.symmetric(
                                            vertical: 8.h, horizontal: 15.w),
                                      )
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: 20.h,),
                        if (showPassword)
                          Container(
                            child: Text("Old Password: $oldPassword",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold
                              )
                            ),
                            padding: EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  width: 3.w,
                                  color: Color(0xFF003465)
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTextField(
      TextEditingController controller,
      String label, {
        bool obscureText = false,
        TextInputType keyboardType = TextInputType.text,
        List<TextInputFormatter>? inputFormatters,
      }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      cursorColor: Colors.white,
      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: BorderSide(color: Color(0xFF003465), width: 3.w),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: BorderSide(color: Color(0xFF003465), width: 3.w),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: BorderSide(color: Color(0xFF003465), width: 3.w),
        ),
        labelText: label,
        labelStyle: TextStyle(color: Colors.white),
      ),
    );
  }

  Widget buildPasswordField(
      TextEditingController controller,
      String label, {
        required bool obscureText,
        required VoidCallback onTap,
      }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      cursorColor: Colors.white,
      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: BorderSide(color: Color(0xFF003465), width: 3.w),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: BorderSide(color: Color(0xFF003465), width: 3.w),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: BorderSide(color: Color(0xFF003465), width: 3.w),
        ),
        labelText: label,
        labelStyle: TextStyle(color: Colors.white),
        suffixIcon: IconButton(
          icon: Icon(
            obscureText ? Icons.visibility_off : Icons.visibility,
            color: Colors.white,
          ),
          onPressed: onTap,
        ),
      ),
    );
  }

}
