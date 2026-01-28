import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'login_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';


class SignUpScreen extends StatefulWidget {
  @override
  _SignUpScreenState createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  String? selectedRole;
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  bool isValidEmail(String email) {
    String lowerEmail = email.toLowerCase();
    if (!lowerEmail.endsWith('@gmail.com')) {
      return false;
    }
    return RegExp(r"^[a-z0-9._%+-]+$").hasMatch(lowerEmail.substring(0, lowerEmail.length - 10));
  }

  Future<String?> findUidByEmail(String email) async {
    try {
      List<String> mainCollections = ["flatholders", "watchmans"]; // ✅ Adjust as needed

      for (String collection in mainCollections) {
        var mainCollectionSnapshot = await _firestore.collection(collection).get();

        for (var doc in mainCollectionSnapshot.docs) {
          String userId = doc.id; // Get user document ID

          // 🔍 Check inside "users" subcollection of this userId
          var userSnapshot = await _firestore
              .collection(collection)
              .doc(userId)
              .collection("users")
              .doc(userId)
              .get();

          if (userSnapshot.exists && userSnapshot["email"] == email) {
            return userId;
          }
        }
      }
      return null;
    } catch (e) {
      print("Error finding UID: ${e.toString()}");
      return null;
    }
  }

  String formatName(String name) {
    return name
        .split(' ') // Split the name into words
        .map((word) => word.isNotEmpty
        ? word[0].toUpperCase() + word.substring(1).toLowerCase()
        : '')
        .join(' '); // Join back into a single string
  }

  Future<bool> checkAddressExists(String newAddress) async {
    final QuerySnapshot flatholdersSnapshot =
    await FirebaseFirestore.instance.collection('flatholders').get();

    for (var doc in flatholdersSnapshot.docs) {
      String flatholderID = doc.id; // Get each flatholder's document ID

      // Query the 'users' subcollection of each flatholder
      final QuerySnapshot usersSnapshot = await FirebaseFirestore.instance
          .collection('flatholders')
          .doc(flatholderID)
          .collection('users')
          .where('address', isEqualTo: newAddress)
          .get();

      if (usersSnapshot.docs.isNotEmpty) {
        return true; // Address found, return true
      }
    }
    return false; // Address not found
  }

  Future<void> _signUp() async {
    if (!isValidEmail(_emailController.text)) {
      showErrorDialog("Invalid email format");
      return;
    }

    if (_newPasswordController.text.length < 8 ||
        !RegExp(r'[A-Z]').hasMatch(_newPasswordController.text) ||
        !RegExp(r'[0-9]').hasMatch(_newPasswordController.text) ||
        !RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(_newPasswordController.text)) {
      showErrorDialog("Password must be at least 8 characters long with 1 uppercase letter, 1 number, and 1 special character.");
      return;
    }

    if (_newPasswordController.text != _confirmPasswordController.text) {
      showErrorDialog("Passwords do not match!");
      return;
    }

    final List<String> allowedFlats = [
      for (int i = 101; i <= 1212; i++) if (i % 100 <= 12 && i % 100 > 0) '$i'
    ];
    final List<String> buildings = ["A", "B", "C", "D"];

    String address = _addressController.text.trim();

    if (selectedRole == "Flat Holder") {
      if (address.length > 5 || !allowedFlats.contains(address.substring(1)) || !buildings.contains(address[0])) {
        showErrorDialog("Entered Address is not found");
        return;
      }
    }

    if(await checkAddressExists(address)){
      showErrorDialog("A flatholder is already register with given address");
      return;
    }else {
      try {
        String collectionPath = selectedRole == "Watchman"
            ? "watchmans"
            : "flatholders";

        // 🔒 **Register user in Firebase Authentication**
        UserCredential userCredential = await _auth
            .createUserWithEmailAndPassword(
          email: _emailController.text,
          password: _newPasswordController.text,
        );

        String uid = userCredential.user!.uid;

        // 📌 **Store user data in Firestore**
        Map<String, dynamic> userData = {
          'email': _emailController.text.trim(),
          'fullName': formatName(_nameController.text.trim()),
          'password': _newPasswordController.text, // ✅ Store password
        };

        if (selectedRole == "Flat Holder") {
          userData['address'] =
              address; // ✅ Only store address if role is Flatholder
        }

        await _firestore.collection(collectionPath).doc(uid).set({
          'role': selectedRole,
          'userID': uid.toString()
        });

        await _firestore.collection(collectionPath).doc(uid)
            .collection('users')
            .doc(uid)
            .set(userData);

        // ✅ **Show success message and navigate to login**
        await showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text("Registration Successful"),
              content: Text("Your account has been created successfully."),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Close dialog
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => LoginScreen()),
                    );
                  },
                  child: Text("OK"),
                ),
              ],
            );
          },
        );
      } catch (e) {
        showErrorDialog("Error: ${e.toString()}");
      }
    }
  }


  void showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Error"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Image.asset('assets/images/LoginBack.png', fit: BoxFit.cover, width: double.infinity, height: double.infinity),
          Center(
            child: Container(
              margin: EdgeInsets.all(15.w),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20.r),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: EdgeInsets.all(20.w),
                    // width: 350.w,
                    // height: 600.h,
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(color: Color(0xFF003465).withOpacity(0.8), width: 1.w),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(height: 10.h),
                        Text("Sign Up", style: TextStyle(fontSize: 24.sp, fontWeight: FontWeight.bold, color: Colors.white)),
                        SizedBox(height: 30.h),
                        DropdownButtonFormField<String>(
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
                            labelText: "Sign up as",
                            labelStyle: TextStyle(color: Colors.white),
                          ),
                          value: selectedRole,
                          onChanged: (value) => setState(() => selectedRole = value),
                          items: ["Watchman", "Flat Holder"].map((role) {
                            return DropdownMenuItem(value: role, child: Text(role, style: TextStyle(color: Colors.white),));
                          }).toList(),
                        ),
                        SizedBox(height: 15.h),
                        buildTextField(
                          _nameController,
                          "Full Name",
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^[a-zA-Z ]*$'))],
                        ),
                        SizedBox(height: 15.h),
                        buildTextField(
                          _emailController,
                          "Email",
                          keyboardType: TextInputType.emailAddress,
                        ),
                        if (selectedRole == "Flat Holder") ...[ // ✅ Show Address only for Flat Holders
                          SizedBox(height: 15.h),
                          buildTextField(
                            _addressController,
                            "Enter address as A101",
                            keyboardType: TextInputType.text,
                          ),
                        ],
                        SizedBox(height: 15.h),
                        buildPasswordField(
                          _newPasswordController,
                          "New Password",
                          obscureText: _obscureNewPassword,
                          onTap: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
                        ),
                        SizedBox(height: 15.h),
                        buildPasswordField(
                          _confirmPasswordController,
                          "Confirm Password",
                          obscureText: _obscureConfirmPassword,
                          onTap: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                        ),
                        SizedBox(height: 30.h),
                        ElevatedButton(
                          onPressed: _signUp,
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
                            backgroundColor: Color(0xFF003465),
                            padding: EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                          ),
                          child: Text("Register", style: TextStyle(fontSize: 18.sp, color: Colors.white)),
                        ),
                        SizedBox(height: 60.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text("Already have an account?", style: TextStyle(color: Color(0xFF003465),fontSize: 13.sp, fontWeight: FontWeight.bold)),
                            InkWell(
                              child: Text(" Sign In", style: TextStyle(fontSize: 13.sp,color: Colors.white)),
                              onTap: () {
                                Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => LoginScreen()));
                              },
                            ),
                          ],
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

