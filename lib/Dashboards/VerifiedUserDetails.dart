import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';


class verifiedUserDetails extends StatefulWidget {
  const verifiedUserDetails({super.key});

  @override
  State<verifiedUserDetails> createState() => _verifiedUserDetailsState();
}

class _verifiedUserDetailsState extends State<verifiedUserDetails> {
  @override

  Future<String?> getAddressByEmail(String email) async {
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('flatholders')
          .get();

      for (var doc in querySnapshot.docs) {
        var userCollection = await doc.reference.collection('users').get();

        for (var userDoc in userCollection.docs) {
          var userData = userDoc.data() as Map<String, dynamic>;

          if (userData['email'] == email) {
            return userData['address'];  // Return the address if email matches
          }
        }
      }
      return null; // Return null if no matching email is found
    } catch (e) {
      print('Error fetching address: $e');
      return null;
    }
  }


  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text("Approved Users"),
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
              Tab(text: "Flat holders"),
              Tab(text: "Watchmans"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildApprovedFlatHoldersList(),
            _buildApprovedWatchmenList(),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> approvedFlatHolders = [];


  Widget _buildApprovedFlatHoldersList() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('loginRequests')
          .where('role', isEqualTo: 'Flat Holder')
          .where('status', isEqualTo: 'approved')
          .snapshots(),
      builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(child: Text('No approved Flat Holders found.'));
        }

        var flatHolderDocs = snapshot.data!.docs;

        // Clear the list and then populate it
        approvedFlatHolders.clear();

        for (var doc in flatHolderDocs) {
          var flatHolderData = doc.data() as Map<String, dynamic>;
          if (flatHolderData != null) {
            approvedFlatHolders.add(flatHolderData);
          }
        }

        // Displaying the data using ListView.builder
        return ListView.builder(
          itemCount: approvedFlatHolders.length,
          itemBuilder: (context, index) {
            var flatHolderData = approvedFlatHolders[index];
            return FutureBuilder<String?>(
              future: getAddressByEmail(flatHolderData['email']),
              builder: (context, addressSnapshot) {
                if (addressSnapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (addressSnapshot.hasError) {
                  return Text('Error fetching address');
                }
                String address = addressSnapshot.data ?? 'N/A';

                return GuestCard(
                  name: flatHolderData['fullName'] ?? 'No Name',
                  email: flatHolderData['email'] ?? 'No Email',
                  flatAddress: address,
                  status: flatHolderData['status'] ?? 'Pending',
                  timestamp: flatHolderData['timestamp'],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildApprovedWatchmenList() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('loginRequests')
          .where('role', isEqualTo: 'Watchman')
          .where('status', isEqualTo: 'approved')
          .snapshots(),
      builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(child: Text('No approved Watchmen found.'));
        }

        var watchmenDocs = snapshot.data!.docs;

        return ListView.builder(
          itemCount: watchmenDocs.length,
          itemBuilder: (context, index) {
            var watchmanData = watchmenDocs[index].data() as Map<String, dynamic>;

            return GuestCard(
              name: watchmanData['fullName'] ?? 'No Name',
              email: watchmanData['email'] ?? 'No Email',
              flatAddress: " ",
              status: watchmanData['status'] ?? 'Pending',
              timestamp: watchmanData['timestamp'],
            );
          },
        );
      },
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
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Card(
        color: Color(0xFF002A52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        elevation: 10,
        child: Column(
          children: [
            // Upper Section (Name, Email, Flat Number)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(width: 2, color: Color(0xFF002A52))
              ),
              child: ListTile(
                leading: CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.black12,
                  child: Icon(Icons.person, color: Colors.black, size: 26
                    ,),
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
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: Color(0xFF002A52),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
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
  return DateFormat.yMd().add_jm().format(dateTime); // Format as '5:30 PM'
}

