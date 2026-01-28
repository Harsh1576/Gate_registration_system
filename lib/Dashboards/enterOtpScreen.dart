  import 'dart:async';
  import 'dart:math';
  import 'package:flutter/material.dart';
  import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:guest_registration_system/Dashboards/ApprovalScreen.dart';
  import 'package:guest_registration_system/Dashboards/WatchmanDashboard.dart';
  import 'package:mailer/mailer.dart';
  import 'package:mailer/smtp_server/gmail.dart';
  import 'package:firebase_auth/firebase_auth.dart';

import '../userDetails.dart';


  class EnterOtpScreen extends StatefulWidget {
    final String name;
    final String email;
    final String? buildflat;// Make it mutable for resending
    final String? selectedRole;
    final String? watchmanName;

    EnterOtpScreen({
      required this.name,
      required this.email,
      this.buildflat,
      this.selectedRole,
      this.watchmanName
    });

    @override
    _EnterOtpScreenState createState() => _EnterOtpScreenState();
  }

  class _EnterOtpScreenState extends State<EnterOtpScreen> {
    final FirebaseFirestore _firestore = FirebaseFirestore.instance;
    List<TextEditingController> otpControllers =
    List.generate(6, (index) => TextEditingController());
    List<FocusNode> focusNodes = List.generate(6, (index) => FocusNode());

    int remainingTime = 180; // 3 minutes in seconds
    Timer? countdownTimer;
    bool otpExpired = false;
    String verificationOTP = "";
    bool otpSent = false;


    @override
    void initState() {
      super.initState();
      sendOtp();
      startTimer();

      for (int i = 0; i < focusNodes.length; i++) {
        focusNodes[i].addListener(() {
          setState(() {}); // Update UI when focus changes
        });
      }
    }


    // Function to generate a random 6-digit OTP
    String generateOtp() {
      Random random = Random();
      return (100000 + random.nextInt(900000)).toString();
    }

    // Function to send OTP via Email
    Future<void> sendOtp() async {
      String email = widget.email;

      verificationOTP = generateOtp(); // Generate OTP
      final smtpServer = gmail('mahakalcinema16@gmail.com', 'trcb nagw rvyu swnn');
      final message = Message()
        ..from = Address('mahakalcinema16@gmail.com', 'GuestRegistrationSystem')
        ..recipients.add(email)
        ..subject = 'Your OTP Code'
        ..text = 'Your OTP is: $verificationOTP';

      try {
        await send(message, smtpServer);
        setState(() {
          otpSent = true;
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("OTP Sent Successfully!")));
      } catch (e) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Failed to send OTP: $e")));
      }
    }

    void startTimer() {
      countdownTimer?.cancel();
      remainingTime = 180;
      otpExpired = false;

      countdownTimer = Timer.periodic(Duration(seconds: 1), (timer) {
        if (remainingTime > 0) {
          setState(() {
            remainingTime--;
          });
        } else {
          timer.cancel();
          setState(() {
            otpExpired = true;
          });
        }
      });
    }

    String getFormattedTime() {
      int minutes = remainingTime ~/ 60;
      int seconds = remainingTime % 60;
      return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }


    void _submitOtp() {
      if (otpExpired) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("OTP Expired! Please Resend.")));
        return;
      }

      String otp = otpControllers.map((controller) => controller.text).join();
      if (otp == verificationOTP) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("OTP Verified!")));
        storeDetails();
        registerVisitor(widget.name, widget.email, widget.selectedRole!, widget.buildflat!);
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => ApprovalPage()));
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Invalid OTP!")));
      }
    }

    void _resendOtp() {
      setState(() {
        sendOtp();
        startTimer();
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("New OTP Sent")));
    }

    Future<void> storeDetails() async {
      String time = DateTime.now().toString().substring(0, 19);
      String? buildingFlat = widget.buildflat;
      String uid = generateCustomUID(formatName(widget.name), widget.email, widget.buildflat, time);
      String role = widget.selectedRole == "Guest" ? "guests" : "workers";
      print(uid);

      await _firestore
          .collection("visitors")
          .doc(role).
          set({
            'role' : widget.selectedRole,
            'userID' : uid
          });

      await _firestore
          .collection("visitors")
          .doc(role)
          .collection(role)
          .doc(uid)
          .set({
              "name": widget.name,
              "entryBy": widget.watchmanName ?? "Watchman",
              "email": widget.email,
              "flatAddress": buildingFlat,
              "timestamp": FieldValue.serverTimestamp(),
            });


      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Details Submitted!")));
    }

    String formatName(String name) {
      return name
          .split(' ') // Split the name into words
          .map((word) => word.isNotEmpty
          ? word[0].toUpperCase() + word.substring(1).toLowerCase()
          : '')
          .join(' '); // Join back into a single string
    }

    String generateCustomUID(String name, String email, String? buildingFlat, String time) {
      String namePart = name.length >= 3 ? name.substring(0, 3) : name.padRight(3, 'X');
      String emailPart = email.length >= 3 ? email.substring(0, 3) : email.padRight(3, 'X');
      return namePart + emailPart + (buildingFlat ?? "None") + "($time)";
    }

    Future<void> registerVisitor(String visitorName, String visitorEmail, String role, String address) async {
      final FirebaseFirestore firestore = FirebaseFirestore.instance;
      User? user = FirebaseAuth.instance.currentUser;

      String time = DateTime.now().toString().substring(0, 19);
      String? buildingFlat = widget.buildflat;

      if (user == null) {
        print("No authenticated watchman found.");
        return;
      }

      try {
        QuerySnapshot flatHoldersSnapshot = await firestore.collection("flatholders").get();

        if (flatHoldersSnapshot.docs.isEmpty) {
          print("No flatholders found.");
          return;
        }

        bool addressFound = false;

        for (var doc in flatHoldersSnapshot.docs) {
          print(doc.data());
          var userDocSnapshot = await firestore
              .collection('flatholders') // Root collection
              .doc(doc.id) // Current document ID
              .collection('users') // Subcollection "users"
              .doc(doc.id) // Nested document with same ID
              .get();

          if (userDocSnapshot.exists) {
            var userData = userDocSnapshot.data() as Map<String, dynamic>?; // Convert to Map
            if (userData != null && userData.containsKey('address')) {
              if (userData['address'] == address) {
                String flatholderId = doc.id;
                addressFound = true;

                  await firestore.collection('visitor_requests').add({
                  'watchman_id': user.uid,
                  'flatholder_id': flatholderId,
                  'visitor_name': visitorName,
                  'visitor_email': visitorEmail,
                  'role_of_visitor': role,
                  'flatnumber': address,
                  'status': 'Pending',
                  'timestamp': FieldValue.serverTimestamp(),
                  'visitor_id': generateCustomUID(formatName(visitorName), visitorEmail, address, time),
                });

                print("Visitor request sent to flatholder of $address.");
                break; // Stop loop after finding a match
              }
            } else {
              print("User document ${doc.id} does not contain 'address' field.");
            }
          } else {
            print("User document ${doc.id} does not exist in 'users' collection.");
          }
        }


        if (!addressFound) {
          print("No matching address found in flatholders.");
        }

      } catch (e, stacktrace) {
        print("Error registering visitor: $e");
        print("Stacktrace: $stacktrace");
      }
    }


    @override
    Widget build(BuildContext context) {
      return Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: Colors.white,
        appBar: AppBar(
            title: Text("Enter OTP"),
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
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

              SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  6,
                      (index) => Container(
                    width: 50,
                    height: 50,
                    margin: EdgeInsets.symmetric(horizontal: 5),
                    child: TextField(
                      controller: otpControllers[index],
                      focusNode: focusNodes[index],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black),
                      decoration: InputDecoration(
                        counterText: "",
                        border: OutlineInputBorder(),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: focusNodes[index].hasFocus ? Color(0xFF1A4D7E) : Colors.black,
                            width: 4,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.black, width: 1),
                        ),
                      ),
                      onChanged: (value) {
                        if (value.isNotEmpty && index < 5) {
                          FocusScope.of(context).requestFocus(focusNodes[index + 1]);
                        }
                      },
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      otpExpired ? "OTP Expired! Resend OTP." : "OTP Expires in: ${getFormattedTime()}s",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: otpExpired ? Colors.red : Colors.black),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),
              otpExpired ?
              ElevatedButton(
                  onPressed: _resendOtp,
                  child: Text("Resend OTP", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF003465),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)
              )
                  ),
                )
              : ElevatedButton(
                onPressed: otpExpired ? null : _submitOtp,
                child: Text("Submit OTP", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF003465),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)
                  )
                ),
              ),
            ],
          ),
        ),
      );
    }

    @override
    void dispose() {
      otpControllers.forEach((controller) => controller.dispose());
      focusNodes.forEach((node) => node.dispose());
      countdownTimer?.cancel();
      super.dispose();
    }
  }
