import 'dart:math';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class RequestScreen extends StatefulWidget {
  const RequestScreen({super.key});

  @override
  State<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends State<RequestScreen> {
  List<Map<String, dynamic>> _requests = [];

  @override
  void initState() {
    super.initState();
    _fetchLoginRequests();
  }

  Future<void> _fetchLoginRequests() async {
    List<Map<String, dynamic>> requests = [];

    // Fetch from loginRequests collection
    QuerySnapshot loginSnapshot = await FirebaseFirestore.instance
        .collection("loginRequests")
        .where("status", isEqualTo: "pending")
        .get();

    requests.addAll(loginSnapshot.docs.map((doc) {
      var data = doc.data() as Map<String, dynamic>;
      return {
        "id": doc.id,
        "name": (data['fullName'] ?? "No Name").toString(),
        "email": (data['email'] ?? "No Email").toString(),
        "role": (data['role'] ?? "No role").toString(),
        "timestamp": data['timestamp'] as Timestamp?,
      };
    }).toList());

    // // Fetch from signupRequests collection
    // QuerySnapshot signupSnapshot = await FirebaseFirestore.instance
    //     .collection("signupRequests")
    //     .where("status", isEqualTo: "pending")
    //     .get();
    //
    // requests.addAll(signupSnapshot.docs.map((doc) {
    //   var data = doc.data() as Map<String, dynamic>;
    //   return {
    //     "id": doc.id,
    //     "name": (data['fullName'] ?? "No Name").toString(),
    //     "email": (data['email'] ?? "No Email").toString(),
    //     "role": (data['role'] ?? "No role").toString(),
    //     "timestamp": data['timestamp'] as Timestamp?,
    //   };
    // }).toList());

    setState(() {
      _requests = requests;
    });
  }

  void _handleLoginRequest(String id, String email, String role, bool isApproved) async {

    setState(() {
      _requests.removeWhere((request) => request["id"] == id);
    });

    if (isApproved) {
      // Fetch password properly
      String? pass = await getPasswordByEmail(email); // 👈 Await the function call
      if (pass != null) {
        // await _approveSignupRequest(id, email, pass, role);
        await FirebaseFirestore.instance.collection("loginRequests").doc(id).update({"status": "approved"});

      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Password not found for the email")),
        );
      }
    } else {
      // Update correct collection
      await FirebaseFirestore.instance.collection("loginRequests").doc(id).update({"status": "rejected"});
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Login ${isApproved ? "approved" : "rejected"}")),
    );


  }

  Future<String?> getPasswordByEmail(String email) async {
    try {
      FirebaseFirestore firestore = FirebaseFirestore.instance;
      List<String> collections = ["watchmans", "flatholders"];

      for (String collection in collections) {
        QuerySnapshot userDocs = await firestore.collection(collection).get();

        for (var userDoc in userDocs.docs) {
          // Check inside the "users" subcollection of each user document
          QuerySnapshot usersSubCollection = await firestore
              .collection(collection)
              .doc(userDoc.id)
              .collection("users")
              .where("email", isEqualTo: email)
              .get();

          if (usersSubCollection.docs.isNotEmpty) {
            var doc = usersSubCollection.docs.first;
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
            return data['password'] as String?;
          }
        }
      }

      return null; // No matching email found
    } catch (e) {
      print("Error fetching password: $e");
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
          title: Text("Login Requests"),
          centerTitle: true,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF002A52), Color(0xFF1A4D7E)], // Define gradient colors
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
              ),
            ),
          ),
      ),

        body: _requests.isEmpty
            ? Center(
          child: Text("No pending login requests", style: TextStyle(color: Colors.black),),
          ) : ListView.builder(
            itemCount: _requests.length,
            itemBuilder: (context, index) {
              var request = _requests[index];

              return Card(
                color: Color(0xFF1A4D7E),
                margin: EdgeInsets.only(
                    top: index == 0 ? 16.0 : 8.0,
                    bottom: index == _requests.length-1 ? 16.0 : 8.0,
                    right: 12.0,
                    left: 12.0
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20), // Rounded edges
                ),
                elevation: 8, // Adds shadow effect
                child: Column(
                  children: [
                    // Upper Section (Name, Email, Flat Number)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      decoration: BoxDecoration(
                          color: Color(0xFFd8e8f7),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(width: 3, color: Color(0xFF1A4D7E))
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            leading: CircleAvatar(
                              radius: 25,
                              backgroundColor: Color(0xFF1A4D7E),
                              child: Icon(Icons.person, color: Colors.white , size: 26,),
                            ),
                            title: Text(
                              '${request["name"]}',
                              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                            ),
                            subtitle: Text(
                              '${request["email"]!}',
                              style: TextStyle(color: Colors.black87),
                            ),
                            trailing: Container(
                              decoration: BoxDecoration(
                                color: Color(0xFF1A4D7E).withOpacity(0.6),
                                borderRadius: BorderRadius.circular(5)
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                child: Text(
                                  '${request["role"]}',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black, fontSize: 12),
                                ),
                              ),
                            ),
                          ),

                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 50),
                            child: ButtonBar(
                              alignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                InkWell(
                                  child: Container(
                                    decoration: BoxDecoration(
                                        color: Colors.green.shade100,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(width: 1, color: Colors.green)
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                                      child: Text("Accept", style: TextStyle(color: Colors.green, fontSize: 17, fontWeight: FontWeight.bold),),
                                    ),
                                  ),
                                  onTap: () => _handleLoginRequest(request["id"]!, request["email"]!, request["role"] ,true),
                                ),
                                SizedBox(width: 20),
                                InkWell(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade100,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(width: 1, color: Colors.red)
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                                      child: Text("Reject", style: TextStyle(color: Colors.red, fontSize: 17, fontWeight: FontWeight.bold),),
                                    ),
                                  ),
                                  onTap: () => _handleLoginRequest(request["id"]!, request["email"]!, request["role"] ,false),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: Color(0xFF1A4D7E) ,
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(20),
                          bottomRight: Radius.circular(20),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text("${formatTimestamp(request["timestamp"])}", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFFEF7FF)),)
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
     }
}

String formatTimestamp(Timestamp? timestamp) {
  if (timestamp == null) return 'N/A'; // Handle null case
  DateTime dateTime = timestamp.toDate(); // Convert to DateTime
  return DateFormat('dd/MM/yyyy hh:mm a').format(dateTime); // Format as '30/03/2024 05:30 PM'
}
