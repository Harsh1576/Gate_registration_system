import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:guest_registration_system/Dashboards/VerifiedUserDetails.dart';
import 'package:guest_registration_system/Dashboards/data.dart';
import 'package:guest_registration_system/Dashboards/homeVisitors%20.dart';
import 'package:guest_registration_system/Dashboards/theftprediction.dart';
import 'package:guest_registration_system/RequestPage/RequestPage.dart';
import 'DrawerScreen.dart';

class Admindashboard extends StatefulWidget {
  final String? name;
  final String? email;
  final String? role;
  const Admindashboard({super.key,required this.name, required this.email, required this.role});

  @override
  State<Admindashboard> createState() => _AdmindashboardState();
}

class _AdmindashboardState extends State<Admindashboard> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final DraggableScrollableController _controller = DraggableScrollableController();
  bool _isDragging = false;
  bool showAllDataGuest = false;
  bool showAllDataWorker = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: GlassDrawer(name: widget.name, email: widget.email, role: widget.role,),
        backgroundColor: Color(0xFF003465),
        body: Stack(
            children: [

              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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

                      ],
                    ),
                  ),


                  // Expanded(child: VisitorChart())
                  Padding(
                    padding: const EdgeInsets.only(top: 50,),
                    child: Column(
                      // mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Text("Guests are more than God", style: TextStyle(color: Color(0xFFd8e8f7), fontSize: 30, fontFamily: 'BalooFont',),),

                        Image.asset("assets/images/adminimage.png", height: 300, width: 300,),
                      ],
                    ),
                  ),
                ],
              ),

              // Draggable Scrollable Sheet
              DraggableScrollableSheet(
                controller: _controller,
                initialChildSize: 0.3,
                minChildSize: 0.3,
                maxChildSize: 0.85,
                builder: (context, scrollController) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
                      boxShadow: [
                        BoxShadow(color: Colors.black26, blurRadius: 10, spreadRadius: 2),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Grab Handle
                        GestureDetector(
                          onVerticalDragUpdate: (details) {
                            double newSize = _controller.size - details.primaryDelta! / MediaQuery.of(context).size.height;
                            _controller.jumpTo(newSize.clamp(0.3, 0.85));
                          },
                          child: Container(
                            width: 50,
                            height: 6,
                            margin: EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.grey[400],
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),

                        // Scrollable Content
                        Expanded(
                          child: ListView.builder(
                            controller: scrollController, // Fix for draggable sheet scrolling
                            itemCount: 5,
                            itemBuilder: (context, index) {
                              return InkWell(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Color(0xFF002f5c),
                                      borderRadius: BorderRadius.circular(14)
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 20),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: Colors.white,
                                            child: Icon(index == 0
                                                            ? Icons.perm_contact_cal
                                                            : index == 1
                                                                ? Icons.lock
                                                                : index == 2
                                                                    ? Icons.verified
                                                                    : index == 3
                                                                        ? Icons.warning : Icons.import_export, color: Color(0xFF002f5c),),
                                          ),
                                          Text( index == 0
                                                    ? "All Visitors"
                                                    : index == 1
                                                       ? "Log-in Requests"
                                                       : index == 2
                                                            ? "Verified Users"
                                                            : index == 3
                                                                ? "Risk Analysis" : "Export visitor data", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),),
                                          Icon(Icons.arrow_forward)
                                        ],
                                      ),
                                    )
                                  ),
                                ),
                                onTap: (){
                                  Navigator.push(context, MaterialPageRoute(builder: (context) => index == 0 ? HomeVisitors(title: "All Visitors",) : index == 1 ? RequestScreen() : index == 2 ? verifiedUserDetails() : index == 3 ? WorkerRiskScreen() : VisitorExcelExportScreen()));
                                },
                              );
                            }
                          )
                        ),
                      ],
                    ),
                  );
                },
              ),

            ],
        ),
        );
   }
}