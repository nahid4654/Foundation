import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const Color brandGreen = Color(0xFF078A49);
const Color darkGreen = Color(0xFF075A35);
const Color paleGreen = Color(0xFFE8F7EE);
const Color borderGreen = Color(0xFFDCE8E0);
const Color ink = Color(0xFF172B25);
const Color mutedText = Color(0xFF718078);
const Color pageBackground = Color(0xFFF4F8F5);
const String appName = 'আমাদের ফাউন্ডেশন';

final FirebaseFirestore db = FirebaseFirestore.instance;
final FirebaseAuth auth = FirebaseAuth.instance;

String money(num value) => '৳${value.toStringAsFixed(0)}';
String cleanId(String value) => value.trim().toUpperCase();
bool isValidFoundationId(String value) =>
    RegExp(r'^[A-Z]{3}-[0-9]{6}$').hasMatch(cleanId(value));

/// A member may carry one primary role and several additional roles in a
/// single foundation. Privileges still come from the primary role and the
/// President-assigned permission map, never from a label shown in the UI.
List<String> memberRoles(Map<String, dynamic> member) {
  final roles = <String>{};
  final primary = member['role'];
  if (primary is String && primary.isNotEmpty) roles.add(primary);
  final extras = member['additionalRoles'];
  if (extras is List) {
    for (final value in extras) {
      if (value is String && value.isNotEmpty) roles.add(value);
    }
  }
  return roles.toList(growable: false);
}

bool memberHasRole(Map<String, dynamic> member, String role) => memberRoles(member).contains(role);

bool isPresidentMember(Map<String, dynamic> member) => memberHasRole(member, 'president');
bool isCashierMember(Map<String, dynamic> member) => memberHasRole(member, 'cashier');
bool isAdminMember(Map<String, dynamic> member) => memberHasRole(member, 'admin');

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<T?> goTo<T extends Object?>(BuildContext context, Widget page) => Navigator.of(context).push<T>(
      MaterialPageRoute<T>(builder: (_) => page),
    );

class FoundationInfo {
  const FoundationInfo({
    required this.id,
    required this.name,
    required this.description,
    required this.address,
    required this.ownerUid,
    this.memberCount = 0,
    this.totalDeposits = 0,
    this.totalExpenses = 0,
    this.totalBalance = 0,
    this.settings = const {},
    this.createdAt,
  });

  final String id;
  final String name;
  final String description;
  final String address;
  final String ownerUid;
  final int memberCount;
  final num totalDeposits;
  final num totalExpenses;
  final num totalBalance;
  final Map<String, dynamic> settings;
  final DateTime? createdAt;

  factory FoundationInfo.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return FoundationInfo(
      id: doc.id,
      name: (d['name'] ?? '') as String,
      description: (d['description'] ?? '') as String,
      address: (d['address'] ?? '') as String,
      ownerUid: (d['ownerUid'] ?? '') as String,
      memberCount: (d['memberCount'] ?? 0) as int,
      totalDeposits: (d['totalDeposits'] ?? 0) as num,
      totalExpenses: (d['totalExpenses'] ?? 0) as num,
      totalBalance: (d['totalBalance'] ?? 0) as num,
      settings: Map<String, dynamic>.from(d['settings'] ?? {}),
      createdAt: d['createdAt'] is Timestamp ? (d['createdAt'] as Timestamp).toDate() : null,
    );
  }
}

class Store {
  static DocumentReference<Map<String, dynamic>> foundation(String id) =>
      db.collection('foundations').doc(cleanId(id));

  static DocumentReference<Map<String, dynamic>> member(String foundationId, String uid) =>
      foundation(foundationId).collection('members').doc(uid);

  static DocumentReference<Map<String, dynamic>> memberFinance(String foundationId, String uid) =>
      foundation(foundationId).collection('memberFinances').doc(uid);

  static DocumentReference<Map<String, dynamic>> userMembership(String uid, String foundationId) =>
      db.collection('users').doc(uid).collection('memberships').doc(cleanId(foundationId));

  static Future<void> ensureUserProfile(User user) async {
    final ref = db.collection('users').doc(user.uid);
    final existing = await ref.get();
    final data = <String, dynamic>{
      'uid': user.uid,
      'displayName': user.displayName ?? user.email?.split('@').first ?? 'ব্যবহারকারী',
      'email': user.email ?? '',
      'photoUrl': user.photoURL,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (!existing.exists) data['createdAt'] = FieldValue.serverTimestamp();
    await ref.set(data, SetOptions(merge: true));
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> memberships(String uid) =>
      db.collection('users').doc(uid).collection('memberships').snapshots();

  static Future<FoundationInfo?> findFoundation(String value) async {
    final normalized = cleanId(value);
    if (isValidFoundationId(normalized)) {
      final snapshot = await foundation(normalized).get();
      if (!snapshot.exists) return null;
      return FoundationInfo.fromDoc(snapshot);
    }
    final byName = await db.collection('foundations')
        .where('nameLower', isEqualTo: value.trim().toLowerCase())
        .limit(1)
        .get();
    if (byName.docs.isEmpty) return null;
    return FoundationInfo.fromDoc(byName.docs.first);
  }

  static Future<void> createFoundation({
    required String id,
    required String name,
    required String description,
    required String address,
    required User creator,
  }) async {
    final normalized = cleanId(id);
    if (!isValidFoundationId(normalized)) {
      throw const FormatException('Foundation ID: তিনটি ইংরেজি অক্ষর-ছয়টি সংখ্যা (ABC-123456)।');
    }
    final fRef = foundation(normalized);
    final mRef = member(normalized, creator.uid);
    final dRef = fRef.collection('memberDirectory').doc(creator.uid);
    final uRef = userMembership(creator.uid, normalized);

    await db.runTransaction((tx) async {
      final existing = await tx.get(fRef);
      if (existing.exists) throw StateError('এই Foundation ID আগে থেকেই ব্যবহৃত হয়েছে।');
      tx.set(fRef, {
        'name': name.trim(),
        'nameLower': name.trim().toLowerCase(),
        'description': description.trim(),
        'address': address.trim(),
        'ownerUid': creator.uid,
        'memberCount': 1,
        'totalDeposits': 0,
        'totalExpenses': 0,
        'totalBalance': 0,
        'settings': {
          'groupChatEnabled': false,
          'notificationsEnabled': true,
          'pollsEnabled': true,
          'applicationsEnabled': true,
        },
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final person = {
        'uid': creator.uid,
        'displayName': creator.displayName ?? creator.email?.split('@').first ?? 'সভাপতি',
        'email': creator.email ?? '',
        'phone': '',
        'address': '',
        'facebookLink': '',
        'messengerLink': '',
        'referralName': '',
        'intro': '',
        'role': 'president',
        'additionalRoles': <String>[],
        'status': 'active',
        'depositedTotal': 0,
        'permissions': {'manageMembers': true, 'manageFinance': true, 'manageNotices': true},
        'joinedAt': FieldValue.serverTimestamp(),
      };
      tx.set(mRef, person);
      tx.set(memberFinance(normalized, creator.uid), {
        'uid': creator.uid,
        'depositedTotal': 0,
        'status': 'active',
      });
      tx.set(dRef, {
        'uid': creator.uid,
        'displayName': person['displayName'],
        'role': 'president',
        'additionalRoles': <String>[],
        'status': 'active',
      });
      tx.set(uRef, {
        'foundationId': normalized,
        'foundationName': name.trim(),
        'role': 'president',
        'additionalRoles': <String>[],
        'status': 'active',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    await addAudit(normalized, 'foundation_created', 'ফাউন্ডেশন তৈরি করা হয়েছে।');
  }

  static Future<String> submitApplication({
    required String foundationId,
    required User applicant,
    required Map<String, dynamic> form,
  }) async {
    final fRef = foundation(foundationId);
    final memberRef = member(foundationId, applicant.uid);
    final applicationRef = fRef.collection('applications').doc(applicant.uid);

    // A transaction prevents two devices from submitting a duplicate request
    // at the same time and gives clear results for old membership states.
    return db.runTransaction<String>((tx) async {
      final foundationSnapshot = await tx.get(fRef);
      if (!foundationSnapshot.exists) throw StateError('ফাউন্ডেশন পাওয়া যায়নি।');
      final settings = Map<String, dynamic>.from(foundationSnapshot.data()?['settings'] ?? {});
      if (settings['applicationsEnabled'] == false) {
        throw StateError('এই ফাউন্ডেশনে আপাতত নতুন আবেদন বন্ধ।');
      }

      final memberSnapshot = await tx.get(memberRef);
      if (memberSnapshot.exists) {
        final status = (memberSnapshot.data()?['status'] ?? '').toString();
        if (status == 'active') return 'already_member';
        if (status == 'pending_payment') return 'pending_payment';
        if (status == 'suspended') return 'suspended';
        if (status == 'removed') return 'removed';
        return 'membership_exists';
      }

      final oldApplication = await tx.get(applicationRef);
      if (oldApplication.exists) {
        final status = (oldApplication.data()?['status'] ?? '').toString();
        if (status == 'pending') return 'already_pending';
        if (status == 'approved') return 'already_reviewed';
        if (status != 'declined') return 'already_reviewed';
      }

      final applicationData = <String, dynamic>{
        ...form,
        'uid': applicant.uid,
        'email': applicant.email ?? form['email'] ?? '',
        'photoUrl': applicant.photoURL ?? '',
        'status': 'pending',
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (oldApplication.exists) {
        tx.update(applicationRef, applicationData);
      } else {
        applicationData['createdAt'] = FieldValue.serverTimestamp();
        tx.set(applicationRef, applicationData);
      }
      return 'submitted';
    });
  }

  static Future<void> approveApplication(String foundationId, String applicantUid) async {
    final fRef = foundation(foundationId);
    final aRef = fRef.collection('applications').doc(applicantUid);
    final mRef = member(foundationId, applicantUid);
    final dRef = fRef.collection('memberDirectory').doc(applicantUid);
    final uRef = userMembership(applicantUid, foundationId);
    await db.runTransaction((tx) async {
      final a = await tx.get(aRef);
      final f = await tx.get(fRef);
      if (!a.exists || a.data()?['status'] != 'pending') {
        throw StateError('এই আবেদনটি আর অপেক্ষমাণ নয়।');
      }
      if (!f.exists) throw StateError('ফাউন্ডেশন পাওয়া যায়নি।');
      final application = a.data()!;
      final displayName = (application['name'] ?? 'নতুন সদস্য').toString();
      tx.set(mRef, {
        ...application,
        'displayName': displayName,
        'role': 'member',
        'additionalRoles': <String>[],
        'status': 'pending_payment',
        'depositedTotal': 0,
        'permissions': <String, bool>{},
        'joinedAt': FieldValue.serverTimestamp(),
      });
      tx.set(memberFinance(foundationId, applicantUid), {
        'uid': applicantUid,
        'depositedTotal': 0,
        'status': 'pending_payment',
      });
      tx.set(dRef, {'uid': applicantUid, 'displayName': displayName, 'role': 'member', 'additionalRoles': <String>[], 'status': 'pending_payment'});
      tx.set(uRef, {
        'foundationId': foundationId,
        'foundationName': f.data()?['name'] ?? '',
        'role': 'member',
        'additionalRoles': <String>[],
        'status': 'pending_payment',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.update(aRef, {
        'status': 'approved',
        'approvedBy': auth.currentUser?.uid,
        'approvedAt': FieldValue.serverTimestamp(),
      });
      tx.update(fRef, {
        'memberCount': FieldValue.increment(1),
        'lastMemberChangeUid': applicantUid,
        'lastMemberChangeType': 'application_approved',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    await addAudit(foundationId, 'application_approved', 'সদস্যের আবেদন অনুমোদন করা হয়েছে।', targetUid: applicantUid);
  }

  static Future<int> migrateMemberFinanceSummaries(String foundationId) async {
    final foundationRef = foundation(foundationId);
    final memberSnapshot = await foundationRef.collection('members').get();
    final existingFinanceSnapshot = await foundationRef.collection('memberFinances').get();
    final existingFinanceIds = existingFinanceSnapshot.docs.map((doc) => doc.id).toSet();
    var batch = db.batch();
    var pendingWrites = 0;
    var migrated = 0;

    Future<void> commitIfNeeded({bool force = false}) async {
      if (pendingWrites > 0 && (force || pendingWrites >= 400)) {
        await batch.commit();
        batch = db.batch();
        pendingWrites = 0;
      }
    }

    for (final memberDoc in memberSnapshot.docs) {
      if (existingFinanceIds.contains(memberDoc.id)) continue;
      final financeRef = memberFinance(foundationId, memberDoc.id);
      final memberData = memberDoc.data();
      final total = memberData['depositedTotal'] ?? 0;
      final status = memberData['status'] ?? 'active';
      if (total is! num || status is! String) continue;
      batch.set(financeRef, {
        'uid': memberDoc.id,
        'depositedTotal': total,
        'status': status,
        'migratedAt': FieldValue.serverTimestamp(),
      });
      pendingWrites++;
      migrated++;
      await commitIfNeeded();
    }
    await commitIfNeeded(force: true);
    if (migrated > 0) {
      await addAudit(foundationId, 'member_finance_migrated', '$migrated জন সদস্যের ব্যক্তিগত আর্থিক সারাংশ প্রস্তুত করা হয়েছে।');
    }
    return migrated;
  }

  static Future<void> declineApplication(String foundationId, String applicantUid) async {
    await foundation(foundationId).collection('applications').doc(applicantUid).update({
      'status': 'declined',
      'reviewedBy': auth.currentUser?.uid,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
    await addAudit(foundationId, 'application_declined', 'সদস্যের আবেদন বাতিল করা হয়েছে।', targetUid: applicantUid);
  }

  static Future<Map<String, dynamic>?> membershipData(String foundationId, String uid) async {
    final s = await member(foundationId, uid).get();
    return s.data();
  }

  static Future<bool> can(String foundationId, String uid, String permission) async {
    final data = await membershipData(foundationId, uid);
    // Elevated permissions are available only after full membership activation.
    if (data == null || data['status'] != 'active') return false;
    if (memberHasRole(data, 'president')) return true;
    if (permission == 'manageFinance' && memberHasRole(data, 'cashier')) return true;
    final permissions = Map<String, dynamic>.from(data['permissions'] ?? {});
    return permissions[permission] == true;
  }

  static Future<void> addAudit(String foundationId, String action, String message, {String? targetUid}) async {
    await foundation(foundationId).collection('auditLogs').add({
      'action': action,
      'message': message,
      'actorUid': auth.currentUser?.uid,
      'targetUid': targetUid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = 16});
  final Widget child;
  final double padding;
  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        color: Colors.white,
        margin: EdgeInsets.zero,
        shadowColor: darkGreen.withOpacity(.07),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE2ECE5)),
        ),
        child: Padding(padding: EdgeInsets.all(padding), child: child),
      );
}

class PremiumPageHeader extends StatelessWidget {
  const PremiumPageHeader({super.key, required this.title, this.subtitle, this.icon = Icons.volunteer_activism_rounded, this.trailing});
  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(17, 15, 17, 16),
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0AA34F), darkGreen]),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        child: Row(children: [
          Container(width: 43, height: 43, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: Icon(icon, color: brandGreen, size: 25)),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            if (subtitle != null) Text(subtitle!, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ])),
          if (trailing != null) trailing!,
        ]),
      );
}

class ProjectArtwork extends StatelessWidget {
  const ProjectArtwork({super.key, required this.title, this.category, this.height = 132, this.borderRadius = 16});
  final String title;
  final String? category;
  final double height;
  final double borderRadius;

  String get _assetPath {
    final key = (category ?? '').toLowerCase();
    final value = '$key $title'.toLowerCase();
    if (value.contains('health') || value.contains('medical') || value.contains('চিকিৎসা') || value.contains('স্বাস্থ্য') || value.contains('মেডিকেল')) {
      return 'assets/images/healthcare.jpg';
    }
    if (value.contains('relief') || value.contains('flood') || value.contains('ত্রাণ') || value.contains('বন্যা') || value.contains('খাদ্য')) {
      return 'assets/images/relief.jpg';
    }
    if (value.contains('winter') || value.contains('শীত') || value.contains('কম্বল')) {
      return 'assets/images/winter.jpg';
    }
    return 'assets/images/education.jpg';
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Image.asset(
            _assetPath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: paleGreen,
              alignment: Alignment.center,
              child: const Icon(Icons.volunteer_activism_rounded, color: brandGreen, size: 42),
            ),
          ),
        ),
      );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.text, required this.onPressed, this.icon});
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon ?? Icons.arrow_forward_rounded),
          label: Text(text),
          style: FilledButton.styleFrom(
            backgroundColor: brandGreen,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Row(children: [Container(width: 4, height: 18, decoration: BoxDecoration(color: brandGreen, borderRadius: BorderRadius.circular(4))), const SizedBox(width: 8), Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: ink)))])),
          if (trailing != null) trailing!,
        ],
      );
}

InputDecoration appInput(String label, {String? hint, Widget? prefixIcon, Widget? suffixIcon}) => InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFDDE8E1))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFDDE8E1))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: brandGreen, width: 1.5)),
    );
