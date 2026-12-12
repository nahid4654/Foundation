import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core.dart';
import 'members_roles.dart';

class AdminSettingsPage extends StatelessWidget {
  const AdminSettingsPage({super.key, required this.foundation, required this.role});
  final FoundationInfo foundation;
  final String role;

  @override
  Widget build(BuildContext context) {
    if (role != 'president') return Scaffold(appBar: AppBar(title: const Text('অ্যাডমিন সেটিংস')), body: const Center(child: Text('এই পেজটি শুধু সভাপতি ব্যবহার করতে পারবেন।')));
    return Scaffold(appBar: AppBar(title: const Text('অ্যাডমিন সেটিংস')), body: ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 20), children: [
      const PremiumPageHeader(title: 'সভাপতির নিয়ন্ত্রণ', subtitle: 'ফাউন্ডেশনের সুবিধা ও প্রশাসনিক অনুমতি', icon: Icons.admin_panel_settings_rounded),
      const SizedBox(height: 12),
      AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('ফাউন্ডেশনের ফিচার নিয়ন্ত্রণ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(stream: Store.foundation(foundation.id).snapshots(), builder: (context, snapshot) {
          if (!snapshot.hasData) return const LinearProgressIndicator();
          final settings = Map<String, dynamic>.from(snapshot.data!.data()?['settings'] ?? {});
          return Column(children: [
            _setting(context, foundation.id, settings, 'groupChatEnabled', 'গ্রুপ চ্যাট চালু রাখুন'),
            _setting(context, foundation.id, settings, 'notificationsEnabled', 'নোটিফিকেশন চালু রাখুন'),
            _setting(context, foundation.id, settings, 'pollsEnabled', 'ভোট চালু রাখুন'),
            _setting(context, foundation.id, settings, 'applicationsEnabled', 'নতুন সদস্যের আবেদন গ্রহণ করুন'),
            _setting(context, foundation.id, settings, 'paused', 'ফাউন্ডেশন সাময়িকভাবে বিরতি দিন'),
          ]);
        }),
      ])),
      const SizedBox(height: 12),
      AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('পদ ও প্রশাসনিক অনুমতি', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('সভাপতি সদস্যদের পদ নির্ধারণ এবং নির্দিষ্ট প্রশাসনিক কাজের অনুমতি দিতে পারবেন।'),
        const SizedBox(height: 12),
        PrimaryButton(text: 'সদস্যের পদ ও অনুমতি পরিচালনা', icon: Icons.admin_panel_settings, onPressed: () => goTo(context, RoleManagementPage(foundationId: foundation.id))),
        const SizedBox(height: 12),
        ProfileChangeRequestsCard(foundationId: foundation.id),
        const SizedBox(height: 9),
        OutlinedButton.icon(onPressed: () => goTo(context, MembershipRequestsPage(foundationId: foundation.id)), icon: const Icon(Icons.person_remove_alt_1_rounded), label: const Text('সদস্যপদ ছাড়ার আবেদন পর্যালোচনা'), style: OutlinedButton.styleFrom(foregroundColor: brandGreen, minimumSize: const Size.fromHeight(48))),
      ])),
      const SizedBox(height: 12),
      SuccessorNominationCard(foundationId: foundation.id),
      const SizedBox(height: 12),
      LegacyFinanceMigrationCard(foundationId: foundation.id),
      const SizedBox(height: 12),
      AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Foundation ID', style: TextStyle(fontWeight: FontWeight.bold)),
        SelectableText(foundation.id, style: const TextStyle(fontSize: 22, color: brandGreen, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('এই ID ইউনিক। পরিবর্তনের আগে সব শেয়ার করা QR Code ও আমন্ত্রণ লিংকের প্রভাব বিবেচনা করতে হবে। এই সংস্করণে ID পরিবর্তন বন্ধ রাখা হয়েছে।'),
      ])),
    ]));
  }

  Widget _setting(BuildContext context, String foundationId, Map<String, dynamic> settings, String key, String label) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        activeColor: brandGreen,
        title: Text(label),
        value: settings[key] == true,
        onChanged: (value) async {
          try {
            await Store.foundation(foundationId).update({'settings.$key': value, 'updatedAt': FieldValue.serverTimestamp()});
            await Store.addAudit(foundationId, 'feature_toggled', '$label: ${value ? 'চালু' : 'বন্ধ'}');
          } catch (e) { if (context.mounted) showMessage(context, 'পরিবর্তন করা যায়নি: $e'); }
        },
      );
}


class LegacyFinanceMigrationCard extends StatefulWidget {
  const LegacyFinanceMigrationCard({super.key, required this.foundationId});
  final String foundationId;

  @override
  State<LegacyFinanceMigrationCard> createState() => _LegacyFinanceMigrationCardState();
}

class _LegacyFinanceMigrationCardState extends State<LegacyFinanceMigrationCard> {
  bool _running = false;
  int? _migratedCount;

  Future<void> _migrate() async {
    setState(() => _running = true);
    try {
      final count = await Store.migrateMemberFinanceSummaries(widget.foundationId);
      if (mounted) {
        setState(() => _migratedCount = count);
        showMessage(context, count == 0 ? 'সব সদস্যের আর্থিক সারাংশ আগে থেকেই প্রস্তুত আছে।' : '$count জন সদস্যের আর্থিক সারাংশ প্রস্তুত হয়েছে।');
      }
    } catch (e) {
      if (mounted) showMessage(context, 'পুরোনো হিসাব প্রস্তুত করা যায়নি: $e');
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [Icon(Icons.shield_moon_outlined, color: brandGreen), SizedBox(width: 8), Expanded(child: Text('পুরোনো সদস্যের আর্থিক তথ্য প্রস্তুত', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)))]),
          const SizedBox(height: 7),
          const Text('আগের ডেটাবেসে ব্যক্তিগত প্রোফাইল থেকে আর্থিক সারাংশ আলাদা করার জন্য এই কাজটি একবার চালান। এতে জমার ইতিহাস বা মোট টাকা পরিবর্তন হবে না।', style: TextStyle(color: mutedText, height: 1.45)),
          if (_migratedCount != null) ...[
            const SizedBox(height: 8),
            Text('সর্বশেষ চালানো ফলাফল: $_migratedCount জন সদস্য।', style: const TextStyle(color: brandGreen, fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 12),
          PrimaryButton(text: _running ? 'প্রস্তুত করা হচ্ছে…' : 'পুরোনো হিসাব প্রস্তুত করুন', icon: Icons.sync_rounded, onPressed: _running ? null : _migrate),
        ]),
      );
}

class SuccessorNominationCard extends StatefulWidget {
  const SuccessorNominationCard({super.key, required this.foundationId});
  final String foundationId;

  @override
  State<SuccessorNominationCard> createState() => _SuccessorNominationCardState();
}

class _SuccessorNominationCardState extends State<SuccessorNominationCard> {
  String? _selectedUid;
  bool _saving = false;

  Future<void> _save(List<QueryDocumentSnapshot<Map<String, dynamic>>> members) async {
    final uid = _selectedUid;
    if (uid == null) {
      showMessage(context, 'উত্তরসূরি হিসেবে একজন সক্রিয় সদস্য নির্বাচন করুন।');
      return;
    }
    final selected = members.where((member) => member.id == uid).toList();
    if (selected.isEmpty) {
      showMessage(context, 'নির্বাচিত সদস্যের তথ্য পাওয়া যায়নি।');
      return;
    }
    setState(() => _saving = true);
    try {
      final name = (selected.first.data()['displayName'] ?? 'সদস্য').toString();
      await Store.foundation(widget.foundationId).update({
        'settings.nominatedSuccessorUid': uid,
        'settings.nominatedSuccessorName': name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await Store.addAudit(widget.foundationId, 'successor_nominated', 'সভাপতির উত্তরসূরি হিসেবে $name-কে মনোনীত করা হয়েছে।', targetUid: uid);
      if (mounted) showMessage(context, 'উত্তরসূরি মনোনয়ন সংরক্ষণ হয়েছে।');
    } catch (e) {
      if (mounted) showMessage(context, 'মনোনয়ন সংরক্ষণ করা যায়নি: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: Store.foundation(widget.foundationId).snapshots(),
        builder: (context, foundationSnapshot) {
          final settings = Map<String, dynamic>.from(foundationSnapshot.data?.data()?['settings'] ?? {});
          final currentUid = settings['nominatedSuccessorUid']?.toString();
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: Store.foundation(widget.foundationId).collection('memberDirectory').where('status', isEqualTo: 'active').snapshots(),
            builder: (context, memberSnapshot) {
              if (foundationSnapshot.hasError || memberSnapshot.hasError) {
                return const AppCard(child: Text('উত্তরসূরি তালিকা লোড করা যায়নি।'));
              }
              if (!foundationSnapshot.hasData || !memberSnapshot.hasData) {
                return const AppCard(child: LinearProgressIndicator(color: brandGreen));
              }
              final candidates = memberSnapshot.data!.docs.where((doc) => doc.data()['role'] != 'president').toList();
              if (_selectedUid == null && currentUid != null && candidates.any((doc) => doc.id == currentUid)) {
                _selectedUid = currentUid;
              }
              final currentName = settings['nominatedSuccessorName']?.toString();
              return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('সভাপতির উত্তরসূরি মনোনয়ন', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: darkGreen)),
                const SizedBox(height: 6),
                const Text('সভাপতি একজন সক্রিয় সদস্যকে উত্তরসূরি হিসেবে মনোনীত করতে পারবেন। প্রকৃত দায়িত্ব হস্তান্তরের আগে আলাদা পরিচয় ও নিরাপত্তা যাচাই প্রয়োজন।', style: TextStyle(fontSize: 12, color: mutedText, height: 1.45)),
                if (currentName != null && currentName.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('বর্তমান মনোনীত ব্যক্তি: $currentName', style: const TextStyle(color: brandGreen, fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: candidates.any((doc) => doc.id == _selectedUid) ? _selectedUid : null,
                  isExpanded: true,
                  decoration: appInput('সক্রিয় সদস্য নির্বাচন করুন'),
                  items: candidates.map((doc) => DropdownMenuItem(value: doc.id, child: Text((doc.data()['displayName'] ?? doc.id).toString(), overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: _saving ? null : (value) => setState(() => _selectedUid = value),
                ),
                const SizedBox(height: 12),
                PrimaryButton(text: 'মনোনয়ন সংরক্ষণ করুন', icon: Icons.verified_user_rounded, onPressed: _saving ? null : () => _save(candidates)),
              ]));
            },
          );
        },
      );
}

class RoleManagementPage extends StatefulWidget {
  const RoleManagementPage({super.key, required this.foundationId});
  final String foundationId;
  @override
  State<RoleManagementPage> createState() => _RoleManagementPageState();
}

class _RoleManagementPageState extends State<RoleManagementPage> {
  String? _uid;
  String _role = 'member';
  final Set<String> _additionalRoles = <String>{};
  bool _manageMembers = false;
  bool _manageNotices = false;
  bool _manageFinance = false;
  bool _viewAuditLogs = false;
  bool _busy = false;

  Future<void> _save(List<QueryDocumentSnapshot<Map<String, dynamic>>> members) async {
    if (_uid == null) { showMessage(context, 'একজন সদস্য নির্বাচন করুন।'); return; }
    if (_role == 'president') { showMessage(context, 'সভাপতি পরিবর্তনের জন্য আলাদা যাচাই প্রয়োজন; এখানে পরিবর্তন করা যাবে না।'); return; }
    setState(() => _busy = true);
    try {
      final f = Store.foundation(widget.foundationId);
      final additionalRoles = _additionalRoles.where((r) => r != _role && r != 'president').toList();
      final permissions = {
        'manageMembers': _manageMembers,
        'manageNotices': _manageNotices,
        'manageFinance': _manageFinance,
        'viewAuditLogs': _viewAuditLogs,
      };
      await db.runTransaction((tx) async {
        tx.update(f.collection('members').doc(_uid), {'role': _role, 'additionalRoles': additionalRoles, 'permissions': permissions, 'updatedAt': FieldValue.serverTimestamp()});
        tx.update(f.collection('memberDirectory').doc(_uid), {'role': _role, 'additionalRoles': additionalRoles});
        tx.update(Store.userMembership(_uid!, widget.foundationId), {'role': _role, 'additionalRoles': additionalRoles, 'updatedAt': FieldValue.serverTimestamp()});
        tx.set(f.collection('auditLogs').doc(), {'action': 'role_changed', 'message': 'সদস্যের পদ ও অনুমতি পরিবর্তন করা হয়েছে।', 'actorUid': auth.currentUser?.uid, 'targetUid': _uid, 'createdAt': FieldValue.serverTimestamp()});
      });
      if (mounted) showMessage(context, 'পদ ও অনুমতি সংরক্ষণ হয়েছে।');
    } catch (e) { if (mounted) showMessage(context, 'পরিবর্তন করা যায়নি: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('পদ ও অনুমতি পরিচালনা')), body: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
        future: Store.foundation(widget.foundationId).collection('memberDirectory').where('status', isEqualTo: 'active').get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
          final members = snapshot.data!.docs.where((m) => m.id != auth.currentUser?.uid).toList();
          return ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 22), children: [
            const PremiumPageHeader(title: 'পদ ও অনুমতি', subtitle: 'সদস্য অনুযায়ী দায়িত্ব নির্ধারণ করুন', icon: Icons.admin_panel_settings_rounded),
            const SizedBox(height: 13),
            AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('সদস্য ও পদ নির্বাচন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: darkGreen)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _uid,
                decoration: appInput('সদস্য নির্বাচন করুন'),
                items: members.map((m) => DropdownMenuItem(value: m.id, child: Text((m.data()['displayName'] ?? m.id).toString()))).toList(),
                onChanged: (v) => setState(() {
                  _uid = v;
                  final matches = members.where((m) => m.id == v);
                  final selected = matches.isEmpty ? <String, dynamic>{} : matches.first.data();
                  _role = (selected['role'] ?? 'member').toString();
                  _additionalRoles
                    ..clear()
                    ..addAll(List<String>.from(selected['additionalRoles'] ?? const <String>[]));
                  final p = Map<String, dynamic>.from(selected['permissions'] ?? {});
                  _manageMembers = p['manageMembers'] == true;
                  _manageNotices = p['manageNotices'] == true;
                  _manageFinance = p['manageFinance'] == true;
                  _viewAuditLogs = p['viewAuditLogs'] == true;
                }),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(value: _role, decoration: appInput('পদ নির্বাচন করুন'), items: const [
              DropdownMenuItem(value: 'member', child: Text('সাধারণ সদস্য')),
              DropdownMenuItem(value: 'vicePresident', child: Text('সহ-সভাপতি')),
              DropdownMenuItem(value: 'generalSecretary', child: Text('সাধারণ সম্পাদক')),
              DropdownMenuItem(value: 'cashier', child: Text('ক্যাশিয়ার')),
              DropdownMenuItem(value: 'assistantCashier', child: Text('সহকারী ক্যাশিয়ার')),
              DropdownMenuItem(value: 'admin', child: Text('অ্যাডমিন')),
              ], onChanged: (v) => setState(() => _role = v ?? 'member')),
            ])),
            const SizedBox(height: 12),
            AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('অতিরিক্ত দায়িত্ব', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: darkGreen)),
              const SizedBox(height: 4),
              const Text('একজন সদস্য একই ফাউন্ডেশনে একাধিক দায়িত্বে থাকতে পারেন। সভাপতি এখানে অতিরিক্ত পদ নির্ধারণ করবেন।', style: TextStyle(fontSize: 12, color: mutedText)),
              ...const <MapEntry<String, String>>[
                MapEntry('vicePresident', 'সহ-সভাপতি'),
                MapEntry('generalSecretary', 'সাধারণ সম্পাদক'),
                MapEntry('cashier', 'ক্যাশিয়ার'),
                MapEntry('assistantCashier', 'সহকারী কোষাধ্যক্ষ'),
                MapEntry('admin', 'অ্যাডমিন'),
              ].map((entry) => CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _role == entry.key || _additionalRoles.contains(entry.key),
                onChanged: _role == entry.key ? null : (value) => setState(() {
                  if (value == true) { _additionalRoles.add(entry.key); } else { _additionalRoles.remove(entry.key); }
                }),
                title: Text(entry.value),
                subtitle: entry.key == 'admin' ? const Text('অ্যাডমিন প্যানেলে প্রবেশের জন্য অনুমতি নির্ধারণ করুন।') : null,
              )),
            ])),
            const SizedBox(height: 12),
            AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('প্রশাসনিক অনুমতি', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: darkGreen)),
              const SizedBox(height: 5),
              CheckboxListTile(contentPadding: EdgeInsets.zero, value: _manageMembers, onChanged: (v) => setState(() => _manageMembers = v ?? false), title: const Text('সদস্য আবেদন পর্যালোচনা')),
              CheckboxListTile(contentPadding: EdgeInsets.zero, value: _manageNotices, onChanged: (v) => setState(() => _manageNotices = v ?? false), title: const Text('নোটিশ প্রকাশ')),
              CheckboxListTile(contentPadding: EdgeInsets.zero, value: _manageFinance, onChanged: (v) => setState(() => _manageFinance = v ?? false), title: const Text('আর্থিক হিসাব যুক্ত ও সম্পাদনা')),
              CheckboxListTile(contentPadding: EdgeInsets.zero, value: _viewAuditLogs, onChanged: (v) => setState(() => _viewAuditLogs = v ?? false), title: const Text('কার্যক্রমের ইতিহাস দেখা')),
            ])),
            const SizedBox(height: 16),
            PrimaryButton(text: 'পরিবর্তন সংরক্ষণ করুন', icon: Icons.save_rounded, onPressed: _busy ? null : () => _save(members)),
          ]);
        },
      ));
}

bool _pollHasEnded(Map<String, dynamic> poll) {
  if (poll['status'] == 'closed') return true;
  final deadline = poll['endAt'];
  return deadline is Timestamp && !deadline.toDate().isAfter(DateTime.now());
}

class PollsPage extends StatelessWidget {
  const PollsPage({super.key, required this.foundationId, required this.role});
  final String foundationId;
  final String role;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('ভোট ও গুরুত্বপূর্ণ সিদ্ধান্ত')),
        floatingActionButton: role == 'president' ? FloatingActionButton.extended(onPressed: () => goTo(context, CreatePollPage(foundationId: foundationId)), backgroundColor: brandGreen, foregroundColor: Colors.white, icon: const Icon(Icons.add), label: const Text('নতুন ভোট')) : null,
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Store.foundation(foundationId).collection('polls').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('ভোটের তথ্য লোড হয়নি: ${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return ListView(padding: const EdgeInsets.all(15), children: [
              const PremiumPageHeader(title: 'ভোট ও সিদ্ধান্ত', subtitle: 'গুরুত্বপূর্ণ বিষয়ে সদস্যদের মতামত', icon: Icons.how_to_vote_rounded),
              const SizedBox(height: 12),
              const AppCard(child: Padding(padding: EdgeInsets.symmetric(vertical: 22), child: Column(children: [Icon(Icons.how_to_vote_outlined, color: brandGreen, size: 40), SizedBox(height: 8), Text('এখনো কোনো ভোট তৈরি হয়নি।', style: TextStyle(fontWeight: FontWeight.w700))]))),
            ]);
            return ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 20), children: [
              const PremiumPageHeader(title: 'ভোট ও সিদ্ধান্ত', subtitle: 'গুরুত্বপূর্ণ বিষয়ে সদস্যদের মতামত', icon: Icons.how_to_vote_rounded),
              const SizedBox(height: 12),
              ...docs.map((doc) {
                final d = doc.data();
                return Padding(padding: const EdgeInsets.only(bottom: 8), child: AppCard(child: ListTile(
                  leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: paleGreen, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.how_to_vote_rounded, color: brandGreen)),
                  title: Text((d['question'] ?? 'ভোট').toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(_pollHasEnded(d) ? 'ভোট শেষ' : 'ভোট চলছে'),
                  trailing: const Icon(Icons.chevron_right, color: brandGreen),
                  onTap: () => goTo(context, PollDetailsPage(foundationId: foundationId, pollId: doc.id, poll: d, isPresident: role == 'president')),
                )));
              }),
            ]);
          },
        ),
      );
}

class CreatePollPage extends StatefulWidget {
  const CreatePollPage({super.key, required this.foundationId});
  final String foundationId;
  @override
  State<CreatePollPage> createState() => _CreatePollPageState();
}

class _CreatePollPageState extends State<CreatePollPage> {
  final _question = TextEditingController();
  final _options = [TextEditingController(), TextEditingController()];
  bool _secretVote = false;
  bool _busy = false;
  late DateTime _deadline = DateTime.now().add(const Duration(days: 7));

  String _deadlineLabel() {
    final date = '${_deadline.day.toString().padLeft(2, '0')}-${_deadline.month.toString().padLeft(2, '0')}-${_deadline.year}';
    final hour = _deadline.hour.toString().padLeft(2, '0');
    final minute = _deadline.minute.toString().padLeft(2, '0');
    return '$date  $hour:$minute';
  }

  Future<void> _pickDeadline() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'ভোটের শেষ তারিখ',
      cancelText: 'বাতিল',
      confirmText: 'পরবর্তী',
    );
    if (selectedDate == null || !mounted) return;
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline),
      helpText: 'ভোটের শেষ সময়',
      cancelText: 'বাতিল',
      confirmText: 'নির্বাচন',
    );
    if (selectedTime == null || !mounted) return;
    final value = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, selectedTime.hour, selectedTime.minute);
    if (!value.isAfter(DateTime.now())) {
      showMessage(context, 'ভোটের শেষ সময় ভবিষ্যতের হতে হবে।');
      return;
    }
    setState(() => _deadline = value);
  }
  @override
  void dispose() { _question.dispose(); for (final c in _options) { c.dispose(); } super.dispose(); }

  Future<void> _save() async {
    final options = _options.map((c) => c.text.trim()).where((v) => v.isNotEmpty).toList();
    if (_question.text.trim().isEmpty || options.length < 2) { showMessage(context, 'প্রশ্ন এবং কমপক্ষে দুটি বিকল্প লিখুন।'); return; }
    if (!_deadline.isAfter(DateTime.now())) { showMessage(context, 'ভোটের শেষ সময় ভবিষ্যতের হতে হবে।'); return; }
    setState(() => _busy = true);
    try {
      await Store.foundation(widget.foundationId).collection('polls').add({
        'question': _question.text.trim(),
        'options': options,
        'status': 'open',
        'secret': _secretVote,
        'endAt': Timestamp.fromDate(_deadline),
        'resultsPublished': false,
        'createdBy': auth.currentUser?.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await Store.addAudit(widget.foundationId, 'poll_created', 'নতুন ভোট তৈরি করা হয়েছে।');
      if (mounted) { showMessage(context, 'ভোট তৈরি হয়েছে।'); Navigator.pop(context); }
    } catch (e) { if (mounted) showMessage(context, 'ভোট তৈরি করা যায়নি: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('নতুন ভোট তৈরি করুন')), body: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 20), children: [
        const PremiumPageHeader(title: 'নতুন ভোট তৈরি করুন', subtitle: 'সদস্যদের মতামত নেওয়ার জন্য প্রশ্ন লিখুন', icon: Icons.how_to_vote_rounded),
        const SizedBox(height: 14),
        TextField(controller: _question, decoration: appInput('ভোটের প্রশ্ন')),
        const SizedBox(height: 12),
        ...List.generate(_options.length, (i) => Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: _options[i], decoration: appInput('বিকল্প ${i + 1}')))),
        TextButton.icon(onPressed: () { if (_options.length < 5) setState(() => _options.add(TextEditingController())); }, icon: const Icon(Icons.add), label: const Text('আরেকটি বিকল্প যোগ করুন')),
        const SizedBox(height: 12),
        AppCard(child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(backgroundColor: paleGreen, child: Icon(Icons.schedule_rounded, color: brandGreen)),
          title: const Text('ভোটের শেষ তারিখ ও সময়', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(_deadlineLabel()),
          trailing: const Icon(Icons.edit_calendar_rounded, color: brandGreen),
          onTap: _pickDeadline,
        )),
        const SizedBox(height: 12),
        AppCard(child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _secretVote,
          activeColor: brandGreen,
          onChanged: (value) => setState(() => _secretVote = value),
          title: const Text('গোপন ভোট', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: const Text('গোপন ভোটে কে কোন বিকল্প বেছে নিয়েছেন তা সভাপতি ছাড়া অন্য কেউ দেখতে পারবেন না। ফলাফল সভাপতি প্রকাশ করবেন।'),
        )),
        const SizedBox(height: 16), PrimaryButton(text: 'ভোট প্রকাশ করুন', onPressed: _busy ? null : _save),
      ]));
}

class PollDetailsPage extends StatelessWidget {
  const PollDetailsPage({super.key, required this.foundationId, required this.pollId, required this.poll, required this.isPresident});
  final String foundationId;
  final String pollId;
  final Map<String, dynamic> poll;
  final bool isPresident;

  DocumentReference<Map<String, dynamic>> get _pollRef =>
      Store.foundation(foundationId).collection('polls').doc(pollId);
  CollectionReference<Map<String, dynamic>> get _ballotsRef => _pollRef.collection('ballots');
  DocumentReference<Map<String, dynamic>> get _receiptRef =>
      _pollRef.collection('receipts').doc(auth.currentUser!.uid);

  Future<void> _vote(BuildContext context, String option) async {
    final voterUid = auth.currentUser!.uid;
    final ballotRef = _ballotsRef.doc();
    final receiptRef = _receiptRef;
    try {
      await db.runTransaction((tx) async {
        final pollSnap = await tx.get(_pollRef);
        final receiptSnap = await tx.get(receiptRef);
        if (!pollSnap.exists || pollSnap.data()?['status'] != 'open') {
          throw StateError('ভোট বন্ধ হয়ে গেছে।');
        }
        final endAt = pollSnap.data()?['endAt'];
        if (endAt is! Timestamp || !endAt.toDate().isAfter(DateTime.now())) {
          throw StateError('ভোট দেওয়ার নির্ধারিত সময় শেষ হয়েছে।');
        }
        final options = List<String>.from(pollSnap.data()?['options'] ?? const <String>[]);
        if (!options.contains(option)) throw StateError('নির্বাচিত বিকল্পটি সঠিক নয়।');
        if (receiptSnap.exists) throw StateError('আপনি ইতিমধ্যে ভোট দিয়েছেন।');
        // Anonymous ballot and private receipt are separate documents.
        tx.set(receiptRef, {'uid': voterUid, 'ballotId': ballotRef.id, 'createdAt': FieldValue.serverTimestamp()});
        tx.set(ballotRef, {'option': option, 'createdAt': FieldValue.serverTimestamp()});
      });
      if (context.mounted) showMessage(context, 'আপনার ভোট গ্রহণ করা হয়েছে।');
    } catch (e) {
      if (context.mounted) showMessage(context, '$e');
    }
  }

  Future<void> _closePublic(BuildContext context, List<String> options) async {
    try {
      final current = await _pollRef.get();
      if (!current.exists) throw StateError('ভোটটি পাওয়া যায়নি।');
      final data = current.data() ?? <String, dynamic>{};
      if (data['resultsPublished'] == true) throw StateError('এই ভোটের ফলাফল ইতিমধ্যে প্রকাশ করা হয়েছে।');
      if (data['status'] == 'open') {
        // First close voting. Rules reject any subsequent ballot write.
        await _pollRef.update({'status': 'closed', 'closedAt': FieldValue.serverTimestamp()});
      } else if (data['status'] != 'closed') {
        throw StateError('ভোটের অবস্থা সঠিক নয়।');
      }
      // The President reads the final public ballots only after closure.
      // If publishing fails, the President can retry this same action.
      final ballotSnapshot = await _ballotsRef.get();
      final counts = <String, int>{for (final option in options) option: 0};
      for (final ballot in ballotSnapshot.docs) {
        final option = ballot.data()['option']?.toString();
        if (option != null && counts.containsKey(option)) counts[option] = counts[option]! + 1;
      }
      await _pollRef.update({
        'resultsPublished': true,
        'resultCounts': counts,
        'totalVotes': ballotSnapshot.docs.length,
      });
      await Store.addAudit(foundationId, 'public_poll_published', 'প্রকাশ্য ভোটের ফলাফল প্রকাশ করা হয়েছে।');
      if (context.mounted) showMessage(context, 'ভোট বন্ধ করে ফলাফল প্রকাশ করা হয়েছে।');
    } catch (e) {
      if (context.mounted) showMessage(context, 'ভোটের ফলাফল প্রকাশ করা যায়নি: $e');
    }
  }

  Future<void> _closeAndPublishSecret(BuildContext context, List<String> options) async {
    try {
      final current = await _pollRef.get();
      if (!current.exists) throw StateError('ভোটটি পাওয়া যায়নি।');
      final status = current.data()?['status'];
      final alreadyPublished = current.data()?['resultsPublished'] == true;
      if (status != 'open' && status != 'closed') throw StateError('ভোটের অবস্থা সঠিক নয়।');
      if (alreadyPublished) throw StateError('এই ভোটের ফলাফল ইতিমধ্যে প্রকাশ করা হয়েছে।');

      // Close first so no additional ballot can be submitted while tallying.
      // If publishing fails after closure, the President can safely retry later.
      if (status == 'open') {
        await _pollRef.update({'status': 'closed', 'closedAt': FieldValue.serverTimestamp()});
      }
      final ballotSnapshot = await _ballotsRef.get();
      final counts = <String, int>{for (final option in options) option: 0};
      for (final ballot in ballotSnapshot.docs) {
        final option = ballot.data()['option']?.toString();
        if (option != null && counts.containsKey(option)) counts[option] = counts[option]! + 1;
      }
      await _pollRef.update({
        'resultsPublished': true,
        'resultCounts': counts,
        'totalVotes': ballotSnapshot.docs.length,
      });
      await Store.addAudit(foundationId, 'secret_poll_published', 'গোপন ভোটের ফলাফল প্রকাশ করা হয়েছে।');
      if (context.mounted) showMessage(context, 'গোপন ভোটের ফলাফল প্রকাশ হয়েছে।');
    } catch (e) {
      if (context.mounted) showMessage(context, 'ফলাফল প্রকাশ করা যায়নি: $e');
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _pollRef.snapshots(),
        builder: (context, pollSnapshot) {
          if (pollSnapshot.hasError) {
            return Scaffold(appBar: AppBar(title: const Text('ভোটের বিস্তারিত')), body: Center(child: Text('ভোট লোড হয়নি: ${pollSnapshot.error}')));
          }
          if (!pollSnapshot.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator(color: brandGreen)));
          final livePoll = pollSnapshot.data?.data() ?? poll;
          final options = List<String>.from(livePoll['options'] ?? const <String>[]);
          final secret = livePoll['secret'] == true;
          final deadline = livePoll['endAt'];
          final deadlinePassed = deadline is Timestamp && !deadline.toDate().isAfter(DateTime.now());
          final closed = livePoll['status'] == 'closed' || deadlinePassed;
          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _receiptRef.snapshots(),
            builder: (context, receiptSnapshot) {
              final hasVoted = receiptSnapshot.data?.exists == true;
              if (secret) {
                final published = livePoll['resultsPublished'] == true;
                final counts = Map<String, dynamic>.from(livePoll['resultCounts'] ?? {});
                final totalVotes = (livePoll['totalVotes'] ?? 0) as num;
                return Scaffold(
                  appBar: AppBar(title: const Text('গোপন ভোট')),
                  body: ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 24), children: [
                    const PremiumPageHeader(title: 'গোপন ভোট', subtitle: 'আপনার পছন্দ পরিচয়হীনভাবে সংরক্ষিত থাকবে', icon: Icons.lock_outline_rounded),
                    const SizedBox(height: 12),
                    AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text((livePoll['question'] ?? '').toString(), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: ink)),
                      const SizedBox(height: 7),
                      Text(closed ? 'ভোট শেষ হয়েছে' : 'ভোট চলছে', style: const TextStyle(color: brandGreen, fontWeight: FontWeight.w700)),
                      const Divider(height: 22),
                      if (!closed && !hasVoted) ...options.map((option) => Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: OutlinedButton.icon(
                          onPressed: () => _vote(context, option),
                          icon: const Icon(Icons.how_to_vote_outlined),
                          label: Text(option),
                          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: darkGreen, side: const BorderSide(color: Color(0xFFD6E9DC))),
                        ),
                      )),
                      if (hasVoted) const Text('আপনার ভোট গ্রহণ করা হয়েছে। কোন বিকল্পে ভোট দিয়েছেন তা এখানে বা অন্য সদস্যের কাছে দেখা যাবে না।', style: TextStyle(color: brandGreen, fontWeight: FontWeight.w700)),
                      if (!hasVoted && closed) const Text('ভোট দেওয়ার সময় শেষ হয়েছে।', style: TextStyle(color: mutedText)),
                      if (isPresident && livePoll['status'] != 'closed') ...[
                        const SizedBox(height: 10),
                        PrimaryButton(text: 'ভোট বন্ধ ও ফলাফল প্রকাশ করুন', icon: Icons.lock_outline_rounded, onPressed: () => _closeAndPublishSecret(context, options)),
                      ],
                      if (isPresident && closed && !published) ...[
                        const Text('ভোট বন্ধ হয়েছে, কিন্তু ফলাফল প্রকাশ অসম্পূর্ণ। একই ব্যালট থেকে নিরাপদে ফলাফল তৈরি করা যাবে।', style: TextStyle(color: mutedText)),
                        const SizedBox(height: 10),
                        PrimaryButton(text: 'ফলাফল তৈরি ও প্রকাশ করুন', icon: Icons.publish_rounded, onPressed: () => _closeAndPublishSecret(context, options)),
                      ],
                      if (!isPresident && closed && !published) const Text('সভাপতি ফলাফল প্রকাশ করলে এখানে দেখা যাবে।', style: TextStyle(color: mutedText)),
                    ])),
                    if (published) ...[
                      const SizedBox(height: 12),
                      AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const SectionTitle('প্রকাশিত ফলাফল'),
                        const SizedBox(height: 10),
                        ...options.map((option) {
                          final count = (counts[option] ?? 0) as num;
                          final ratio = totalVotes <= 0 ? 0.0 : (count / totalVotes).clamp(0, 1).toDouble();
                          return Padding(padding: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(option, style: const TextStyle(fontWeight: FontWeight.w700))), Text('$count ভোট')]),
                            const SizedBox(height: 5),
                            ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: ratio, minHeight: 9, color: brandGreen, backgroundColor: paleGreen)),
                          ]));
                        }),
                        Text('মোট ভোট: $totalVotes', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ])),
                    ],
                  ]),
                );
              }

              final publicResultsVisible = livePoll['resultsPublished'] == true || (isPresident && livePoll['status'] == 'closed');
              if (!publicResultsVisible) {
                return Scaffold(
                  appBar: AppBar(title: const Text('ভোটের বিস্তারিত')),
                  body: ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 24), children: [
                    const PremiumPageHeader(title: 'ভোটের বিস্তারিত', subtitle: 'ফলাফল সভাপতি প্রকাশ করার পর দেখা যাবে', icon: Icons.how_to_vote_rounded),
                    const SizedBox(height: 12),
                    AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text((livePoll['question'] ?? '').toString(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: ink)),
                      const SizedBox(height: 7),
                      Text(closed ? 'ভোটের সময় শেষ' : 'ভোট চলছে', style: const TextStyle(color: brandGreen, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      if (!closed && !hasVoted) ...options.map((option) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OutlinedButton.icon(
                          onPressed: () => _vote(context, option),
                          icon: const Icon(Icons.how_to_vote_outlined),
                          label: Text(option),
                          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: darkGreen),
                        ),
                      )),
                      if (hasVoted) const Text('আপনার ভোট গ্রহণ করা হয়েছে। ফলাফল সভাপতি প্রকাশ করলে এখানে দেখা যাবে।', style: TextStyle(color: brandGreen, fontWeight: FontWeight.w700)),
                      if (!hasVoted && closed) const Text('ভোট দেওয়ার সময় শেষ হয়েছে। ফলাফল প্রকাশের অপেক্ষায় রয়েছে।', style: TextStyle(color: mutedText)),
                      if (isPresident && livePoll['status'] != 'closed') ...[
                        const SizedBox(height: 10),
                        PrimaryButton(text: 'ভোট বন্ধ করুন', icon: Icons.lock_outline_rounded, onPressed: () => _closePublic(context, options)),
                      ],
                    ])),
                  ]),
                );
              }

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _ballotsRef.snapshots(),
                builder: (context, ballotSnapshot) {
                  if (ballotSnapshot.hasError) return Scaffold(appBar: AppBar(title: const Text('ভোটের বিস্তারিত')), body: Center(child: Text('ভোটের তথ্য দেখা যাচ্ছে না: ${ballotSnapshot.error}')));
                  final ballots = ballotSnapshot.data?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                  return Scaffold(
                    appBar: AppBar(title: const Text('ভোটের বিস্তারিত')),
                    body: ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 24), children: [
                      const PremiumPageHeader(title: 'ভোটের বিস্তারিত', subtitle: 'সদস্যদের মতামত ও ভোটের অগ্রগতি', icon: Icons.how_to_vote_rounded),
                      const SizedBox(height: 12),
                      AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text((livePoll['question'] ?? '').toString(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: ink)),
                        const SizedBox(height: 7),
                        Text(closed ? 'ভোট শেষ' : 'ভোট চলছে', style: const TextStyle(color: brandGreen, fontWeight: FontWeight.w700)),
                        const Divider(height: 22),
                        ...options.map((option) {
                          final count = ballots.where((b) => b.data()['option'] == option).length;
                          final ratio = ballots.isEmpty ? 0.0 : (count / ballots.length).clamp(0, 1).toDouble();
                          return Padding(padding: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(option, style: const TextStyle(fontWeight: FontWeight.w700))), Text('$count ভোট')]),
                            const SizedBox(height: 5),
                            ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: ratio, minHeight: 9, color: brandGreen, backgroundColor: paleGreen)),
                            if (!closed && !hasVoted) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => _vote(context, option), child: const Text('এই ভোট দিন'))),
                          ]));
                        }),
                        Text('মোট ভোট: ${ballots.length}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        if (hasVoted) const Padding(padding: EdgeInsets.only(top: 8), child: Text('আপনার ভোট গ্রহণ করা হয়েছে।', style: TextStyle(color: brandGreen, fontWeight: FontWeight.w700))),
                        if (!hasVoted && closed) const Padding(padding: EdgeInsets.only(top: 8), child: Text('এই ভোটে অংশগ্রহণের সময় শেষ হয়েছে।', style: TextStyle(color: mutedText))),
                      ])),
                      if (isPresident && livePoll['status'] == 'closed' && livePoll['resultsPublished'] != true) ...[
                        const SizedBox(height: 12),
                        const Text('ভোট বন্ধ হয়েছে। ফলাফল প্রকাশ সম্পন্ন করুন।', style: TextStyle(color: mutedText)),
                        PrimaryButton(text: 'ফলাফল প্রকাশ করুন', icon: Icons.publish_rounded, onPressed: () => _closePublic(context, options)),
                      ],
                    ]),
                  );
                },
              );
            },
          );
        },
      );
}

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.foundation, this.embedded = false});
  final FoundationInfo foundation;
  final bool embedded;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late DateTime _start;
  late DateTime _end;
  late Future<Map<String, dynamic>?> _membershipFuture;
  late Future<List<QuerySnapshot<Map<String, dynamic>>>> _reportFuture;
  bool _reportStarted = false;
  String _projectFilter = 'all';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _start = DateTime(now.year, now.month, 1);
    _end = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    _membershipFuture = Store.membershipData(widget.foundation.id, auth.currentUser!.uid);
  }

  DateTime get _endExclusive => DateTime(_end.year, _end.month, _end.day + 1);

  Future<List<QuerySnapshot<Map<String, dynamic>>>> _loadReport() async {
    final base = Store.foundation(widget.foundation.id);
    final start = Timestamp.fromDate(_start);
    final end = Timestamp.fromDate(_endExclusive);
    // Only President/Cashier reaches this query. Other members use the
    // aggregate-only screen below and never request individual ledger rows.
    final depositsFuture = base.collection('deposits')
        .where('createdAt', isGreaterThanOrEqualTo: start)
        .where('createdAt', isLessThan: end)
        .orderBy('createdAt', descending: true)
        .get();
    final expensesFuture = base.collection('expenses')
        .where('createdAt', isGreaterThanOrEqualTo: start)
        .where('createdAt', isLessThan: end)
        .orderBy('createdAt', descending: true)
        .get();
    return Future.wait([depositsFuture, expensesFuture]);
  }

  void _reload() => setState(() => _reportFuture = _loadReport());

  Future<void> _pickDate({required bool isStart}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart ? _start : _end,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: isStart ? 'শুরুর তারিখ নির্বাচন করুন' : 'শেষের তারিখ নির্বাচন করুন',
      cancelText: 'বাতিল',
      confirmText: 'নির্বাচন',
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (isStart) {
        _start = DateTime(selected.year, selected.month, selected.day);
        if (_start.isAfter(_end)) _end = _start;
      } else {
        _end = DateTime(selected.year, selected.month, selected.day, 23, 59, 59, 999);
        if (_end.isBefore(_start)) _start = DateTime(selected.year, selected.month, selected.day);
      }
      _reportFuture = _loadReport();
    });
  }

  String _dateText(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';

  DateTime? _entryDate(Map<String, dynamic> data) {
    final value = data['createdAt'];
    return value is Timestamp ? value.toDate() : null;
  }

  num _sum(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) => docs
      .where((doc) => doc.data()['status'] != 'void')
      .fold<num>(0, (total, doc) => total + ((doc.data()['amount'] ?? 0) as num));

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _filtered(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) => docs.where((doc) {
        final data = doc.data();
        if (data['status'] == 'void') return false;
        if (_projectFilter == 'all') return true;
        if (_projectFilter == 'general') return (data['projectId'] ?? '').toString().isEmpty;
        return data['projectId'] == _projectFilter;
      }).toList(growable: false);

  Future<void> _exportPdf(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> deposits,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> expenses,
    num depositTotal,
    num expenseTotal,
  ) async {
    final doc = pw.Document();
    final balance = depositTotal - expenseTotal;
    final depositLines = deposits.asMap().entries.map((entry) {
      final d = entry.value.data();
      final date = _entryDate(d);
      final dateText = date == null ? 'Date unavailable' : _dateText(date);
      return 'D${entry.key + 1}  $dateText  ${money((d['amount'] ?? 0) as num)}';
    }).toList();
    final expenseLines = expenses.asMap().entries.map((entry) {
      final d = entry.value.data();
      final date = _entryDate(d);
      final dateText = date == null ? 'Date unavailable' : _dateText(date);
      return 'E${entry.key + 1}  $dateText  ${money((d['amount'] ?? 0) as num)}';
    }).toList();

    doc.addPage(pw.MultiPage(
      build: (context) => [
        pw.Text('FOUNDATION FINANCIAL REPORT', style: pw.TextStyle(fontSize: 19, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Text('Foundation: ${widget.foundation.name}'),
        pw.Text('Foundation ID: ${widget.foundation.id}'),
        pw.Text('Period: ${_dateText(_start)} to ${_dateText(_end)}'),
        pw.SizedBox(height: 14),
        pw.Text('SUMMARY', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        pw.Text('Deposits: ${money(depositTotal)}'),
        pw.Text('Expenses: ${money(expenseTotal)}'),
        pw.Text('Balance for selected period: ${money(balance)}'),
        pw.SizedBox(height: 14),
        pw.Text('DEPOSITS (${deposits.length})', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
        ...depositLines.map((line) => pw.Padding(padding: const pw.EdgeInsets.only(top: 4), child: pw.Text(line, style: const pw.TextStyle(fontSize: 9)))),
        pw.SizedBox(height: 12),
        pw.Text('EXPENSES (${expenses.length})', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
        ...expenseLines.map((line) => pw.Padding(padding: const pw.EdgeInsets.only(top: 4), child: pw.Text(line, style: const pw.TextStyle(fontSize: 9)))),
      ],
    ));
    await Printing.layoutPdf(onLayout: (_) => doc.save());
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
        future: _membershipFuture,
        builder: (context, membershipSnapshot) {
          if (membershipSnapshot.hasError) {
            return Scaffold(appBar: widget.embedded ? null : AppBar(title: const Text('রিপোর্ট ও হিসাব')), body: Center(child: Text('সদস্যতার তথ্য পাওয়া যায়নি: ${membershipSnapshot.error}')));
          }
          if (!membershipSnapshot.hasData) {
            return const Scaffold(body: Center(child: CircularProgressIndicator(color: brandGreen)));
          }
          final member = membershipSnapshot.data ?? <String, dynamic>{};
          if (member['status'] != 'active') {
            return Scaffold(
              appBar: widget.embedded ? null : AppBar(title: const Text('রিপোর্ট ও হিসাব')),
              body: const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('সদস্যপদ সক্রিয় হলে সামগ্রিক রিপোর্ট দেখতে পারবেন।', textAlign: TextAlign.center))),
            );
          }
          final canReadIndividualLedger = memberHasRole(member, 'president') || memberHasRole(member, 'cashier');
          if (!canReadIndividualLedger) return _buildAggregateReport();
          if (!_reportStarted) {
            _reportStarted = true;
            _reportFuture = _loadReport();
          }
          return _buildDetailedReport();
        },
      );

  Widget _buildAggregateReport() => Scaffold(
        appBar: widget.embedded ? null : AppBar(title: const Text('রিপোর্ট ও হিসাব')),
        body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: Store.foundation(widget.foundation.id).snapshots(),
          builder: (context, foundationSnapshot) {
            if (foundationSnapshot.hasError) return Center(child: Text('সারাংশ লোড হয়নি: ${foundationSnapshot.error}'));
            if (!foundationSnapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            final foundation = foundationSnapshot.data!.data() ?? <String, dynamic>{};
            final deposits = (foundation['totalDeposits'] ?? 0) as num;
            final expenses = (foundation['totalExpenses'] ?? 0) as num;
            final balance = (foundation['totalBalance'] ?? (deposits - expenses)) as num;
            return ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 22), children: [
              const PremiumPageHeader(title: 'রিপোর্ট ও হিসাব', subtitle: 'ফাউন্ডেশনের সামগ্রিক আর্থিক অবস্থা', icon: Icons.analytics_rounded),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF12A951), darkGreen]), borderRadius: BorderRadius.circular(20)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.foundation.name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 5),
                  Text('সদস্য: ${foundation['memberCount'] ?? widget.foundation.memberCount} জন', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 12),
                  Text(money(balance), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
                  const Text('বর্তমান সামগ্রিক ব্যালেন্স', style: TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _reportStat('মোট জমা', deposits, Icons.south_west_rounded, brandGreen)),
                const SizedBox(width: 9),
                Expanded(child: _reportStat('মোট খরচ', expenses, Icons.north_east_rounded, const Color(0xFFC44B4B))),
              ]),
              const SizedBox(height: 14),
              const SectionTitle('প্রকল্পভিত্তিক সামগ্রিক হিসাব'),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: Store.foundation(widget.foundation.id).collection('projects').snapshots(),
                builder: (context, projectsSnapshot) {
                  if (projectsSnapshot.hasError) return AppCard(child: Text('প্রকল্পের সারাংশ লোড হয়নি: ${projectsSnapshot.error}'));
                  if (!projectsSnapshot.hasData) return const Center(child: Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator(color: brandGreen)));
                  final projects = projectsSnapshot.data!.docs;
                  if (projects.isEmpty) return const AppCard(child: Text('এখনো কোনো প্রকল্পের হিসাব নেই।'));
                  return Column(children: projects.map((doc) {
                    final data = doc.data();
                    final income = (data['income'] ?? 0) as num;
                    final expense = (data['expense'] ?? 0) as num;
                    final target = (data['target'] ?? 0) as num;
                    final progress = target <= 0 ? 0.0 : (income / target).clamp(0, 1).toDouble();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(padding: 11, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SizedBox(width: 104, child: ProjectArtwork(title: (data['name'] ?? 'প্রকল্প').toString(), category: (data['category'] ?? data['imageKey'])?.toString(), height: 88, borderRadius: 13)),
                        const SizedBox(width: 11),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text((data['name'] ?? 'প্রকল্প').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: ink)),
                          const SizedBox(height: 5),
                          ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: progress, minHeight: 7, backgroundColor: paleGreen, color: brandGreen)),
                          const SizedBox(height: 6),
                          Text('জমা ${money(income)}  •  খরচ ${money(expense)}', style: const TextStyle(fontSize: 11, color: mutedText)),
                          Text('ব্যালেন্স ${money(income - expense)}', style: const TextStyle(fontSize: 11, color: darkGreen, fontWeight: FontWeight.w800)),
                        ])),
                      ])),
                    );
                  }).toList());
                },
              ),
              const SizedBox(height: 8),
              const Text('এখানে শুধু ফাউন্ডেশনের সামগ্রিক ও প্রকল্পভিত্তিক হিসাব দেখানো হয়। অন্য সদস্যের ব্যক্তিগত জমার বিবরণ গোপন থাকে।', style: TextStyle(color: mutedText, fontSize: 11, height: 1.45)),
            ]);
          },
        ),
      );

  Widget _buildDetailedReport() => Scaffold(
        appBar: widget.embedded ? null : AppBar(title: const Text('রিপোর্ট ও হিসাব')),
        body: FutureBuilder<List<QuerySnapshot<Map<String, dynamic>>>>(
          future: _reportFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Padding(padding: const EdgeInsets.all(20), child: Text('রিপোর্ট লোড হয়নি: ${snapshot.error}')));
            }
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            final depositDocs = _filtered(snapshot.data![0].docs);
            final expenseDocs = _filtered(snapshot.data![1].docs);
            final depositTotal = _sum(depositDocs);
            final expenseTotal = _sum(expenseDocs);
            final balance = depositTotal - expenseTotal;
            final allRows = <({bool deposit, QueryDocumentSnapshot<Map<String, dynamic>> doc})>[
              ...depositDocs.map((doc) => (deposit: true, doc: doc)),
              ...expenseDocs.map((doc) => (deposit: false, doc: doc)),
            ]..sort((a, b) {
                final ad = _entryDate(a.doc.data()) ?? DateTime.fromMillisecondsSinceEpoch(0);
                final bd = _entryDate(b.doc.data()) ?? DateTime.fromMillisecondsSinceEpoch(0);
                return bd.compareTo(ad);
              });
            return ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 22), children: [
              const PremiumPageHeader(title: 'রিপোর্ট ও হিসাব', subtitle: 'নির্বাচিত সময়ের পূর্ণ জমা, খরচ ও ব্যালেন্স', icon: Icons.analytics_rounded),
              const SizedBox(height: 12),
              AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionTitle('সময়সীমা নির্বাচন'),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: OutlinedButton.icon(onPressed: () => _pickDate(isStart: true), icon: const Icon(Icons.calendar_month_rounded), label: Text('শুরু ${_dateText(_start)}'))),
                  const SizedBox(width: 8),
                  Expanded(child: OutlinedButton.icon(onPressed: () => _pickDate(isStart: false), icon: const Icon(Icons.event_rounded), label: Text('শেষ ${_dateText(_end)}'))),
                ]),
                const SizedBox(height: 8),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: Store.foundation(widget.foundation.id).collection('projects').snapshots(),
                  builder: (context, projectsSnapshot) {
                    final projects = projectsSnapshot.data?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                    final valid = _projectFilter == 'all' || _projectFilter == 'general' || projects.any((p) => p.id == _projectFilter);
                    if (!valid) _projectFilter = 'all';
                    return DropdownButtonFormField<String>(
                      value: _projectFilter,
                      decoration: appInput('হিসাবের খাত'),
                      items: [
                        const DropdownMenuItem(value: 'all', child: Text('সব খাত')),
                        const DropdownMenuItem(value: 'general', child: Text('সাধারণ ফান্ড / Others')),
                        ...projects.map((p) => DropdownMenuItem(value: p.id, child: Text((p.data()['name'] ?? 'প্রকল্প').toString(), overflow: TextOverflow.ellipsis))),
                      ],
                      onChanged: (value) => setState(() => _projectFilter = value ?? 'all'),
                    );
                  },
                ),
                const SizedBox(height: 8),
                TextButton.icon(onPressed: _reload, icon: const Icon(Icons.refresh_rounded), label: const Text('রিপোর্ট রিফ্রেশ করুন')),
              ])),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF12A951), darkGreen]), borderRadius: BorderRadius.circular(20)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('নির্বাচিত সময়ের সারাংশ', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 5),
                  Text(widget.foundation.name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                  Text('${_dateText(_start)} — ${_dateText(_end)}', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                  const SizedBox(height: 12),
                  Text(money(balance), style: const TextStyle(color: Colors.white, fontSize: 29, fontWeight: FontWeight.w900)),
                  const Text('নির্বাচিত সময়ের নেট ব্যালেন্স', style: TextStyle(color: Colors.white70, fontSize: 11)),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _reportStat('মোট জমা', depositTotal, Icons.south_west_rounded, brandGreen)),
                const SizedBox(width: 9),
                Expanded(child: _reportStat('মোট খরচ', expenseTotal, Icons.north_east_rounded, const Color(0xFFC44B4B))),
              ]),
              const SizedBox(height: 12),
              AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionTitle('লেনদেনের বিবরণ'),
                const SizedBox(height: 8),
                if (allRows.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Center(child: Text('এই সময়সীমায় কোনো হিসাব নেই।'))),
                ...allRows.take(200).map((row) {
                  final data = row.doc.data();
                  final date = _entryDate(data);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(backgroundColor: row.deposit ? paleGreen : const Color(0xFFFFEEEE), child: Icon(row.deposit ? Icons.south_west_rounded : Icons.north_east_rounded, color: row.deposit ? brandGreen : Colors.red)),
                    title: Text((data['title'] ?? (row.deposit ? 'জমা' : 'খরচ')).toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${date == null ? 'তারিখ নেই' : _dateText(date)}  •  ${row.deposit ? 'জমা' : 'খরচ'}'),
                    trailing: Text('${row.deposit ? '+' : '-'}${money((data['amount'] ?? 0) as num)}', style: TextStyle(fontWeight: FontWeight.w800, color: row.deposit ? brandGreen : Colors.red)),
                  );
                }),
                if (allRows.length > 200) Text('সর্বশেষ ২০০টি রেকর্ড দেখানো হয়েছে; PDF-এ সব ${allRows.length}টি অন্তর্ভুক্ত হবে।', style: const TextStyle(fontSize: 11, color: mutedText)),
              ])),
              const SizedBox(height: 12),
              PrimaryButton(text: 'নির্বাচিত সময়ের PDF রিপোর্ট তৈরি করুন', icon: Icons.picture_as_pdf_rounded, onPressed: () => _exportPdf(depositDocs, expenseDocs, depositTotal, expenseTotal)),
              const SizedBox(height: 8),
              const Text('অ্যাপের তালিকায় বাংলা বিবরণ দেখা যাবে। PDF-এ বর্তমানে ইংরেজি শিরোনাম ও আর্থিক সারাংশ ব্যবহার করা হয়েছে, কারণ বাংলা ফন্ট এমবেড করা হয়নি।', style: TextStyle(color: mutedText, fontSize: 11, height: 1.45)),
            ]);
          },
        ),
      );

  Widget _reportStat(String title, num value, IconData icon, Color color) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 23),
          const SizedBox(height: 9),
          Text(title, style: const TextStyle(fontSize: 11, color: mutedText)),
          const SizedBox(height: 3),
          FittedBox(fit: BoxFit.scaleDown, child: Text(money(value), style: TextStyle(fontSize: 18, color: color, fontWeight: FontWeight.w900))),
        ]),
      );
}

class AuditLogPage extends StatelessWidget {
  const AuditLogPage({super.key, required this.foundationId, required this.role});
  final String foundationId;
  final String role;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('কার্যক্রমের ইতিহাস')),
        body: FutureBuilder<bool>(
          future: Store.can(foundationId, auth.currentUser!.uid, 'viewAuditLogs'),
          builder: (context, permission) {
            if (!permission.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            if (permission.data != true) return const Center(child: Text('এই তথ্য দেখার অনুমতি নেই।'));
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: Store.foundation(foundationId).collection('auditLogs').orderBy('createdAt', descending: true).limit(100).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('ইতিহাস লোড হয়নি: ${snapshot.error}'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
                final docs = snapshot.data!.docs;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(15, 14, 15, 20),
                  children: [
                    const PremiumPageHeader(title: 'কার্যক্রমের ইতিহাস', subtitle: 'ফাউন্ডেশনে সম্পন্ন প্রশাসনিক পরিবর্তনগুলো', icon: Icons.history_rounded),
                    const SizedBox(height: 12),
                    if (docs.isEmpty) const AppCard(child: Padding(padding: EdgeInsets.symmetric(vertical: 22), child: Center(child: Text('এখনো কোনো কার্যক্রমের তথ্য নেই।')))),
                    ...docs.map((doc) {
                      final d = doc.data();
                      return Padding(padding: const EdgeInsets.only(bottom: 9), child: AppCard(padding: 13, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(width: 38, height: 38, decoration: BoxDecoration(color: paleGreen, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.history_rounded, color: brandGreen)),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text((d['message'] ?? 'কার্যক্রম').toString(), style: const TextStyle(fontWeight: FontWeight.w700, color: ink)),
                          const SizedBox(height: 3),
                          Text((d['action'] ?? '').toString(), style: const TextStyle(fontSize: 11, color: mutedText)),
                        ])),
                      ])));
                    }),
                  ],
                );
              },
            );
          },
        ),
      );
}
