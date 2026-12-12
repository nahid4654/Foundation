import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';

import '../core.dart';
import '../firebase_options.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE9F8EF), Colors.white, Color(0xFFDDF2E5)]),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Spacer(),
                  Container(
                    width: 126,
                    height: 126,
                    decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: darkGreen.withOpacity(.12), blurRadius: 24, offset: const Offset(0, 8))]),
                    child: const Icon(Icons.volunteer_activism_rounded, color: brandGreen, size: 80),
                  ),
                  const SizedBox(height: 22),
                  Text(appName, textAlign: TextAlign.center, style: const TextStyle(fontSize: 29, fontWeight: FontWeight.w900, color: darkGreen, letterSpacing: -.4)),
                  const SizedBox(height: 8),
                  const Text('সাথে আছি, পাশে আছি', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: darkGreen)),
                  const SizedBox(height: 10),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8), decoration: BoxDecoration(color: Colors.white.withOpacity(.8), borderRadius: BorderRadius.circular(30)), child: const Text('সেবা • সহযোগিতা • উন্নয়ন', style: TextStyle(color: brandGreen, fontWeight: FontWeight.w700, fontSize: 12))),
                  const Spacer(),
                  PrimaryButton(text: 'লগইন করুন', icon: Icons.login_rounded, onPressed: () => goTo(context, const AuthPage())),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => goTo(context, const AuthPage(startWithRegister: true)),
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('নতুন অ্যাকাউন্ট তৈরি করুন'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), foregroundColor: brandGreen),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      );
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, this.startWithRegister = false});
  final bool startWithRegister;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _register = widget.startWithRegister;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _emailAction() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      UserCredential credential;
      if (_register) {
        credential = await auth.createUserWithEmailAndPassword(email: _email.text.trim(), password: _password.text);
        if (_name.text.trim().isNotEmpty) await credential.user?.updateDisplayName(_name.text.trim());
      } else {
        credential = await auth.signInWithEmailAndPassword(email: _email.text.trim(), password: _password.text);
      }
      if (credential.user != null) await Store.ensureUserProfile(credential.user!);
    } on FirebaseAuthException catch (e) {
      if (mounted) showMessage(context, e.message ?? 'লগইন করা যায়নি।');
    } catch (e) {
      if (mounted) showMessage(context, 'সমস্যা হয়েছে: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      showMessage(context, 'পাসওয়ার্ড রিসেট করতে আগে আপনার ইমেইল ঠিকানা লিখুন।');
      return;
    }
    setState(() => _busy = true);
    try {
      await auth.sendPasswordResetEmail(email: email);
      if (mounted) showMessage(context, 'পাসওয়ার্ড পরিবর্তনের লিংক ইমেইলে পাঠানো হয়েছে।');
    } on FirebaseAuthException catch (e) {
      if (mounted) showMessage(context, e.message ?? 'রিসেট লিংক পাঠানো যায়নি।');
    } catch (e) {
      if (mounted) showMessage(context, 'সমস্যা হয়েছে: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _googleAction() async {
    setState(() => _busy = true);
    try {
      if (kIsWeb) {
        await auth.signInWithPopup(GoogleAuthProvider());
      } else {
        final google = GoogleSignIn.instance;
        final clientId = defaultTargetPlatform == TargetPlatform.iOS
            ? DefaultFirebaseOptions.googleClientId
            : null;
        final serverClientId = DefaultFirebaseOptions.googleServerClientId;
        await google.initialize(
          clientId: clientId == null || clientId.isEmpty ? null : clientId,
          serverClientId: serverClientId.isEmpty ? null : serverClientId,
        );
        final account = await google.authenticate();
        final googleAuth = account.authentication;
        final credential = GoogleAuthProvider.credential(idToken: googleAuth.idToken);
        await auth.signInWithCredential(credential);
      }
      final user = auth.currentUser;
      if (user != null) await Store.ensureUserProfile(user);
    } on FirebaseAuthException catch (e) {
      if (mounted) showMessage(context, e.message ?? 'Google লগইন করা যায়নি।');
    } catch (e) {
      if (mounted) showMessage(context, 'Google লগইনে সমস্যা হয়েছে: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(_register ? 'নতুন অ্যাকাউন্ট' : 'লগইন করুন')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(child: Column(children: [
                        Container(width: 72, height: 72, decoration: const BoxDecoration(color: paleGreen, shape: BoxShape.circle), child: const Icon(Icons.volunteer_activism_rounded, color: brandGreen, size: 46)),
                        const SizedBox(height: 9),
                        Text(appName, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: darkGreen)),
                        const SizedBox(height: 3),
                        const Text('সাথে আছি, পাশে আছি', style: TextStyle(fontSize: 12, color: mutedText, fontWeight: FontWeight.w600)),
                      ])),
                      const SizedBox(height: 18),
                      Text(_register ? 'নতুন অ্যাকাউন্ট তৈরি করুন' : 'আপনার অ্যাকাউন্টে প্রবেশ করুন', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: darkGreen)),
                      const SizedBox(height: 18),
                      if (_register) ...[
                        TextFormField(controller: _name, decoration: appInput('আপনার নাম', prefixIcon: const Icon(Icons.person_outline)), validator: (v) => (v == null || v.trim().isEmpty) ? 'নাম লিখুন' : null),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: appInput('ইমেইল ঠিকানা', prefixIcon: const Icon(Icons.email_outlined)), validator: (v) => (v == null || !v.contains('@')) ? 'সঠিক ইমেইল লিখুন' : null),
                      const SizedBox(height: 12),
                      TextFormField(controller: _password, obscureText: _obscure, decoration: appInput('পাসওয়ার্ড', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => _obscure = !_obscure), icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility))), validator: (v) => (v == null || v.length < 6) ? 'কমপক্ষে ৬ অক্ষরের পাসওয়ার্ড দিন' : null),
                      if (!_register)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _busy ? null : _resetPassword,
                            icon: const Icon(Icons.lock_reset_rounded, size: 18),
                            label: const Text('পাসওয়ার্ড ভুলে গেছেন?'),
                          ),
                        ),
                      const SizedBox(height: 18),
                      PrimaryButton(text: _register ? 'অ্যাকাউন্ট তৈরি করুন' : 'লগইন করুন', icon: Icons.arrow_forward, onPressed: _busy ? null : _emailAction),
                      const SizedBox(height: 12),
                      const Center(child: Text('অথবা')),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(onPressed: _busy ? null : _googleAction, icon: const Icon(Icons.g_mobiledata, size: 30), label: const Text('Google দিয়ে লগইন করুন'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52))),
                      const SizedBox(height: 16),
                      TextButton(onPressed: () => setState(() => _register = !_register), child: Text(_register ? 'আগে থেকেই অ্যাকাউন্ট আছে? লগইন করুন' : 'নতুন অ্যাকাউন্ট তৈরি করুন')),
                      if (_busy) const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(color: brandGreen))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
