import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/focus/focus_ruler_share_cards.dart';
import 'package:focubili/models/focus_session.dart';
import 'package:focubili/models/focus_statistics.dart';
import 'support/app_test_harness.dart';

FocusSession _session({String goal = '读完一章', String? videoTitle}) {
  final start = DateTime(2026, 7, 15, 19, 1);
  return FocusSession(
    id: 's1',
    goal: goal,
    plannedDuration: const Duration(minutes: 25),
    startedAt: start,
    accumulatedFocusDuration: const Duration(minutes: 21),
    status: FocusSessionStatus.completed,
    finishedAt: start.add(const Duration(minutes: 25)),
    sourceVideoTitle: videoTitle,
  );
}

void main() {
  Widget host(Widget child) => appTestApp(
    home: Scaffold(
      body: SingleChildScrollView(child: SizedBox(width: 360, child: child)),
    ),
  );

  testWidgets('session share card renders goal and duration', (tester) async {
    await tester.pumpWidget(host(FocusRulerSessionCard(session: _session())));
    await tester.pumpAndSettle();
    expect(find.text('读完一章'), findsWidgets);
    expect(find.textContaining('本次实际专注'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty goal falls back to a neutral title', (tester) async {
    await tester.pumpWidget(
      host(FocusRulerSessionCard(session: _session(goal: '   '))),
    );
    await tester.pumpAndSettle();
    expect(find.text('一次专注'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('statistics share card renders range title', (tester) async {
    final snapshot = FocusStatisticsSnapshot(
      range: FocusStatisticsRange.sevenDays,
      totalFocusedDuration: const Duration(hours: 3),
      averageFocusedDuration: const Duration(minutes: 26),
      longestFocusedDuration: const Duration(hours: 1),
      completedCount: 5,
      endedEarlyCount: 1,
      focusDayCount: 5,
      currentStreakDays: 3,
      linkedVideoCount: 2,
      interruptionCount: 4,
      dailyTrend: const <FocusDailyStatistic>[],
    );
    await tester.pumpWidget(host(FocusRulerStatisticsCard(snapshot: snapshot)));
    await tester.pumpAndSettle();
    expect(find.text('七天的专注足迹'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
