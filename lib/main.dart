import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'home.dart'; 
import 'login.dart'; 
import 'register.dart';
import 'model/pofile.dart';
import 'model/editprofile.dart';
import 'model/promote.dart';
import 'model/EditPromotionPage.dart';
import 'RouteMapPage.dart'; 
import 'package:latlong2/latlong.dart';
import 'plashScreen.dart'; 


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyCULbbiP8I4Iu5iuaIHlrgVeGkC9to3O-8",
      authDomain: "appp-ed68c.firebaseapp.com",
      projectId: "appp-ed68c",
      storageBucket: "appp-ed68c.appspot.com",
      messagingSenderId: "2846841719",
      appId: "1:2846841719:web:8ac61f8a3711cef7109f72",
      measurementId: "G-LE1552NMB6",
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Search Barber',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 0, 7, 17), // สี BlueAccent
          primary: const Color.fromARGB(255, 0, 7, 18),
          secondary: Colors.white,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color.fromARGB(255, 1, 10, 26),
          foregroundColor: Colors.white,
        ),
        drawerTheme: const DrawerThemeData(
          backgroundColor: Colors.white,
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Colors.black),
        ),
      ),
      
      home: const SplashScreen(),
      routes: {
        '/login': (context) => const LoginPage(),
        '/register': (context) => const RegisterPage(),
        '/home': (context) => const HomePage(title: 'Search Barber'),
        '/profile': (context) => const ProfilePage(),
        '/editprofile': (context) => const EditProfilePage(),
        '/promoet': (context) => const PromotePage(),
        '/RouteMapPage': (context) {
          final LatLng destination = ModalRoute.of(context)!.settings.arguments as LatLng;
          return RouteMapPage(destination: destination);  
        },
        '/editpromotion': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as String;
          return EditPromotionPage(promotionId: args);
        }
      },
    );
  }
}