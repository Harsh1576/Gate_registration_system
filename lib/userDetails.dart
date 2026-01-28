import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:ui';
import 'package:intl/intl.dart';

class UserDetails extends StatefulWidget {
    final String name;
    final String email;
    final String role;
    final String address;
    final String entryBy;
    final String time;
    final String status;
    final String vid;
    final String exittime;

  UserDetails({
    Key? key,
    required this.name,
    required this.email,
    required this.role,
    required this.address,
    required this.entryBy,
    required this.time,
    required this.status,
    required this.vid,
    required this.exittime
  }) : super(key: key);

  static void showUserDetails(BuildContext context, {
    required String name,
    required String email,
    required String role,
    required String address,
    required String entryBy,
    required String time,
    required String status,
    required String vid,
    required String exittime
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return UserDetails(
          name: name,
          email: email,
          role: role,
          address: address,
          entryBy: entryBy,
          time: time,
          status: status,
          vid: vid,
          exittime: exittime,
        );
      },
    );
  }

  @override
  State<UserDetails> createState() => _UserDetailsState();
}

class _UserDetailsState extends State<UserDetails> {
  bool isExited = false;

  Color exitcolor = Colors.white;

  Color bgexitcolor = Color(0xFF003465);

  @override
  void initState() {
    super.initState();
    loadVisitorExitStatus(); // 👈 REQUIRED
  }



  Future<void> markVisitorExited(String docId,String role) async {
    CollectionReference guests = FirebaseFirestore.instance
        .collection('visitors')
        .doc(role) // first-level doc
        .collection(role); // subcollection

    await guests.doc(docId).update({
      'isExited': true,
      'exitTime': FieldValue.serverTimestamp(), // optional
    });

    print("Visitor $docId marked as exited");
  }

  Future<void> loadVisitorExitStatus() async {
    try {
      String role = widget.role.trim().toLowerCase().endsWith('s')
          ? widget.role.trim().toLowerCase()
          : "${widget.role.trim().toLowerCase()}s";

      String docId = widget.vid;

      final doc = await FirebaseFirestore.instance
          .collection('visitors')
          .doc(role)
          .collection(role)
          .doc(docId)
          .get();

      if (doc.exists) {
        setState(() {
          isExited = doc.data()?['isExited'] == true;
        });
      }
    } catch (e) {
      print("Error loading isExited: $e");
    }
  }



  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
              child: Container(
                color: Colors.black.withOpacity(0.1),
              ),
            ),
          ),
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.8,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Visitor Details", style: TextStyle(color: Color(0xFF003465), fontSize: 20, fontWeight: FontWeight.bold),),
                          InkWell(
                            child: Container(
                              width: 75,
                              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                              decoration: BoxDecoration(
                                color: isExited ? Colors.green : Color(0xFF003465).withOpacity(0.3),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  Text(
                                    isExited ? "Exited" : "Exit",
                                    style: TextStyle(color: Colors.white, fontSize: 12),
                                  ),
                                  isExited? Icon(Icons.verified, size: 16, color: Colors.white): Icon(Icons.exit_to_app, size: 16, color: Colors.white)
                                ],
                              ),
                            ),
                            onTap: isExited
                                ? null
                                : () async {
                              String docId = widget.vid;
                              String role = widget.role.toLowerCase() + "s";
                              print("role = "+role);
                              print("docid = "+docId);
                              try {
                                await markVisitorExited(docId, role);

                                // update UI
                                setState(() {
                                  isExited = true;
                                });
                              } catch (e) {
                                print("Error marking exited: $e");
                              }
                            },
                          ),

                        ],
                      ),
                      SizedBox(height: 10,),
                      _buildListTile('Name', widget.name),
                      _buildListTile('Email', widget.email),
                      _buildListTile('Role', widget.role),
                      _buildListTile('Address', widget.address),
                      _buildListTile('Entry By', widget.entryBy),
                      _buildListTile('Time', "Entry : "+widget.time + "\nExit :"+widget.exittime),
                      _buildListTile('Status', widget.status, isStatus: true),
                      const SizedBox(height: 20),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            backgroundColor: Color(0xFF003465),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          child: const Text('Close', style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListTile(String title, String value, {bool isStatus = false}) {
    return Container(
     height: 52,
      margin: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),

      ),
      child: Center(
        child: ListTile(
          leading: _buildProfile(title),
          minTileHeight: 50,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Text(
            title,
            style: TextStyle(color: Color(0xFF003465), fontWeight: FontWeight.bold, fontSize: 13),
          ),
          subtitle: isStatus ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal:8, vertical: 1),
                decoration: BoxDecoration(
                  color: value == "Approved" ? Colors.green.shade100 : value == "Rejected" ? Colors.red.shade100 : Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(5)
                ),
                child: Text(
                  value,
                  style: TextStyle(
                    color: value == 'Approved' ? Colors.green : value == "Rejected" ? Colors.red :  Colors.black , fontSize: 11
                  ),
                ),
              ),
            ],
          ) : Text(value, style: TextStyle(color: Color(0xFF003465), fontSize: 11),),
        ),
      ),
    );
  }

  Widget _buildProfile(String title){
    return CircleAvatar(
      backgroundColor: Color(0xFF003465).withOpacity(0.3),
      radius: 13,
      child: title == "Name" ? Icon(Icons.person, size: 14,color: Color(0xFF003465)) :
              title == "Email" ? Icon(Icons.email, size: 14,color: Color(0xFF003465)) :
              title == "Role" ? Icon(Icons.badge, size: 14,color: Color(0xFF003465)) :
              title == "Address" ? Icon(Icons.home, size: 14,color: Color(0xFF003465)) :
              title == "Entry By" ? Icon(Icons.person_add, size: 14,color: Color(0xFF003465)) :
              title == "Time" ? Icon(Icons.watch_later, size: 14,color: Color(0xFF003465)) :
              Icon(Icons.feedback, size: 14,color: Color(0xFF003465)),
    );
  }
}

String generateCustomUID(String name, String email, String? buildingFlat, String time) {
  String namePart = name.length >= 3 ? name.substring(0, 3) : name.padRight(3, 'X');
  String emailPart = email.length >= 3 ? email.substring(0, 3) : email.padRight(3, 'X');
  return namePart + emailPart + (buildingFlat ?? "None") + "($time)";
}

