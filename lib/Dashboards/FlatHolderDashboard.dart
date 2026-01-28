import 'package:flutter/material.dart';
import 'package:guest_registration_system/Dashboards/DrawerScreen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../userDetails.dart';


class FlatHolderDashboard extends StatefulWidget {
  final String? name;
  final String? email;
  final String? role;
  final String? address;

  const FlatHolderDashboard({super.key, required this.name, required this.email, required this.role, required this.address});

  @override
  State<FlatHolderDashboard> createState() => _FlatHolderDashboardState();
}

class _FlatHolderDashboardState extends State<FlatHolderDashboard> {

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();


  Stream<QuerySnapshot> getPendingRequests() {
    return FirebaseFirestore.instance
        .collection('visitor_requests')
        .where('flatholder_id', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
        .where('status', isEqualTo: 'Pending')
        .snapshots();
  }

  void updateVisitorStatus(String requestId, bool isApproved, String role, String visitorid) async {
    final FirebaseFirestore firestore = FirebaseFirestore.instance;

    await firestore.collection('visitor_requests').doc(requestId).update({
      'status': isApproved ? 'Approved' : 'Rejected',
    });

    await firestore.collection('visitors').doc(role).collection(role).doc(visitorid).update({
      'status': isApproved ? 'Approved' : 'Rejected',
      'visitor_id': visitorid,
    });

    await firestore.collection('visitor_requests').doc(requestId).delete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      drawer: GlassDrawer(
        name: widget.name,
        email: widget.email,
        role: widget.role,
        address: widget.address,
      ),
      appBar: AppBar(
        toolbarHeight: 65.h,
        automaticallyImplyLeading: false,
        centerTitle: true,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              InkWell(
                child: CircleAvatar(
                  radius: 22.r,
                  backgroundColor: Colors.grey.shade300,
                  child: Icon(Icons.person, color: Colors.black, size: 22,),
                ),
                onTap: (){
                  _scaffoldKey.currentState!.openDrawer();
                },
              ),
              SizedBox(width: 20.w,),
              Text('Flat Holder Dashboard', style: TextStyle(color: Colors.white, fontSize: 20.sp),),
            ],
          ),
        ),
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

      body: StreamBuilder<QuerySnapshot>(
        stream: getPendingRequests(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Text('No Pending Requests for visitors', style: TextStyle(color: Colors.black),));
          }

          var requests = snapshot.data!.docs;

          return ListView.builder(
            itemCount: requests.length,
            itemBuilder: (context, index) {
              var request = requests[index];
              String requestId = request.id;
              String visitorName = request['visitor_name'];
              String visitorEmail = request['visitor_email'];
              String roleOfVisitor = request['role_of_visitor'];
              String address = request['flatnumber'];
              String vid = request['visitor_id'];
              String role = roleOfVisitor.toLowerCase()+"s";
              Timestamp time = request['timestamp'];

              return Card(
                color: Color(0xFF1A4D7E),
                margin: EdgeInsets.only(
                  top: index == 0 ? 16.0 : 8.0,
                  bottom: index == requests.length-1 ? 16.0 : 8.0,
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
                              '${visitorName}',
                              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                            ),
                            subtitle: Text(
                              '${visitorEmail}',
                              style: TextStyle(color: Colors.black87),
                            ),
                            trailing: Container(
                              decoration: BoxDecoration(
                                color: Color(0xFF1A4D7E),
                                borderRadius: BorderRadius.circular(3)
                              ),
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 3, horizontal: 5),
                                child: Text(
                                   '${roleOfVisitor}',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ),
                            ),
                          ),

                          ButtonBar(
                            alignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              ElevatedButton.icon(
                                onPressed: () => updateVisitorStatus(requestId, true, role.toLowerCase(), vid), // Approve
                                label: Text("Accept", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 15),),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor:Colors.green.shade100,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10)
                                    )
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: () => updateVisitorStatus(requestId, false, role.toLowerCase(), vid), // Reject
                                label: Text("Reject", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 15),),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red.shade100,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10)
                                    )
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      decoration: BoxDecoration(
                        color:Color(0xFF1A4D7E) ,
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(20),
                          bottomRight: Radius.circular(20),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            formatTimestamp(time),
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );

            },
          );
        },
      ),
    );
  }
}

String formatTimestamp(Timestamp? timestamp) {
  if (timestamp == null) return 'N/A'; // Handle null case
  DateTime dateTime = timestamp.toDate(); // Convert to DateTime
  return DateFormat('dd/MM/yyyy hh:mm a').format(dateTime);
}
