import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core.dart';

class MembersPage extends StatelessWidget {
  const MembersPage({super.key, required this.foundationId, required this.role, required this.status, required this.canManage});
  final String foundationId;
  final String role;
  final String status;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    if (status != 'active') {
      return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('সদস্যপদ সক্রিয় হলে সদস্য তালিকা দেখা যাবে।')));
    }
    return Column(children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(14, 14, 14, 0),
        child: PremiumPageHeader(title: 'সদস্য পরিবার', subtitle: 'ফাউন্ডেশনের সক্রিয় সদস্যদের তালিকা', icon: Icons.groups_rounded),
      ),
      if (canManage)
        Padding(padding: const EdgeInsets.fromLTRB(15, 12, 15, 0), child: PrimaryButton(text: 'নতুন আবেদন দেখুন', icon: Icons.person_add_alt_1_rounded, onPressed: () => goTo(context, ApplicationsPage(foundationId: foundationId)))),
      Expanded(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Store.foundation(foundationId).collection('memberDirectory').where('status', isEqualTo: 'active').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('সদস্য তালিকা লোড হয়নি: ${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return const Center(child: Text('এখনো কোনো সক্রিয় সদস্য নেই।'));
            return ListView(
              padding: const EdgeInsets.all(15),
              children: [
                AppCard(
                  padding: 14,
                  child: Row(children: [
                    Container(width: 43, height: 43, decoration: BoxDecoration(color: paleGreen, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.groups_rounded, color: brandGreen, size: 25)),
                    const SizedBox(width: 11),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('সদস্য তালিকা', style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
                      Text('সক্রিয় সদস্য: ${docs.length} জন', style: const TextStyle(fontSize: 11, color: mutedText)),
                    ])),
                    const Icon(Icons.verified_rounded, color: brandGreen),
                  ]),
                ),
                const SizedBox(height: 10),
                ...docs.map((doc) {
                  final data = doc.data();
                  final displayName = (data['displayName'] ?? 'সদস্য').toString();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      padding: 5,
                      child: ListTile(
                        leading: CircleAvatar(backgroundColor: paleGreen, child: Text(displayName.isNotEmpty ? displayName.substring(0, 1) : 'স', style: const TextStyle(color: darkGreen, fontWeight: FontWeight.w800))),
                        title: Text(displayName, style: const TextStyle(fontWeight: FontWeight.w700, color: ink)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: brandGreen),
                        onTap: () => goTo(context, MemberDetailsPage(
                          foundationId: foundationId,
                          memberUid: doc.id,
                          canViewPrivate: canManage || role == 'president' || doc.id == auth.currentUser?.uid,
                          isPresident: role == 'president',
                        )),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    ]);
  }

  String _role(String value) => switch (value) {'president' => 'সভাপতি', 'vicePresident' => 'সহ-সভাপতি', 'generalSecretary' => 'সাধারণ সম্পাদক', 'cashier' => 'ক্যাশিয়ার', 'admin' => 'অ্যাডমিন', _ => 'সাধারণ সদস্য'};
}

class MemberDetailsPage extends StatelessWidget {
  const MemberDetailsPage({super.key, required this.foundationId, required this.memberUid, required this.canViewPrivate, this.isPresident = false});
  final String foundationId;
  final String memberUid;
  final bool canViewPrivate;
  final bool isPresident;

  Future<void> _changeStatus(BuildContext context, String nextStatus, Map<String, dynamic> current) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(nextStatus == 'active' ? 'সদস্যপদ পুনরায় চালু' : nextStatus == 'suspended' ? 'সাময়িক নিষ্ক্রিয় করুন' : 'সদস্যপদ বাতিল করুন'),
        content: TextField(controller: reasonController, minLines: 2, maxLines: 4, decoration: appInput('কারণ লিখুন *')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('ফিরে যান')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, reasonController.text.trim()), child: const Text('নিশ্চিত করুন')),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null) return;
    if (reason.isEmpty) { if (context.mounted) showMessage(context, 'কারণ লিখতে হবে।'); return; }
    try {
      final fRef = Store.foundation(foundationId);
      final memberRef = Store.member(foundationId, memberUid);
      final directoryRef = fRef.collection('memberDirectory').doc(memberUid);
      final membershipRef = Store.userMembership(memberUid, foundationId);
      final memberFinanceRef = Store.memberFinance(foundationId, memberUid);
      await db.runTransaction((tx) async {
        final memberSnap = await tx.get(memberRef);
        final foundationSnap = await tx.get(fRef);
        final memberFinanceSnap = await tx.get(memberFinanceRef);
        if (!memberSnap.exists || !foundationSnap.exists) throw StateError('সদস্য বা ফাউন্ডেশন পাওয়া যায়নি।');
        if (!memberFinanceSnap.exists) throw StateError('আগে সভাপতির সেটিংস থেকে সদস্যদের আর্থিক সারাংশ প্রস্তুত করুন।');
        final oldStatus = (memberSnap.data()?['status'] ?? 'active').toString();
        if (oldStatus == 'president' || memberSnap.data()?['role'] == 'president') throw StateError('সভাপতির সদস্যপদ এই পেজ থেকে পরিবর্তন করা যাবে না।');
        if (oldStatus == nextStatus) return;
        final oldCountsAsMember = oldStatus == 'active' || oldStatus == 'pending_payment';
        final newCountsAsMember = nextStatus == 'active' || nextStatus == 'pending_payment';
        final countDelta = oldCountsAsMember == newCountsAsMember ? 0 : (newCountsAsMember ? 1 : -1);
        tx.update(memberRef, {
          'status': nextStatus,
          'statusReason': reason,
          'statusChangedBy': auth.currentUser?.uid,
          'statusChangedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.update(directoryRef, {'status': nextStatus, 'updatedAt': FieldValue.serverTimestamp()});
        tx.update(membershipRef, {'status': nextStatus, 'updatedAt': FieldValue.serverTimestamp()});
        tx.update(memberFinanceRef, {'status': nextStatus, 'updatedAt': FieldValue.serverTimestamp()});
        if (countDelta != 0) tx.update(fRef, {
          'memberCount': FieldValue.increment(countDelta),
          'lastMemberChangeUid': memberUid,
          'lastMemberChangeType': 'status_changed',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.set(fRef.collection('auditLogs').doc(), {
          'action': 'member_status_changed',
          'message': 'সদস্য ${memberSnap.data()?['displayName'] ?? memberUid}-এর অবস্থা ${oldStatus} থেকে ${nextStatus} করা হয়েছে। কারণ: $reason',
          'actorUid': auth.currentUser?.uid,
          'targetUid': memberUid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      if (context.mounted) showMessage(context, nextStatus == 'active' ? 'সদস্যপদ পুনরায় সক্রিয় হয়েছে।' : nextStatus == 'suspended' ? 'সদস্য সাময়িকভাবে নিষ্ক্রিয় হয়েছে।' : 'সদস্যপদ বাতিল করা হয়েছে; পুরোনো হিসাব সংরক্ষিত আছে।');
    } catch (e) {
      if (context.mounted) showMessage(context, 'পরিবর্তন করা যায়নি: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('সদস্যের তথ্য')),
        body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: canViewPrivate
              ? Store.member(foundationId, memberUid).get()
              : Store.foundation(foundationId).collection('memberDirectory').doc(memberUid).get(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('তথ্য দেখা যাচ্ছে না: ${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            final d = snapshot.data!.data();
            if (d == null) return const Center(child: Text('সদস্যের তথ্য পাওয়া যায়নি।'));
            return ListView(padding: const EdgeInsets.all(18), children: [
              AppCard(child: Column(children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: paleGreen,
                  foregroundImage: (d['photoUrl'] ?? '').toString().startsWith('http') ? NetworkImage((d['photoUrl']).toString()) : null,
                  child: (d['photoUrl'] ?? '').toString().startsWith('http') ? null : const Icon(Icons.person, size: 42, color: brandGreen),
                ),
                const SizedBox(height: 10),
                Text((d['displayName'] ?? 'সদস্য').toString(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text(memberRoles(d).map(_role).toSet().join(' • '), textAlign: TextAlign.center, style: const TextStyle(color: brandGreen)),
              ])),
              const SizedBox(height: 12),
              if (!canViewPrivate)
                const AppCard(child: Text('ব্যক্তিগত যোগাযোগের তথ্য শুধু সদস্য নিজে এবং অনুমতিপ্রাপ্ত প্রশাসক দেখতে পারবেন।'))
              else ...[
                _detail('মোবাইল', d['phone']),
                _detail('ইমেইল', d['email']),
                _detail('ঠিকানা', d['address']),
                _detail('Facebook', d['facebookLink']),
                _detail('Messenger', d['messengerLink']),
                _detail('কার মাধ্যমে এসেছেন', d['referralName']),
                _detail('পরিচিতি', d['intro']),
                _detail('সদস্যপদের অবস্থা', d['status']),
                _detail('মোট জমা', money((d['depositedTotal'] ?? 0) as num)),
                _detail('অবস্থার পরিবর্তনের কারণ', d['statusReason']),
              ],
              if (isPresident && memberUid != auth.currentUser?.uid && d['role'] != 'president') ...[
                const SizedBox(height: 14),
                const SectionTitle('সদস্যপদ পরিচালনা'),
                const SizedBox(height: 8),
                AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('সদস্যকে সাময়িকভাবে নিষ্ক্রিয়, পুনরায় সক্রিয় অথবা সদস্যপদ বাতিল করতে পারবেন। পুরোনো জমা ও হিসাব মুছে যাবে না।', style: TextStyle(fontSize: 12, color: mutedText)),
                  const SizedBox(height: 12),
                  if (d['status'] != 'active') PrimaryButton(text: 'সদস্যপদ পুনরায় সক্রিয় করুন', icon: Icons.check_circle_outline, onPressed: () => _changeStatus(context, 'active', d)),
                  if (d['status'] == 'active') OutlinedButton.icon(onPressed: () => _changeStatus(context, 'suspended', d), icon: const Icon(Icons.pause_circle_outline), label: const Text('সাময়িক নিষ্ক্রিয় করুন'), style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF9B6B00), minimumSize: const Size.fromHeight(48))),
                  const SizedBox(height: 7),
                  OutlinedButton.icon(onPressed: () => _changeStatus(context, 'removed', d), icon: const Icon(Icons.person_remove_alt_1_rounded), label: const Text('সদস্যপদ বাতিল করুন'), style: OutlinedButton.styleFrom(foregroundColor: Colors.red, minimumSize: const Size.fromHeight(48))),
                ])),
              ],
            ]);
          },
        ),
      );

  Widget _detail(String label, dynamic value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: AppCard(child: Row(children: [SizedBox(width: 125, child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold))), Expanded(child: SelectableText((value ?? '—').toString()))])),
      );

  String _role(String value) => switch (value) {
        'president' => 'সভাপতি',
        'vicePresident' => 'সহ-সভাপতি',
        'generalSecretary' => 'সাধারণ সম্পাদক',
        'cashier' => 'ক্যাশিয়ার',
        'admin' => 'অ্যাডমিন',
        _ => 'সাধারণ সদস্য',
      };
}


class MembershipRequestsPage extends StatelessWidget {
  const MembershipRequestsPage({super.key, required this.foundationId});
  final String foundationId;

  Future<void> _review(BuildContext context, QueryDocumentSnapshot<Map<String, dynamic>> request, bool approve) async {
    final fRef = Store.foundation(foundationId);
    final uid = request.id;
    try {
      await db.runTransaction((tx) async {
        final requestRef = fRef.collection('membershipRequests').doc(uid);
        final memberRef = Store.member(foundationId, uid);
        final memberFinanceRef = Store.memberFinance(foundationId, uid);
        final foundationSnap = await tx.get(fRef);
        final requestSnap = await tx.get(requestRef);
        final memberSnap = await tx.get(memberRef);
        final memberFinanceSnap = await tx.get(memberFinanceRef);
        if (!foundationSnap.exists || !requestSnap.exists || !memberSnap.exists) throw StateError('আবেদন বা সদস্যের তথ্য পাওয়া যায়নি।');
        if (requestSnap.data()?['status'] != 'pending') throw StateError('এই আবেদনটি ইতিমধ্যে পর্যালোচনা করা হয়েছে।');
        final oldStatus = (memberSnap.data()?['status'] ?? 'active').toString();
        tx.update(requestRef, {
          'status': approve ? 'approved' : 'declined',
          'reviewedBy': auth.currentUser?.uid,
          'reviewedAt': FieldValue.serverTimestamp(),
        });
        if (approve) {
          if (!memberFinanceSnap.exists) throw StateError('আগে সভাপতির সেটিংস থেকে সদস্যদের আর্থিক সারাংশ প্রস্তুত করুন।');
          tx.update(memberRef, {'status': 'removed', 'statusReason': 'সদস্যের নিজের আবেদনে সদস্যপদ সমাপ্ত', 'statusChangedBy': auth.currentUser?.uid, 'statusChangedAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()});
          tx.update(fRef.collection('memberDirectory').doc(uid), {'status': 'removed', 'updatedAt': FieldValue.serverTimestamp()});
          tx.update(Store.userMembership(uid, foundationId), {'status': 'removed', 'updatedAt': FieldValue.serverTimestamp()});
          tx.update(memberFinanceRef, {'status': 'removed', 'updatedAt': FieldValue.serverTimestamp()});
          if (oldStatus == 'active' || oldStatus == 'pending_payment') {
            tx.update(fRef, {
              'memberCount': FieldValue.increment(-1),
              'lastMemberChangeUid': uid,
              'lastMemberChangeType': 'status_changed',
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
        tx.set(fRef.collection('auditLogs').doc(), {
          'action': approve ? 'membership_exit_approved' : 'membership_exit_declined',
          'message': approve ? 'সদস্যের নিজস্ব আবেদনে সদস্যপদ সমাপ্ত করা হয়েছে।' : 'সদস্যপদ ছাড়ার আবেদন গ্রহণ করা হয়নি।',
          'actorUid': auth.currentUser?.uid,
          'targetUid': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      if (context.mounted) showMessage(context, approve ? 'সদস্যপদ সমাপ্ত হয়েছে। পুরোনো হিসাব সংরক্ষিত আছে।' : 'আবেদন প্রত্যাখ্যান করা হয়েছে।');
    } catch (e) {
      if (context.mounted) showMessage(context, 'আবেদন পর্যালোচনা করা যায়নি: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('সদস্যপদ ছাড়ার আবেদন')),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Store.foundation(foundationId).collection('membershipRequests').where('status', isEqualTo: 'pending').orderBy('requestedAt', descending: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('আবেদন লোড হয়নি: ${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            final docs = snapshot.data!.docs;
            return ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 22), children: [
              const PremiumPageHeader(title: 'সদস্যপদ ছাড়ার আবেদন', subtitle: 'সভাপতি আবেদন পর্যালোচনা করে সিদ্ধান্ত নেবেন', icon: Icons.person_remove_alt_1_rounded),
              const SizedBox(height: 12),
              if (docs.isEmpty) const AppCard(child: Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: Text('এখন কোনো অপেক্ষমাণ আবেদন নেই।')))),
              ...docs.map((doc) {
                final data = doc.data();
                return Padding(padding: const EdgeInsets.only(bottom: 9), child: AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text((data['displayName'] ?? 'সদস্য').toString(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text((data['reason'] ?? 'কারণ উল্লেখ করা হয়নি').toString(), style: const TextStyle(color: mutedText)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: () => _review(context, doc, false), child: const Text('প্রত্যাখ্যান'))),
                    const SizedBox(width: 9),
                    Expanded(child: FilledButton(onPressed: () => _review(context, doc, true), style: FilledButton.styleFrom(backgroundColor: brandGreen), child: const Text('অনুমোদন'))),
                  ]),
                ])));
              }),
            ]);
          },
        ),
      );
}

class MyProfilePage extends StatelessWidget {
  const MyProfilePage({super.key, required this.foundationId});
  final String foundationId;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('আমার প্রোফাইল')),
        body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: Store.member(foundationId, auth.currentUser!.uid).get(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('প্রোফাইল লোড হয়নি: ${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            final data = snapshot.data?.data();
            if (data == null) return const Center(child: Text('প্রোফাইল পাওয়া যায়নি।'));
            final photo = (data['photoUrl'] ?? auth.currentUser?.photoURL ?? '').toString();
            final role = (data['role'] ?? 'member').toString();
            final status = (data['status'] ?? 'pending_payment').toString();
            final joined = data['joinedAt'];
            final joinedText = joined is Timestamp ? _profileDate(joined.toDate()) : 'তথ্য নেই';
            return ListView(padding: const EdgeInsets.all(16), children: [
              AppCard(
                child: Column(children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: paleGreen,
                    foregroundImage: photo.startsWith('http') ? NetworkImage(photo) : null,
                    child: photo.startsWith('http') ? null : const Icon(Icons.person_rounded, color: brandGreen, size: 50),
                  ),
                  const SizedBox(height: 12),
                  Text((data['displayName'] ?? auth.currentUser?.displayName ?? 'সদস্য').toString(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: ink)),
                  const SizedBox(height: 5),
                  Text(memberRoles(data).map(_profileRole).toSet().join(' • '), style: const TextStyle(color: brandGreen, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), decoration: BoxDecoration(color: status == 'active' ? paleGreen : const Color(0xFFFFF3DB), borderRadius: BorderRadius.circular(30)), child: Text(status == 'active' ? 'সদস্যপদ সক্রিয়' : 'সদস্যপদ অপেক্ষমাণ', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
                ]),
              ),
              const SizedBox(height: 12),
              _profileInfo(Icons.phone_outlined, 'মোবাইল', data['phone']),
              _profileInfo(Icons.email_outlined, 'ইমেইল', data['email'] ?? auth.currentUser?.email),
              _profileInfo(Icons.location_on_outlined, 'ঠিকানা', data['address']),
              _profileInfo(Icons.link_rounded, 'Facebook', data['facebookLink']),
              _profileInfo(Icons.message_outlined, 'Messenger', data['messengerLink']),
              _profileInfo(Icons.people_alt_outlined, 'রেফার করেছেন', data['referralName']),
              _profileInfo(Icons.calendar_month_outlined, 'যোগদানের তারিখ', joinedText),
              _profileInfo(Icons.savings_outlined, 'আমার মোট জমা', money((data['depositedTotal'] ?? 0) as num)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _requestProfileChange(context, data),
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('তথ্য পরিবর্তনের আবেদন করুন'),
                style: OutlinedButton.styleFrom(foregroundColor: brandGreen, minimumSize: const Size.fromHeight(48)),
              ),
              const SizedBox(height: 8),
              ProfileChangeRequestsCard(foundationId: foundationId, onlyMine: true),
              if (role != 'president' && status == 'active') ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _requestMembershipExit(context, data),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('সদস্যপদ ছাড়ার আবেদন করুন'),
                  style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF9A5B00), minimumSize: const Size.fromHeight(48)),
                ),
              ],
            ]);
          },
        ),
      );

  Future<void> _requestProfileChange(BuildContext context, Map<String, dynamic> member) async {
    const fields = <String, String>{
      'phone': 'মোবাইল নম্বর',
      'address': 'ঠিকানা',
      'facebookLink': 'Facebook লিংক',
      'messengerLink': 'Messenger লিংক',
      'intro': 'নিজের পরিচিতি',
    };
    final controllers = <String, TextEditingController>{
      for (final key in fields.keys)
        key: TextEditingController(text: (member[key] ?? '').toString()),
    };
    try {
      final submitted = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('প্রোফাইল তথ্য পরিবর্তন'),
              content: SizedBox(
                width: 460,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: fields.entries.map((field) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextField(
                        controller: controllers[field.key],
                        minLines: field.key == 'intro' || field.key == 'address' ? 2 : 1,
                        maxLines: field.key == 'intro' || field.key == 'address' ? 3 : 1,
                        decoration: appInput(field.value),
                      ),
                    )).toList(),
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('বাতিল')),
                FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('আবেদন পাঠান')),
              ],
            ),
          ) ??
          false;
      if (!submitted) return;
      final changes = <String, String>{};
      for (final key in fields.keys) {
        final nextValue = controllers[key]!.text.trim();
        final oldValue = (member[key] ?? '').toString().trim();
        if (nextValue != oldValue) changes[key] = nextValue;
      }
      if (changes.isEmpty) {
        if (context.mounted) showMessage(context, 'কোনো পরিবর্তন পাওয়া যায়নি।');
        return;
      }
      await Store.foundation(foundationId).collection('profileChangeRequests').add({
        'uid': auth.currentUser!.uid,
        'displayName': member['displayName'] ?? auth.currentUser?.displayName ?? 'সদস্য',
        'changes': changes,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) showMessage(context, 'তথ্য পরিবর্তনের আবেদন সভাপতির কাছে পাঠানো হয়েছে।');
    } catch (e) {
      if (context.mounted) showMessage(context, 'আবেদন পাঠানো যায়নি: $e');
    } finally {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
  }

  Future<void> _requestMembershipExit(BuildContext context, Map<String, dynamic> member) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('সদস্যপদ ছাড়ার আবেদন'),
        content: TextField(controller: reasonController, minLines: 2, maxLines: 4, decoration: appInput('আবেদনের কারণ লিখুন *')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, reasonController.text.trim()), child: const Text('আবেদন পাঠান')),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null) return;
    if (reason.isEmpty) { if (context.mounted) showMessage(context, 'আবেদনের কারণ লিখুন।'); return; }
    try {
      final uid = auth.currentUser!.uid;
      final requestRef = Store.foundation(foundationId).collection('membershipRequests').doc(uid);
      final existing = await requestRef.get();
      if (existing.exists && existing.data()?['status'] == 'pending') {
        if (context.mounted) showMessage(context, 'আপনার একটি আবেদন ইতিমধ্যে অপেক্ষমাণ আছে।');
        return;
      }
      await requestRef.set({
        'uid': uid,
        'displayName': member['displayName'] ?? auth.currentUser?.displayName ?? 'সদস্য',
        'reason': reason,
        'status': 'pending',
        'requestedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) showMessage(context, 'সদস্যপদ ছাড়ার আবেদন সভাপতির কাছে পাঠানো হয়েছে।');
    } catch (e) {
      if (context.mounted) showMessage(context, 'আবেদন পাঠানো যায়নি: $e');
    }
  }

  Widget _profileInfo(IconData icon, String label, dynamic value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: AppCard(padding: 13, child: Row(children: [
          Container(width: 36, height: 36, decoration: BoxDecoration(color: paleGreen, borderRadius: BorderRadius.circular(11)), child: Icon(icon, color: brandGreen, size: 19)),
          const SizedBox(width: 10),
          SizedBox(width: 95, child: Text(label, style: const TextStyle(color: mutedText, fontSize: 12, fontWeight: FontWeight.w600))),
          Expanded(child: SelectableText((value == null || value.toString().isEmpty) ? '—' : value.toString(), style: const TextStyle(color: ink, fontWeight: FontWeight.w600, fontSize: 12))),
        ])),
      );
}

String _profileRole(String value) => switch (value) {
      'president' => 'সভাপতি',
      'vicePresident' => 'সহ-সভাপতি',
      'generalSecretary' => 'সাধারণ সম্পাদক',
      'cashier' => 'ক্যাশিয়ার',
      'admin' => 'অ্যাডমিন',
      _ => 'সাধারণ সদস্য',
    };

String _profileDate(DateTime date) => '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';

class ApplicationsPage extends StatelessWidget {
  const ApplicationsPage({super.key, required this.foundationId});
  final String foundationId;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('সদস্য হওয়ার আবেদন')),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Store.foundation(foundationId).collection('applications').where('status', isEqualTo: 'pending').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('আবেদন লোড হয়নি: ${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return ListView(padding: const EdgeInsets.all(15), children: [
              const PremiumPageHeader(title: 'সদস্য আবেদন', subtitle: 'নতুন সদস্যের আবেদন যাচাই ও অনুমোদন', icon: Icons.person_add_alt_1_rounded),
              const SizedBox(height: 12),
              const AppCard(child: Padding(padding: EdgeInsets.symmetric(vertical: 22), child: Column(children: [Icon(Icons.inbox_outlined, color: brandGreen, size: 40), SizedBox(height: 8), Text('নতুন কোনো আবেদন নেই।', style: TextStyle(fontWeight: FontWeight.w700))]))),
            ]);
            return ListView(
              padding: const EdgeInsets.fromLTRB(15, 14, 15, 20),
              children: [
                const PremiumPageHeader(title: 'সদস্য আবেদন', subtitle: 'নতুন সদস্যের আবেদন যাচাই ও অনুমোদন', icon: Icons.person_add_alt_1_rounded),
                const SizedBox(height: 12),
                ...docs.map((doc) {
                  final d = doc.data();
                  return Padding(padding: const EdgeInsets.only(bottom: 10), child: AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [const CircleAvatar(backgroundColor: paleGreen, child: Icon(Icons.person_outline_rounded, color: brandGreen)), const SizedBox(width: 10), Expanded(child: Text((d['name'] ?? 'নতুন আবেদনকারী').toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: ink)))]),
                    const SizedBox(height: 9),
                    Text('মোবাইল: ${d['phone'] ?? '—'}'),
                    Text('ইমেইল: ${d['email'] ?? '—'}'),
                    Text('ঠিকানা: ${d['address'] ?? '—'}'),
                    if ((d['referralName'] ?? '').toString().isNotEmpty) Text('পরিচয়: ${d['referralName']}'),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: FilledButton(onPressed: () async { try { await Store.approveApplication(foundationId, doc.id); if (context.mounted) showMessage(context, 'আবেদন অনুমোদন হয়েছে।'); } catch (e) { if (context.mounted) showMessage(context, '$e'); } }, child: const Text('অনুমোদন'))),
                      const SizedBox(width: 8),
                      Expanded(child: OutlinedButton(onPressed: () async { try { await Store.declineApplication(foundationId, doc.id); if (context.mounted) showMessage(context, 'আবেদন বাতিল হয়েছে।'); } catch (e) { if (context.mounted) showMessage(context, '$e'); } }, child: const Text('বাতিল'))),
                    ]),
                  ])));
                }),
              ],
            );

          },
        ),
      );
}


class ProfileChangeRequestsCard extends StatelessWidget {
  const ProfileChangeRequestsCard({super.key, required this.foundationId, this.onlyMine = false});
  final String foundationId;
  final bool onlyMine;

  Future<void> _review(BuildContext context, QueryDocumentSnapshot<Map<String, dynamic>> request, bool approve) async {
    try {
      final foundationRef = Store.foundation(foundationId);
      final requestRef = request.reference;
      final targetUid = (request.data()['uid'] ?? '').toString();
      final memberRef = Store.member(foundationId, targetUid);
      await db.runTransaction((tx) async {
        final requestSnap = await tx.get(requestRef);
        final memberSnap = await tx.get(memberRef);
        if (!requestSnap.exists || !memberSnap.exists) throw StateError('আবেদন বা সদস্যের তথ্য পাওয়া যায়নি।');
        if (requestSnap.data()?['status'] != 'pending') throw StateError('এই আবেদনটি ইতিমধ্যে পর্যালোচনা করা হয়েছে।');
        final changes = Map<String, dynamic>.from(requestSnap.data()?['changes'] ?? {});
        if (approve) {
          tx.update(memberRef, {
            ...changes,
            'lastProfileChangeRequestId': request.id,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        tx.update(requestRef, {
          'status': approve ? 'approved' : 'rejected',
          'reviewedBy': auth.currentUser!.uid,
          'reviewedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.set(foundationRef.collection('auditLogs').doc(), {
          'action': approve ? 'profile_change_approved' : 'profile_change_rejected',
          'message': approve ? 'সদস্যের প্রোফাইল পরিবর্তনের আবেদন অনুমোদিত হয়েছে।' : 'সদস্যের প্রোফাইল পরিবর্তনের আবেদন প্রত্যাখ্যান করা হয়েছে।',
          'actorUid': auth.currentUser!.uid,
          'targetUid': targetUid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      if (context.mounted) showMessage(context, approve ? 'তথ্য পরিবর্তন অনুমোদন হয়েছে।' : 'আবেদন প্রত্যাখ্যান করা হয়েছে।');
    } catch (e) {
      if (context.mounted) showMessage(context, 'আবেদন পর্যালোচনা করা যায়নি: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ref = Store.foundation(foundationId).collection('profileChangeRequests');
    final stream = onlyMine
        ? ref.where('uid', isEqualTo: auth.currentUser!.uid).snapshots()
        : ref.where('status', isEqualTo: 'pending').snapshots();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const SizedBox.shrink();
        if (!snapshot.hasData) return const Center(child: LinearProgressIndicator(color: brandGreen));
        final docs = snapshot.data!.docs.where((doc) => onlyMine || doc.data()['status'] == 'pending').toList()
          ..sort((a, b) {
            final aa = a.data()['createdAt'];
            final bb = b.data()['createdAt'];
            final ad = aa is Timestamp ? aa.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
            final bd = bb is Timestamp ? bb.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
            return bd.compareTo(ad);
          });
        if (onlyMine && docs.isEmpty) return const SizedBox.shrink();
        return AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.manage_accounts_rounded, color: brandGreen),
              const SizedBox(width: 8),
              Expanded(child: Text(onlyMine ? 'আমার তথ্য পরিবর্তনের আবেদন' : 'প্রোফাইল পরিবর্তনের আবেদন', style: const TextStyle(fontWeight: FontWeight.w800, color: darkGreen))),
              if (docs.isNotEmpty) Text('${docs.length}টি অপেক্ষমাণ', style: const TextStyle(color: brandGreen, fontSize: 11, fontWeight: FontWeight.w800)),
            ]),
            if (docs.isEmpty)
              const Padding(padding: EdgeInsets.only(top: 10), child: Text('এখন কোনো অপেক্ষমাণ আবেদন নেই।', style: TextStyle(color: mutedText, fontSize: 12)))
            else ...docs.map((doc) {
              final data = doc.data();
              final changes = Map<String, dynamic>.from(data['changes'] ?? {});
              const labels = {'phone': 'মোবাইল', 'address': 'ঠিকানা', 'facebookLink': 'Facebook', 'messengerLink': 'Messenger', 'intro': 'পরিচিতি'};
              final status = (data['status'] ?? 'pending').toString();
              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(color: const Color(0xFFF7FAF8), borderRadius: BorderRadius.circular(14), border: Border.all(color: borderGreen)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text((data['displayName'] ?? data['uid'] ?? 'সদস্য').toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    ...changes.entries.map((entry) => Padding(padding: const EdgeInsets.only(bottom: 3), child: Text('${labels[entry.key] ?? entry.key}: ${entry.value}', style: const TextStyle(fontSize: 12, color: mutedText)))),
                    if (!onlyMine && status == 'pending') ...[
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(child: OutlinedButton(onPressed: () => _review(context, doc, false), child: const Text('প্রত্যাখ্যান'))),
                        const SizedBox(width: 8),
                        Expanded(child: FilledButton(onPressed: () => _review(context, doc, true), style: FilledButton.styleFrom(backgroundColor: brandGreen), child: const Text('অনুমোদন'))),
                      ]),
                    ] else ...[
                      const SizedBox(height: 4),
                      Text(status == 'approved' ? 'অনুমোদিত' : status == 'rejected' ? 'প্রত্যাখ্যাত' : 'অপেক্ষমাণ', style: const TextStyle(color: brandGreen, fontWeight: FontWeight.w700, fontSize: 11)),
                    ],
                  ]),
                ),
              );
            }),
          ]),
        );
      },
    );
  }
}
