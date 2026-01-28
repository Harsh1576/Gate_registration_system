import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:guest_registration_system/Authentication/ForgotPasswordScreen.dart';
import 'package:guest_registration_system/Authentication/SignUpScreen.dart';
import 'package:guest_registration_system/Dashboards/WatchmanDashboard.dart';
import 'package:guest_registration_system/Dashboards/FlatHolderDashboard.dart';
import 'package:guest_registration_system/Dashboards/AdminDashboard.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String? selectedRole;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool obscureText = true;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;


  @override
  void initState() {
    super.initState();
    fetchAndStoreName(_emailController.text); // Fetch data when widget loads
  }

  Future<void> _login() async {
    if (selectedRole == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Please select a role")));
      return;
    }

    try {
      if (selectedRole == "Admin") {

        QuerySnapshot adminSnapshot =
        await _firestore.collection("AdminZG@91").get();

        bool isAdminValid = false;
        for (var doc in adminSnapshot.docs) {
          var data = doc.data() as Map<String, dynamic>;
          if (data["email"] == _emailController.text.trim() &&
              data["password"] == _passwordController.text.trim()) {
            isAdminValid = true;
            break;
          }
        }


        if (isAdminValid) {
          String? fullname = await getFullNameByEmail(_emailController.text.trim());
          String? ID = await getDocumentIdByEmail(_emailController.text.trim());
          print(fullname);
          print(ID!);
          await saveUserType("Admin", fullname ?? "Unknown", _emailController.text, ID!);
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text("Admin Login Successful")));
          Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  builder: (context) => Admindashboard(
                    name: fullname,
                    email: _emailController.text,
                    role: selectedRole,
                  )));
        } else {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text("Invalid Admin Credentials")));
        }
      } else {
        // Non-admin users (Watchman & Flatholder)
        UserCredential userCredential = await _auth.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        String collection = selectedRole == "Watchman" ? "watchmans" : "flatholders";
        String userId = userCredential.user!.uid; // Firebase UID

        DocumentSnapshot userDoc = await _firestore
            .collection(collection)
            .doc(userId)
            .collection("users")
            .doc(userId)
            .get();

        if (userDoc.exists) {
          var userData = userDoc.data() as Map<String, dynamic>;
          String fullname = userData['fullName'] ?? "Unknown";
          String? ID = await getDocumentIdByEmail(_emailController.text.trim());
          print("UID :"+ID!);
          await saveUserType(selectedRole!, fullname, _emailController.text.trim(), ID!);

          // 🔥 Check if the login request already exists
          DocumentSnapshot loginRequest =
          await _firestore.collection("loginRequests").doc(userId).get();

          if (!loginRequest.exists) {
            // 🆕 First-time login: Send request
            await _firestore.collection("loginRequests").doc(userId).set({
              'userId': userId,
              'email': _emailController.text,
              'role': selectedRole,
              'fullName': fullname,
              'status': 'pending', // Initial status
              'timestamp': FieldValue.serverTimestamp(),
            });

            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Waiting for admin approval...")));
          } else {
            // ✅ Check approval status
            var requestData = loginRequest.data() as Map<String, dynamic>;
            String status = requestData['status'];

            if (status == "approved") {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Login Successful")));

              // 🌟 Navigate based on Role
              if (selectedRole == "Watchman") {
                Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (context) => WatchmanDashboard(
                          name: fullname,
                          email: _emailController.text.trim(),
                          role: selectedRole,
                        )));
              } else if (selectedRole == "Flat Holder") {
                String? address = await getAddressByEmail(_emailController.text.trim());
                Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (context) => FlatHolderDashboard(
                          name: fullname,
                          email: _emailController.text.trim(),
                          role: selectedRole,
                          address: address,
                        )));
              }
            } else if (status == "pending") {
              // ⏳ Still waiting for approval
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text("Your request is still pending. Please wait.")));
            } else if (status == "rejected") {
              // ❌ Rejected by admin
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Your request was rejected by the admin.")));
            }
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("User not found in $collection collection")));
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: ${e.toString()}")));
      print("Invalid credentials");
    }
  }

  void _waitForAdminApproval(String userId, String fullname, String email, String role) {
    _firestore.collection("loginRequests").doc(userId).snapshots().listen((doc) {
      if (doc.exists) {
        var data = doc.data();
        if (data!['status'] == 'approved') {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Login Approved! Redirecting...")));

          // Redirect based on role
          if (role == "Watchman") {
            Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                    builder: (context) => WatchmanDashboard(
                      name: fullname,
                      email: email,
                      role: selectedRole,
                    )));
          } else {
            Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                    builder: (context) => FlatHolderDashboard(
                      name: fullname,
                      email: email,
                      role: selectedRole,
                      address: getAddressByEmail(email).toString(),
                    )));
          }
        } else if (data['status'] == 'rejected') {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Admin Rejected Your Login Request")));
        }
      }
    });
  }

  Future<String?> getFullNameByEmail(String email) {
    // Reference to the Firestore collection
    CollectionReference users = FirebaseFirestore.instance.collection('AdminZG@91');

    // Query Firestore to find the document where email matches
    return users.where('email', isEqualTo: email).get().then((querySnapshot) {
      if (querySnapshot.docs.isNotEmpty) {
        var doc = querySnapshot.docs.first;
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>; // Cast to Map
        return data['fullname'] as String?;
      }
      return null; // No matching document found
    }).catchError((e) {
      print("Error fetching name: $e");
      return null;
    });
  }

  Future<String?> getAddressByEmail(String email) async {
    // Get all flatholders
    QuerySnapshot flatholdersSnapshot =
    await FirebaseFirestore.instance.collection('flatholders').get();

    for (var flatholder in flatholdersSnapshot.docs) {
      String flatholderID = flatholder.id; // Get flatholder document ID

      // Query users subcollection for a matching email
      QuerySnapshot usersSnapshot = await FirebaseFirestore.instance
          .collection('flatholders')
          .doc(flatholderID)
          .collection('users')
          .where('email', isEqualTo: email)
          .get();

      if (usersSnapshot.docs.isNotEmpty) {
        return usersSnapshot.docs.first['address']; // Return address
      }
    }
    return null; // No matching email found
  }

  Future<String?> getDocumentIdByEmail(String email) async {
    try {
      // List of main collections to search in
      List<String> collections = ["flatholders", "watchmans", "AdminZG@91"];

      for (String collection in collections) {
        if (collection == "AdminZG@91"){
          QuerySnapshot querySnapshot = await FirebaseFirestore.instance
              .collection('AdminZG@91') // Collection Name
              .where('email', isEqualTo: email) // Filter by email
              .get();

          if (querySnapshot.docs.isNotEmpty) {
            return querySnapshot.docs.first.id; // Return the UID (Document ID)
          } else {
            return null; // No admin found with this email
          }
        }
        QuerySnapshot querySnapshot =
        await FirebaseFirestore.instance.collection(collection).get();

        for (var doc in querySnapshot.docs) {
          // Fetch the "users" subcollection inside each document
          DocumentSnapshot userDoc = await FirebaseFirestore.instance
              .collection(collection)
              .doc(doc.id)
              .collection("users")
              .doc(doc.id) // Assuming document ID is same as parent ID
              .get();

          if (userDoc.exists && userDoc["email"] == email) {
            print("Email found in collection: $collection");
            return doc.id; // Return the parent document ID
          }
        }
      }

      return null; // No match found in any collection
    } catch (e) {
      print("Error fetching document ID: $e");
      return null;
    }
  }

  String globalName = "data"; // Global variable

  void fetchAndStoreName(String? email) async {
    String? name = await getFullNameByEmail(email.toString());
    setState(() {
      globalName = name.toString();
    });
  }

  Future<void> saveUserType(String role, String fullname, String email, String ID) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString("role", role);
    await prefs.setString("fullname", fullname);
    await prefs.setString("email", email);
    await prefs.setString("ID", ID);
    await prefs.setBool("isLoggedIn", true);  // Mark user as logged in
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context, designSize: Size(360, 690));
    return Scaffold(
      resizeToAvoidBottomInset: false,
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
                    // width: 330.w,
                    // height: 450.h,
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(
                          color: Color(0xFF003465).withOpacity(0.8),
                          width: 1.w),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(height: 10.h),
                        Text(
                          "Login",
                          style: TextStyle(
                              fontSize: 24.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                        SizedBox(height: 30.h),

                        DropdownButtonFormField<String>(
                          decoration: _inputDecoration("Login as"),
                          value: selectedRole,
                          onChanged: (value) => setState(() => selectedRole = value),
                          items: ["Watchman", "Flat Holder", "Admin"].map((role) {
                            return DropdownMenuItem(
                              value: role,
                              child: Text(
                                role,
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold),
                              ),
                            );
                          }).toList(),
                        ),
                        SizedBox(height: 15.h),

                        TextField(
                          controller: _emailController,
                          cursorColor: Colors.white,
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          decoration: _inputDecoration("Email"),
                        ),
                        SizedBox(height: 15.h),

                        TextField(
                          controller: _passwordController,
                          obscureText: obscureText,
                          cursorColor: Colors.white,
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          decoration: _inputDecoration("Password").copyWith(
                            suffixIcon: IconButton(
                              icon: Icon(
                                  obscureText ? Icons.visibility_off : Icons.visibility,
                                  color: Colors.white),
                              onPressed: () => setState(() => obscureText = !obscureText),
                            ),
                          ),
                        ),
                        SizedBox(height: 30.h),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            InkWell(
                              child: Text('Forgot password?', style: TextStyle(fontSize: 16.sp, color: Colors.white),),
                              onTap: (){
                                Navigator.push(context, MaterialPageRoute(builder: (context) => ForgotPasswordScreen()));
                              },
                            ),
                            ElevatedButton(
                              onPressed: _login,
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10.r)),
                                backgroundColor: Color(0xFF003465),
                                padding: EdgeInsets.symmetric(
                                    vertical: 8.h, horizontal: 20.w),
                              ),
                              child: Text("Sign In", style: TextStyle(fontSize: 16.sp, color: Colors.white)),
                            ),
                          ],
                        ),
                        SizedBox(height: 40.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text("Don't have an account?",
                                style: TextStyle(
                                    color: Color(0xFF003465),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.sp)),
                            InkWell(
                              child: Text(" Register for free", style: TextStyle(color: Colors.white, fontSize: 13.sp)),
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => SignUpScreen())),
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

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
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
    );
  }
}
