import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core.dart';

class FinancePage extends StatelessWidget {
  const FinancePage({super.key, required this.foundationId, required this.role, required this.status, required this.canWrite, required this.canViewAllDeposits, this.canManageExpenses = false});
  final String foundationId;
  final String role;
  final String status;
  final bool canWrite;
  final bool canViewAllDeposits;
  final bool canManageExpenses;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('জমার হিসাব ও খরচ')),
        body: DefaultTabController(
          length: status == 'active' ? 2 : 1,
          child: Column(children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: PremiumPageHeader(title: 'আর্থিক হিসাব', subtitle: 'জমা, খরচ ও ব্যালেন্সের বিবরণ', icon: Icons.account_balance_wallet_rounded),
            ),
            if (status == 'active')
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: Store.foundation(foundationId).snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData || snapshot.data?.data() == null) return const SizedBox.shrink();
                  final data = snapshot.data!.data()!;
                  final deposits = (data['totalDeposits'] ?? 0) as num;
                  final expenses = (data['totalExpenses'] ?? 0) as num;
                  final balance = (data['totalBalance'] ?? (deposits - expenses)) as num;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF12A951), darkGreen]), borderRadius: BorderRadius.circular(18)),
                      child: Row(children: [
                        Expanded(child: _financeSummary('মোট জমা', money(deposits))),
                        Container(width: 1, height: 38, color: Colors.white38),
                        Expanded(child: _financeSummary('মোট খরচ', money(expenses))),
                        Container(width: 1, height: 38, color: Colors.white38),
                        Expanded(child: _financeSummary('ব্যালেন্স', money(balance))),
                      ]),
                    ),
                  );
                },
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: const AppCard(child: Row(children: [Icon(Icons.lock_outline_rounded, color: brandGreen), SizedBox(width: 9), Expanded(child: Text('এখানে শুধু আপনার নিজের জমার ইতিহাস দেখানো হবে।', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)))])),
              ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: const Color(0xFFE8F3EC), borderRadius: BorderRadius.circular(14)),
              child: TabBar(
                dividerColor: Colors.transparent,
                indicator: const BoxDecoration(color: brandGreen, borderRadius: BorderRadius.all(Radius.circular(12))),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: Colors.white,
                unselectedLabelColor: darkGreen,
                labelStyle: const TextStyle(fontWeight: FontWeight.w800),
                tabs: status == 'active'
                    ? const [Tab(text: 'জমার হিসাব'), Tab(text: 'খরচের হিসাব')]
                    : const [Tab(text: 'আমার জমার হিসাব')],
              ),
            ),
            const SizedBox(height: 7),
            Expanded(child: TabBarView(children: status == 'active'
                ? [
                    _DepositList(foundationId: foundationId, role: role, canWrite: canWrite, canViewAll: canViewAllDeposits),
                    _ExpenseList(foundationId: foundationId, canWrite: canManageExpenses, canRead: true),
                  ]
                : [
                    _DepositList(foundationId: foundationId, role: role, canWrite: false, canViewAll: false),
                  ])),
          ]),
        ),
      );

  Widget _financeSummary(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 9)),
          const SizedBox(height: 5),
          FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900))),
        ]),
      );

}

class _DepositList extends StatelessWidget {
  const _DepositList({required this.foundationId, required this.role, required this.canWrite, required this.canViewAll});
  final String foundationId;
  final String role;
  final bool canWrite;
  final bool canViewAll;

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;
    Query<Map<String, dynamic>> query = Store.foundation(foundationId).collection('deposits').orderBy('createdAt', descending: true);
    if (!canViewAll) query = Store.foundation(foundationId).collection('deposits').where('memberUid', isEqualTo: uid).orderBy('createdAt', descending: true);
    return Column(children: [
      if (canWrite) Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: PrimaryButton(text: 'জমার তথ্য যুক্ত করুন', icon: Icons.add, onPressed: () => goTo(context, AddFinanceEntryPage(foundationId: foundationId, isDeposit: true)))),
      Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('জমার হিসাব লোড হয়নি: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('কোনো জমার তথ্য নেই।'));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final d = docs[i].data();
              return AppCard(child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(backgroundColor: paleGreen, child: Icon(Icons.south_west, color: brandGreen)),
                title: Text((d['title'] ?? 'জমা').toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${d['memberName'] ?? 'সদস্য'} • ${d['method'] ?? '—'}'),
                trailing: Text('+${money((d['amount'] ?? 0) as num)}', style: const TextStyle(color: brandGreen, fontWeight: FontWeight.bold)),
                onTap: () => goTo(context, FinanceEntryDetailsPage(foundationId: foundationId, entryId: docs[i].id, isDeposit: true, canEdit: canWrite)),
              ));
            },
          );
        },
      )),
    ]);
  }
}

class _ExpenseList extends StatelessWidget {
  const _ExpenseList({required this.foundationId, required this.canWrite, required this.canRead});
  final String foundationId;
  final bool canWrite;
  final bool canRead;

  @override
  Widget build(BuildContext context) {
    if (!canRead) return const Center(child: Text('সদস্যপদ সক্রিয় হলে খরচের বিস্তারিত দেখা যাবে।'));
    return Column(children: [
        if (canWrite) Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: PrimaryButton(text: 'খরচ যুক্ত করুন', icon: Icons.add, onPressed: () => goTo(context, AddFinanceEntryPage(foundationId: foundationId, isDeposit: false)))),
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Store.foundation(foundationId).collection('expenses').where('status', isEqualTo: 'active').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('খরচের হিসাব লোড হয়নি: ${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return const Center(child: Text('কোনো খরচের তথ্য নেই।'));
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final d = docs[i].data();
                return AppCard(child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text((d['title'] ?? 'খরচ').toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                  trailing: Text('-${money((d['amount'] ?? 0) as num)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  onTap: () => goTo(context, FinanceEntryDetailsPage(foundationId: foundationId, entryId: docs[i].id, isDeposit: false, canEdit: canWrite)),
                ));
              },
            );
          },
        )),
      ]);
  }
}

class AddFinanceEntryPage extends StatefulWidget {
  const AddFinanceEntryPage({super.key, required this.foundationId, required this.isDeposit});
  final String foundationId;
  final bool isDeposit;
  @override
  State<AddFinanceEntryPage> createState() => _AddFinanceEntryPageState();
}

class _AddFinanceEntryPageState extends State<AddFinanceEntryPage> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _method = TextEditingController(text: 'ক্যাশ');
  String _projectChoice = 'general';
  String? _memberUid;
  String? _memberName;
  String? _projectId;
  bool _busy = false;

  @override
  void dispose() { _title.dispose(); _amount.dispose(); _note.dispose(); _method.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (widget.isDeposit && (_memberUid == null || _memberUid!.isEmpty)) { showMessage(context, 'যে সদস্যের নামে জমা হবে তাকে নির্বাচন করুন।'); return; }
    setState(() => _busy = true);
    try {
      final amount = num.parse(_amount.text.trim());
      await db.runTransaction((tx) async {
        final fRef = Store.foundation(widget.foundationId);
        final fSnap = await tx.get(fRef);
        if (!fSnap.exists) throw StateError('ফাউন্ডেশন নেই।');
        final f = fSnap.data()!;
        final user = auth.currentUser!;
        final entryRef = fRef.collection(widget.isDeposit ? 'deposits' : 'expenses').doc();
        final auditRef = fRef.collection('auditLogs').doc();
        final memberRef = widget.isDeposit ? Store.member(widget.foundationId, _memberUid!) : null;
        final memberFinanceRef = widget.isDeposit ? Store.memberFinance(widget.foundationId, _memberUid!) : null;
        DocumentSnapshot<Map<String, dynamic>>? memberFinanceSnap;
        if (memberFinanceRef != null) {
          memberFinanceSnap = await tx.get(memberFinanceRef);
          if (!memberFinanceSnap.exists) throw StateError('সদস্যের আর্থিক সারাংশ পাওয়া যায়নি। এই ফাউন্ডেশনের পুরোনো ডেটার জন্য প্রশাসনিক মাইগ্রেশন প্রয়োজন।');
        }
        final currentDeposits = (f['totalDeposits'] ?? 0) as num;
        final currentExpenses = (f['totalExpenses'] ?? 0) as num;
        final newDeposits = widget.isDeposit ? currentDeposits + amount : currentDeposits;
        final newExpenses = widget.isDeposit ? currentExpenses : currentExpenses + amount;
        tx.set(entryRef, {
          'title': _title.text.trim(),
          'amount': amount,
          'note': _note.text.trim(),
          'method': widget.isDeposit ? _method.text.trim() : '',
          'memberUid': _memberUid,
          'memberName': _memberName,
          'projectId': _projectId,
          'createdBy': user.uid,
          'createdByName': user.displayName ?? user.email ?? 'ব্যবহারকারী',
          'status': 'active',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.update(fRef, {
          'totalDeposits': newDeposits,
          'totalExpenses': newExpenses,
          'totalBalance': newDeposits - newExpenses,
          'lastFinanceEntryId': entryRef.id,
          'lastFinanceCollection': widget.isDeposit ? 'deposits' : 'expenses',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (memberRef != null && memberFinanceRef != null && memberFinanceSnap != null) {
          final financeData = memberFinanceSnap.data() ?? {};
          final oldTotal = (financeData['depositedTotal'] ?? 0) as num;
          final nextTotal = oldTotal + amount;
          final shouldActivate = nextTotal >= 100 && financeData['status'] == 'pending_payment';
          final depositSummaryUpdate = {
            'depositedTotal': nextTotal,
            'lastDepositEntryId': entryRef.id,
            'lastDepositDelta': amount,
            if (shouldActivate) 'status': 'active',
          };
          tx.update(memberRef, depositSummaryUpdate);
          tx.update(memberFinanceRef, {...depositSummaryUpdate, 'updatedAt': FieldValue.serverTimestamp()});
          if (shouldActivate) {
            tx.update(fRef.collection('memberDirectory').doc(_memberUid), {'status': 'active'});
            tx.update(Store.userMembership(_memberUid!, widget.foundationId), {'status': 'active', 'updatedAt': FieldValue.serverTimestamp()});
          }
        }
        if (_projectId != null && _projectId!.isNotEmpty) {
          final pRef = fRef.collection('projects').doc(_projectId);
          final projectField = widget.isDeposit ? 'income' : 'expense';
          tx.update(pRef, {
            projectField: FieldValue.increment(amount),
            'lastFinanceEntryId': entryRef.id,
            'lastFinanceCollection': widget.isDeposit ? 'deposits' : 'expenses',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        tx.set(auditRef, {
          'action': widget.isDeposit ? 'deposit_added' : 'expense_added',
          'message': '${widget.isDeposit ? 'জমা' : 'খরচ'} ${money(amount)} যুক্ত হয়েছে।',
          'actorUid': user.uid,
          'targetUid': _memberUid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      if (mounted) { showMessage(context, 'হিসাব যুক্ত হয়েছে।'); Navigator.pop(context); }
    } catch (e) {
      if (mounted) showMessage(context, 'হিসাব যুক্ত করা যায়নি: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.isDeposit ? 'জমার তথ্য যুক্ত করুন' : 'খরচ যুক্ত করুন')),
        body: Form(key: _form, child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 20), children: [
          PremiumPageHeader(title: widget.isDeposit ? 'নতুন জমার তথ্য' : 'নতুন খরচের তথ্য', subtitle: 'হিসাবের সঠিক বিবরণ সংরক্ষণ করুন', icon: widget.isDeposit ? Icons.south_west_rounded : Icons.receipt_long_rounded),
          const SizedBox(height: 14),
          TextFormField(controller: _title, decoration: appInput(widget.isDeposit ? 'জমার নাম / বিবরণ *' : 'খরচের নাম *'), validator: (v) => v == null || v.trim().isEmpty ? 'নাম লিখুন' : null),
          const SizedBox(height: 12),
          TextFormField(controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: appInput('টাকার পরিমাণ *'), validator: (v) => v == null || num.tryParse(v) == null || num.parse(v) <= 0 ? 'সঠিক পরিমাণ লিখুন' : null),
          if (widget.isDeposit) ...[
            const SizedBox(height: 12),
            FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
              future: Store.foundation(widget.foundationId).collection('memberDirectory').where('status', whereIn: ['active', 'pending_payment']).get(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final members = snapshot.data!.docs;
                return DropdownButtonFormField<String>(
                  value: _memberUid,
                  decoration: appInput('সদস্য নির্বাচন করুন *'),
                  items: members.map((m) => DropdownMenuItem(value: m.id, child: Text((m.data()['displayName'] ?? 'সদস্য').toString()))).toList(),
                  onChanged: (v) { setState(() { _memberUid = v; _memberName = members.firstWhere((m) => m.id == v).data()['displayName']?.toString(); }); },
                );
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _method.text,
              decoration: appInput('টাকা জমার মাধ্যম'),
              items: const ['ক্যাশ', 'বিকাশ', 'নগদ', 'রকেট'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) { _method.text = v ?? 'ক্যাশ'; },
            ),
          ],
          const SizedBox(height: 12),
          TextFormField(controller: _note, minLines: 2, maxLines: 4, decoration: appInput('বিস্তারিত / নোট')),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: Store.foundation(widget.foundationId).collection('projects').where('status', isEqualTo: 'active').snapshots(),
            builder: (context, snapshot) {
              final projects = snapshot.data?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
              final validChoice = _projectChoice == 'general' || projects.any((project) => project.id == _projectChoice);
              if (!validChoice) {
                _projectChoice = 'general';
                _projectId = null;
              }
              return DropdownButtonFormField<String>(
                value: _projectChoice,
                decoration: appInput(widget.isDeposit ? 'জমা কোন খাতে যাবে?' : 'খরচ কোন খাতে হয়েছে?'),
                items: [
                  DropdownMenuItem(
                    value: 'general',
                    child: Text(widget.isDeposit ? 'সাধারণ ফান্ড' : 'Others / সাধারণ ফান্ড'),
                  ),
                  ...projects.map((project) => DropdownMenuItem(
                    value: project.id,
                    child: Text((project.data()['name'] ?? 'প্রকল্প').toString(), overflow: TextOverflow.ellipsis),
                  )),
                ],
                onChanged: (value) => setState(() {
                  _projectChoice = value ?? 'general';
                  _projectId = _projectChoice == 'general' ? null : _projectChoice;
                }),
              );
            },
          ),
          const SizedBox(height: 6),
          Text(
            widget.isDeposit
                ? 'সাধারণ ফান্ড বেছে নিলে জমাটি কোনো নির্দিষ্ট প্রকল্পে যুক্ত হবে না।'
                : 'Others বেছে নিলে খরচটি ফাউন্ডেশনের মোট খরচে যুক্ত হবে, কোনো প্রকল্পে নয়।',
            style: const TextStyle(fontSize: 11, color: mutedText),
          ),
          const SizedBox(height: 18),
          PrimaryButton(text: 'সংরক্ষণ করুন', icon: Icons.save_outlined, onPressed: _busy ? null : _save),
          if (_busy) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: brandGreen))),
        ])),
      );
}

class FinanceEntryDetailsPage extends StatelessWidget {
  const FinanceEntryDetailsPage({super.key, required this.foundationId, required this.entryId, required this.isDeposit, required this.canEdit});
  final String foundationId;
  final String entryId;
  final bool isDeposit;
  final bool canEdit;

  Future<void> _voidExpense(BuildContext context, Map<String, dynamic> current) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('খরচের রেকর্ড বাতিল করুন'),
        content: TextField(controller: reasonController, minLines: 2, maxLines: 4, decoration: appInput('বাতিলের কারণ *')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('ফিরে যান')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, reasonController.text.trim()), child: const Text('বাতিল নিশ্চিত করুন')),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null) return;
    if (reason.isEmpty) { if (context.mounted) showMessage(context, 'কারণ লিখুন।'); return; }
    try {
      final fRef = Store.foundation(foundationId);
      final entryRef = fRef.collection('expenses').doc(entryId);
      await db.runTransaction((tx) async {
        final entrySnap = await tx.get(entryRef);
        final foundationSnap = await tx.get(fRef);
        if (!entrySnap.exists || !foundationSnap.exists) throw StateError('খরচের রেকর্ড পাওয়া যায়নি।');
        final data = entrySnap.data()!;
        if (data['status'] == 'void') throw StateError('এই রেকর্ডটি আগে থেকেই বাতিল।');
        final amount = (data['amount'] ?? 0) as num;
        final f = foundationSnap.data()!;
        final totalExpenses = ((f['totalExpenses'] ?? 0) as num) - amount;
        final totalDeposits = (f['totalDeposits'] ?? 0) as num;
        final projectId = data['projectId']?.toString();
        DocumentReference<Map<String, dynamic>>? projectRef;
        DocumentSnapshot<Map<String, dynamic>>? projectSnap;
        if (projectId != null && projectId.isNotEmpty) {
          projectRef = fRef.collection('projects').doc(projectId);
          projectSnap = await tx.get(projectRef);
          if (!projectSnap.exists || projectSnap.data()?['status'] != 'active') {
            throw StateError('বন্ধ প্রকল্পের হিসাব পরিবর্তন করা যাবে না।');
          }
        }
        tx.update(entryRef, {
          'amount': 0,
          'status': 'void',
          'voidedAmount': amount,
          'voidReason': reason,
          'voidedBy': auth.currentUser?.uid,
          'voidedAt': FieldValue.serverTimestamp(),
          'editReason': reason,
          'lastEditedBy': auth.currentUser?.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.update(fRef, {
          'totalExpenses': totalExpenses,
          'totalBalance': totalDeposits - totalExpenses,
          'lastFinanceEntryId': entryId,
          'lastFinanceCollection': 'expenses',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (projectRef != null && projectSnap != null) {
          tx.update(projectRef, {
            'expense': FieldValue.increment(-amount),
            'lastFinanceEntryId': entryId,
            'lastFinanceCollection': 'expenses',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        tx.set(fRef.collection('auditLogs').doc(), {
          'action': 'expense_voided',
          'message': 'খরচের রেকর্ড ${money(amount)} বাতিল করা হয়েছে। কারণ: $reason',
          'actorUid': auth.currentUser?.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      if (context.mounted) {
        showMessage(context, 'রেকর্ডটি বাতিল হয়েছে; পুরোনো তথ্য ও অডিট ইতিহাস সংরক্ষিত আছে।');
        Navigator.pop(context);
      }
    } catch (e) {
      if (context.mounted) showMessage(context, 'রেকর্ড বাতিল করা যায়নি: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ref = Store.foundation(foundationId).collection(isDeposit ? 'deposits' : 'expenses').doc(entryId);
    return Scaffold(
      appBar: AppBar(title: const Text('হিসাবের বিস্তারিত')),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: ref.get(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('তথ্য পাওয়া যায়নি: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
          final d = snapshot.data!.data();
          if (d == null) return const Center(child: Text('রেকর্ড পাওয়া যায়নি।'));
          final voided = d['status'] == 'void';
          final displayAmount = voided ? (d['voidedAmount'] ?? 0) as num : (d['amount'] ?? 0) as num;
          return ListView(padding: const EdgeInsets.all(18), children: [
            AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (voided) const Chip(avatar: Icon(Icons.block_rounded, size: 16), label: Text('বাতিল রেকর্ড')),
              Text((d['title'] ?? 'হিসাব').toString(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(money(displayAmount), style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: isDeposit ? brandGreen : Colors.red)),
              const Divider(height: 24),
              Text('সদস্য: ${d['memberName'] ?? '—'}'),
              Text('মাধ্যম: ${d['method'] ?? '—'}'),
              Text('কে যুক্ত করেছেন: ${d['createdByName'] ?? '—'}'),
              Text('Project ID: ${d['projectId'] ?? '—'}'),
              const SizedBox(height: 8),
              Text((d['note'] ?? '').toString()),
              if (voided) ...[
                const Divider(height: 20),
                Text('বাতিলের কারণ: ${d['voidReason'] ?? '—'}'),
                Text('বাতিলকারী: ${d['voidedBy'] ?? '—'}'),
              ],
            ])),
            if (canEdit && !voided) ...[
              const SizedBox(height: 12),
              PrimaryButton(text: 'তথ্য সম্পাদনা করুন', icon: Icons.edit, onPressed: () => goTo(context, EditFinanceEntryPage(foundationId: foundationId, entryId: entryId, isDeposit: isDeposit, oldData: d))),
              if (!isDeposit) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(onPressed: () => _voidExpense(context, d), icon: const Icon(Icons.block_rounded), label: const Text('এই খরচের রেকর্ড বাতিল করুন'), style: OutlinedButton.styleFrom(foregroundColor: Colors.red, minimumSize: const Size.fromHeight(48))),
              ],
            ],
          ]);
        },
      ),
    );
  }
}

class EditFinanceEntryPage extends StatefulWidget {
  const EditFinanceEntryPage({super.key, required this.foundationId, required this.entryId, required this.isDeposit, required this.oldData});
  final String foundationId;
  final String entryId;
  final bool isDeposit;
  final Map<String, dynamic> oldData;
  @override
  State<EditFinanceEntryPage> createState() => _EditFinanceEntryPageState();
}

class _EditFinanceEntryPageState extends State<EditFinanceEntryPage> {
  late final TextEditingController _title = TextEditingController(text: widget.oldData['title']?.toString() ?? '');
  late final TextEditingController _amount = TextEditingController(text: (widget.oldData['amount'] ?? 0).toString());
  late final TextEditingController _reason = TextEditingController();
  bool _busy = false;
  @override
  void dispose() { _title.dispose(); _amount.dispose(); _reason.dispose(); super.dispose(); }

  Future<void> _save() async {
    final newAmount = num.tryParse(_amount.text.trim());
    if (_title.text.trim().isEmpty || newAmount == null || newAmount <= 0 || _reason.text.trim().isEmpty) { showMessage(context, 'নাম, সঠিক পরিমাণ ও পরিবর্তনের কারণ লিখুন।'); return; }
    setState(() => _busy = true);
    try {
      final collection = Store.foundation(widget.foundationId).collection(widget.isDeposit ? 'deposits' : 'expenses');
      final entryRef = collection.doc(widget.entryId);
      await db.runTransaction((tx) async {
        final entry = await tx.get(entryRef);
        final fRef = Store.foundation(widget.foundationId);
        final f = await tx.get(fRef);
        if (!entry.exists || !f.exists) throw StateError('রেকর্ড পাওয়া যায়নি।');
        final oldData = entry.data()!;
        final oldAmount = (oldData['amount'] ?? 0) as num;
        final delta = newAmount - oldAmount;
        final totalDeposits = (f.data()?['totalDeposits'] ?? 0) as num;
        final totalExpenses = (f.data()?['totalExpenses'] ?? 0) as num;
        final deposits = widget.isDeposit ? totalDeposits + delta : totalDeposits;
        final expenses = widget.isDeposit ? totalExpenses : totalExpenses + delta;
        DocumentReference<Map<String, dynamic>>? memberRef;
        DocumentReference<Map<String, dynamic>>? memberFinanceRef;
        DocumentSnapshot<Map<String, dynamic>>? memberFinanceSnapshot;
        final targetUid = oldData['memberUid']?.toString();
        if (widget.isDeposit && targetUid != null && targetUid.isNotEmpty) {
          memberRef = Store.member(widget.foundationId, targetUid);
          memberFinanceRef = Store.memberFinance(widget.foundationId, targetUid);
          memberFinanceSnapshot = await tx.get(memberFinanceRef);
          if (!memberFinanceSnapshot.exists) throw StateError('সদস্যের আর্থিক সারাংশ পাওয়া যায়নি; মাইগ্রেশন প্রয়োজন।');
        }
        final projectId = oldData['projectId']?.toString();
        DocumentReference<Map<String, dynamic>>? projectRef;
        if (projectId != null && projectId.isNotEmpty) projectRef = fRef.collection('projects').doc(projectId);
        tx.update(entryRef, {'title': _title.text.trim(), 'amount': newAmount, 'updatedAt': FieldValue.serverTimestamp(), 'editReason': _reason.text.trim(), 'lastEditedBy': auth.currentUser?.uid});
        tx.update(fRef, {
          'totalDeposits': deposits,
          'totalExpenses': expenses,
          'totalBalance': deposits - expenses,
          'lastFinanceEntryId': widget.entryId,
          'lastFinanceCollection': widget.isDeposit ? 'deposits' : 'expenses',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (memberRef != null && memberFinanceRef != null && memberFinanceSnapshot != null) {
          final financeData = memberFinanceSnapshot.data() ?? {};
          final nextTotal = ((financeData['depositedTotal'] ?? 0) as num) + delta;
          final activate = nextTotal >= 100 && financeData['status'] == 'pending_payment';
          final depositSummaryUpdate = {
            'depositedTotal': nextTotal,
            'lastDepositEntryId': widget.entryId,
            'lastDepositDelta': delta,
            if (activate) 'status': 'active',
          };
          tx.update(memberRef, depositSummaryUpdate);
          tx.update(memberFinanceRef, {...depositSummaryUpdate, 'updatedAt': FieldValue.serverTimestamp()});
          if (activate) {

            tx.update(fRef.collection('memberDirectory').doc(targetUid), {'status': 'active'});
            tx.update(Store.userMembership(targetUid!, widget.foundationId), {'status': 'active', 'updatedAt': FieldValue.serverTimestamp()});
          }
        }
        if (projectRef != null) {
          final projectField = widget.isDeposit ? 'income' : 'expense';
          tx.update(projectRef, {
            projectField: FieldValue.increment(delta),
            'lastFinanceEntryId': widget.entryId,
            'lastFinanceCollection': widget.isDeposit ? 'deposits' : 'expenses',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        tx.set(fRef.collection('auditLogs').doc(), {'action': 'finance_edited', 'message': 'আর্থিক রেকর্ড ${money(oldAmount)} থেকে ${money(newAmount)} করা হয়েছে। কারণ: ${_reason.text.trim()}', 'actorUid': auth.currentUser?.uid, 'createdAt': FieldValue.serverTimestamp()});
      });
      if (mounted) { showMessage(context, 'হিসাব পরিবর্তন হয়েছে।'); Navigator.pop(context); }
    } catch (e) { if (mounted) showMessage(context, 'পরিবর্তন করা যায়নি: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('হিসাব সম্পাদনা')), body: ListView(padding: const EdgeInsets.all(18), children: [
        TextField(controller: _title, decoration: appInput('নাম')),
        const SizedBox(height: 12),
        TextField(controller: _amount, keyboardType: TextInputType.number, decoration: appInput('টাকার পরিমাণ')),
        const SizedBox(height: 12),
        TextField(controller: _reason, minLines: 2, maxLines: 4, decoration: appInput('পরিবর্তনের কারণ *')),
        const SizedBox(height: 18),
        PrimaryButton(text: 'পরিবর্তন সংরক্ষণ করুন', icon: Icons.save, onPressed: _busy ? null : _save),
        if (_busy) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: brandGreen))),
      ]));
}
