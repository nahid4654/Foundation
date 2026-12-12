import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core.dart';
import 'dashboard.dart';

class FoundationListPage extends StatelessWidget {
  const FoundationListPage({super.key, required this.user});
  final User user;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('আমার ফাউন্ডেশন'),
          actions: [IconButton(tooltip: 'লগআউট', onPressed: () => auth.signOut(), icon: const Icon(Icons.logout))],
        ),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Store.memberships(user.uid),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('তথ্য লোড করা যায়নি: ${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            final docs = snapshot.data!.docs;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF12A951), darkGreen]),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [BoxShadow(color: darkGreen.withOpacity(.13), blurRadius: 16, offset: const Offset(0, 6))],
                  ),
                  child: Row(children: [
                    Container(width: 54, height: 54, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.volunteer_activism_rounded, color: brandGreen, size: 31)),
                    const SizedBox(width: 13),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('স্বাগতম, ${user.displayName ?? user.email ?? 'ব্যবহারকারী'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
                      const SizedBox(height: 5),
                      const Text('আপনার ফাউন্ডেশন নির্বাচন করুন অথবা নতুন ফাউন্ডেশনে যোগ দিন।', style: TextStyle(color: Color(0xDDFFFFFF), fontSize: 11, height: 1.35)),
                    ])),
                  ]),
                ),
                const SizedBox(height: 20),
                SectionTitle('আপনার ফাউন্ডেশনসমূহ', trailing: Text('${docs.length}টি', style: const TextStyle(color: brandGreen, fontWeight: FontWeight.bold))),
                const SizedBox(height: 10),
                if (docs.isEmpty)
                  const AppCard(child: Padding(padding: EdgeInsets.symmetric(vertical: 22), child: Column(children: [Icon(Icons.groups_2_outlined, size: 52, color: brandGreen), SizedBox(height: 10), Text('আপনি এখনো কোনো ফাউন্ডেশনে যুক্ত হননি।'), SizedBox(height: 4), Text('নতুন অপশনে ক্লিক করে ফাউন্ডেশন খুঁজুন।', style: TextStyle(color: Colors.black54))])))
                else
                  ...docs.map((doc) {
                    final d = doc.data();
                    final status = (d['status'] ?? 'active').toString();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(backgroundColor: paleGreen, child: Icon(Icons.volunteer_activism, color: brandGreen)),
                          title: Text((d['foundationName'] ?? doc.id).toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${doc.id}\n${_roleLabel((d['role'] ?? 'member').toString())} • ${_statusLabel(status)}'),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => goTo(context, FoundationShell(foundationId: doc.id)),
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 12),
                PrimaryButton(text: 'নতুন ফাউন্ডেশনে যোগ দিন', icon: Icons.add, onPressed: () => goTo(context, const JoinFoundationPage())),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => goTo(context, const CreateFoundationPage()),
                  icon: const Icon(Icons.add_business_outlined),
                  label: const Text('নতুন ফাউন্ডেশন তৈরি করুন'),
                  style: OutlinedButton.styleFrom(foregroundColor: brandGreen, minimumSize: const Size.fromHeight(50)),
                ),
              ],
            );
          },
        ),
      );

  String _roleLabel(String role) => switch (role) {
        'president' => 'সভাপতি',
        'cashier' => 'ক্যাশিয়ার',
        'vicePresident' => 'সহ-সভাপতি',
        'generalSecretary' => 'সাধারণ সম্পাদক',
        _ => 'সাধারণ সদস্য',
      };
  String _statusLabel(String status) => status == 'pending_payment' ? 'সদস্যপদ সক্রিয় করতে ১০০ টাকা জমা বাকি' : status == 'pending' ? 'আবেদন অপেক্ষমাণ' : 'সক্রিয়';
}

class JoinFoundationPage extends StatefulWidget {
  const JoinFoundationPage({super.key});
  @override
  State<JoinFoundationPage> createState() => _JoinFoundationPageState();
}

class _JoinFoundationPageState extends State<JoinFoundationPage> {
  final _id = TextEditingController();
  bool _busy = false;

  @override
  void dispose() { _id.dispose(); super.dispose(); }

  Future<void> _search(String value) async {
    final id = cleanId(value);
    if (id.isEmpty) { showMessage(context, 'Foundation ID অথবা ফাউন্ডেশনের নাম লিখুন।'); return; }
    setState(() => _busy = true);
    try {
      final result = await Store.findFoundation(id);
      if (!mounted) return;
      if (result == null) { showMessage(context, 'এই ID বা নামে কোনো ফাউন্ডেশন পাওয়া যায়নি।'); return; }
      final current = auth.currentUser!;
      final member = await Store.member(result.id, current.uid).get();
      if (!mounted) return;
      if (member.exists && member.data()?['status'] == 'active') {
        await goTo(context, FoundationShell(foundationId: result.id));
        return;
      }
      if (member.exists && member.data()?['status'] == 'pending_payment') {
        showMessage(context, 'আপনি এই ফাউন্ডেশনের সদস্য। সদস্য-সুবিধা সক্রিয় করতে কমপক্ষে ১০০ টাকা জমা বাকি।');
        await goTo(context, FoundationShell(foundationId: result.id));
        return;
      }
      await goTo(context, FoundationInfoPage(info: result));
    } catch (e) {
      if (mounted) showMessage(context, 'খুঁজে পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _scan() async {
    final scanned = await goTo<String>(context, const FoundationQrScannerPage());
    if (scanned != null && scanned.isNotEmpty) {
      _id.text = scanned;
      await _search(scanned);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('নতুন ফাউন্ডেশনে যোগ দিন')),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 20), children: [
          const PremiumPageHeader(title: 'ফাউন্ডেশনে যোগ দিন', subtitle: 'ID খুঁজুন অথবা QR Code স্ক্যান করুন', icon: Icons.group_add_rounded),
          const SizedBox(height: 16),
          const Text('আপনার ফাউন্ডেশন খুঁজে বের করার পদ্ধতি বেছে নিন।', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: darkGreen)),
          const SizedBox(height: 20),
          AppCard(child: Column(children: [
            const Icon(Icons.search_rounded, size: 48, color: brandGreen),
            const SizedBox(height: 8),
            const Text('Foundation ID বা নাম দিয়ে খুঁজুন', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            TextField(controller: _id, textCapitalization: TextCapitalization.characters, decoration: appInput('Foundation ID অথবা নাম', hint: 'ABC-123456')),
            const SizedBox(height: 12),
            PrimaryButton(text: 'খুঁজুন', icon: Icons.search, onPressed: _busy ? null : () => _search(_id.text)),
          ])),
          const SizedBox(height: 16),
          AppCard(child: Column(children: [
            const Icon(Icons.qr_code_scanner_rounded, size: 48, color: brandGreen),
            const SizedBox(height: 8),
            const Text('QR Code স্ক্যান করুন', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('ফাউন্ডেশনের QR Code স্ক্যান করে খুঁজে নিন।', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 12),
            OutlinedButton.icon(onPressed: _scan, icon: const Icon(Icons.camera_alt_outlined), label: const Text('স্ক্যান করুন'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), foregroundColor: brandGreen)),
          ])),
          if (_busy) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(color: brandGreen))),
        ]),
      );
}

class FoundationQrScannerPage extends StatefulWidget {
  const FoundationQrScannerPage({super.key});
  @override
  State<FoundationQrScannerPage> createState() => _FoundationQrScannerPageState();
}

class _FoundationQrScannerPageState extends State<FoundationQrScannerPage> {
  bool _handled = false;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('QR Code স্ক্যান করুন')),
        body: MobileScanner(
          onDetect: (capture) {
            if (_handled) return;
            final raw = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
            if (raw == null || raw.isEmpty) return;
            final id = cleanId(raw.contains(':') ? raw.split(':').last : raw);
            if (!isValidFoundationId(id)) { showMessage(context, 'এটি সঠিক ফাউন্ডেশন QR Code নয়।'); return; }
            _handled = true;
            Navigator.of(context).pop(id);
          },
        ),
      );
}

class FoundationInfoPage extends StatelessWidget {
  const FoundationInfoPage({super.key, required this.info});
  final FoundationInfo info;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('ফাউন্ডেশনের তথ্য')),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 20), children: [
          const PremiumPageHeader(title: 'ফাউন্ডেশনের পরিচিতি', subtitle: 'যোগদানের আগে তথ্য যাচাই করুন', icon: Icons.volunteer_activism_rounded),
          const SizedBox(height: 14),
          AppCard(child: Column(children: [
            const CircleAvatar(radius: 38, backgroundColor: paleGreen, child: Icon(Icons.volunteer_activism, size: 48, color: brandGreen)),
            const SizedBox(height: 12),
            Text(info.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            SelectableText(info.id, style: const TextStyle(color: brandGreen, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            Text(info.description.isEmpty ? 'ফাউন্ডেশনের পরিচিতি দেওয়া হয়নি।' : info.description, textAlign: TextAlign.center),
            const Divider(height: 28),
            _infoRow(Icons.location_on_outlined, 'ঠিকানা', info.address.isEmpty ? 'উল্লেখ করা হয়নি' : info.address),
            _infoRow(Icons.groups_outlined, 'সদস্য সংখ্যা', '${info.memberCount} জন'),
            _infoRow(Icons.event_available_outlined, 'প্রতিষ্ঠার তারিখ', info.createdAt == null ? 'তথ্য নেই' : _foundationDate(info.createdAt!)),
            const SizedBox(height: 14),
            QrImageView(data: 'FOUNDATION:${info.id}', size: 130),
          ])),
          const SizedBox(height: 16),
          PrimaryButton(text: 'এই ফাউন্ডেশনে যোগ দিন', icon: Icons.send_rounded, onPressed: () => goTo(context, ApplicationFormPage(info: info))),
        ]),
      );

  String _foundationDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}-${value.month.toString().padLeft(2, '0')}-${value.year}';

  Widget _infoRow(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [Icon(icon, color: brandGreen), const SizedBox(width: 10), Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)), Expanded(child: Text(value))]),
      );
}

class ApplicationFormPage extends StatefulWidget {
  const ApplicationFormPage({super.key, required this.info});
  final FoundationInfo info;
  @override
  State<ApplicationFormPage> createState() => _ApplicationFormPageState();
}

class _ApplicationFormPageState extends State<ApplicationFormPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(text: auth.currentUser?.displayName ?? '');
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _facebook = TextEditingController();
  final _messenger = TextEditingController();
  final _referrer = TextEditingController();
  final _intro = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose(); _phone.dispose(); _address.dispose(); _facebook.dispose(); _messenger.dispose(); _referrer.dispose(); _intro.dispose(); super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final status = await Store.submitApplication(
        foundationId: widget.info.id,
        applicant: auth.currentUser!,
        form: {
          'name': _name.text.trim(),
          'phone': _phone.text.trim(),
          'address': _address.text.trim(),
          'facebookLink': _facebook.text.trim(),
          'messengerLink': _messenger.text.trim(),
          'referralName': _referrer.text.trim(),
          'intro': _intro.text.trim(),
        },
      );
      if (!mounted) return;
      if (status == 'submitted') {
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ApplicationSubmittedPage(info: widget.info),
          ),
        );
        return;
      }
      final message = switch (status) {
        'already_member' => 'আপনি ইতিমধ্যে এই ফাউন্ডেশনের সদস্য।',
        'pending_payment' => 'আপনার সদস্যপদ অনুমোদিত। সম্পূর্ণ সুবিধা চালু করতে কমপক্ষে ১০০ টাকা জমা দিন।',
        'already_pending' => 'আপনার আবেদন আগেই পাঠানো হয়েছে। অনুমোদনের অপেক্ষা করুন।',
        'already_reviewed' => 'এই আবেদনের বিষয়ে আগে সিদ্ধান্ত হয়েছে। বিস্তারিত জানতে সভাপতির সঙ্গে যোগাযোগ করুন।',
        _ => 'আবেদনের অবস্থা দেখা যায়নি। আবার চেষ্টা করুন।',
      };
      showMessage(context, message);
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) showMessage(context, 'রিকোয়েস্ট পাঠানো যায়নি: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('সদস্য হওয়ার আবেদন')),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 20), children: [
            const PremiumPageHeader(title: 'সদস্য হওয়ার আবেদন', subtitle: 'তথ্য পূরণ করে ফাউন্ডেশনে যোগদানের অনুরোধ পাঠান', icon: Icons.assignment_ind_rounded),
            const SizedBox(height: 12),
            AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.info.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: darkGreen)), Text('Foundation ID: ${widget.info.id}', style: const TextStyle(color: brandGreen, fontWeight: FontWeight.w700))])),
            const SizedBox(height: 14),
            TextFormField(controller: _name, decoration: appInput('আপনার নাম *'), validator: (v) => v == null || v.trim().isEmpty ? 'আপনার নাম লিখুন' : null),
            const SizedBox(height: 10),
            TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: appInput('মোবাইল নম্বর *'), validator: (v) => v == null || v.trim().length < 7 ? 'সঠিক মোবাইল নম্বর লিখুন' : null),
            const SizedBox(height: 10),
            TextFormField(initialValue: auth.currentUser?.email ?? '', readOnly: true, decoration: appInput('ইমেইল ঠিকানা')),
            const SizedBox(height: 10),
            TextFormField(controller: _address, decoration: appInput('ঠিকানা *'), validator: (v) => v == null || v.trim().isEmpty ? 'ঠিকানা লিখুন' : null),
            const SizedBox(height: 10),
            TextFormField(controller: _facebook, decoration: appInput('Facebook Profile Link (ঐচ্ছিক)')),
            const SizedBox(height: 10),
            TextFormField(controller: _messenger, decoration: appInput('Messenger Link (ঐচ্ছিক)')),
            const SizedBox(height: 10),
            TextFormField(controller: _referrer, decoration: appInput('রেফারার ব্যক্তির নাম *'), validator: (v) => v == null || v.trim().isEmpty ? 'যিনি আপনাকে পরিচয় করিয়ে দিয়েছেন তার নাম লিখুন' : null),
            const SizedBox(height: 10),
            TextFormField(controller: _intro, minLines: 3, maxLines: 5, decoration: appInput('নিজের সম্পর্কে সংক্ষিপ্ত পরিচিতি *'), validator: (v) => v == null || v.trim().isEmpty ? 'নিজের সম্পর্কে সংক্ষিপ্ত পরিচিতি লিখুন' : null),
            const SizedBox(height: 18),
            PrimaryButton(text: 'রিকোয়েস্ট পাঠান', icon: Icons.send_rounded, onPressed: _busy ? null : _submit),
            if (_busy) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: brandGreen))),
          ]),
        ),
      );
}

class ApplicationSubmittedPage extends StatelessWidget {
  const ApplicationSubmittedPage({super.key, required this.info});
  final FoundationInfo info;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 42, 22, 24),
            children: [
              const SizedBox(height: 28),
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: paleGreen,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: brandGreen.withOpacity(.13),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.check_circle_rounded, color: brandGreen, size: 76),
              ),
              const SizedBox(height: 25),
              const Text(
                'আবেদন সফলভাবে পাঠানো হয়েছে!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: darkGreen),
              ),
              const SizedBox(height: 10),
              const Text(
                'আপনার আবেদনটি সভাপতির কাছে পাঠানো হয়েছে। অনুমোদন হলে সদস্যপদ সক্রিয় করার পরবর্তী ধাপ জানানো হবে।',
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedText, height: 1.5),
              ),
              const SizedBox(height: 22),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('আবেদনের তথ্য', style: TextStyle(fontWeight: FontWeight.w800, color: darkGreen)),
                    const SizedBox(height: 10),
                    Text(info.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Foundation ID: ${info.id}', style: const TextStyle(color: brandGreen, fontWeight: FontWeight.w700)),
                    const Divider(height: 24),
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded, color: brandGreen, size: 19),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'অনুমোদনের পর পূর্ণ সদস্য-সুবিধা চালু করতে কমপক্ষে ১০০ টাকা জমা দিতে হবে। এই টাকা একবারে বা কিস্তিতে জমা দেওয়া যাবে।',
                            style: TextStyle(fontSize: 12, height: 1.45),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                text: 'আমার ফাউন্ডেশনসমূহে ফিরে যান',
                icon: Icons.home_rounded,
                onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              ),
            ],
          ),
        ),
      );
}

class CreateFoundationPage extends StatefulWidget {
  const CreateFoundationPage({super.key});
  @override
  State<CreateFoundationPage> createState() => _CreateFoundationPageState();
}

class _CreateFoundationPageState extends State<CreateFoundationPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _id = TextEditingController();
  final _description = TextEditingController();
  final _address = TextEditingController();
  bool _busy = false;

  @override
  void dispose() { _name.dispose(); _id.dispose(); _description.dispose(); _address.dispose(); super.dispose(); }

  Future<void> _create() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await Store.createFoundation(id: _id.text, name: _name.text, description: _description.text, address: _address.text, creator: auth.currentUser!);
      if (mounted) { showMessage(context, 'ফাউন্ডেশন তৈরি হয়েছে। আপনি সভাপতি।'); Navigator.of(context).popUntil((r) => r.isFirst); }
    } catch (e) {
      if (mounted) showMessage(context, 'ফাউন্ডেশন তৈরি করা যায়নি: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('নতুন ফাউন্ডেশন তৈরি করুন')),
        body: Form(key: _form, child: ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 22), children: [
          const PremiumPageHeader(title: 'নতুন ফাউন্ডেশন', subtitle: 'আপনার সংগঠনের পরিচিতি ও ইউনিক ID তৈরি করুন', icon: Icons.add_business_rounded),
          const SizedBox(height: 13),
          AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ফাউন্ডেশনের তথ্য', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: darkGreen)),
            const SizedBox(height: 12),
            TextFormField(controller: _name, decoration: appInput('ফাউন্ডেশনের নাম *', prefixIcon: const Icon(Icons.volunteer_activism_rounded)), validator: (v) => v == null || v.trim().isEmpty ? 'নাম লিখুন' : null),
            const SizedBox(height: 12),
            TextFormField(controller: _id, textCapitalization: TextCapitalization.characters, decoration: appInput('নিজস্ব Foundation ID *', hint: 'ABC-123456', prefixIcon: const Icon(Icons.tag_rounded)), validator: (v) => v == null || !isValidFoundationId(v) ? 'ABC-123456 ফরম্যাটে ID দিন' : null),
            const SizedBox(height: 12),
            TextFormField(controller: _description, minLines: 3, maxLines: 5, decoration: appInput('ফাউন্ডেশনের পরিচিতি', prefixIcon: const Icon(Icons.description_outlined))),
            const SizedBox(height: 12),
            TextFormField(controller: _address, decoration: appInput('ঠিকানা', prefixIcon: const Icon(Icons.location_on_outlined))),
          ])),
          const SizedBox(height: 16),
          PrimaryButton(text: 'ফাউন্ডেশন তৈরি করুন', icon: Icons.check_circle_outline_rounded, onPressed: _busy ? null : _create),
          if (_busy) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: brandGreen))),
        ])),
      );
}
