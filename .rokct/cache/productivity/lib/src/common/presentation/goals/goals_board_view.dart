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

// The company goals board (queue item 167, moved from the Sticks app; Ray yes to the Sticks render 2026-12-11):
// the quarter's goals, each with how far along it is, then the newest week's scorecard, each number with its area
// and owner. Read only: the chief of staff keeps the Plan On A Page records.
//
// The board draws only the goals and the numbers. The page around it (title, period, back, empty line, footer) is
// the app's own. An app can dress the board in its own look with [GoalsBoardLook] and its own words with
// [GoalsBoardWords]; by default it takes base_sdk's AppStyle and this SDK's translations.

import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/presentation/theme/app_style.dart';
import 'package:flutter/material.dart';
import 'package:productivity_sdk/src/common/models/data/goals_board_data.dart';
import 'package:productivity_sdk/src/common/productivity_tr_keys.dart';

/// Draws one card around [child]; [padding] is the inside space.
typedef GoalsBoardCard = Widget Function(BuildContext context, Widget child, EdgeInsets padding);

/// Draws a section's heading ("This quarter", "This week").
typedef GoalsBoardLabel = Widget Function(BuildContext context, String text);

/// The colours and pieces the board is drawn with.
class GoalsBoardLook {
  final Color ink, soft, rule, onTrack, behind, offTrack;
  final GoalsBoardCard card;
  final GoalsBoardLabel label;

  const GoalsBoardLook({
    required this.ink,
    required this.soft,
    required this.rule,
    required this.onTrack,
    required this.behind,
    required this.offTrack,
    required this.card,
    required this.label,
  });

  /// base_sdk's AppStyle for the context's light or dark mode.
  factory GoalsBoardLook.of(BuildContext context) {
    final b = Theme.of(context).brightness;
    return GoalsBoardLook(
      ink: AppStyle.inkFor(b),
      soft: AppStyle.secondaryInkFor(b),
      rule: AppStyle.strokeFor(b),
      onTrack: AppStyle.green,
      behind: const Color(0xFFE0A100),
      offTrack: AppStyle.red,
      card: (c, child, padding) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: AppStyle.cardFor(b),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppStyle.strokeFor(b)),
        ),
        child: child,
      ),
      label: (c, text) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Text(text.toUpperCase(),
            style: TextStyle(color: AppStyle.secondaryInkFor(b), fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 1.4)),
      ),
    );
  }

  Color statusColor(GoalStatus s) => switch (s) {
        GoalStatus.onTrack => onTrack,
        GoalStatus.behind => behind,
        GoalStatus.offTrack => offTrack,
      };
}

/// The words on the board.
class GoalsBoardWords {
  final String Function(GoalStatus) status;
  final String thisQuarter, thisWeek;

  /// "aim R25,000" under a number that has one.
  final String Function(String aim) aim;

  const GoalsBoardWords({required this.status, required this.thisQuarter, required this.thisWeek, required this.aim});

  /// This SDK's translations.
  factory GoalsBoardWords.standard() {
    String t(String k) => AppHelpers.getTranslation(k);
    return GoalsBoardWords(
      status: (s) => t(switch (s) {
        GoalStatus.onTrack => ProductivityTrKeys.productivityGoalOnTrack,
        GoalStatus.behind => ProductivityTrKeys.productivityGoalBehind,
        GoalStatus.offTrack => ProductivityTrKeys.productivityGoalOffTrack,
      }),
      thisQuarter: t(ProductivityTrKeys.productivityThisQuarter),
      thisWeek: t(ProductivityTrKeys.productivityThisWeek),
      aim: (a) => '${t(ProductivityTrKeys.productivityGoalAim)} $a',
    );
  }
}

/// The goals and the week's numbers of [board]. Draws nothing for an empty board: the app says what to do then.
class GoalsBoardView extends StatelessWidget {
  final GoalsBoard board;
  final GoalsBoardLook? look;
  final GoalsBoardWords? words;

  const GoalsBoardView({super.key, required this.board, this.look, this.words});

  @override
  Widget build(BuildContext context) {
    final l = look ?? GoalsBoardLook.of(context);
    final w = words ?? GoalsBoardWords.standard();
    final small = TextStyle(color: l.soft, fontSize: 12.5);
    Widget dot(Color c) => Container(width: 9, height: 9, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (board.goals.isNotEmpty) l.label(context, w.thisQuarter),
        for (final g in board.goals)
          Padding(
            key: ValueKey('goals.goal.${g.title}'),
            padding: const EdgeInsets.only(bottom: 8),
            child: l.card(
              context,
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                      child: Text(g.title,
                          maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: l.ink, fontSize: 15, fontWeight: FontWeight.w600))),
                  const SizedBox(width: 8),
                  Text(w.status(g.status), style: TextStyle(color: l.statusColor(g.status), fontSize: 12.5, fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: g.progress / 100, minHeight: 6, color: l.statusColor(g.status), backgroundColor: l.rule),
                ),
                if (g.note.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(g.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
                ],
              ]),
              const EdgeInsets.all(12),
            ),
          ),
        if (board.numbers.isNotEmpty) ...[
          l.label(context, w.thisWeek),
          l.card(
            context,
            Column(children: [
              for (var i = 0; i < board.numbers.length; i++) ...[
                if (i > 0) Divider(height: 1, color: l.rule),
                _NumberRow(board.numbers[i], look: l, words: w, small: small, dot: dot),
              ],
            ]),
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          ),
        ],
      ],
    );
  }
}

class _NumberRow extends StatelessWidget {
  final ScoreNumber n;
  final GoalsBoardLook look;
  final GoalsBoardWords words;
  final TextStyle small;
  final Widget Function(Color) dot;

  const _NumberRow(this.n, {required this.look, required this.words, required this.small, required this.dot});

  @override
  Widget build(BuildContext context) => Padding(
        key: ValueKey('goals.number.${n.title}'),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          dot(look.statusColor(n.status)),
          const SizedBox(width: 10),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(n.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: look.ink, fontSize: 14)),
            Text([n.area, n.owner].where((s) => s.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
          ])),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(n.value, style: TextStyle(color: look.ink, fontSize: 14, fontWeight: FontWeight.w600)),
            if (n.aim.isNotEmpty) Text(words.aim(n.aim), style: small),
          ]),
        ]),
      );
}
