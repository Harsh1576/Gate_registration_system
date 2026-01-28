import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import '../userDetails.dart';

class HomeVisitors extends StatefulWidget {
  final String? address;
  final String? title;
  const HomeVisitors({super.key, this.address, this.title});

  @override
  State<HomeVisitors> createState() => _HomeVisitorsState();
}

class _HomeVisitorsState extends State<HomeVisitors> {

  bool showAllDataGuest = false;
  bool showAllDataWorker = false;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text("${widget.title}"),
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
          bottom: TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey,
            tabs: [
              Tab(text: "Guests"),
              Tab(text: "Workers"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildGuestList(widget.address),
            _buildWorkerList(widget.address),
          ],
        ),
      ),
    );
  }

  bool isToday(Timestamp timestamp) {
    final DateTime now = DateTime.now();
    final DateTime date = timestamp.toDate();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  Widget _buildGuestList(String? address){
    return Column(
      children: [
        Expanded(
          child: StreamBuilder(
            stream: FirebaseFirestore.instance
                .collection('visitors') // Main collection
                .doc('guests') // Specific document named 'guests'
                .collection('guests')
                .orderBy('timestamp', descending: true)// Subcollection containing multiple documents
                .snapshots(), // Real-time listener
            builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator()); // Show loading while fetching data
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(child: Text('No guests found.', style: TextStyle(color: Colors.black)));
              }

              var guestDocs = snapshot.data!.docs; // Fetch all documents inside 'guests' subcollection

              if(address != null && address.isNotEmpty) {
                // Filter by address
                guestDocs = guestDocs.where((doc) {
                  var guestData = doc.data() as Map<String, dynamic>;
                  return guestData['flatAddress'] == address;
                }).toList();
              }

              if (!showAllDataGuest) {
                guestDocs = guestDocs.where((doc) {
                  var guestData = doc.data() as Map<String, dynamic>;
                  return isToday(guestData['timestamp']);
                }).toList();
                if(guestDocs.isEmpty){
                  return Center(child: Text("No Guests for today", style: TextStyle(color: Colors.black),));
                }
              }

              return ListView.builder(
                itemCount: guestDocs.length,
                itemBuilder: (context, index) {
                  var guestData = guestDocs[index].data() as Map<String, dynamic>?; // Convert document data to Map

                  if (guestData == null) return SizedBox(); // Skip if data is null

                  return InkWell(
                      child: GuestCard(
                        name: guestData['name'] ?? 'No Name',
                        email: guestData['email'] ?? 'No Email',
                        flatAddress: guestData['flatAddress'] ?? 'N/A',
                        status: guestData['status'] ?? 'Pending',
                        timestamp: guestData['timestamp'],
                      ),
                      onTap: (){
                        UserDetails.showUserDetails(
                            context,
                            name: guestData['name'],
                            email: guestData['email'],
                            role: "Guest",
                            address: guestData['flatAddress'],
                            entryBy: guestData['entryBy'],
                            time: formatTimestamp(guestData['timestamp']),
                            status: guestData['status'] ?? 'Pending',
                            vid: guestData['visitor_id'],
                            exittime: formatTimestamp(guestData['exitTime'])) ;
                      }
                  );
                },
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF002A52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)
                )
            ),
            onPressed: () {
              setState(() {
                showAllDataGuest = !showAllDataGuest;
              });
            },
            child: Text(showAllDataGuest ? 'Show Today\'s Guests' : 'Show All Guests', style: TextStyle(color: Colors.white),),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkerList(String? address) {
    return Column(
      children: [
        Expanded(
          child: StreamBuilder(
            stream: FirebaseFirestore.instance
                .collection('visitors') // Main collection
                .doc('workers') // Specific document named 'guests'
                .collection('workers')
                .orderBy('timestamp', descending: true)// Subcollection containing multiple documents
                .snapshots(), // Real-time listener
            builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator()); // Show loading while fetching data
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(child: Text('No workers found.', style: TextStyle(color: Colors.black
                ),)); // Handle empty state
              }

              var workerDocs = snapshot.data!.docs; // Fetch all documents inside 'guests' subcollection

              if (address != null && address.isNotEmpty) {
                // Filter by address
                workerDocs = workerDocs.where((doc) {
                  var guestData = doc.data() as Map<String, dynamic>;
                  return guestData['flatAddress'] == address;
                }).toList();
              }

              if (!showAllDataWorker) {
                workerDocs = workerDocs.where((doc) {
                  var workerData = doc.data() as Map<String, dynamic>;
                  return isToday(workerData['timestamp']);
                }).toList();
                if(workerDocs.isEmpty){
                  return Center(child: Text("No Workers for today", style: TextStyle(color: Colors.black),));
                }
              }

              return ListView.builder(
                itemCount: workerDocs.length,
                itemBuilder: (context, index) {
                  var workerData = workerDocs[index].data() as Map<String, dynamic>?; // Convert document data to Map

                  if (workerData == null) return SizedBox(); // Skip if data is null

                  return InkWell(
                    child: GuestCard(
                      name: workerData['name'] ?? 'No Name',
                      email: workerData['email'] ?? 'No Email',
                      flatAddress: workerData['flatAddress'] ?? 'N/A',
                      status: workerData['status'] ?? 'Pending',
                      timestamp: workerData['timestamp'],
                    ),
                    onTap: (){
                      UserDetails.showUserDetails(
                          context,
                          name: workerData['name'],
                          email: workerData['email'],
                          role: "Worker",
                          address: workerData['flatAddress'],
                          entryBy: workerData['entryBy'],
                          time: formatTimestamp(workerData['timestamp']),
                          status: workerData['status'] ?? 'Pending',
                          vid: workerData['visitor_id'],
                          exittime: formatTimestamp(workerData['exitTime'])) ;
                    },
                  );
                },
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF002A52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)
                )
            ),
            onPressed: () {
              setState(() {
                showAllDataWorker = !showAllDataWorker;
              });
            },
            child: Text(showAllDataWorker ? 'Show Today\'s Workers' : 'Show All Workers', style: TextStyle(color: Colors.white),),
          ),
        ),
      ],
    );
  }

}

class GuestCard extends StatelessWidget {
  final String name;
  final String email;
  final String flatAddress;
  final String status;
  final Timestamp? timestamp;

  const GuestCard({
    Key? key,
    required this.name,
    required this.email,
    required this.flatAddress,
    required this.status,
    required this.timestamp,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Card(
        color: status == "Pending" ? Colors.grey.shade400 : status == "Approved" ? Colors.green.shade100 : Colors.red.shade100,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),

        ),
        elevation: 1,
        child: Column(
          children: [
            // Upper Section (Name, Email, Flat Number)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(20),
                  border: Border(bottom: BorderSide(width: 1, color: Colors.black))
              ),
              child: ListTile(
                leading: CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.black12,
                  child: Icon(Icons.person, color: Colors.black, size: 26,),
                ),
                title: Text(
                  name.isNotEmpty ? name : 'No Name',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                ),
                subtitle: Text(
                  email.isNotEmpty ? email : 'No Email',
                  style: TextStyle(color: Colors.black87),
                ),
                trailing: Text(
                  flatAddress.isNotEmpty ? flatAddress : 'N/A',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                ),
              ),
            ),

            // Bottom Section (Approve Button & Time)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: status == "Pending" ? Colors.grey.shade400 : status == "Approved" ? Colors.green.shade100 : Colors.red.shade100,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$status',
                    style: TextStyle(fontWeight: FontWeight.bold, color: status == "Pending" ? Colors.black : status == "Approved" ? Colors.green : Colors.red),
                  ),
                  Text(
                    formatTimestamp(timestamp),
                    style: TextStyle(fontWeight: FontWeight.bold, color: status == "Pending" ? Colors.black : status == "Approved" ? Colors.green : Colors.red),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String formatTimestamp(Timestamp? timestamp) {
  if (timestamp == null) return 'N/A'; // Handle null case
  DateTime dateTime = timestamp.toDate(); // Convert to DateTime
  return DateFormat('dd/MM/yyyy hh:mm a').format(dateTime); // Format as '30/03/2024 05:30 PM'
}

