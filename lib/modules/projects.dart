import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core.dart';


String _safeProjectCategory(dynamic raw) {
  final value = (raw ?? 'education').toString().toLowerCase();
  return const {'education', 'healthcare', 'relief', 'winter'}.contains(value) ? value : 'education';
}

class ProjectsPage extends StatelessWidget {
  const ProjectsPage({super.key, required this.foundationId, required this.role, required this.status});
  final String foundationId;
  final String role;
  final String status;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('প্রকল্পসমূহ')),
        body: status != 'active'
            ? const Center(child: Text('সদস্যপদ সক্রিয় হলে প্রকল্প দেখা যাবে।'))
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: Store.foundation(foundationId).collection('projects').orderBy('createdAt', descending: true).snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) return Center(child: Text('প্রকল্প লোড হয়নি: ${snapshot.error}'));
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
                  final docs = snapshot.data!.docs;
                  final activeCount = docs.where((doc) => doc.data()['status'] != 'closed').length;
                  final totalIncome = docs.fold<num>(0, (sum, doc) => sum + ((doc.data()['income'] ?? 0) as num));
                  final totalExpense = docs.fold<num>(0, (sum, doc) => sum + ((doc.data()['expense'] ?? 0) as num));
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(15, 15, 15, 20),
                    children: [
                      const PremiumPageHeader(title: 'মানবতার উদ্যোগ', subtitle: 'চলমান ও সম্পন্ন সব প্রকল্প', icon: Icons.volunteer_activism_rounded),
                      const SizedBox(height: 12),
                      AppCard(
                        child: Row(children: [
                          Container(width: 45, height: 45, decoration: BoxDecoration(color: paleGreen, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.volunteer_activism_rounded, color: brandGreen, size: 26)),
                          const SizedBox(width: 11),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('ফাউন্ডেশনের প্রকল্প', style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
                            Text('$activeCountটি চলমান প্রকল্প', style: const TextStyle(color: mutedText, fontSize: 11)),
                          ])),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(money(totalIncome), style: const TextStyle(color: brandGreen, fontWeight: FontWeight.w900)),
                            const Text('মোট সংগ্রহ', style: TextStyle(fontSize: 10, color: mutedText)),
                          ]),
                        ]),
                      ),
                      if (role == 'president') ...[
                        const SizedBox(height: 11),
                        PrimaryButton(text: 'নতুন প্রকল্প তৈরি করুন', icon: Icons.add_rounded, onPressed: () => goTo(context, CreateProjectPage(foundationId: foundationId))),
                      ],
                      const SizedBox(height: 14),
                      if (docs.isEmpty)
                        const AppCard(child: Padding(padding: EdgeInsets.symmetric(vertical: 22), child: Column(children: [Icon(Icons.folder_open_rounded, color: brandGreen, size: 38), SizedBox(height: 8), Text('এখনো কোনো প্রকল্প তৈরি হয়নি।')]))),
                      ...docs.map((doc) {
                        final project = doc.data();
                        final target = (project['target'] ?? 0) as num;
                        final income = (project['income'] ?? 0) as num;
                        final expense = (project['expense'] ?? 0) as num;
                        final progress = target <= 0 ? 0.0 : (income / target).clamp(0, 1).toDouble();
                        final closed = project['status'] == 'closed';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            padding: 0,
                            child: InkWell(
                              onTap: () => goTo(context, ProjectDetailsPage(foundationId: foundationId, projectId: doc.id, project: project, isPresident: role == 'president')),
                              borderRadius: BorderRadius.circular(18),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  ProjectArtwork(
                                    title: (project['name'] ?? 'প্রকল্প').toString(),
                                    category: (project['category'] ?? project['imageKey'])?.toString(),
                                    height: 142,
                                    borderRadius: 14,
                                  ),
                                  const SizedBox(height: 12),
                                  Row(children: [
                                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.folder_copy_rounded, color: Color(0xFFDF8A16), size: 24)),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text((project['name'] ?? 'প্রকল্প').toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: ink))),
                                    Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: closed ? const Color(0xFFF0F1F2) : paleGreen, borderRadius: BorderRadius.circular(25)), child: Text(closed ? 'সম্পন্ন/বন্ধ' : 'চলমান', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: closed ? mutedText : darkGreen))),
                                  ]),
                                  if ((project['description'] ?? '').toString().isNotEmpty) ...[
                                    const SizedBox(height: 9),
                                    Text(project['description'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: mutedText)),
                                  ],
                                  const SizedBox(height: 13),
                                  ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: progress, minHeight: 8, backgroundColor: paleGreen, color: brandGreen)),
                                  const SizedBox(height: 8),
                                  Row(children: [
                                    Expanded(child: _projectMetric('জমা', money(income), brandGreen)),
                                    Expanded(child: _projectMetric('লক্ষ্য', money(target), const Color(0xFF276AC2))),
                                    Expanded(child: _projectMetric('খরচ', money(expense), const Color(0xFFC44B4B))),
                                  ]),
                                  const SizedBox(height: 6),
                                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [const Text('বিস্তারিত দেখুন', style: TextStyle(fontSize: 11, color: brandGreen, fontWeight: FontWeight.w800)), const SizedBox(width: 4), const Icon(Icons.arrow_forward_rounded, size: 15, color: brandGreen)]),
                                ]),
                              ),
                            ),
                          ),
                        );
                      }),
                      if (docs.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text('সব প্রকল্পের মোট খরচ: ${money(totalExpense)}', textAlign: TextAlign.end, style: const TextStyle(fontSize: 11, color: mutedText))),
                    ],
                  );
                },
              ),
      );

  Widget _projectMetric(String title, String value, Color color) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 10, color: mutedText)), const SizedBox(height: 3), Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color))]);
}

class CreateProjectPage extends StatefulWidget {
  const CreateProjectPage({super.key, required this.foundationId});
  final String foundationId;
  @override
  State<CreateProjectPage> createState() => _CreateProjectPageState();
}

class _CreateProjectPageState extends State<CreateProjectPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _target = TextEditingController();
  final _lead = TextEditingController();
  String _category = 'education';
  bool _busy = false;

  @override
  void dispose() { _name.dispose(); _description.dispose(); _target.dispose(); _lead.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final ref = await Store.foundation(widget.foundationId).collection('projects').add({
        'name': _name.text.trim(),
        'description': _description.text.trim(),
        'target': num.parse(_target.text.trim()),
        'income': 0,
        'expense': 0,
        'leadName': _lead.text.trim(),
        'category': _category,
        'imageKey': _category,
        'status': 'active',
        'createdBy': auth.currentUser?.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await Store.addAudit(widget.foundationId, 'project_created', 'নতুন প্রকল্প তৈরি হয়েছে: ${_name.text.trim()}');
      if (mounted) { showMessage(context, 'প্রকল্প তৈরি হয়েছে: ${ref.id}'); Navigator.pop(context); }
    } catch (e) { if (mounted) showMessage(context, 'প্রকল্প তৈরি করা যায়নি: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('নতুন প্রকল্প')), body: Form(key: _form, child: ListView(padding: const EdgeInsets.all(18), children: [
        TextFormField(controller: _name, decoration: appInput('প্রকল্পের নাম *'), onChanged: (_) => setState(() {}), validator: (v) => v == null || v.trim().isEmpty ? 'নাম লিখুন' : null),
        const SizedBox(height: 12),
        TextFormField(controller: _description, minLines: 3, maxLines: 5, decoration: appInput('প্রকল্পের পরিচিতি')),
        const SizedBox(height: 12),
        TextFormField(controller: _target, keyboardType: TextInputType.number, decoration: appInput('লক্ষ্যমাত্রা (টাকা) *'), validator: (v) => v == null || num.tryParse(v) == null || num.parse(v) <= 0 ? 'সঠিক লক্ষ্য লিখুন' : null),
        const SizedBox(height: 12),
        TextFormField(controller: _lead, decoration: appInput('দায়িত্বপ্রাপ্ত ব্যক্তির নাম')),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          value: _category,
          decoration: appInput('প্রকল্পের ছবি ও ধরন'),
          items: const [
            DropdownMenuItem(value: 'education', child: Text('শিক্ষা সহায়তা')),
            DropdownMenuItem(value: 'healthcare', child: Text('চিকিৎসা সহায়তা')),
            DropdownMenuItem(value: 'relief', child: Text('ত্রাণ ও খাদ্য বিতরণ')),
            DropdownMenuItem(value: 'winter', child: Text('শীতবস্ত্র বিতরণ')),
          ],
          onChanged: (value) => setState(() => _category = value ?? 'education'),
        ),
        const SizedBox(height: 10),
        ProjectArtwork(title: _name.text.isEmpty ? 'প্রকল্প' : _name.text, category: _category, height: 150),
        const SizedBox(height: 18),
        PrimaryButton(text: 'প্রকল্প তৈরি করুন', icon: Icons.add, onPressed: _busy ? null : _save),
        if (_busy) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: brandGreen))),
      ])));
}

class ProjectDetailsPage extends StatelessWidget {
  const ProjectDetailsPage({super.key, required this.foundationId, required this.projectId, required this.project, required this.isPresident});
  final String foundationId;
  final String projectId;
  final Map<String, dynamic> project;
  final bool isPresident;

  Future<void> _close(BuildContext context) async {
    try {
      await Store.foundation(foundationId).collection('projects').doc(projectId).update({'status': 'closed', 'closedAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()});
      await Store.addAudit(foundationId, 'project_closed', 'প্রকল্প বন্ধ করা হয়েছে: ${project['name']}');
      if (context.mounted) showMessage(context, 'প্রকল্প বন্ধ হয়েছে। পুরোনো হিসাব সংরক্ষিত থাকবে।');
    } catch (e) { if (context.mounted) showMessage(context, 'প্রকল্প বন্ধ করা যায়নি: $e'); }
  }

  @override
  Widget build(BuildContext context) {
    final target = (project['target'] ?? 0) as num;
    final income = (project['income'] ?? 0) as num;
    final expense = (project['expense'] ?? 0) as num;
    final progress = target <= 0 ? 0.0 : (income / target).clamp(0, 1).toDouble();
    return Scaffold(appBar: AppBar(title: const Text('প্রকল্পের বিস্তারিত')), body: ListView(padding: const EdgeInsets.all(16), children: [
      ProjectArtwork(
        title: (project['name'] ?? 'প্রকল্প').toString(),
        category: (project['category'] ?? project['imageKey'])?.toString(),
        height: 205,
        borderRadius: 20,
      ),
      const SizedBox(height: 12),
      AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text((project['name'] ?? 'প্রকল্প').toString(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8), Text((project['description'] ?? '').toString()),
        const SizedBox(height: 18), LinearProgressIndicator(value: progress, minHeight: 10, color: brandGreen, backgroundColor: paleGreen),
        const SizedBox(height: 12), _row('লক্ষ্যমাত্রা', money(target)), _row('মোট জমা', money(income)), _row('মোট খরচ', money(expense)), _row('বর্তমান ব্যালেন্স', money(income - expense)), _row('দায়িত্বপ্রাপ্ত', project['leadName'] ?? '—'), _row('অবস্থা', project['status'] == 'closed' ? 'বন্ধ' : 'চলমান'),
      ])),
      if (isPresident && project['status'] != 'closed') ...[
        const SizedBox(height: 12),
        PrimaryButton(text: 'প্রকল্প সম্পাদনা করুন', icon: Icons.edit, onPressed: () => goTo(context, EditProjectPage(foundationId: foundationId, projectId: projectId, project: project))),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: () => _close(context), icon: const Icon(Icons.pause_circle_outline), label: const Text('প্রকল্প বন্ধ করুন'), style: OutlinedButton.styleFrom(foregroundColor: Colors.red)),
      ],
    ]));
  }

  Widget _row(String k, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [Expanded(child: Text(k, style: const TextStyle(color: Colors.black54))), Text(v, style: const TextStyle(fontWeight: FontWeight.bold))]));
}


class EditProjectPage extends StatefulWidget {
  const EditProjectPage({super.key, required this.foundationId, required this.projectId, required this.project});
  final String foundationId;
  final String projectId;
  final Map<String, dynamic> project;
  @override
  State<EditProjectPage> createState() => _EditProjectPageState();
}

class _EditProjectPageState extends State<EditProjectPage> {
  late final TextEditingController _name = TextEditingController(text: widget.project['name']?.toString() ?? '');
  late final TextEditingController _description = TextEditingController(text: widget.project['description']?.toString() ?? '');
  late final TextEditingController _target = TextEditingController(text: (widget.project['target'] ?? 0).toString());
  late final TextEditingController _lead = TextEditingController(text: widget.project['leadName']?.toString() ?? '');
  late String _category = _safeProjectCategory(widget.project['category'] ?? widget.project['imageKey']);
  bool _busy = false;
  @override
  void dispose() { _name.dispose(); _description.dispose(); _target.dispose(); _lead.dispose(); super.dispose(); }

  Future<void> _save() async {
    final target = num.tryParse(_target.text.trim());
    if (_name.text.trim().isEmpty || target == null || target <= 0) { showMessage(context, 'প্রকল্পের নাম ও সঠিক লক্ষ্যমাত্রা লিখুন।'); return; }
    setState(() => _busy = true);
    try {
      await Store.foundation(widget.foundationId).collection('projects').doc(widget.projectId).update({
        'name': _name.text.trim(), 'description': _description.text.trim(), 'target': target,
        'leadName': _lead.text.trim(), 'category': _category, 'imageKey': _category, 'updatedAt': FieldValue.serverTimestamp(),
      });
      await Store.addAudit(widget.foundationId, 'project_edited', 'প্রকল্প সম্পাদনা করা হয়েছে: ${_name.text.trim()}');
      if (mounted) { showMessage(context, 'প্রকল্প আপডেট হয়েছে।'); Navigator.pop(context); }
    } catch (e) { if (mounted) showMessage(context, 'প্রকল্প আপডেট করা যায়নি: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('প্রকল্প সম্পাদনা')), body: ListView(padding: const EdgeInsets.all(18), children: [
        TextField(controller: _name, decoration: appInput('প্রকল্পের নাম'), onChanged: (_) => setState(() {})),
        const SizedBox(height: 12), TextField(controller: _description, minLines: 3, maxLines: 5, decoration: appInput('প্রকল্পের পরিচিতি')),
        const SizedBox(height: 12), TextField(controller: _target, keyboardType: TextInputType.number, decoration: appInput('লক্ষ্যমাত্রা')),
        const SizedBox(height: 12), TextField(controller: _lead, decoration: appInput('দায়িত্বপ্রাপ্ত ব্যক্তি')),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          value: _category,
          decoration: appInput('প্রকল্পের ছবি ও ধরন'),
          items: const [
            DropdownMenuItem(value: 'education', child: Text('শিক্ষা সহায়তা')),
            DropdownMenuItem(value: 'healthcare', child: Text('চিকিৎসা সহায়তা')),
            DropdownMenuItem(value: 'relief', child: Text('ত্রাণ ও খাদ্য বিতরণ')),
            DropdownMenuItem(value: 'winter', child: Text('শীতবস্ত্র বিতরণ')),
          ],
          onChanged: (value) => setState(() => _category = value ?? 'education'),
        ),
        const SizedBox(height: 10),
        ProjectArtwork(title: _name.text.isEmpty ? 'প্রকল্প' : _name.text, category: _category, height: 150),
        const SizedBox(height: 18), PrimaryButton(text: 'পরিবর্তন সংরক্ষণ করুন', icon: Icons.save, onPressed: _busy ? null : _save),
      ]));
}
