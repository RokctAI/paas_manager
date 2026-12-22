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

import 'dart:async';
import 'dart:convert';

import 'package:base_sdk/base_sdk.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:flutter/foundation.dart';

import '../database/productivity_owner_scope.dart';
import '../repositories/note_repository_impl.dart';

/// Gateway commands for a person's own notes (productivity/pulsar/cmds_ported.py).
const String kSyncNoteCmd = 'api.productivity.sync_personal_note';
const String kDeleteNoteCmd = 'api.productivity.delete_personal_note';
const String kListNotesCmd = 'api.productivity.list_personal_notes';

/// Notes on the server, so a reinstall or a new phone gets them back (Ray,
/// 2026-12-19: notes "are still app local only ... if you reinstall app they
/// are gone").
///
/// The tasks store's shape: every write stays local first and returns, and
/// the push is an outbox op the SyncEngine drains when it can. A note's own
/// id is its `client_id` on the server, so a note pulled onto a new phone
/// keeps the id it had on the old one.
class NoteSync {
  NoteSync._();

  static const String sdkName = 'productivity_sdk';
  static const String upsertOp = 'note.upsert';
  static const String deleteOp = 'note.delete';

  static const String _box = 'productivity_note_sync';
  static const String _cursorKey = 'pull_cursor';
  static const String _uploadedKey = 'uploaded_once';

  /// Pages a single pull may read before it stops (500 notes a page).
  static const int maxPages = 20;

  @visibleForTesting
  static bool? isDemoOverride;

  static bool get _isDemo => isDemoOverride ?? DemoSession.demoActive;

  /// Attaches the push handlers. Idempotent; ProductivitySdkDependencies and
  /// any host that wires the store by hand both call it.
  static void registerHandlers([SyncEngine? engine]) {
    final SyncEngine e = engine ?? SyncEngine();
    e.registerHandler(upsertOp, NoteUpsertSyncHandler());
    e.registerHandler(deleteOp, NoteDeleteSyncHandler());
  }

  /// The wire form of one stored note.
  static Map<String, dynamic> payloadOf(Map<String, dynamic> note) => <String, dynamic>{
        'client_id': '${note['id']}',
        'title': '${note['title'] ?? ''}',
        'body': '${note['body'] ?? ''}',
        if (note['createdAt'] != null) 'created_at': '${note['createdAt']}',
        if (note['updatedAt'] != null) 'updated_at': '${note['updatedAt']}',
      };

  static Future<void> queueUpsert(Map<String, dynamic> note) async {
    final String id = '${note['id'] ?? ''}';
    if (id.isEmpty || _isDemo) return;
    await SyncEngine().enqueueOrReplace(opType: upsertOp, sdk: sdkName, dedupeKey: id, payload: payloadOf(note));
    _kick();
  }

  static Future<void> queueDelete(String id) async {
    if (id.isEmpty || _isDemo) return;
    await SyncEngine().deleteOp('$upsertOp:$id');
    await SyncEngine().enqueueOrReplace(
        opType: deleteOp, sdk: sdkName, dedupeKey: id, payload: <String, dynamic>{'client_id': id});
    _kick();
  }

  /// Whether a push for [id] is still waiting: a pull leaves that note alone,
  /// so a change made offline is not undone by the server's older copy.
  static Future<bool> hasPendingFor(String id) async {
    final AppDatabase db = AppDatabase();
    final rows = await (db.select(db.outboxTable)
          ..where((OutboxTable t) => t.id.isIn(<String>['$upsertOp:$id', '$deleteOp:$id']))
          ..limit(1))
        .get();
    return rows.isNotEmpty;
  }

  /// Uploads what is on this phone the first time (notes written before they
  /// synced), pushes what waits, then pulls what changed on the server.
  /// Never throws; true when the pull changed something here.
  static Future<bool> syncNow(AppDatabase db) async {
    if (_isDemo) return false;
    try {
      await _uploadOnce(db);
    } catch (e) {
      debugPrint('==> note upload skipped: $e');
    }
    try {
      await SyncEngine().kick();
    } catch (e) {
      debugPrint('==> note push drain skipped: $e');
    }
    return await pull(db) > 0;
  }

  static Future<String> _key(AppDatabase db, String key) async {
    await ProductivityOwnerScope.ready(db);
    final String owner = ProductivityOwnerScope.currentOwner;
    return owner == kUnownedOwner ? key : '$key:$owner';
  }

  static Future<void> _uploadOnce(AppDatabase db) async {
    final String key = await _key(db, _uploadedKey);
    final Map<String, dynamic>? done = await db.getItem(_box, key);
    if (done?['at'] != null) return;
    for (final Map<String, dynamic> note in await NoteRepositoryImpl(db).loadNotes()) {
      await queueUpsert(note);
    }
    await db.putItem(_box, key, <String, dynamic>{'at': DateTime.now().toIso8601String()});
  }

  /// Applies the server's notes and deletions to this phone. Returns how many
  /// changed here; 0 and no throw when the server cannot be reached.
  static Future<int> pull(AppDatabase db) async {
    if (_isDemo) return 0;
    int applied = 0;
    try {
      final String cursorKey = await _key(db, _cursorKey);
      for (int page = 0; page < maxPages; page++) {
        final Map<String, dynamic>? stored = await db.getItem(_box, cursorKey);
        final String cursor = '${stored?['modified_after'] ?? ''}';
        final Object? response = await const PlatformGateway().call(
          kListNotesCmd,
          payload: <String, dynamic>{if (cursor.isNotEmpty) 'modified_after': cursor},
        );
        final Map<String, dynamic> out = response is Map ? response.cast<String, dynamic>() : <String, dynamic>{};
        for (final Object? n in (out['notes'] is List ? out['notes'] as List : const <Object?>[])) {
          if (n is! Map) continue;
          final String id = '${n['client_id'] ?? ''}';
          if (id.isEmpty || await hasPendingFor(id)) continue;
          if (await applyPulled(db, n.cast<String, dynamic>())) applied++;
        }
        for (final Object? id in (out['deleted'] is List ? out['deleted'] as List : const <Object?>[])) {
          final String clientId = '${id ?? ''}';
          if (clientId.isEmpty || await hasPendingFor(clientId)) continue;
          if (await _removeLocal(db, clientId)) applied++;
        }
        final String next = '${out['server_time'] ?? ''}';
        if (next.isNotEmpty) await db.putItem(_box, cursorKey, <String, dynamic>{'modified_after': next});
        if (out['has_more'] != true || next.isEmpty) break;
      }
    } catch (e) {
      debugPrint('==> note pull failed (${e.runtimeType}): $e');
    }
    return applied;
  }

  /// Writes one server note into this phone's store under its own id. A
  /// note this phone changed later is kept as it is.
  static Future<bool> applyPulled(AppDatabase db, Map<String, dynamic> n) async {
    final String id = '${n['client_id'] ?? ''}';
    if (id.isEmpty) return false;
    await ProductivityOwnerScope.ready(db);
    final String owner = ProductivityOwnerScope.currentOwner;
    final DateTime updatedAt = DateTime.tryParse('${n['updated_at'] ?? ''}') ?? DateTime.now();
    final DateTime createdAt = DateTime.tryParse('${n['created_at'] ?? ''}') ?? updatedAt;
    final rows = await (db.select(db.notesTable)
          ..where((t) => t.id.equals(id) & ownerVisible(t.owner, owner)))
        .get();
    if (rows.isNotEmpty) {
      final row = rows.first;
      // This phone's own later edit wins; an unchanged note is left alone.
      if (row.updatedAt.isAfter(updatedAt)) return false;
      if (row.title == '${n['title'] ?? ''}' && row.body == '${n['body'] ?? ''}') return false;
    }
    await db.into(db.notesTable).insertOnConflictUpdate(NotesTableCompanion.insert(
          id: Value(id),
          owner: Value(owner),
          title: Value('${n['title'] ?? ''}'),
          body: Value('${n['body'] ?? ''}'),
          createdAt: Value(createdAt),
          updatedAt: Value(updatedAt),
        ));
    return true;
  }

  static Future<bool> _removeLocal(AppDatabase db, String id) async {
    await ProductivityOwnerScope.ready(db);
    final String owner = ProductivityOwnerScope.currentOwner;
    final int gone = await (db.delete(db.notesTable)..where((t) => t.id.equals(id) & ownerVisible(t.owner, owner))).go();
    return gone > 0;
  }

  static void _kick() {
    unawaited(SyncEngine().kick().catchError((Object error) {
      debugPrint('==> note sync drain failed: $error');
    }));
  }
}

Map<String, dynamic>? _decode(String payload) {
  try {
    final Object? decoded = jsonDecode(payload);
    return decoded is Map ? decoded.cast<String, dynamic>() : null;
  } catch (_) {
    return null;
  }
}

SyncResult _classify(Object error) {
  final int status = NetworkExceptions.getDioStatus(error);
  final String message = AppHelpers.errorHandler(error);
  if (status >= 400 && status < 500 && status != 408) return SyncResult.rejected(message);
  return SyncResult.retryable(message);
}

/// Pushes `note.upsert`. When the server holds a newer edit it keeps it and
/// hands it back, and that copy is written here.
class NoteUpsertSyncHandler extends SyncHandler {
  @override
  Future<SyncResult> push(OutboxEntry op) async {
    final Map<String, dynamic>? payload = _decode(op.payload);
    if (payload == null || '${payload['client_id'] ?? ''}'.isEmpty) {
      return const SyncResult.rejected('note.upsert payload unreadable');
    }
    try {
      final Object? response = await const PlatformGateway().call(kSyncNoteCmd, payload: payload);
      if (response is Map && response['kept_server'] == true) {
        await NoteSync.applyPulled(AppDatabase(), response.cast<String, dynamic>());
      }
      return const SyncResult.synced();
    } catch (e) {
      return _classify(e);
    }
  }
}

/// Pushes `note.delete`. A note the server never had is already gone.
class NoteDeleteSyncHandler extends SyncHandler {
  @override
  Future<SyncResult> push(OutboxEntry op) async {
    final Map<String, dynamic>? payload = _decode(op.payload);
    if (payload == null || '${payload['client_id'] ?? ''}'.isEmpty) {
      return const SyncResult.rejected('note.delete payload unreadable');
    }
    try {
      await const PlatformGateway().call(kDeleteNoteCmd, payload: payload);
      return const SyncResult.synced();
    } catch (e) {
      if (NetworkExceptions.getDioStatus(e) == 404) return const SyncResult.synced();
      return _classify(e);
    }
  }
}
