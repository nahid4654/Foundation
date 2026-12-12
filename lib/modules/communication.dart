import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core.dart';

class NoticesPage extends StatelessWidget {
  const NoticesPage({super.key, required this.foundationId, required this.role});
  final String foundationId;
  final String role;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('নোটিশ বোর্ড')),
        floatingActionButton: FutureBuilder<bool>(
          future: Store.can(foundationId, auth.currentUser!.uid, 'manageNotices'),
          builder: (context, permission) => permission.data == true
              ? FloatingActionButton.extended(onPressed: () => goTo(context, CreateNoticePage(foundationId: foundationId)), backgroundColor: brandGreen, foregroundColor: Colors.white, icon: const Icon(Icons.add), label: const Text('নতুন নোটিশ'))
              : const SizedBox.shrink(),
        ),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Store.foundation(foundationId).collection('notices').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('নোটিশ লোড হয়নি: ${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return ListView(padding: const EdgeInsets.all(15), children: [
              const PremiumPageHeader(title: 'নোটিশ বোর্ড', subtitle: 'ফাউন্ডেশনের ঘোষণা ও গুরুত্বপূর্ণ তথ্য', icon: Icons.campaign_rounded),
              const SizedBox(height: 12),
              const AppCard(child: Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Column(children: [Icon(Icons.campaign_outlined, size: 42, color: brandGreen), SizedBox(height: 9), Text('এখনো কোনো নোটিশ প্রকাশ করা হয়নি।', style: TextStyle(fontWeight: FontWeight.w700, color: ink))]))),
            ]);
            return ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 20), children: [
              const PremiumPageHeader(title: 'নোটিশ বোর্ড', subtitle: 'ফাউন্ডেশনের ঘোষণা ও গুরুত্বপূর্ণ তথ্য', icon: Icons.campaign_rounded),
              const SizedBox(height: 12),
              ...docs.map((doc) {
                final d = doc.data();
                return Padding(padding: const EdgeInsets.only(bottom: 9), child: AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFFFFF2DB), borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.campaign_rounded, color: Color(0xFFB77912))), const SizedBox(width: 10), Expanded(child: Text((d['title'] ?? 'নোটিশ').toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: ink)))]),
                  const SizedBox(height: 9), Text((d['body'] ?? '').toString(), style: const TextStyle(height: 1.45)),
                  const SizedBox(height: 9), Text('প্রকাশ করেছেন: ${d['authorName'] ?? 'প্রশাসন'}', style: const TextStyle(color: mutedText, fontSize: 11)),
                ])));
              }),
            ]);

          },
        ),
      );
}

class CreateNoticePage extends StatefulWidget {
  const CreateNoticePage({super.key, required this.foundationId});
  final String foundationId;
  @override
  State<CreateNoticePage> createState() => _CreateNoticePageState();
}

class _CreateNoticePageState extends State<CreateNoticePage> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  bool _busy = false;
  @override
  void dispose() { _title.dispose(); _body.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) { showMessage(context, 'শিরোনাম ও বার্তা লিখুন।'); return; }
    setState(() => _busy = true);
    try {
      await Store.foundation(widget.foundationId).collection('notices').add({
        'title': _title.text.trim(), 'body': _body.text.trim(),
        'authorUid': auth.currentUser?.uid, 'authorName': auth.currentUser?.displayName ?? auth.currentUser?.email ?? 'প্রশাসন',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await Store.addAudit(widget.foundationId, 'notice_created', 'নতুন নোটিশ প্রকাশ করা হয়েছে: ${_title.text.trim()}');
      if (mounted) { showMessage(context, 'নোটিশ প্রকাশ হয়েছে।'); Navigator.pop(context); }
    } catch (e) { if (mounted) showMessage(context, 'নোটিশ প্রকাশ করা যায়নি: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('নতুন নোটিশ')), body: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 20), children: [
        const PremiumPageHeader(title: 'নতুন নোটিশ প্রকাশ', subtitle: 'সদস্যদের জন্য গুরুত্বপূর্ণ ঘোষণা লিখুন', icon: Icons.campaign_rounded),
        const SizedBox(height: 14),
        TextField(controller: _title, decoration: appInput('নোটিশের শিরোনাম')),
        const SizedBox(height: 12), TextField(controller: _body, minLines: 5, maxLines: 10, decoration: appInput('নোটিশের বিস্তারিত')),
        const SizedBox(height: 18), PrimaryButton(text: 'প্রকাশ করুন', icon: Icons.send, onPressed: _busy ? null : _save),
      ]));
}

class GroupListPage extends StatelessWidget {
  const GroupListPage({super.key, required this.foundationId, required this.role, this.embedded = false});
  final String foundationId;
  final String role;
  final bool embedded;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: embedded ? null : AppBar(title: const Text('গ্রুপ চ্যাট')),
        floatingActionButton: role == 'president'
            ? FloatingActionButton.extended(onPressed: () => _createGroup(context), backgroundColor: brandGreen, foregroundColor: Colors.white, icon: const Icon(Icons.add), label: const Text('গ্রুপ তৈরি'))
            : null,
        body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: Store.foundation(foundationId).get(),
          builder: (context, foundationSnapshot) {
            if (!foundationSnapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            final settings = Map<String, dynamic>.from(foundationSnapshot.data?.data()?['settings'] ?? {});
            if (settings['groupChatEnabled'] != true) return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('সভাপতি গ্রুপ চ্যাট চালু করেননি।')));
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: Store.foundation(foundationId).collection('groups').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('গ্রুপ লোড হয়নি: ${snapshot.error}'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
                if (snapshot.data!.docs.isEmpty) return const Center(child: Text('এখনো কোনো গ্রুপ তৈরি হয়নি।'));
                return ListView(padding: const EdgeInsets.fromLTRB(14, 14, 14, 20), children: [
                  const PremiumPageHeader(title: 'গ্রুপ চ্যাট', subtitle: 'ফাউন্ডেশনের সদস্যদের সঙ্গে যোগাযোগ', icon: Icons.forum_rounded),
                  const SizedBox(height: 12),
                  ...snapshot.data!.docs.map((doc) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(child: ListTile(leading: const CircleAvatar(backgroundColor: paleGreen, child: Icon(Icons.forum, color: brandGreen)), title: Text((doc.data()['name'] ?? 'গ্রুপ').toString(), style: const TextStyle(fontWeight: FontWeight.w800)), trailing: const Icon(Icons.chevron_right, color: brandGreen), onTap: () => goTo(context, GroupChatPage(foundationId: foundationId, groupId: doc.id, groupName: (doc.data()['name'] ?? 'গ্রুপ').toString())))),
                  )),
                ]);
              },
            );
          },
        ),
      );

  Future<void> _createGroup(BuildContext context) async {
    final controller = TextEditingController();
    int retentionDays = 30;
    final result = await showDialog<Map<String, dynamic>>(context: context, builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('নতুন গ্রুপ'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: controller, decoration: appInput('গ্রুপের নাম')),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            value: retentionDays,
            decoration: appInput('মেসেজ কতদিন থাকবে?'),
            items: const [7, 30, 90, 365].map((d) => DropdownMenuItem(value: d, child: Text('$d দিন'))).toList(),
            onChanged: (v) => setDialogState(() => retentionDays = v ?? 30),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, {'name': controller.text.trim(), 'days': retentionDays}), child: const Text('তৈরি করুন')),
        ],
      ),
    ));
    controller.dispose();
    final name = result?['name'] as String?;
    if (name == null || name.isEmpty) return;
    final days = result?['days'] as int? ?? 30;
    try {
      await Store.foundation(foundationId).collection('groups').add({'name': name, 'createdBy': auth.currentUser?.uid, 'createdAt': FieldValue.serverTimestamp(), 'retentionDays': days});
      await Store.addAudit(foundationId, 'group_created', 'নতুন গ্রুপ তৈরি হয়েছে: $name');
    } catch (e) { if (context.mounted) showMessage(context, 'গ্রুপ তৈরি করা যায়নি: $e'); }
  }
}

class GroupChatPage extends StatefulWidget {
  const GroupChatPage({super.key, required this.foundationId, required this.groupId, required this.groupName});
  final String foundationId;
  final String groupId;
  final String groupName;
  @override
  State<GroupChatPage> createState() => _GroupChatPageState();
}

class _GroupChatPageState extends State<GroupChatPage> {
  final _message = TextEditingController();
  bool _sending = false;
  @override
  void dispose() { _message.dispose(); super.dispose(); }

  Future<void> _send() async {
    final text = _message.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      final groupRef = Store.foundation(widget.foundationId).collection('groups').doc(widget.groupId);
      final group = await groupRef.get();
      final days = (group.data()?['retentionDays'] ?? 30) as int;
      await groupRef.collection('messages').add({
        'text': text,
        'senderUid': auth.currentUser?.uid,
        'senderName': auth.currentUser?.displayName ?? auth.currentUser?.email ?? 'সদস্য',
        'createdAt': FieldValue.serverTimestamp(),
        'expireAt': Timestamp.fromDate(DateTime.now().add(Duration(days: days))),
      });
      _message.clear();
    } catch (e) { if (mounted) showMessage(context, 'মেসেজ পাঠানো যায়নি: $e'); }
    finally { if (mounted) setState(() => _sending = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.groupName)),
        body: Column(children: [
          Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: Store.foundation(widget.foundationId).collection('groups').doc(widget.groupId).collection('messages').orderBy('createdAt').limit(150).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Center(child: Text('মেসেজ লোড হয়নি: ${snapshot.error}'));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
              final now = Timestamp.now();
              final docs = snapshot.data!.docs.where((doc) {
                final expiry = doc.data()['expireAt'];
                return expiry is Timestamp && expiry.compareTo(now) > 0;
              }).toList(growable: false);
              if (docs.isEmpty) {
                return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('এখনো কোনো নতুন মেসেজ নেই।')));
              }
              return ListView.builder(padding: const EdgeInsets.all(12), itemCount: docs.length, itemBuilder: (context, i) {
                final d = docs[i].data();
                final mine = d['senderUid'] == auth.currentUser?.uid;
                return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(
                  constraints: const BoxConstraints(maxWidth: 300),
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: mine ? const Color(0xFFDDF6E4) : Colors.white, borderRadius: BorderRadius.circular(14)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (!mine) Text((d['senderName'] ?? 'সদস্য').toString(), style: const TextStyle(fontWeight: FontWeight.bold, color: brandGreen)), Text((d['text'] ?? '').toString())]),
                ));
              });
            },
          )),
          SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [Expanded(child: TextField(controller: _message, minLines: 1, maxLines: 4, decoration: appInput('মেসেজ লিখুন...'))), const SizedBox(width: 8), IconButton.filled(onPressed: _sending ? null : _send, icon: const Icon(Icons.send), style: IconButton.styleFrom(backgroundColor: brandGreen, foregroundColor: Colors.white))]))),
        ]),
      );
}
