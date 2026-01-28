import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'Splash_Screen.dart'; // Import Splash Screen
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    runApp(MyApp());
  } catch (e) {
    print('Error occurred: $e');
  }
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
        designSize: Size(360, 800), // Base design size (adjust as per Figma/Adobe XD)
        minTextAdapt: true,
        builder: (context, child) {
          return MaterialApp(
            title: 'Guest Registration System',
            debugShowCheckedModeBanner: false,
            theme: ThemeData.dark(), // Dark Theme
            home: SplashScreen(), // Start with Splash Screen
          );
        }
    );
  }
}
