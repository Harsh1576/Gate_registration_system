import 'package:flutter/material.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:guest_registration_system/Authentication/login_screen.dart'; // Import your login screen
import 'package:shared_preferences/shared_preferences.dart';
import 'Dashboards/AdminDashboard.dart';
import 'Dashboards/FlatHolderDashboard.dart';
import 'Dashboards/WatchmanDashboard.dart';


class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    )..repeat();

    // Delay before checking login status to allow animation to play
    Future.delayed(Duration(seconds: 3), () {
      _checkLoginStatus();
    });
    // Navigate to Login after 2 seconds
    // Timer(Duration(seconds: 4), () {
    //   Navigator.pushReplacement(
    //     context,
    //     MaterialPageRoute(builder: (context) => LoginScreen()),
    //   );
    // });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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


  // Function to check login status
  Future<void> _checkLoginStatus() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool isLoggedIn = prefs.getBool("isLoggedIn") ?? false;

    if (isLoggedIn) {
      String role = prefs.getString("role") ?? "";
      String fullname = prefs.getString("fullname") ?? "Unknown";
      String email = prefs.getString("email") ?? "";
      String ID = prefs.getString("ID") ?? "";


      if (ID.isEmpty) {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (context) => LoginScreen()));
        return;
      }

      if (role == "Admin") {
        Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (context) =>
                    Admindashboard(name: fullname, email: email, role: role)));
      }

      // Fetch user status from Firestore
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection("loginRequests")
          .doc(ID)
          .get();

      if (userDoc.exists) {
        String status = userDoc["status"] ?? "pending";
        if (status == "approved") {
          // Navigate based on role
          if (role == "Watchman") {
            Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                    builder: (context) =>
                        WatchmanDashboard(name: fullname, email: email, role: role)));
          }

          if (role == "Flat Holder"){
            String? address = await getAddressByEmail(email);
            print(address);
            Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                    builder: (context) =>
                        FlatHolderDashboard(
                            name: fullname,
                            email: email,
                            role: role,
                            address: address,
                        )
                )
            );
          }
        } else {
          // Status is pending, redirect to LoginScreen
          Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (context) => LoginScreen()));
        }
      } else {
        // If no document found, fallback to LoginScreen
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (context) => LoginScreen()));
      }
    } else {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (context) => LoginScreen()));
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Text(
              "GateGuard",
              style: TextStyle(
                fontSize: 50,
                // fontWeight: FontWeight.w900,
                fontFamily: 'BalooFont', // Use a unique font like 'Lobster'
                color: Color(0xFF003465),
                letterSpacing: 2.0,
                shadows: [
                  Shadow(
                    blurRadius: 5.0,
                    color: Colors.grey.withOpacity(0.9),
                    offset: Offset(2, 2),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Image.asset("assets/images/logo.png", height: 150), // Your App Logo
                SizedBox(height: 30),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (index) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: Opacity(
                            opacity: (index == (_controller.value * 3).floor() % 3) ? 1.0 : 0.2,
                            child: const CircleAvatar(
                              radius: 5,
                              backgroundColor: Color(0xFF003465),
                            ),
                          ),
                        );
                      }),
                    );
                  },
                ),
              ],
            ),
            Text(" ")
          ],
        ),
      ),
    );
  }
}