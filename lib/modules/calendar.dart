import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key, required this.foundationId, required this.role});
  final String foundationId;
  final String role;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = DateTime.now();

  static const _weekdays = ['রবি', 'সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি'];
  static const _months = [
    'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
    'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
  ];

  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: Store.foundation(widget.foundationId).collection('meetings').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('ক্যালেন্ডার লোড হয়নি: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: brandGreen));
          final docs = snapshot.data!.docs.where((doc) => doc.data()['startAt'] is Timestamp).toList();
          final meetingDates = <String>{};
          for (final doc in docs) {
            final date = (doc.data()['startAt'] as Timestamp).toDate();
            meetingDates.add(_key(date));
          }
          final selectedMeetings = docs.where((doc) => _key((doc.data()['startAt'] as Timestamp).toDate()) == _key(_selected)).toList()
            ..sort((a, b) => (a.data()['startAt'] as Timestamp).compareTo(b.data()['startAt'] as Timestamp));
          final days = DateTime(_month.year, _month.month + 1, 0).day;
          final offset = DateTime(_month.year, _month.month, 1).weekday % 7;
          final cells = <int?>[...List<int?>.filled(offset, null), ...List<int?>.generate(days, (i) => i + 1)];
          while (cells.length % 7 != 0) { cells.add(null); }

          return ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 18), children: [
            const PremiumPageHeader(title: 'ক্যালেন্ডার ও মিটিং', subtitle: 'তারিখ নির্বাচন করে সভা ও কার্যক্রম দেখুন', icon: Icons.calendar_month_rounded),
            const SizedBox(height: 12),
            AppCard(
              padding: 15,
              child: Column(children: [
                Row(children: [
                  const Icon(Icons.calendar_month_rounded, color: brandGreen, size: 24),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('ক্যালেন্ডার', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: ink))),
                  IconButton(onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)), icon: const Icon(Icons.chevron_left_rounded, color: brandGreen)),
                  Text('${_months[_month.month - 1]} ${_month.year}', style: const TextStyle(fontWeight: FontWeight.w800, color: darkGreen)),
                  IconButton(onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)), icon: const Icon(Icons.chevron_right_rounded, color: brandGreen)),
                ]),
                const SizedBox(height: 8),
                Row(children: _weekdays.map((day) => Expanded(child: Center(child: Text(day, style: const TextStyle(fontSize: 10, color: mutedText, fontWeight: FontWeight.w700))))).toList()),
                const SizedBox(height: 8),
                GridView.builder(
                  itemCount: cells.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 5, crossAxisSpacing: 4, childAspectRatio: 1.0),
                  itemBuilder: (context, index) {
                    final day = cells[index];
                    if (day == null) return const SizedBox.shrink();
                    final date = DateTime(_month.year, _month.month, day);
                    final selected = _key(date) == _key(_selected);
                    final today = _key(date) == _key(DateTime.now());
                    final hasMeeting = meetingDates.contains(_key(date));
                    return InkWell(
                      onTap: () => setState(() => _selected = date),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: selected ? brandGreen : (today ? paleGreen : Colors.transparent),
                          borderRadius: BorderRadius.circular(12),
                          border: today && !selected ? Border.all(color: brandGreen, width: 1) : null,
                        ),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text('$day', style: TextStyle(fontSize: 13, fontWeight: selected || today ? FontWeight.w900 : FontWeight.w600, color: selected ? Colors.white : ink)),
                          const SizedBox(height: 3),
                          Container(width: 5, height: 5, decoration: BoxDecoration(color: hasMeeting ? (selected ? Colors.white : const Color(0xFF16A45A)) : Colors.transparent, shape: BoxShape.circle)),
                        ]),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 9),
                const Row(children: [Icon(Icons.circle, size: 8, color: brandGreen), SizedBox(width: 5), Text('সভা বা মিটিং আছে', style: TextStyle(fontSize: 10, color: mutedText))]),
              ]),
            ),
            const SizedBox(height: 16),
            SectionTitle('নির্বাচিত দিনের সভা', trailing: Text(_dateLabel(_selected), style: const TextStyle(color: brandGreen, fontSize: 11, fontWeight: FontWeight.w700))),
            const SizedBox(height: 9),
            if (selectedMeetings.isEmpty)
              const AppCard(child: Row(children: [Icon(Icons.event_busy_rounded, color: mutedText, size: 26), SizedBox(width: 10), Expanded(child: Text('এই তারিখে কোনো সভা বা মিটিং নির্ধারিত নেই।', style: TextStyle(color: mutedText, fontSize: 12)))]))
            else
              ...selectedMeetings.map((doc) {
                final data = doc.data();
                final date = (data['startAt'] as Timestamp).toDate();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(width: 43, height: 43, decoration: BoxDecoration(color: paleGreen, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.event_available_rounded, color: brandGreen)),
                    const SizedBox(width: 11),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text((data['title'] ?? 'সভা').toString(), style: const TextStyle(fontWeight: FontWeight.w800, color: ink)),
                      const SizedBox(height: 4),
                      Text('${_timeLabel(date)}  •  ${data['location'] ?? 'স্থান উল্লেখ নেই'}', style: const TextStyle(fontSize: 11, color: mutedText)),
                      if ((data['description'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(data['description'].toString(), style: const TextStyle(fontSize: 12)),
                      ],
                    ])),
                  ])),
                );
              }),
            if (widget.role == 'president') ...[
              const SizedBox(height: 8),
              PrimaryButton(text: 'নতুন সভা নির্ধারণ করুন', icon: Icons.add_rounded, onPressed: () => goTo(context, CreateMeetingPage(foundationId: widget.foundationId))),
            ],
          ]);
        },
      );

  String _key(DateTime date) => '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  String _dateLabel(DateTime date) => '${date.day} ${_months[date.month - 1]} ${date.year}';
  String _timeLabel(DateTime date) => '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

class CreateMeetingPage extends StatefulWidget {
  const CreateMeetingPage({super.key, required this.foundationId});
  final String foundationId;

  @override
  State<CreateMeetingPage> createState() => _CreateMeetingPageState();
}

class _CreateMeetingPageState extends State<CreateMeetingPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  bool _busy = false;

  @override
  void dispose() { _title.dispose(); _description.dispose(); _location.dispose(); super.dispose(); }

  Future<void> _pickDate() async {
    final value = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 3650)));
    if (value != null) setState(() => _date = DateTime(value.year, value.month, value.day, _time.hour, _time.minute));
  }

  Future<void> _pickTime() async {
    final value = await showTimePicker(context: context, initialTime: _time);
    if (value != null) setState(() { _time = value; _date = DateTime(_date.year, _date.month, _date.day, value.hour, value.minute); });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final startAt = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
      await Store.foundation(widget.foundationId).collection('meetings').add({
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'location': _location.text.trim(),
        'startAt': Timestamp.fromDate(startAt),
        'createdBy': auth.currentUser?.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await Store.addAudit(widget.foundationId, 'meeting_created', 'নতুন সভা নির্ধারণ করা হয়েছে: ${_title.text.trim()}');
      if (mounted) { showMessage(context, 'সভা নির্ধারণ করা হয়েছে।'); Navigator.pop(context); }
    } catch (e) {
      if (mounted) showMessage(context, 'সভা সংরক্ষণ করা যায়নি: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('নতুন সভা নির্ধারণ')),
        body: Form(key: _formKey, child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 20), children: [
          const PremiumPageHeader(title: 'নতুন সভা নির্ধারণ', subtitle: 'তারিখ, সময় ও আলোচনার বিষয় ঠিক করুন', icon: Icons.event_available_rounded),
          const SizedBox(height: 14),
          TextFormField(controller: _title, decoration: appInput('সভার বিষয় *'), validator: (value) => value == null || value.trim().isEmpty ? 'সভার বিষয় লিখুন।' : null),
          const SizedBox(height: 12),
          TextFormField(controller: _description, minLines: 3, maxLines: 5, decoration: appInput('সভার বিস্তারিত')),
          const SizedBox(height: 12),
          TextFormField(controller: _location, decoration: appInput('সভার স্থান')),
          const SizedBox(height: 12),
          AppCard(child: Column(children: [
            ListTile(leading: const Icon(Icons.calendar_month_rounded, color: brandGreen), title: const Text('তারিখ'), subtitle: Text('${_date.day}-${_date.month}-${_date.year}'), trailing: const Icon(Icons.edit_calendar_rounded), onTap: _pickDate),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.schedule_rounded, color: brandGreen), title: const Text('সময়'), subtitle: Text(_time.format(context)), trailing: const Icon(Icons.access_time_rounded), onTap: _pickTime),
          ])),
          const SizedBox(height: 18),
          PrimaryButton(text: 'সভা সংরক্ষণ করুন', icon: Icons.check_rounded, onPressed: _busy ? null : _save),
          if (_busy) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: brandGreen))),
        ])),
      );
}
