import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/core/widgets/app_card.dart';
import 'package:gigkaro_hotline/core/widgets/candidate_card.dart';
import 'package:gigkaro_hotline/core/widgets/metric_card.dart';
import 'package:gigkaro_hotline/features/home/home_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpHome(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Rect box(WidgetTester tester, Finder finder) {
    expect(finder, findsOneWidget);
    return tester.getRect(finder);
  }

  void expectAligned(double a, double b) {
    expect(a, closeTo(b, 1));
  }

  List<List<Rect>> rowsOf(List<Rect> cards) {
    final sorted = [...cards]..sort((a, b) {
      final top = a.top.compareTo(b.top);
      return top != 0 ? top : a.left.compareTo(b.left);
    });
    final rows = <List<Rect>>[];
    for (final card in sorted) {
      if (rows.isEmpty || (card.top - rows.last.first.top).abs() > 1) {
        rows.add([card]);
      } else {
        rows.last.add(card);
      }
    }
    return rows;
  }

  void expectMetricGrid({
    required List<Rect> cards,
    required int columns,
    required double left,
    required double right,
  }) {
    final rows = rowsOf(cards);
    expect(rows.first, hasLength(columns));
    for (final row in rows) {
      expect(row.length, lessThanOrEqualTo(columns));
      expectAligned(row.first.left, left);
      expectAligned(row.last.right, right);
      expectAligned(row.first.height, row.last.height);
      for (var index = 1; index < row.length; index++) {
        expectAligned(row[index].top, row.first.top);
        expectAligned(row[index].width, row.first.width);
        expectAligned(row[index].height, row.first.height);
        expectAligned(row[index].left, row[index - 1].right + 12);
      }
    }
    for (var index = 1; index < rows.length; index++) {
      expectAligned(rows[index].first.top, rows[index - 1].first.bottom + 12);
    }
  }

  testWidgets('phone home lines up in one column with a two-up metric grid', (
    tester,
  ) async {
    await pumpHome(tester, const Size(390, 3600));

    final name = box(tester, find.byKey(const Key('home-recruiter-name')));
    final avatar = tester.rectList(find.byType(AvatarInitials)).reduce(
      (top, next) => next.top < top.top ? next : top,
    );
    final today = box(tester, find.text('Today'));
    final start = box(tester, find.widgetWithText(FilledButton, 'Start calling'));
    final calls = box(tester, find.text('Calls by hour'));
    final outcomes = box(tester, find.text('Call status'));
    final upNext = box(tester, find.text('Up next'));
    final queue = box(tester, find.widgetWithText(TextButton, 'Queue'));
    final callbacks = box(tester, find.text('Upcoming callbacks'));
    final activity = box(tester, find.text('Recent activity'));
    final candidate = tester.rectList(find.byType(CandidateCard)).first;

    expect(name.top, lessThan(today.top));
    expect(today.top, lessThan(start.top));
    expect(start.top, lessThan(calls.top));
    expect(calls.top, lessThan(outcomes.top));
    expect(outcomes.top, lessThan(upNext.top));
    expect(upNext.top, lessThan(candidate.top));
    expect(candidate.top, lessThan(callbacks.top));
    expect(callbacks.top, lessThan(activity.top));

    final filters = box(tester, find.byKey(const Key('home-period-filters')));
    expectAligned(filters.left, name.left);
    expectAligned(filters.right, avatar.right);
    expectAligned(start.left, name.left);
    expectAligned(start.right, avatar.right);
    expectAligned(upNext.left, name.left);
    expectAligned(callbacks.left, name.left);
    expectAligned(activity.left, name.left);
    expectAligned(candidate.left, name.left);
    expectAligned(candidate.right, avatar.right);
    expectAligned(queue.right, avatar.right);
    expect(avatar.left, greaterThan(name.right));
    expect(queue.left, greaterThanOrEqualTo(upNext.right));
    expectAligned(calls.left, outcomes.left);

    expectMetricGrid(
      cards: tester.rectList(find.byType(MetricCard)),
      columns: 2,
      left: name.left,
      right: avatar.right,
    );
    for (final rect in tester.rectList(find.byType(AppCard))) {
      expectAligned(rect.left, name.left);
      expectAligned(rect.right, avatar.right);
    }
    final month = box(tester, find.text('This month'));
    final custom = box(tester, find.text('Custom'));
    expect(month.right, lessThanOrEqualTo(avatar.right + 1));
    expect(custom.right, lessThanOrEqualTo(avatar.right + 1));
    expect(custom.top, greaterThanOrEqualTo(month.top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide home keeps four metric columns and charts side by side', (
    tester,
  ) async {
    await pumpHome(tester, const Size(1280, 2400));

    final name = box(tester, find.byKey(const Key('home-recruiter-name')));
    final avatar = tester.rectList(find.byType(AvatarInitials)).reduce(
      (top, next) => next.top < top.top ? next : top,
    );
    final calls = box(tester, find.text('Calls by hour'));
    final outcomes = box(tester, find.text('Call status'));
    final upNext = box(tester, find.text('Up next'));

    expectMetricGrid(
      cards: tester.rectList(find.byType(MetricCard)),
      columns: 4,
      left: name.left,
      right: avatar.right,
    );
    expectAligned(calls.top, outcomes.top);
    expect(calls.right, lessThan(outcomes.left));
    expect(upNext.top, greaterThan(calls.bottom));
    expectAligned(upNext.left, name.left);
    expect(tester.takeException(), isNull);
  });
}

extension on WidgetTester {
  List<Rect> rectList(Finder finder) {
    return [
      for (final element in finder.evaluate())
        (element.renderObject! as RenderBox).localToGlobal(Offset.zero) &
            (element.renderObject! as RenderBox).size,
    ];
  }
}
