import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:guest_registration_system/Dashboards/homeVisitors .dart';
import 'package:guest_registration_system/Dashboards/VerifiedUserDetails.dart';
import 'package:guest_registration_system/RequestPage/RequestPage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../Authentication/login_screen.dart';

class GlassDrawer extends StatefulWidget {
  final String? name;
  final String? email;
  final String? role;
  final String? address;
  const GlassDrawer({super.key, this.email, this.name, this.role, this.address});

  @override
  State<GlassDrawer> createState() => _GlassDrawerState();
}

class _GlassDrawerState extends State<GlassDrawer> {

  Future<void> logout(BuildContext context) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear(); // Clears all stored data
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (context) => LoginScreen()));
  }

  Future<int> countPendingRequests() async {
    int pendingCount = 0;

    // Fetch all documents from the 'loginRequests' collection
    QuerySnapshot snapshot = await FirebaseFirestore.instance
        .collection('loginRequests')
        .get();

    // Loop through each document
    for (var doc in snapshot.docs) {
      var data = doc.data() as Map<String, dynamic>;

      // Check if the 'status' is 'pending'
      if (data['status'] == 'pending') {
        pendingCount++;
      }
    }

    return pendingCount;
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.transparent,
      child: Stack(
        children: [
          // Glassmorphism Effect
          ClipRRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade500.withOpacity(0.1), // Transparent effect
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
              ),
            ),
          ),
          // Drawer Content
          ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  color: Colors.transparent, // Transparent header
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.white,
                            radius: 35,
                            child: Icon(Icons.person, size: 50, color: Color(0xFF003465),),
                          ),
                          SizedBox(width: 15,),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text("${widget.name}",
                                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(height: 2,),
                              Text(
                                "${widget.email}",
                                style: TextStyle(color: Colors.white.withOpacity(0.8)),
                              ),
                              SizedBox(height: 5,),
                              Container(
                                  decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(5),
                                      color: Color(0xFF003465)
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 3),
                                    child: Text(widget.address != null ? "${widget.role}-${widget.address}" : "${widget.role}",
                                      style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                    ),
                                  )
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              ListTile(
                leading: Icon(Icons.home, color: Colors.white),
                title: Text("Home", style: TextStyle(color: Colors.white)),
              ),
              if (widget.role == 'Admin')
                InkWell(
                  child: ListTile(
                    leading: Icon(Icons.perm_contact_cal, color: Colors.white),
                    title: Text("All Visitors", style: TextStyle(color: Colors.white)),
                  ),
                  onTap: (){
                    Navigator.push(context, MaterialPageRoute(builder: (context) => HomeVisitors(title: "All Visitors",)));
                  },
                ),
              if (widget.role == 'Admin')
                InkWell(
                  onTap: (){
                    Navigator.push(
                        context, MaterialPageRoute(builder: (context) => RequestScreen()));
                  },
                  child: ListTile(
                    leading: Icon(Icons.lock, color: Colors.white),
                    title: Text("Log-in Requests", style: TextStyle(color: Colors.white)),
                    trailing: FutureBuilder<int>(
                      future: countPendingRequests(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return SizedBox(); // Return nothing if count is 0
                        }
                        if (snapshot.hasError) {
                          return SizedBox(); // Return nothing if count is 0
                        }

                        int pendingCount = snapshot.data ?? 0;

                        if (pendingCount == 0) {
                          return SizedBox(); // Return nothing if count is 0
                        }

                        return CircleAvatar(
                          radius: 10,
                          backgroundColor: Colors.red,
                          child: Text(
                            '$pendingCount',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),
                ),

              if (widget.role == 'Admin')
                InkWell(
                  child: ListTile(
                    leading: Icon(Icons.verified, color: Colors.white),
                    title: Text("Verified Users", style: TextStyle(color: Colors.white)),
                  ),
                  onTap: (){
                    Navigator.push(
                        context, MaterialPageRoute(builder: (context) => verifiedUserDetails())
                    );
                  },
                ),
              if (widget.role == "Flat Holder")
                InkWell(
                  child: ListTile(
                    leading: Icon(Icons.people, color: Colors.white),
                    title: Text("Home Visitors", style: TextStyle(color: Colors.white)),
                  ),
                  onTap: (){
                    Navigator.push(context, MaterialPageRoute(builder: (context) => HomeVisitors(address: widget.address!, title: "My Home Visitors",)));
                  },
                ),
              ListTile(
                leading: Icon(Icons.settings, color: Colors.white),
                title: Text("Settings", style: TextStyle(color: Colors.white)),
              ),
              InkWell(
                child: ListTile(
                  leading: Icon(Icons.logout, color: Colors.white),
                  title: Text("Logout", style: TextStyle(color: Colors.white)),
                onTap: (){
                  logout(context);
                },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
