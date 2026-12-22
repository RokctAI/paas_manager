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

// Reads the company goals board from Pulsar (queue item 167). The cmd is this SDK's own backend
// (`tenant.api.get_goals_board`), so the reading lives here and every app with productivity shares it.

import 'package:base_sdk/src/handlers/platform_gateway.dart';
import 'package:productivity_sdk/src/common/models/data/goals_board_data.dart';

/// One call to the tenant backend: the cmd and its payload. [PlatformGateway.tenant] by default; tests and renders
/// pass a fake.
typedef GoalsBoardCall = Future<dynamic> Function(String cmd, Map<String, dynamic> payload);

class GoalsBoardRepository {
  static const String cmd = 'tenant.api.get_goals_board';

  final GoalsBoardCall _call;
  GoalsBoardRepository([GoalsBoardCall? call]) : _call = call ?? const PlatformGateway().tenant;

  /// The board, or a board whose [GoalsBoard.problem] says why it could not be read.
  Future<GoalsBoard> board() async {
    try {
      return GoalsBoard.fromReply(await _call(cmd, const {}));
    } catch (e) {
      return GoalsBoard(problem: '$e');
    }
  }
}
