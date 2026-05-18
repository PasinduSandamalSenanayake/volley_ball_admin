import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth/admin_login_screen.dart';
import 'features/admin_dashboard_screen.dart';
import 'firebase_options.dart';



void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'VolleyFinance Manager',
      theme: ThemeData(
        primarySwatch: Colors.orange,
        useMaterial3: true,
      ),
      // The StreamBuilder listens to the local device's auth state automatically
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // 1. While Firebase is reading the local storage token, show a loading indicator
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          // 2. If a user token exists on the device, double-check their role in Firestore
          if (snapshot.hasData && snapshot.data != null) {
            return FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(snapshot.data!.uid)
                  .get(),
              builder: (context, userSnapshot) {
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                // Verify they are actually an Admin before letting them pass auto-login
                if (userSnapshot.hasData && userSnapshot.data!.exists) {
                  String role = userSnapshot.data!.get('role') ?? 'user';
                  if (role == 'admin') {
                    return const AdminDashboard();
                  }
                }

                // Security fallback: If document missing or role isn't admin, force sign out
                FirebaseAuth.instance.signOut();
                return const AdminLoginScreen();
              },
            );
          }

          // 3. If no user session is saved on the device, show the Login Screen
          return const AdminLoginScreen();
        },
      ),
    );
  }
}