import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'modules/dashboard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (const bool.fromEnvironment('UI_PREVIEW', defaultValue: false)) {
    runApp(const DashboardVisualPreviewApp());
    return;
  }
  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    await Firebase.initializeApp(options: options);
    if (DefaultFirebaseOptions.appCheckEnabled) {
      if (kIsWeb && DefaultFirebaseOptions.recaptchaV3SiteKey.isEmpty) {
        throw StateError('App Check চালু করতে FIREBASE_RECAPTCHA_V3_SITE_KEY দিতে হবে।');
      }
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kReleaseMode ? AndroidProvider.playIntegrity : AndroidProvider.debug,
        providerApple: kReleaseMode ? AppleProvider.appAttestWithDeviceCheckFallback : AppleProvider.debug,
        providerWeb: kIsWeb ? ReCaptchaV3Provider(DefaultFirebaseOptions.recaptchaV3SiteKey) : null,
      );
    }
    runApp(const FoundationManagerApp());
  } catch (error) {
    runApp(FirebaseConfigurationRequiredApp(errorMessage: error.toString()));
  }
}

class FirebaseConfigurationRequiredApp extends StatelessWidget {
  const FirebaseConfigurationRequiredApp({super.key, required this.errorMessage});
  final String errorMessage;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'ফাউন্ডেশন ম্যানেজার',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF078A49)),
          scaffoldBackgroundColor: const Color(0xFFF4F8F5),
        ),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 82,
                        height: 82,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: [Color(0xFF0AA34F), Color(0xFF075A35)]),
                        ),
                        child: const Icon(Icons.volunteer_activism_rounded, color: Colors.white, size: 43),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'ফাউন্ডেশন ম্যানেজার',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF075A35)),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'অ্যাপের Firebase বা নিরাপত্তা সংযোগ চালু করা যায়নি। প্রয়োজনীয় প্রজেক্ট কনফিগারেশন ও App Check সেটিংস যাচাই না হওয়া পর্যন্ত লগইন বা সদস্যের তথ্য খোলা হচ্ছে না।',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, height: 1.6, color: Color(0xFF53645A)),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFDDE9E0))),
                        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('পরবর্তী সেটআপ', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF075A35))),
                          SizedBox(height: 8),
                          Text('১. Firebase Console-এ প্রজেক্ট তৈরি করুন।\n২. Email/Password ও Google Authentication চালু করুন।\n৩. GitHub Repository Settings → Secrets and variables → Actions-এ Firebase build values যোগ করুন।\n৪. Actions থেকে Android APK build চালান।', style: TextStyle(fontSize: 13, height: 1.7)),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      const Text('এটি অ্যাপের সেটআপ নির্দেশনা; কোনো ডেটা মুছে যায়নি।', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Color(0xFF718078))),
                      if (errorMessage.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        ExpansionTile(
                          title: const Text('প্রযুক্তিগত তথ্য', style: TextStyle(fontSize: 12)),
                          children: [Padding(padding: const EdgeInsets.all(12), child: SelectableText(errorMessage, style: const TextStyle(fontSize: 11)))],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
