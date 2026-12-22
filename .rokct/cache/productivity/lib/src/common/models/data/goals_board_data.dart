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

// The company goals board (queue item 167): the quarter's goals with how far along each is, and the newest week's
// scorecard, each number owned by someone. The chief of staff keeps both in the Plan On A Page records; Pulsar
// answers them with this SDK's own cmd `tenant.api.get_goals_board` (productivity pulsar/cmds_ported.py).
// Moved here from the Sticks app so every app that has productivity can show the board.

enum GoalStatus { onTrack, behind, offTrack }

GoalStatus goalStatusFrom(dynamic v) => switch ('$v'.toLowerCase()) {
      'behind' => GoalStatus.behind,
      'off track' => GoalStatus.offTrack,
      _ => GoalStatus.onTrack,
    };

DateTime? _day(dynamic v) => v == null ? null : DateTime.tryParse('$v');

class CompanyGoal {
  final String title, note;

  /// 0 to 100.
  final double progress;
  final GoalStatus status;
  const CompanyGoal(this.title, {this.note = '', this.progress = 0, this.status = GoalStatus.onTrack});
}

class ScoreNumber {
  final String title, area, value, aim, owner;
  final GoalStatus status;
  const ScoreNumber(this.title, {this.area = '', this.value = '', this.aim = '', this.owner = '', this.status = GoalStatus.onTrack});
}

class GoalsBoard {
  final DateTime? periodStart, periodEnd, weekOf;
  final List<CompanyGoal> goals;
  final List<ScoreNumber> numbers;

  /// A friendly line from Pulsar when it could not answer.
  final String problem;

  const GoalsBoard({this.periodStart, this.periodEnd, this.weekOf, this.goals = const [], this.numbers = const [], this.problem = ''});

  bool get empty => goals.isEmpty && numbers.isEmpty;

  factory GoalsBoard.fromReply(dynamic r) {
    final m = r is Map ? (r['message'] is Map ? r['message'] as Map : r) : const {};
    if (m['status'] == 'error' || m['error'] != null) return GoalsBoard(problem: '${m['message'] ?? m['error'] ?? ''}');
    String s(Map x, String k) => '${x[k] ?? ''}'.trim();
    return GoalsBoard(
      periodStart: _day(m['period_start']),
      periodEnd: _day(m['period_end']),
      weekOf: _day(m['week_of']),
      goals: [
        for (final g in (m['goals'] as List? ?? const []))
          if (g is Map && s(g, 'title').isNotEmpty)
            CompanyGoal(s(g, 'title'),
                note: s(g, 'note'), progress: ((g['progress'] as num?) ?? 0).toDouble().clamp(0, 100), status: goalStatusFrom(g['status'])),
      ],
      numbers: [
        for (final n in (m['numbers'] as List? ?? const []))
          if (n is Map && s(n, 'title').isNotEmpty)
            ScoreNumber(s(n, 'title'),
                area: s(n, 'area'), value: s(n, 'value'), aim: s(n, 'aim'), owner: s(n, 'owner'), status: goalStatusFrom(n['status'])),
      ],
    );
  }
}
