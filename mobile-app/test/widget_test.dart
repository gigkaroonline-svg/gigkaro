import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:gigkaro/app.dart';
import 'package:gigkaro/core/widgets/gigkaro_logo.dart';
import 'package:gigkaro/core/widgets/skeleton.dart';

void main() {
  testWidgets('App opens with logo splash then skeleton then home',
      (tester) async {
    await tester.pumpWidget(const GigKaroApp());
    await tester.pump();

    expect(find.byType(GigKaroLogo), findsOneWidget);
    expect(find.byType(Image), findsWidgets);

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump();
    expect(find.byType(HomeSkeletonScreen), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
    expect(find.textContaining('Find gig jobs'), findsOneWidget);
  });
}
