import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core.dart';
import 'admin_reports.dart';
import 'calendar.dart';
import 'communication.dart';
import 'finance.dart';
import 'members_roles.dart';
import 'projects.dart';

class FoundationShell extends StatefulWidget {
  const FoundationShell({super.key, required this.foundationId});
  final String foundationId;

  @override
  State<FoundationShell> createState() => _FoundationShellState();
}

class _FoundationShellState extends State<FoundationShell> {
  int _index = 0;

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: Store.foundation(widget.foundationId).snapshots(),
      builder: (context, foundationSnapshot) {
        if (foundationSnapshot.hasError) {
          return Scaffold(body: Center(child: Text('ফাউন্ডেশন লোড করা যায়নি: ${foundationSnapshot.error}')));
        }
        if (!foundationSnapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: brandGreen)));
        }
        if (!foundationSnapshot.data!.exists) {
          return const Scaffold(body: Center(child: Text('ফাউন্ডেশন পাওয়া যায়নি।')));
        }
        final foundation = FoundationInfo.fromDoc(foundationSnapshot.data!);
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: Store.member(widget.foundationId, uid).snapshots(),
          builder: (context, memberSnapshot) {
            if (!memberSnapshot.hasData) {
              return const Scaffold(body: Center(child: CircularProgressIndicator(color: brandGreen)));
            }
            final member = memberSnapshot.data!.data();
            if (member == null) {
              return const Scaffold(body: Center(child: Text('এই ফাউন্ডেশনে আপনার সদস্যপদ পাওয়া যায়নি।')));
            }
            final role = (member['role'] ?? 'member').toString();
            final status = (member['status'] ?? 'pending_payment').toString();
            if (!const ['active', 'pending_payment'].contains(status)) {
              return Scaffold(
                appBar: AppBar(title: Text(foundation.name)),
                body: Center(child: Padding(padding: const EdgeInsets.all(26), child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(status == 'suspended' ? Icons.pause_circle_outline_rounded : Icons.person_off_outlined, color: const Color(0xFFB7791F), size: 54),
                  const SizedBox(height: 12),
                  Text(status == 'suspended' ? 'আপনার সদস্যপদ সাময়িকভাবে নিষ্ক্রিয়।' : 'এই ফাউন্ডেশনে আপনার সদস্যপদ আর সক্রিয় নেই।', textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: darkGreen)),
                  const SizedBox(height: 8),
                  const Text('বিস্তারিত জানতে ফাউন্ডেশনের সভাপতির সঙ্গে যোগাযোগ করুন। আপনার আগের হিসাব সংরক্ষিত আছে।', textAlign: TextAlign.center, style: TextStyle(color: mutedText)),
                  const SizedBox(height: 18),
                  PrimaryButton(text: 'ফাউন্ডেশনের তালিকায় ফিরে যান', icon: Icons.arrow_back_rounded, onPressed: () => Navigator.of(context).pop()),
                ]))),
              );
            }
            final permissions = Map<String, dynamic>.from(member['permissions'] ?? {});
            final roles = memberRoles(member);
            final isPresident = roles.contains('president');
            final isCashier = roles.contains('cashier');
            final isAdmin = roles.contains('admin');
            final membershipActive = status == 'active';
            final canManageMembers = membershipActive && (isPresident || permissions['manageMembers'] == true);
            final canManageFinance = membershipActive && (isPresident || isCashier || permissions['manageFinance'] == true);
            final canManageNotices = membershipActive && (isPresident || permissions['manageNotices'] == true);
            final canOpenAdmin = membershipActive && (isPresident || (isAdmin && permissions.values.any((value) => value == true)));
            if (foundation.settings['paused'] == true && !isPresident) {
              return Scaffold(
                appBar: AppBar(title: Text(foundation.name)),
                body: Center(child: Padding(padding: const EdgeInsets.all(26), child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.pause_circle_outline_rounded, color: Color(0xFFB7791F), size: 56),
                  const SizedBox(height: 12),
                  const Text('ফাউন্ডেশনের কার্যক্রম সাময়িকভাবে বিরতিতে আছে।', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: darkGreen)),
                  const SizedBox(height: 8),
                  const Text('সভাপতি কার্যক্রম পুনরায় চালু করলে আপনি আবার সব সুবিধা ব্যবহার করতে পারবেন।', textAlign: TextAlign.center, style: TextStyle(color: mutedText)),
                  const SizedBox(height: 18),
                  PrimaryButton(text: 'ফাউন্ডেশনের তালিকায় ফিরে যান', icon: Icons.arrow_back_rounded, onPressed: () => Navigator.of(context).pop()),
                ]))),
              );
            }

            final pages = <Widget>[
              _DashboardHome(
                foundation: foundation,
                member: member,
                onMembers: () => _select(1),
                onProjects: () => goTo(context, ProjectsPage(foundationId: widget.foundationId, role: role, status: status)),
                onCalendar: () => _select(2),
                onNotices: () => goTo(context, NoticesPage(foundationId: widget.foundationId, role: role)),
                onChat: () => _select(4),
                onAdmin: () => goTo(context, isPresident ? AdminSettingsPage(foundation: foundation, role: role) : AdminWorkspacePage(foundation: foundation, role: role, permissions: permissions)),
                onFinance: () => goTo(context, FinancePage(
                  foundationId: widget.foundationId,
                  role: role,
                  status: status,
                  canWrite: canManageFinance,
                  canViewAllDeposits: isPresident || isCashier,
                  canManageExpenses: isPresident || isCashier,
                )),
                onPolls: () => goTo(context, PollsPage(foundationId: widget.foundationId, role: role)),
                onMore: () => _select(5),
                onProfile: () => goTo(context, MyProfilePage(foundationId: widget.foundationId)),
                showAdmin: canOpenAdmin,
              ),
              MembersPage(
                foundationId: widget.foundationId,
                role: role,
                status: status,
                canManage: canManageMembers,
              ),
              CalendarPage(foundationId: widget.foundationId, role: role),
              ReportsPage(foundation: foundation, embedded: true),
              GroupListPage(foundationId: widget.foundationId, role: role, embedded: true),
              FoundationMorePage(
                foundation: foundation,
                role: role,
                status: status,
                permissions: permissions,
                additionalRoles: List<String>.from(member['additionalRoles'] ?? const <String>[]),
              ),
            ];

            return Scaffold(
              appBar: _index == 0 ? null : AppBar(
                toolbarHeight: 68,
                leadingWidth: 58,
                leading: Padding(
                  padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
                  child: Container(
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.volunteer_activism_rounded, color: brandGreen, size: 28),
                  ),
                ),
                titleSpacing: 8,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_pageTitle(foundation.name), maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    Text(_index == 0 ? 'সাথে আছি, পাশে আছি' : '${foundation.name} • ${foundation.id}', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                  ],
                ),
                actions: [
                  if (status == 'active')
                    IconButton(
                      tooltip: 'নোটিফিকেশন',
                      onPressed: () => goTo(context, NoticesPage(foundationId: widget.foundationId, role: role)),
                      icon: const Icon(Icons.notifications_none_rounded),
                    ),
                  IconButton(
                    tooltip: 'প্রোফাইল',
                    onPressed: () => goTo(context, MyProfilePage(foundationId: widget.foundationId)),
                    icon: const Icon(Icons.account_circle_outlined),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              body: IndexedStack(index: status == 'active' ? _index : 0, children: pages),
              bottomNavigationBar: _PremiumBottomBar(
                selectedIndex: _index,
                isActive: status == 'active',
                onSelect: _select,
                onOpenMyDeposits: () => goTo(context, FinancePage(foundationId: widget.foundationId, role: role, status: status, canWrite: false, canViewAllDeposits: false, canManageExpenses: false)),
                onAdd: () => _showAddActions(
                  context,
                  foundation: foundation,
                  role: role,
                  status: status,
                  canManageFinance: canManageFinance,
                  canManageNotices: canManageNotices,
                  additionalRoles: List<String>.from(member['additionalRoles'] ?? const <String>[]),
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _pageTitle(String foundationName) => switch (_index) {
        1 => 'সদস্য তালিকা',
        2 => 'ক্যালেন্ডার ও মিটিং',
        3 => 'রিপোর্ট ও হিসাব',
        4 => 'গ্রুপ চ্যাট',
        5 => 'আরও সুবিধা',
        _ => foundationName,
      };

  Future<void> _showAddActions(
    BuildContext context, {
    required FoundationInfo foundation,
    required String role,
    required String status,
    required bool canManageFinance,
    required bool canManageNotices,
    required List<String> additionalRoles,
  }) async {
    final currentMember = {'role': role, 'additionalRoles': additionalRoles};
    final isPresident = memberHasRole(currentMember, 'president');
    final isCashier = memberHasRole(currentMember, 'cashier');
    final actions = <_AddAction>[
      if (canManageFinance && status == 'active')
        _AddAction('জমা যুক্ত করুন', Icons.add_card_rounded, () => goTo(context, AddFinanceEntryPage(foundationId: foundation.id, isDeposit: true))),
      if (canManageFinance && (isPresident || isCashier))
        _AddAction('খরচ যুক্ত করুন', Icons.receipt_long_rounded, () => goTo(context, AddFinanceEntryPage(foundationId: foundation.id, isDeposit: false))),
      if (isPresident)
        _AddAction('নতুন প্রকল্প', Icons.volunteer_activism_rounded, () => goTo(context, CreateProjectPage(foundationId: foundation.id))),
      if (canManageNotices)
        _AddAction('নতুন নোটিশ', Icons.campaign_rounded, () => goTo(context, CreateNoticePage(foundationId: foundation.id))),
      if (isPresident)
        _AddAction('নতুন সভা', Icons.event_available_rounded, () => goTo(context, CreateMeetingPage(foundationId: foundation.id))),
    ];

    if (actions.isEmpty) {
      showMessage(context, 'আপনার অ্যাকাউন্টে নতুন তথ্য যোগ করার অনুমতি নেই।');
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xFFF8FCF9),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('নতুন তথ্য যোগ করুন', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: darkGreen)),
              const SizedBox(height: 12),
              ...actions.map((action) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: 4,
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: paleGreen, child: Icon(action.icon, color: brandGreen)),
                    title: Text(action.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      action.run();
                    },
                  ),
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddAction {
  const _AddAction(this.label, this.icon, this.run);
  final String label;
  final IconData icon;
  final VoidCallback run;
}

class _PremiumBottomBar extends StatelessWidget {
  const _PremiumBottomBar({required this.selectedIndex, required this.isActive, required this.onSelect, required this.onAdd, required this.onOpenMyDeposits});
  final int selectedIndex;
  final bool isActive;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  final VoidCallback onOpenMyDeposits;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(3, 5, 3, 3),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            boxShadow: [BoxShadow(color: darkGreen.withOpacity(.10), blurRadius: 20, offset: const Offset(0, -4))],
          ),
          child: isActive
              ? Row(children: [
                  _item(Icons.home_outlined, Icons.home_rounded, 'ড্যাশবোর্ড', 0),
                  _item(Icons.groups_outlined, Icons.groups_rounded, 'সদস্য', 1),
                  _item(Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'ক্যালেন্ডার', 2),
                  Expanded(child: Center(child: InkWell(onTap: onAdd, customBorder: const CircleBorder(), child: Container(
                    width: 54, height: 54,
                    decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xFF18C95B), brandGreen]), boxShadow: [BoxShadow(color: brandGreen.withOpacity(.28), blurRadius: 12, offset: const Offset(0, 5))]),
                    child: const Icon(Icons.add_rounded, color: Colors.white, size: 34),
                  )))),
                  _item(Icons.bar_chart_outlined, Icons.bar_chart_rounded, 'রিপোর্ট', 3),
                  _item(Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'চ্যাট', 4),
                  _item(Icons.more_horiz_rounded, Icons.more_horiz_rounded, 'আরও', 5),
                ])
              : Row(children: [
                  _item(Icons.home_outlined, Icons.home_rounded, 'ড্যাশবোর্ড', 0),
                  Expanded(child: InkWell(onTap: onOpenMyDeposits, borderRadius: BorderRadius.circular(13), child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 5),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.account_balance_wallet_outlined, color: brandGreen, size: 22), SizedBox(height: 3), Text('আমার জমা', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: brandGreen))]),
                  ))),
                ]),
        ),
      );

  Widget _item(IconData icon, IconData selectedIcon, String label, int index) {
    final selected = selectedIndex == index;
    return Expanded(child: InkWell(
      onTap: () => onSelect(index),
      borderRadius: BorderRadius.circular(14),
      child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(selected ? selectedIcon : icon, color: selected ? brandGreen : const Color(0xFF536276), size: 22),
        const SizedBox(height: 3),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5, fontWeight: selected ? FontWeight.w800 : FontWeight.w500, color: selected ? brandGreen : const Color(0xFF536276))),
        const SizedBox(height: 2),
        AnimatedContainer(duration: const Duration(milliseconds: 180), height: 3, width: selected ? 23 : 0, decoration: BoxDecoration(color: brandGreen, borderRadius: BorderRadius.circular(5))),
      ])),
    ));
  }
}

class _DashboardHome extends StatelessWidget {
  const _DashboardHome({
    required this.foundation,
    required this.member,
    required this.onMembers,
    required this.onProjects,
    required this.onCalendar,
    required this.onNotices,
    required this.onChat,
    required this.onAdmin,
    required this.onFinance,
    required this.onPolls,
    required this.onMore,
    required this.onProfile,
    required this.showAdmin,
    this.previewMode = false,
  });

  final FoundationInfo foundation;
  final Map<String, dynamic> member;
  final VoidCallback onMembers;
  final VoidCallback onProjects;
  final VoidCallback onCalendar;
  final VoidCallback onNotices;
  final VoidCallback onChat;
  final VoidCallback onAdmin;
  final VoidCallback onFinance;
  final VoidCallback onPolls;
  final VoidCallback onMore;
  final VoidCallback onProfile;
  final bool showAdmin;
  final bool previewMode;

  @override
  Widget build(BuildContext context) {
    final status = (member['status'] ?? 'pending_payment').toString();
    final role = (member['role'] ?? 'member').toString();
    final name = (member['displayName'] ?? auth.currentUser?.displayName ?? 'সদস্য').toString();
    final deposited = (member['depositedTotal'] ?? 0) as num;
    final remaining = (100 - deposited).clamp(0, 100);
    final joinedAt = member['joinedAt'];
    final joinedText = joinedAt is Timestamp ? _date(joinedAt.toDate()) : 'তথ্য নেই';

    return Container(
      color: darkGreen,
      child: SafeArea(
        child: ColoredBox(
          color: pageBackground,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _DashboardBrandHeader(
                foundationName: foundation.name,
                onNotifications: onNotices,
                onSettings: onMore,
                showStatusBar: previewMode,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 8, 9, 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InkWell(
                      onTap: onProfile,
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFD7E5F1)),
                          boxShadow: [BoxShadow(color: const Color(0xFF173C59).withOpacity(.08), blurRadius: 16, offset: const Offset(0, 5))],
                        ),
                        child: Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                _MemberAvatar(member: member, radius: 27),
                                Positioned(
                                  right: -1,
                                  bottom: -1,
                                  child: Container(
                                    width: 23,
                                    height: 23,
                                    decoration: BoxDecoration(color: const Color(0xFF16A34A), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                                    child: const Icon(Icons.check_rounded, color: Colors.white, size: 15),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: ink, fontWeight: FontWeight.w900)),
                                const SizedBox(height: 3),
                                Row(children: [
                                  Flexible(child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: const Color(0xFFDDF7E6), borderRadius: BorderRadius.circular(20)), child: Text(_role(role), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: darkGreen, fontWeight: FontWeight.w800)))),
                                  const SizedBox(width: 5),
                                  if (status == 'active') const Icon(Icons.verified_rounded, color: Color(0xFF16A34A), size: 17),
                                ]),
                                const SizedBox(height: 3),
                                Row(children: [
                                  const Icon(Icons.calendar_month_rounded, color: brandGreen, size: 13),
                                  const SizedBox(width: 5),
                                  Expanded(child: Text('যোগদানের তারিখ: $joinedText', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: mutedText, fontWeight: FontWeight.w600))),
                                ]),
                              ]),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              constraints: const BoxConstraints(minWidth: 76),
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
                              decoration: BoxDecoration(color: const Color(0xFFE5F7EC), borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFFB9E9CC))),
                              child: Column(children: [
                                const Text('ফাউন্ডেশন ID', style: TextStyle(fontSize: 9, color: darkGreen, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 3),
                                Text(foundation.id, textAlign: TextAlign.center, style: const TextStyle(fontSize: 9, color: brandGreen, fontWeight: FontWeight.w900)),
                              ]),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (status == 'pending_payment') ...[
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(color: const Color(0xFFFFF8E8), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFF0D99B)), boxShadow: [BoxShadow(color: const Color(0xFF9B6B00).withOpacity(.05), blurRadius: 12, offset: const Offset(0, 4))]),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Row(children: [Icon(Icons.workspace_premium_rounded, color: Color(0xFF9B6B00)), SizedBox(width: 8), Text('সদস্যপদ সক্রিয় করার অগ্রগতি', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF765000)))]),
                          const SizedBox(height: 9),
                          Text('আপনার জমা ${money(deposited)} / ৳১০০', style: const TextStyle(fontWeight: FontWeight.w800, color: ink)),
                          const SizedBox(height: 8),
                          ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: (deposited / 100).clamp(0, 1).toDouble(), minHeight: 9, backgroundColor: const Color(0xFFEFE3C8), color: const Color(0xFFB98514))),
                          const SizedBox(height: 7),
                          Text(remaining == 0 ? 'আপনার সদস্যপদ সক্রিয় হওয়ার অপেক্ষায়।' : 'সক্রিয় করতে আরও ${money(remaining)} জমা প্রয়োজন।', style: const TextStyle(fontSize: 12, color: Color(0xFF765000), fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          const Text('আপনার সদস্যপদ সম্পূর্ণ সক্রিয় করতে কমপক্ষে ১০০ টাকা জমা দিতে হবে। ১০০ টাকা পূর্ণ না হওয়া পর্যন্ত আপনি অ্যাপের সকল সদস্য-সুবিধা ব্যবহার করতে পারবেন না। তবে ফাউন্ডেশনের সাধারণ তথ্য ও আপনার নিজের জমার হিসাব দেখতে পারবেন।', style: TextStyle(fontSize: 11.5, color: mutedText, height: 1.45)),
                        ]),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (status == 'active')
                      InkWell(
                        onTap: onFinance,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF11B94F), Color(0xFF006F38)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(21), boxShadow: [BoxShadow(color: brandGreen.withOpacity(.22), blurRadius: 16, offset: const Offset(0, 6))]),
                          child: Row(children: [
                            Container(width: 42, height: 42, decoration: BoxDecoration(color: Colors.white.withOpacity(.16), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 25)),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('আমার মোট জমা', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)), const SizedBox(height: 1), Text(money(deposited), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900))])),
                            Container(width: 1, height: 34, color: Colors.white38),
                            const SizedBox(width: 8),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('ফাউন্ডেশনের ব্যালেন্স', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)), const SizedBox(height: 1), Text(money(foundation.totalBalance), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900))])),
                            const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 21),
                          ]),
                        ),
                      )
                    else
                      InkWell(onTap: onFinance, borderRadius: BorderRadius.circular(18), child: AppCard(child: Row(children: [const Icon(Icons.account_balance_wallet_rounded, color: brandGreen, size: 30), const SizedBox(width: 11), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('আমার মোট জমা', style: TextStyle(fontSize: 12, color: mutedText)), Text(money(deposited), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: brandGreen))])), const Text('বিস্তারিত দেখুন', style: TextStyle(fontSize: 11, color: brandGreen, fontWeight: FontWeight.w800)), const Icon(Icons.chevron_right_rounded, color: brandGreen)]))),
                    const SizedBox(height: 9),
                    if (status == 'active') ...[
                      const SizedBox(height: 7),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 9,
                        childAspectRatio: 3.72,
                        children: [
                          _DashboardShortcut(label: 'সদস্য তালিকা', subtitle: 'সকল সদস্য দেখুন', icon: Icons.groups_rounded, color: const Color(0xFF168A53), onTap: onMembers),
                          _DashboardShortcut(label: 'প্রকল্পসমূহ', subtitle: 'চলমান প্রকল্প দেখুন', icon: Icons.folder_copy_rounded, color: const Color(0xFFE78B12), onTap: onProjects),
                          _DashboardShortcut(label: 'ক্যালেন্ডার ও মিটিং', subtitle: 'তারিখ ও সভা দেখুন', icon: Icons.calendar_month_rounded, color: const Color(0xFF2878D7), onTap: onCalendar),
                          _DashboardShortcut(label: 'নোটিশ', subtitle: 'সাম্প্রতিক নোটিশ দেখুন', icon: Icons.campaign_rounded, color: const Color(0xFF0C9A8B), onTap: onNotices),
                          _DashboardShortcut(label: 'গ্রুপ চ্যাট', subtitle: 'সদস্যদের সাথে কথা বলুন', icon: Icons.forum_rounded, color: const Color(0xFF198C79), onTap: onChat),
                          if (showAdmin)
                            _DashboardShortcut(label: 'অ্যাডমিন প্যানেল', subtitle: 'অনুমোদিত প্রশাসকদের জন্য', icon: Icons.admin_panel_settings_rounded, color: const Color(0xFFB98514), onTap: onAdmin)
                          else
                            _DashboardShortcut(label: 'ভোট ও সিদ্ধান্ত', subtitle: 'গুরুত্বপূর্ণ বিষয়ে মত দিন', icon: Icons.how_to_vote_rounded, color: const Color(0xFF2374C6), onTap: onPolls),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            _MiniSectionHeading(title: 'চলমান প্রকল্প', onTap: onProjects),
                            const SizedBox(height: 3),
                            previewMode ? _PreviewLatestProjects(onTap: onProjects) : _LatestProjects(foundationId: foundation.id, onTap: onProjects),
                          ])),
                          const SizedBox(width: 7),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            _MiniSectionHeading(title: 'সর্বশেষ নোটিশ', onTap: onNotices),
                            const SizedBox(height: 3),
                            previewMode ? const _PreviewLatestNotice() : _LatestNotice(foundationId: foundation.id, onTap: onNotices),
                          ])),
                        ],
                      ),
                      const SizedBox(height: 6),
                      previewMode ? const _PreviewRecentActivity() : _RecentMemberActivity(foundationId: foundation.id, uid: auth.currentUser!.uid),
                    ] else ...[
                      AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('ফাউন্ডেশনের পরিচিতি', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: darkGreen)), const SizedBox(height: 7), Text(foundation.name, style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 4), Text(foundation.description.isEmpty ? 'পরিচিতি যোগ করা হয়নি।' : foundation.description, style: const TextStyle(fontSize: 12, color: mutedText)), if (foundation.address.isNotEmpty) ...[const SizedBox(height: 7), Text(foundation.address, style: const TextStyle(fontSize: 11, color: mutedText))]])),
                      const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _role(String role) => switch (role) {
        'president' => 'সভাপতি',
        'cashier' => 'ক্যাশিয়ার',
        'vicePresident' => 'সহ-সভাপতি',
        'generalSecretary' => 'সাধারণ সম্পাদক',
        'admin' => 'অ্যাডমিন',
        _ => 'সাধারণ সদস্য',
      };

  String _date(DateTime date) => '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
}

class _MiniSectionHeading extends StatelessWidget {
  const _MiniSectionHeading({required this.title, required this.onTap});
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isProject = title.contains('প্রকল্প');
    return Material(
      color: brandGreen,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF16B94D), Color(0xFF08713A)]),
            borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
          ),
          child: Row(children: [
            Icon(isProject ? Icons.emoji_events_rounded : Icons.campaign_rounded, color: Colors.white, size: 13),
            const SizedBox(width: 4),
            Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.white))),
            const Text('দেখুন ›', style: TextStyle(fontSize: 7.8, color: Colors.white, fontWeight: FontWeight.w800)),
          ]),
        ),
      ),
    );
  }
}

class _DashboardBrandHeader extends StatelessWidget {
  const _DashboardBrandHeader({required this.foundationName, required this.onNotifications, required this.onSettings, this.showStatusBar = false});
  final String foundationName;
  final VoidCallback onNotifications;
  final VoidCallback onSettings;
  final bool showStatusBar;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(14, showStatusBar ? 5 : 7, 9, 9),
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF16C653), Color(0xFF078C43), Color(0xFF045B34)]),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
          boxShadow: [BoxShadow(color: Color(0x26045B34), blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (showStatusBar) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 1, 12, 5),
              child: Row(children: [
                Text('9:41', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                Spacer(),
                Icon(Icons.signal_cellular_alt_rounded, color: Colors.white, size: 14),
                SizedBox(width: 5),
                Icon(Icons.wifi_rounded, color: Colors.white, size: 14),
                SizedBox(width: 5),
                Icon(Icons.battery_full_rounded, color: Colors.white, size: 17),
                SizedBox(width: 3),
                Text('100%', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)),
              ]),
            ),
          ],
          Row(children: [
            Container(
              width: 56,
              height: 56,
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: ClipOval(child: Image.asset('assets/images/foundation_logo.png', fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.volunteer_activism_rounded, color: brandGreen, size: 39))),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(foundationName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: .1)),
              const SizedBox(height: 3),
              const Text('সাথে আছি, পাশে আছি', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
            ])),
            _HeaderAction(icon: Icons.notifications_rounded, onTap: onNotifications, badge: showStatusBar ? '3' : null),
            const SizedBox(width: 4),
            _HeaderAction(icon: Icons.settings_rounded, onTap: onSettings),
          ]),
        ]),
      );
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({required this.icon, required this.onTap, this.badge});
  final IconData icon;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onTap,
        tooltip: 'খুলুন',
        icon: Stack(clipBehavior: Clip.none, children: [
          Icon(icon, color: Colors.white, size: 21),
          if (badge != null)
            Positioned(
              right: -8,
              top: -8,
              child: Container(
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: const BoxDecoration(color: Color(0xFFEF263B), shape: BoxShape.circle),
                child: Text(badge!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
              ),
            ),
        ]),
      );
}

class _RecentMemberActivity extends StatelessWidget {
  const _RecentMemberActivity({required this.foundationId, required this.uid});
  final String foundationId;
  final String uid;

  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: Store.foundation(foundationId).collection('deposits').where('memberUid', isEqualTo: uid).orderBy('createdAt', descending: true).limit(1).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return _activityCard('সাম্প্রতিক কার্যক্রম এখন দেখানো যাচ্ছে না।', '');
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _activityCard('আপনার সাম্প্রতিক জমার তথ্য এখানে দেখা যাবে।', '');
          }
          final data = snapshot.data!.docs.first.data();
          final amount = (data['amount'] ?? 0) as num;
          final createdAt = data['createdAt'];
          final dateText = createdAt is Timestamp ? _dateTime(createdAt.toDate()) : 'সাম্প্রতিক';
          return _activityCard('আপনার জমার হিসাব আপডেট হয়েছে • ${money(amount)}', dateText);
        },
      );

  Widget _activityCard(String message, String dateText) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(color: const Color(0xFFEAF8EF), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFD2EBDD))),
        child: Row(children: [
          const Icon(Icons.bar_chart_rounded, color: brandGreen, size: 17),
          const SizedBox(width: 6),
          Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('সাম্প্রতিক কার্যক্রম', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: darkGreen)),
            Text(message, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 7.5, fontWeight: FontWeight.w700, color: ink)),
          ])),
          if (dateText.isNotEmpty) Text(dateText, style: const TextStyle(fontSize: 7.4, color: mutedText)),
        ]),
      );

  String _dateTime(DateTime date) => '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
}

class DashboardVisualPreviewApp extends StatelessWidget {
  const DashboardVisualPreviewApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'ফাউন্ডেশন ড্যাশবোর্ড UI Preview',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: brandGreen, primary: brandGreen, surface: Colors.white),
          scaffoldBackgroundColor: pageBackground,
          textTheme: ThemeData.light().textTheme.apply(bodyColor: ink, displayColor: darkGreen),
        ),
        home: const _DashboardVisualPreviewShell(),
      );
}

class _DashboardVisualPreviewShell extends StatelessWidget {
  const _DashboardVisualPreviewShell();

  static final FoundationInfo _foundation = FoundationInfo(
    id: 'NUR-100025',
    name: 'নূরী ফাউন্ডেশন',
    description: 'মানবতার সেবায়, একসাথে এগিয়ে চলি।',
    address: 'রাজশাহী, বাংলাদেশ',
    ownerUid: 'visual-preview-owner',
    memberCount: 156,
    totalDeposits: 5000,
    totalExpenses: 2250,
    totalBalance: 2750,
    createdAt: DateTime(2020, 1, 1),
  );

  static final Map<String, dynamic> _member = {
    'displayName': 'Md. Nahid Hasan',
    'role': 'member',
    'status': 'active',
    'depositedTotal': 1000,
    'joinedAt': Timestamp.fromDate(DateTime(2025, 1, 1)),
    'previewPhotoAsset': 'assets/images/demo_member_avatar.png',
    'permissions': <String, dynamic>{},
    'additionalRoles': <String>[],
  };

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Colors.white,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Scaffold(
            body: _DashboardHome(
              foundation: _foundation,
              member: _member,
              onMembers: () {},
              onProjects: () {},
              onCalendar: () {},
              onNotices: () {},
              onChat: () {},
              onAdmin: () {},
              onFinance: () {},
              onPolls: () {},
              onMore: () {},
              onProfile: () {},
              showAdmin: false,
              previewMode: true,
            ),
            bottomNavigationBar: _PremiumBottomBar(
              selectedIndex: 0,
              isActive: true,
              onSelect: (_) {},
              onOpenMyDeposits: () {},
              onAdd: () {},
            ),
          ),
        ),
      );
}

class _PreviewLatestProjects extends StatelessWidget {
  const _PreviewLatestProjects({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _MiniProjectCard(
        onTap: onTap,
        name: 'শিক্ষা সহায়তা প্রকল্প',
        category: 'education',
        progress: .70,
        target: 100000,
        income: 70000,
      );
}

class _MiniProjectCard extends StatelessWidget {
  const _MiniProjectCard({
    required this.onTap,
    required this.name,
    required this.category,
    required this.progress,
    required this.target,
    required this.income,
  });

  final VoidCallback onTap;
  final String name;
  final String? category;
  final double progress;
  final num target;
  final num income;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 72,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderGreen),
                boxShadow: [BoxShadow(color: darkGreen.withOpacity(.05), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              child: Row(children: [
                SizedBox(width: 57, height: 62, child: ProjectArtwork(title: name, category: category, height: 62, borderRadius: 9)),
                const SizedBox(width: 5),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, height: 1.12, fontWeight: FontWeight.w900, color: ink)),
                    const SizedBox(height: 4),
                    ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: progress, minHeight: 4, backgroundColor: paleGreen, color: brandGreen)),
                    const SizedBox(height: 4),
                    Text('লক্ষ্য ${money(target)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 7.4, color: mutedText)),
                    Text('জমা ${money(income)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 7.4, color: darkGreen, fontWeight: FontWeight.w800)),
                  ],
                )),
              ]),
            ),
          ),
        ),
      );
}

class _PreviewLatestNotice extends StatelessWidget {
  const _PreviewLatestNotice();

  @override
  Widget build(BuildContext context) => const _MiniNoticeCard(
        title: 'আগামী ১৮ ডিসেম্বর সাধারণ সভা অনুষ্ঠিত হবে',
        body: '১৮ ডিসেম্বর, ২০২৬ • সকাল ১০:০০',
      );
}

class _MiniNoticeCard extends StatelessWidget {
  const _MiniNoticeCard({required this.title, required this.body, this.onTap});

  final String title;
  final String body;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 72,
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
          child: InkWell(
            onTap: onTap,
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                border: Border.all(color: borderGreen),
                boxShadow: [BoxShadow(color: darkGreen.withOpacity(.04), blurRadius: 7, offset: const Offset(0, 2))],
              ),
              child: Row(children: [
                const Icon(Icons.circle, color: Color(0xFF16A34A), size: 7),
                const SizedBox(width: 5),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(title, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8, height: 1.14, fontWeight: FontWeight.w900, color: ink)),
                  const SizedBox(height: 4),
                  Text(body, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 7.2, color: mutedText)),
                ])),
                const Icon(Icons.chevron_right_rounded, color: brandGreen, size: 15),
              ]),
            ),
          ),
        ),
      );
}

class _MemberAvatar extends StatelessWidget {
  const _MemberAvatar({required this.member, this.radius = 28});
  final Map<String, dynamic> member;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final previewAsset = (member['previewPhotoAsset'] ?? '').toString();
    if (previewAsset.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: paleGreen,
        foregroundImage: AssetImage(previewAsset),
      );
    }
    final photo = (member['photoUrl'] ?? '').toString();
    return CircleAvatar(
      radius: radius,
      backgroundColor: paleGreen,
      foregroundImage: photo.startsWith('http') ? NetworkImage(photo) : null,
      child: photo.startsWith('http') ? null : Icon(Icons.person_rounded, color: brandGreen, size: radius * 1.1),
    );
  }
}

class _DashboardShortcut extends StatelessWidget {
  const _DashboardShortcut({required this.label, required this.subtitle, required this.icon, required this.color, required this.onTap});
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFDCE7F0)), boxShadow: [BoxShadow(color: const Color(0xFF1A4265).withOpacity(.06), blurRadius: 10, offset: const Offset(0, 4))]),
            child: Row(children: [
              Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 24)),
              const SizedBox(width: 7),
              Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.8, height: 1.08, fontWeight: FontWeight.w900, color: ink)),
                const SizedBox(height: 2),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8.7, height: 1.05, color: mutedText)),
              ])),
              Container(width: 19, height: 19, decoration: const BoxDecoration(color: brandGreen, shape: BoxShape.circle), child: const Icon(Icons.chevron_right_rounded, size: 15, color: Colors.white)),
            ]),
          ),
        ),
      );
}

class _LatestNotice extends StatelessWidget {
  const _LatestNotice({required this.foundationId, required this.onTap});
  final String foundationId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: Store.foundation(foundationId).collection('notices').orderBy('createdAt', descending: true).limit(1).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const _MiniNoticeCard(title: 'নোটিশ লোড করা যায়নি', body: 'পরে আবার চেষ্টা করুন।');
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _MiniNoticeCard(title: 'এখনো কোনো নতুন নোটিশ নেই।', body: 'নোটিশ বোর্ড দেখুন', onTap: onTap);
          }
          final data = snapshot.data!.docs.first.data();
          return _MiniNoticeCard(
            title: (data['title'] ?? 'নোটিশ').toString(),
            body: (data['body'] ?? '').toString(),
            onTap: onTap,
          );
        },
      );
}

class _LatestProjects extends StatelessWidget {
  const _LatestProjects({required this.foundationId, required this.onTap});
  final String foundationId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: Store.foundation(foundationId).collection('projects').orderBy('createdAt', descending: true).limit(1).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _MiniProjectCard(onTap: onTap, name: 'প্রকল্প লোড করা যায়নি', category: 'education', progress: 0, target: 0, income: 0);
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _MiniProjectCard(onTap: onTap, name: 'নতুন প্রকল্প', category: 'education', progress: 0, target: 0, income: 0);
          }
          final data = snapshot.data!.docs.first.data();
          final target = (data['target'] ?? 0) as num;
          final income = (data['income'] ?? 0) as num;
          final progress = target <= 0 ? 0.0 : (income / target).clamp(0, 1).toDouble();
          return _MiniProjectCard(
            onTap: onTap,
            name: (data['name'] ?? 'প্রকল্প').toString(),
            category: (data['category'] ?? data['imageKey'])?.toString(),
            progress: progress,
            target: target,
            income: income,
          );
        },
      );
}

class AdminWorkspacePage extends StatelessWidget {
  const AdminWorkspacePage({super.key, required this.foundation, required this.role, required this.permissions});
  final FoundationInfo foundation;
  final String role;
  final Map<String, dynamic> permissions;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    if (permissions['manageMembers'] == true) {
      items.add(_workspaceItem(context, 'সদস্য আবেদন পর্যালোচনা', Icons.person_add_alt_1_rounded, ApplicationsPage(foundationId: foundation.id)));
    }
    if (permissions['manageNotices'] == true) {
      items.add(_workspaceItem(context, 'নোটিশ প্রকাশ ও পরিচালনা', Icons.campaign_rounded, NoticesPage(foundationId: foundation.id, role: role)));
    }
    if (permissions['manageFinance'] == true) {
      items.add(_workspaceItem(context, 'অনুমোদিত আর্থিক কাজ', Icons.account_balance_wallet_rounded, FinancePage(foundationId: foundation.id, role: role, status: 'active', canWrite: true, canViewAllDeposits: false, canManageExpenses: false)));
    }
    if (permissions['viewAuditLogs'] == true) {
      items.add(_workspaceItem(context, 'কার্যক্রমের ইতিহাস', Icons.history_rounded, AuditLogPage(foundationId: foundation.id, role: role)));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('আমার প্রশাসনিক দায়িত্ব')),
      body: ListView(padding: const EdgeInsets.fromLTRB(15, 14, 15, 20), children: [
        const PremiumPageHeader(title: 'অনুমোদিত প্রশাসনিক কাজ', subtitle: 'সভাপতির দেওয়া দায়িত্ব অনুযায়ী কাজ করুন', icon: Icons.admin_panel_settings_rounded),
        const SizedBox(height: 12),
        AppCard(child: Row(children: [const Icon(Icons.admin_panel_settings_rounded, color: brandGreen, size: 34), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('অনুমোদিত কাজ', style: TextStyle(fontWeight: FontWeight.w900, color: ink)), Text('সভাপতি নির্ধারিত দায়িত্বগুলো এখানে দেখানো হচ্ছে।', style: const TextStyle(fontSize: 11, color: mutedText))]))])),
        if (permissions['manageMembers'] == true) ...[
          const SizedBox(height: 12),
          ProfileChangeRequestsCard(foundationId: foundation.id),
        ],
        const SizedBox(height: 12),
        if (items.isEmpty) const AppCard(child: Text('আপনার জন্য কোনো প্রশাসনিক অনুমতি নির্ধারণ করা হয়নি।')) else ...items,
      ]),
    );
  }

  Widget _workspaceItem(BuildContext context, String title, IconData icon, Widget page) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: AppCard(padding: 5, child: ListTile(
          leading: CircleAvatar(backgroundColor: paleGreen, child: Icon(icon, color: brandGreen)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          trailing: const Icon(Icons.chevron_right_rounded, color: brandGreen),
          onTap: () => goTo(context, page),
        )),
      );
}

class FoundationMorePage extends StatelessWidget {
  const FoundationMorePage({super.key, required this.foundation, required this.role, required this.status, required this.permissions, this.additionalRoles = const []});
  final FoundationInfo foundation;
  final String role;
  final String status;
  final Map<String, dynamic> permissions;
  final List<String> additionalRoles;

  @override
  Widget build(BuildContext context) {
    if (status != 'active') {
      return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('সদস্যপদ সক্রিয় হলে আরও সুবিধাগুলো ব্যবহার করতে পারবেন।')));
    }
    final currentMember = {'role': role, 'additionalRoles': additionalRoles};
    final isPresident = memberHasRole(currentMember, 'president');
    final isCashier = memberHasRole(currentMember, 'cashier');
    final canOpenAdmin = isPresident || (memberHasRole(currentMember, 'admin') && permissions.values.any((value) => value == true));
    final canManageFinance = isPresident || isCashier || permissions['manageFinance'] == true;
    return ListView(
      padding: const EdgeInsets.all(15),
      children: [
        const SectionTitle('আমার অ্যাকাউন্ট'),
        _menu(context, 'আমার প্রোফাইল', Icons.person_outline_rounded, MyProfilePage(foundationId: foundation.id)),
        _menu(context, 'আমার জমার হিসাব', Icons.account_balance_wallet_outlined, FinancePage(foundationId: foundation.id, role: role, status: status, canWrite: canManageFinance, canViewAllDeposits: isPresident || isCashier, canManageExpenses: isPresident || isCashier)),
        const SizedBox(height: 10),
        const SectionTitle('ফাউন্ডেশন'),
        _menu(context, 'প্রকল্পসমূহ', Icons.folder_open_rounded, ProjectsPage(foundationId: foundation.id, role: role, status: status)),
        _menu(context, 'নোটিশ বোর্ড', Icons.campaign_outlined, NoticesPage(foundationId: foundation.id, role: role)),
        _menu(context, 'ভোট ও গুরুত্বপূর্ণ সিদ্ধান্ত', Icons.how_to_vote_outlined, PollsPage(foundationId: foundation.id, role: role)),
        if (canOpenAdmin) ...[
          const SizedBox(height: 10),
          const SectionTitle('প্রশাসনিক সুবিধা'),
          _menu(context, 'অ্যাডমিন প্যানেল', Icons.admin_panel_settings_outlined, isPresident ? AdminSettingsPage(foundation: foundation, role: role) : AdminWorkspacePage(foundation: foundation, role: role, permissions: permissions)),
          if (isPresident) _menu(context, 'পদ ও অনুমতি পরিচালনা', Icons.verified_user_outlined, RoleManagementPage(foundationId: foundation.id)),
          if (permissions['viewAuditLogs'] == true || isPresident) _menu(context, 'কার্যক্রমের ইতিহাস', Icons.history_rounded, AuditLogPage(foundationId: foundation.id, role: role)),
        ],
        const SizedBox(height: 12),
        AppCard(child: Row(children: [const Icon(Icons.volunteer_activism_rounded, color: brandGreen, size: 30), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(foundation.name, style: const TextStyle(fontWeight: FontWeight.w800, color: darkGreen)), Text('Foundation ID: ${foundation.id}', style: const TextStyle(fontSize: 11, color: mutedText))]))])),
      ],
    );
  }

  Widget _menu(BuildContext context, String text, IconData icon, Widget page) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: AppCard(
          padding: 5,
          child: ListTile(
            leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: paleGreen, borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: brandGreen)),
            title: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            trailing: const Icon(Icons.chevron_right_rounded, color: mutedText),
            onTap: () => goTo(context, page),
          ),
        ),
      );
}
