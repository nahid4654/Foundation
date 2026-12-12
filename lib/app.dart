import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'core.dart';
import 'modules/account.dart';
import 'modules/foundation.dart';

class FoundationManagerApp extends StatelessWidget {
  const FoundationManagerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: brandGreen, primary: brandGreen, surface: Colors.white),
          scaffoldBackgroundColor: pageBackground,
          textTheme: ThemeData.light().textTheme.apply(bodyColor: ink, displayColor: darkGreen).copyWith(
            titleLarge: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: darkGreen),
            titleMedium: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ink),
            bodyMedium: const TextStyle(fontSize: 14, color: ink, height: 1.35),
            bodySmall: const TextStyle(fontSize: 12, color: mutedText, height: 1.35),
          ),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: brandGreen, foregroundColor: Colors.white),
          snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: darkGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
          appBarTheme: AppBarTheme(
            backgroundColor: darkGreen,
            foregroundColor: Colors.white,
            centerTitle: false,
            elevation: 0,
            scrolledUnderElevation: 0,
            titleTextStyle: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
            iconTheme: const IconThemeData(color: Colors.white),
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(16))),
          ),
          dividerTheme: const DividerThemeData(color: Color(0xFFE6EEE8), thickness: 1),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFDCE8E0))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFDCE8E0))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: brandGreen, width: 1.5)),
          ),
        ),
        home: const AuthGate(),
      );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Stream<User?> _authStream = FirebaseAuth.instance.authStateChanges();
  String? _profileUid;
  Future<void>? _profileFuture;

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: _authStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator(color: brandGreen)));
          }
          final user = snapshot.data;
          if (user == null) {
            _profileUid = null;
            _profileFuture = null;
            return const WelcomePage();
          }
          if (_profileUid != user.uid) {
            _profileUid = user.uid;
            _profileFuture = Store.ensureUserProfile(user);
          }
          return FutureBuilder<void>(
            future: _profileFuture,
            builder: (context, profile) {
              if (profile.hasError) {
                return Scaffold(body: Center(child: Text('প্রোফাইল তৈরি করা যায়নি: ${profile.error}')));
              }
              if (profile.connectionState != ConnectionState.done) {
                return const Scaffold(body: Center(child: CircularProgressIndicator(color: brandGreen)));
              }
              return FoundationListPage(user: user);
            },
          );
        },
      );
}
