// Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published
// by the Free Software Foundation, version 3.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

// The company goals board (queue item 167, moved from the Sticks app): the reply is read into goals and numbers,
// the repository asks productivity's own cmd, and the view draws both in the default look.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productivity_sdk/src/common/infrastructure/repositories/goals_board_repository.dart';
import 'package:productivity_sdk/src/common/models/data/goals_board_data.dart';
import 'package:productivity_sdk/src/common/presentation/goals/goals_board_view.dart';

const _reply = {
  'message': {
    'period_start': '2027-03-01',
    'period_end': '2027-05-31',
    'week_of': '2027-04-12',
    'goals': [
      {'title': 'Grow monthly sales to R180,000', 'progress': 62, 'status': 'On track', 'note': 'R142,000 in May'},
      {'title': 'Get paid within 30 days on average', 'progress': 135, 'status': 'Behind', 'note': 'Now 41 days'},
      {'title': '', 'progress': 10},
    ],
    'numbers': [
      {'title': 'Owed to us over 30 days', 'area': 'Money', 'value': 'R61,000', 'aim': 'R25,000', 'owner': 'Kabelo', 'status': 'Off track'},
    ],
  }
};

void main() {
  test('the reply gives goals, numbers and the period; untitled rows are left out', () {
    final b = GoalsBoard.fromReply(_reply);
    expect(b.goals.map((g) => g.title), ['Grow monthly sales to R180,000', 'Get paid within 30 days on average']);
    expect(b.goals[1].status, GoalStatus.behind);
    expect(b.goals[1].progress, 100);
    expect(b.numbers.single.status, GoalStatus.offTrack);
    expect(b.numbers.single.owner, 'Kabelo');
    expect(b.periodStart, DateTime(2027, 3, 1));
    expect(b.weekOf, DateTime(2027, 4, 12));
    expect(b.empty, isFalse);
  });

  test('an error keeps its words, and an empty reply is an empty board', () {
    expect(GoalsBoard.fromReply({'message': {'status': 'error', 'message': 'Not permitted'}}).problem, 'Not permitted');
    expect(GoalsBoard.fromReply({'message': {'goals': [], 'numbers': []}}).empty, isTrue);
    expect(GoalsBoard.fromReply(null).empty, isTrue);
  });

  test('the repository asks productivity\'s own cmd, and a failed call becomes the problem line', () async {
    final sent = <String>[];
    final b = await GoalsBoardRepository((cmd, payload) async {
      sent.add(cmd);
      return _reply;
    }).board();
    expect(sent, ['tenant.api.get_goals_board']);
    expect(b.goals, hasLength(2));
    final failed = await GoalsBoardRepository((cmd, payload) async => throw StateError('offline')).board();
    expect(failed.problem, contains('offline'));
  });

  testWidgets('the view draws the goals and the week in the default look', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: ListView(children: [GoalsBoardView(board: GoalsBoard.fromReply(_reply))]))));
    expect(find.text('Grow monthly sales to R180,000'), findsOneWidget);
    expect(find.text('R61,000'), findsOneWidget);
    expect(find.text('Money · Kabelo'), findsOneWidget);
    expect(find.byKey(const ValueKey('goals.goal.Get paid within 30 days on average')), findsOneWidget);
    expect(find.byKey(const ValueKey('goals.number.Owed to us over 30 days')), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
  });

  testWidgets('an app can give its own words and look', (t) async {
    final look = GoalsBoardLook(
      ink: Colors.black,
      soft: Colors.grey,
      rule: Colors.grey,
      onTrack: Colors.green,
      behind: Colors.orange,
      offTrack: Colors.red,
      card: (c, child, padding) => Container(key: const ValueKey('own-card'), padding: padding, child: child),
      label: (c, text) => Text('# $text'),
    );
    final words = GoalsBoardWords(
      status: (s) => 'S:${s.name}',
      thisQuarter: 'Q',
      thisWeek: 'W',
      aim: (a) => 'target $a',
    );
    await t.pumpWidget(MaterialApp(home: Scaffold(body: ListView(children: [GoalsBoardView(board: GoalsBoard.fromReply(_reply), look: look, words: words)]))));
    expect(find.text('# Q'), findsOneWidget);
    expect(find.text('# W'), findsOneWidget);
    expect(find.text('S:behind'), findsOneWidget);
    expect(find.text('target R25,000'), findsOneWidget);
    expect(find.byKey(const ValueKey('own-card')), findsNWidgets(3));
    final bar = t.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator).last);
    expect(bar.color, Colors.orange);
  });

  testWidgets('an empty board draws nothing', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: GoalsBoardView(board: GoalsBoard()))));
    expect(find.byType(Text), findsNothing);
  });
}
