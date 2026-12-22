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

import 'package:flutter/material.dart';

import 'package:productivity_sdk/src/common/presentation/notes/notes_list_controls.dart';
import 'package:remixicon/remixicon.dart';
import 'package:base_sdk/src/presentation/components/app_sheet.dart';

/// The /tasks add button's long press — Ray, on the launcher's Tasks page:
/// "plus opens new but i think hlding it should give me option like tasks
/// notes".
///
/// A TAP IS UNCHANGED, AND THAT IS THE POINT. The add button still opens a
/// new item of whatever list the plane is drawing — a task on Tasks, a note
/// on Notes — because that is the one gesture that must never ask a
/// question. The long press is the shortcut for the other list: it names
/// both and opens whichever is chosen, so a note can be started from the
/// tasks list without first switching segments.
///
/// Reuses [WorkspaceList] rather than minting a second two-value enum: the
/// choice on offer here IS which of the page's two lists the new item joins,
/// and a parallel spelling of that is how the sheet and the segment would
/// come to disagree.
///
/// Resolves to the chosen list, or null when dismissed.
Future<WorkspaceList?> showNewItemSheet(BuildContext context) {
  return showAppSheet<WorkspaceList>(
    context,
    (BuildContext context) => const _NewItemSheet(),
    scroll: false,
  );
}

/// The key on each row, by list, so the host and this SDK's tests can reach
/// one choice without depending on the sheet's order.
Key newItemSheetKeyFor(WorkspaceList list) =>
    ValueKey<String>('new-item-${list.name}');

/// What each row says it makes. The label is the segment's own word for the
/// list, so the sheet and the segment cannot drift apart.
String newItemSheetLabelFor(WorkspaceList list) => switch (list) {
  WorkspaceList.tasks => 'New task',
  WorkspaceList.notes => 'New note',
};

/// The line under each row: what that kind of item holds.
String newItemSheetSubFor(WorkspaceList list) => switch (list) {
  WorkspaceList.tasks => 'A to-do with a deadline, steps and a reminder',
  WorkspaceList.notes => 'Plain text, kept on this device',
};

class _NewItemSheet extends StatelessWidget {
  const _NewItemSheet();

  static const List<WorkspaceList> _order = <WorkspaceList>[
    WorkspaceList.tasks,
    WorkspaceList.notes,
  ];

  @override
  Widget build(BuildContext context) {
    // The shared head and rows read the sheet's look from the theme, so a
    // mode flip while the sheet is open restyles it (Ray, 2026-09-19).
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const AppSheetHead(
              icon: Remix.add_line,
              tag: 'New',
              title: 'Add to this page',
              sub: 'Start a task or a note from here.',
            ),
            for (final WorkspaceList list in _order)
              AppSheetOption(
                key: newItemSheetKeyFor(list),
                icon: list == WorkspaceList.notes
                    ? Remix.sticky_note_line
                    : Remix.checkbox_circle_line,
                title: newItemSheetLabelFor(list),
                sub: newItemSheetSubFor(list),
                onTap: () => Navigator.of(context).pop(list),
              ),
          ],
        ),
      ),
    );
  }
}
