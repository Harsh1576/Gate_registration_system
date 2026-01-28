import 'package:flutter/material.dart';
import 'package:guest_registration_system/Dashboards/DrawerScreen.dart';
import 'package:guest_registration_system/Dashboards/enterOtpScreen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:guest_registration_system/userDetails.dart';
import 'package:intl/intl.dart';

class WatchmanDashboard extends StatefulWidget {
  final String? name;
  final String? email;
  final String? role;
  const WatchmanDashboard({super.key, required this.name, required this.email, required this.role});

  @override
  State<WatchmanDashboard> createState() => _WatchmanDashboardState();
}

class _WatchmanDashboardState extends State<WatchmanDashboard> with SingleTickerProviderStateMixin{

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool showAllDataGuest = false;
  bool showAllDataWorker = false;
  TextEditingController _guestSearchController = TextEditingController();
  TextEditingController _workerSearchController = TextEditingController();
  String guestSearchText = "";
  String workerSearchText = "";

  TabController? _tabController;


  @override
  void initState() {
    super.initState();
    _guestSearchController.addListener(() {
      setState(() {
        guestSearchText = _guestSearchController.text;
      });
    });
    _workerSearchController.addListener(() {
      setState(() {
        workerSearchText = _workerSearchController.text;
      });
    });

    _tabController = TabController(length: 2, vsync: this);

  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        resizeToAvoidBottomInset: false, // prevents resize when keyboard opens
        key: _scaffoldKey,
        backgroundColor:Colors.white,
        drawer: GlassDrawer(
          name: widget.name,
          email: widget.email,
          role: widget.role
        ),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF002A52), Color(0xFF1A4D7E)], // Define gradient colors
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
              ),
            ),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(

                  children: [
                    InkWell(
                      child: CircleAvatar(
                        radius: 22,
                        backgroundColor: Colors.grey.shade300,
                        child: Icon(Icons.person, color: Colors.black, size: 22,),
                      ),
                      onTap: (){
                        _scaffoldKey.currentState!.openDrawer();
                      },
                    ),
                    SizedBox(width: 20,),
                    Text('Watchman Dashboard', style: TextStyle(color: Colors.white, fontSize: 20.sp),),

                  ],
                ),
              ),
              SizedBox(height: 40), // Space between title and buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => guestworkers(watchmanName: widget.name,),));
                    },
                    child: Text('Add Visitor Detail', style: TextStyle(color: Colors.black),),
                    style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      backgroundColor: Colors.white
                    ),
                  ),
                ],
              ),
              SizedBox(height: 30,),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                      child: Text("Recently added guests & workers", style: TextStyle(color: Colors.white, fontSize: 15),),
                    ),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(width: 1, color: Colors.white)
                    ),
                  ),
                ],
              ),
            ],
          ),
          bottom: TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey,
            controller: _tabController,
            tabs: [
              Tab(text: "Guests"),
              Tab(text: "Workers"),
            ],
          ),
          toolbarHeight: 200, // Increased height to fit buttons
        ),

        body: Column(
          children: [
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildGuestList(),
                  _buildWorkerList(),
                ],
              ),
            ),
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

  Widget _buildGuestList(){
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: TextField(
            controller: _guestSearchController,
            cursorColor: Colors.black,
            style: TextStyle(color: Colors.black),
            decoration: InputDecoration(
              hintText: 'Search guests...',
              prefixIcon: Icon(Icons.search, color: Color(0xFF003465),),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFF1A4D7E), width: 2),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFF003465), width: 1),
              ),
            ),
          ),
        ),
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

              if (!showAllDataGuest) {
                guestDocs = guestDocs.where((doc) {
                  var guestData = doc.data() as Map<String, dynamic>;
                  return isToday(guestData['timestamp']);
                }).toList();
                if(guestDocs.isEmpty){
                  return Center(child: Text("No guests for today", style: TextStyle(color: Colors.black),));
                }
              }

              // if (!showAllDataGuest) {
              //   // Filter the documents to include only those from today
              //   guestDocs = guestDocs.where((doc) {
              //     var guestData = doc.data() as Map<String, dynamic>;
              //     Timestamp? timestamp = guestData['timestamp'] as Timestamp?;
              //     return timestamp != null && isToday(timestamp);
              //   }).toList();
              //
              //   if (guestDocs.isEmpty) {
              //     return Center(child: Text('No guests found for today.',
              //         style: TextStyle(color: Colors.black)));
              //   }
              // }
              if (guestSearchText.isNotEmpty) {
                guestDocs = guestDocs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  String name = data['name']?.toLowerCase() ?? '';
                  String email = data['email']?.toLowerCase() ?? '';
                  return name.contains(guestSearchText.toLowerCase()) || email.contains(guestSearchText.toLowerCase());
                }).toList();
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
                        status: guestData['status'] ?? "Pending",
                        vid: guestData['visitor_id'] ?? "null",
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

  Widget _buildWorkerList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: TextField(
            controller: _workerSearchController,
            cursorColor: Colors.black,
            style: TextStyle(color: Colors.black),
            decoration: InputDecoration(
              hintText: 'Search workers...',
              prefixIcon: Icon(Icons.search, color: Color(0xFF003465),),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFF1A4D7E), width: 2),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFF003465), width: 1),
              ),
            ),
          ),
        ),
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

              if (!showAllDataWorker) {
                workerDocs = workerDocs.where((doc) {
                  var workerData = doc.data() as Map<String, dynamic>;
                  return isToday(workerData['timestamp']);
                }).toList();
                if(workerDocs.isEmpty){
                  return Center(child: Text("No Workers for today", style: TextStyle(color: Colors.black),));
                }
              }

              if (workerSearchText.isNotEmpty) {
                workerDocs = workerDocs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  String name = data['name']?.toLowerCase() ?? '';
                  String email = data['email']?.toLowerCase() ?? '';
                  return name.contains(workerSearchText.toLowerCase()) || email.contains(workerSearchText.toLowerCase());
                }).toList();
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
                          status: workerData['status'] ?? "Pending",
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

class guestworkers extends StatefulWidget {
  final String? watchmanName;
  guestworkers({super.key, this.watchmanName});

  @override
  State<guestworkers> createState() => _guestworkersState();
}

class _guestworkersState extends State<guestworkers> {

  TextEditingController nameController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController flatController = TextEditingController();

  String? selectedRole;
  String? selectedBuilding; // Stores selected building
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? buildflat(){
    String buildingFlat = "$selectedBuilding${flatController.text.trim()}";
    return buildingFlat;
  }

  // Allowed flat numbers
  final List<String> allowedFlats = [
    for (int i = 101; i <= 1212; i++) if (i % 100 <= 12) '$i'
  ];

  // Function to validate Name
  bool isValidName(String name) {
    return RegExp(r"^[a-zA-Z\s]+$").hasMatch(name);
  }

  String formatName(String name) {
    return name
        .split(' ') // Split the name into words
        .map((word) => word.isNotEmpty
        ? word[0].toUpperCase() + word.substring(1).toLowerCase()
        : '')
        .join(' '); // Join back into a single string
  }

  // Function to verify OTP
  // void verifyOtp() {
  //   if (otpController.text == verificationOTP) {
  //     ScaffoldMessenger.of(context)
  //         .showSnackBar(SnackBar(content: Text("OTP Verified!")));
  //   } else {
  //     ScaffoldMessenger.of(context)
  //         .showSnackBar(SnackBar(content: Text("Invalid OTP!")));
  //   }
  // }

  Future<bool> isFlatHolderExist(String address) async {
    final FirebaseFirestore firestore = FirebaseFirestore.instance;

    try {
      QuerySnapshot flatHoldersSnapshot = await firestore.collection("flatholders").get();

      if (flatHoldersSnapshot.docs.isEmpty) {
        return false;
      }

      for (var doc in flatHoldersSnapshot.docs) {
        var userDocSnapshot = await firestore
            .collection('flatholders')
            .doc(doc.id)
            .collection('users')
            .doc(doc.id)
            .get();

        if (userDocSnapshot.exists) {
          var userData = userDocSnapshot.data() as Map<String, dynamic>?;

          if (userData != null && userData.containsKey('address')) {
            if (userData['address'] == address) {
              return true; // Flat holder exists
            }
          }
        }
      }
      return false; // Address not found

    } catch (e, stacktrace) {
      print("🚨 Error checking flat holder existence: $e");
      print("Stacktrace: $stacktrace");
      return false;
    }
  }

  Future<bool> isVisitorAlreadyRequested(String role, String name, String email, String flatAddress) async {
    try {
      // Reference to Firestore collection
      CollectionReference visitorRequests = FirebaseFirestore.instance.collection('visitor_requests');

      // Query Firestore for matching visitor request
      QuerySnapshot querySnapshot = await visitorRequests
          .where('visitor_name', isEqualTo: name)
          .where('visitor_email', isEqualTo: email)
          .where('flatnumber', isEqualTo: flatAddress)
          .where('role_of_visitor', isEqualTo: role)
          .where('status', isEqualTo: 'Pending') // Check only pending requests
          .get();

      // If there are documents, return true, else false
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print("Error checking visitor request: $e");
      return false; // Assume false if error occurs
    }
  }

  // Function to submit details to Firestore
  void verifyDetails() async {
    bool isVerify = true;
    if(selectedRole == null){
      isVerify = false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Select a role of visitor!")));
      return;
    }

    if (nameController.text.trim() == "") {
      isVerify = false;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Enter a name")));
      return;
    }else if(!isValidName(nameController.text.trim())){
      isVerify = false;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Invalid name! only alphabets allowed")));
      return;
    }

    String email = emailController.text.trim();
    if (email.isEmpty) {
      isVerify = false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Enter email!")));
      return;
    }else if(!email.contains("@") || !email.endsWith('@gmail.com')){
      isVerify = false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Enter a valid email!")));
      return;
    }

    String address = buildflat().toString();
    if (flatController.text.trim() == "") {
      isVerify = false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Enter Flat Number!")));
      return;
    }else if(!allowedFlats.contains(flatController.text)){
      isVerify = false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Entered Flat Number is not exists!")));
      return;
    }else if(!await isFlatHolderExist(address)){
      isVerify = false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Flat Holder is not exists for $address")));
      return;
    }

    if (selectedBuilding == null) {
      isVerify = false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Select a Building Name!")));
      return;
    }

    if(await isVisitorAlreadyRequested(selectedRole! ,formatName(nameController.text.trim()), email, address)){
      isVerify = false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Your request is already sent, wait for flatholder approval")));
      return;
    }


    if (isVerify){
      Navigator.pushReplacement(
          context, MaterialPageRoute(
          builder: (context) => EnterOtpScreen(
            name: formatName(nameController.text.trim()),
            email: emailController.text.trim(),
            buildflat: buildflat(),
            selectedRole: selectedRole,
            watchmanName: widget.watchmanName,
          )
      )
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,

      appBar: AppBar(
        title: Text('Visitor Details', style: TextStyle(color: Colors.white),),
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
      body: _buildGuestForm(),
      // _buildWorkerForm(),

    );
  }

  Widget _buildGuestForm(){
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Center(
            child: GradientText(
              "Visitors",
              gradient: LinearGradient(
                colors: [Color(0xFF1A4D7E), Color(0xFF002A52)],
              ),
              style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
            ),
          ),
          SizedBox(height: 50,),
          DropdownButtonFormField<String>(
            decoration: InputDecoration(

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Color(0xFF1A4D7E), width: 2),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Color(0xFF003465), width: 1),
                ),
                labelText: "Select role of Visitor",
                labelStyle: TextStyle(color: Colors.black),
                prefixIcon: Icon(Icons.man, color: Colors.black,)
            ),
            value: selectedRole,
            onChanged: (value) => setState(() => selectedRole = value),
            items: ["Guest", "Worker"].map((role) {
              return DropdownMenuItem(value: role, child: Text(role, style: TextStyle(color: Colors.black),));
            }).toList(),
            icon: Icon(Icons.arrow_drop_down, color: Colors.black), // Custom dropdown icon color
            dropdownColor: Color(0xFFFEF7FF),

          ),
          SizedBox(height: 10,),
          TextField(
            controller: nameController,
            cursorColor: Colors.black,
            style: TextStyle(color: Colors.black),
            decoration: InputDecoration(
                labelText: "Name",
                labelStyle: TextStyle(color: Colors.black),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Color(0xFF1A4D7E), width: 2),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.black, width: 1),
                ),
                prefixIcon: Icon(Icons.person, color: Colors.black,)
            ),
          ),
          SizedBox(height: 10),

          // email Number TextField
          TextField(
            controller: emailController,
            cursorColor: Colors.black,
            keyboardType: TextInputType.emailAddress,
            style: TextStyle(color: Colors.black),
            decoration: InputDecoration(
                labelText: "Email ",
                labelStyle: TextStyle(color: Colors.black),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Color(0xFF1A4D7E), width: 2),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.black, width: 1),
                ),
                prefixIcon: Icon(Icons.email, color: Colors.black,)

            ),
          ),
          // SizedBox(height: 10),
          // otpSent
          //     ? TextField(
          //         controller: otpController,
          //         decoration: InputDecoration(
          //             labelText: "Enter OTP"
          //
          //         )
          //       )
          //     : SizedBox.shrink(),
          // SizedBox(height: 10),
          // Row(
          //   mainAxisAlignment: MainAxisAlignment.end,
          //   children: [
          //     ElevatedButton(
          //       onPressed: sendOtp,
          //       child: Text("Send OTP"),
          //     ),
          //   ],
          // ),
          // otpSent
          //     ? ElevatedButton(
          //   onPressed: verifyOtp,
          //   child: Text("Verify OTP"),
          // )
          //     : SizedBox.shrink(),
          SizedBox(height: 10),

          // Building Name TextField
          DropdownButtonFormField<String>(
            decoration: InputDecoration(

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Color(0xFF1A4D7E), width: 2),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Color(0xFF003465), width: 1),
                ),
                labelText: "Select building",
                labelStyle: TextStyle(color: Colors.black),
                prefixIcon: Icon(Icons.apartment_sharp , color: Colors.black,)
            ),
            value: selectedBuilding,
            onChanged: (value) => setState(() => selectedBuilding = value),
            items: ["A", "B", "C", "D"].map((role) {
              return DropdownMenuItem(value: role, child: Text(role, style: TextStyle(color: Colors.black),));
            }).toList(),
            icon: Icon(Icons.arrow_drop_down, color: Colors.black), // Custom dropdown icon color
            dropdownColor: Color(0xFFFEF7FF),
          ),
          SizedBox(height: 10),

          // Flat Number TextField
          TextField(
            controller: flatController,
            cursorColor: Colors.black,

            keyboardType: TextInputType.number,
            style: TextStyle(color: Colors.black),
            decoration: InputDecoration(
                labelText: "Flat Number",
                labelStyle: TextStyle(color: Colors.black),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Color(0xFF1A4D7E), width: 2),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.black, width: 1),
                ),
                prefixIcon: Icon(Icons.house, color: Colors.black,)
            ),
          ),
          SizedBox(height: 20),


          // Submit Button
          Center(
            child: ElevatedButton(
              onPressed: () {
                verifyDetails();// Close the popup after submission
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF1A4D7E),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: EdgeInsets.symmetric(horizontal: 30, vertical: 10),
              ),
              child: Text("Send OTP", style: TextStyle(fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }
}

class GradientText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Gradient gradient;

  GradientText(this.text, {required this.gradient, required this.style});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) {
        return gradient.createShader(Rect.fromLTWH(0, 0, bounds.width, bounds.height));
      },
      child: Text(
        text,
        style: style.copyWith(color: Colors.white), // Use white as base
      ),
    );
  }
}

// Custom Widget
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
  if (timestamp == null) return 'N/A';

  // Convert to DateTime
  DateTime dateTime = timestamp.toDate();

  // Subtract 1 second
  DateTime updatedTime = dateTime.subtract(const Duration(seconds: 1));

  // Format result
  return DateFormat('yyyy-MM-dd hh:mm:ss').format(updatedTime);
}

