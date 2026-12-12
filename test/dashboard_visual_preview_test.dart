import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation_manager/modules/dashboard.dart';

void main() {
  testWidgets('dashboard reference preview renders without Firebase', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 645);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const DashboardVisualPreviewApp());
    await tester.pumpAndSettle();

    expect(find.text('নূরী ফাউন্ডেশন'), findsOneWidget);
    expect(find.text('Md. Nahid Hasan'), findsOneWidget);
    expect(find.text('সদস্য তালিকা'), findsOneWidget);
    expect(find.text('চলমান প্রকল্প'), findsOneWidget);
    expect(find.text('সর্বশেষ নোটিশ'), findsOneWidget);
    expect(find.text('ড্যাশবোর্ড'), findsOneWidget);
    expect(find.text('অ্যাডমিন প্যানেল'), findsNothing,
        reason: 'An ordinary member must not see the admin panel shortcut.');
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard layout does not overflow on common phone widths', (tester) async {
    final viewports = <Size>[
      const Size(393, 852),
      const Size(360, 800),
    ];

    for (final size in viewports) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      await tester.pumpWidget(const DashboardVisualPreviewApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: 'Dashboard overflowed at ${size.width}×${size.height}.');
    }

    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
  });
}
