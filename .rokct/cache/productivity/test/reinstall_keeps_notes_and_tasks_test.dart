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

// Ray, 2026-12-19: "Notes I think and tasks are still app local only not even
// using passthrough if you reinstall app they are gone". Notes now go to the
// server like tasks, the notes and tasks already on a phone go up once, and a
// fresh install pulls both back.

import 'dart:convert';
import 'dart:io';

import 'package:base_sdk/base_sdk.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:productivity_sdk/productivity_sdk.dart';

class _Call {
  _Call(this.cmd, this.payload);
  final String cmd;
  final Map<String, dynamic> payload;
}

/// A server for the gateway: cmd -> reply (a Map, a function of the payload,
/// or an int status to fail with).
class _Server implements HttpClientAdapter {
  final List<_Call> calls = <_Call>[];
  final Map<String, Object> replies = <String, Object>{};

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final Map<String, dynamic> body = options.data is Map ? (options.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    final String cmd = '${body['cmd'] ?? ''}';
    final Map<String, dynamic> payload = (body['payload'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    calls.add(_Call(cmd, payload));
    Object? reply = replies[cmd];
    if (reply is Object Function(Map<String, dynamic>)) reply = reply(payload);
    final Map<String, List<String>> json = <String, List<String>>{Headers.contentTypeHeader: <String>[Headers.jsonContentType]};
    if (reply is int) return ResponseBody.fromString(jsonEncode(<String, dynamic>{'exc_type': 'ValidationError'}), reply, headers: json);
    return ResponseBody.fromString(jsonEncode(<String, dynamic>{'message': reply ?? <String, dynamic>{}}), 200, headers: json);
  }

  @override
  void close({bool force = false}) {}

  List<_Call> of(String cmd) => calls.where((c) => c.cmd == cmd).toList();
}

class _Http extends HttpService {
  _Http(this.server);
  final _Server server;

  @override
  Dio client({bool requireAuth = false, bool routing = false}) => Dio(BaseOptions(baseUrl: 'https://sticks.invalid'))
    ..interceptors.add(const FrappeResponseInterceptor())
    ..httpClientAdapter = server;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;
  late AppDatabase db;
  late NoteRepositoryImpl notes;
  late TodoRepositoryImpl tasks;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('productivity_reinstall');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), (MethodCall call) async => tempDir.path);
    db = AppDatabase();
    notes = NoteRepositoryImpl(db);
    tasks = TodoRepositoryImpl(db);
  });

  tearDownAll(() async => tempDir.delete(recursive: true));

  setUp(() async {
    TelemetryClient.configure(transport: (String cmd, Map<String, dynamic> payload) async {});
    await db.delete(db.notesTable).go();
    await db.delete(db.tasksTable).go();
    await db.delete(db.outboxTable).go();
    await db.delete(db.keyValueTable).go();
    SyncEngine.debugReset();
    if (GetIt.I.isRegistered<HttpService>()) GetIt.I.unregister<HttpService>();
    if (!GetIt.I.isRegistered<AppDatabase>()) GetIt.I.registerSingleton<AppDatabase>(db);
    ProductivitySdkDependencies.register(GetIt.I);
  });

  tearDown(() => TelemetryClient.configure(transport: null));

  Future<List<OutboxEntry>> outbox() => db.select(db.outboxTable).get();

  Future<void> settle() async {
    String? previous;
    for (int i = 0; i < 200; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      final rows = await outbox();
      final String now = (rows.map((r) => '${r.id}:${r.status}:${r.attempts}').toList()..sort()).join('|');
      if (i >= 3 && !rows.any((r) => r.status == OutboxStatus.inFlight.name) && now == previous) return;
      previous = now;
    }
  }

  _Server online() {
    final _Server server = _Server();
    GetIt.I.registerSingleton<HttpService>(_Http(server));
    return server;
  }

  /// A server that keeps notes as the Pulsar cmds do, for whole round trips.
  Map<String, Map<String, dynamic>> keepNotes(_Server server) {
    final Map<String, Map<String, dynamic>> held = <String, Map<String, dynamic>>{};
    server.replies[kSyncNoteCmd] = (Map<String, dynamic> p) {
      held['${p['client_id']}'] = <String, dynamic>{...p, 'deleted': 0};
      return <String, dynamic>{...p, 'kept_server': false};
    };
    server.replies[kDeleteNoteCmd] = (Map<String, dynamic> p) {
      held['${p['client_id']}'] = <String, dynamic>{'client_id': p['client_id'], 'deleted': 1};
      return <String, dynamic>{'deleted': true};
    };
    server.replies[kListNotesCmd] = (Map<String, dynamic> p) => <String, dynamic>{
          'notes': held.values.where((n) => n['deleted'] == 0).toList(),
          'deleted': held.values.where((n) => n['deleted'] == 1).map((n) => n['client_id']).toList(),
          'server_time': '2026-12-19T20:00:00',
          'has_more': false,
        };
    return held;
  }

  group('notes', () {
    test('with no server a note still saves, and a sync says nothing changed', () async {
      final Map<String, dynamic> saved = await notes.saveNote(<String, dynamic>{'title': 'Milk', 'body': ''});
      expect((await notes.loadNotes()).single['id'], saved['id']);
      expect(await notes.syncNow(), isFalse);
    });

    test('a saved note goes to the server under its own id', () async {
      final _Server server = online();
      keepNotes(server);
      final Map<String, dynamic> saved = await notes.saveNote(<String, dynamic>{'title': 'Shopping', 'body': 'Milk\nBread'});
      await settle();
      final _Call push = server.of(kSyncNoteCmd).single;
      expect(push.payload['client_id'], saved['id']);
      expect((push.payload['title'], push.payload['body']), ('Shopping', 'Milk\nBread'));
      expect(await outbox(), isEmpty);
    });

    test('a fresh install gets the notes back, with the ids they had', () async {
      final _Server server = online();
      final Map<String, Map<String, dynamic>> held = keepNotes(server);
      final Map<String, dynamic> saved = await notes.saveNote(<String, dynamic>{'title': 'Keep me', 'body': 'x'});
      await settle();
      // The app is reinstalled: the phone's store is empty, the server is not.
      await db.delete(db.notesTable).go();
      await db.delete(db.keyValueTable).go();
      expect(await notes.loadNotes(), isEmpty);
      expect(held, hasLength(1));

      expect(await notes.syncNow(), isTrue);
      final List<Map<String, dynamic>> back = await notes.loadNotes();
      expect(back.single['id'], saved['id']);
      expect((back.single['title'], back.single['body']), ('Keep me', 'x'));
    });

    test('notes already on the phone go up once after the update', () async {
      final _Server server = online();
      keepNotes(server);
      // Two notes written before notes synced: in the store, never queued.
      final DateTime then = DateTime(2026, 12, 1, 9);
      for (final String id in <String>['old-1', 'old-2']) {
        await db.into(db.notesTable).insert(NotesTableCompanion.insert(
            id: Value(id), title: Value(id), body: const Value('kept'), createdAt: Value(then), updatedAt: Value(then)));
      }
      await notes.syncNow();
      await settle();
      expect(server.of(kSyncNoteCmd).map((c) => c.payload['client_id']).toSet(), <String>{'old-1', 'old-2'});
      server.calls.clear();
      await notes.syncNow();
      await settle();
      expect(server.of(kSyncNoteCmd), isEmpty, reason: 'the upload happens once');
    });

    test('a note deleted on one phone leaves the others', () async {
      final _Server server = online();
      final Map<String, Map<String, dynamic>> held = keepNotes(server);
      final Map<String, dynamic> saved = await notes.saveNote(<String, dynamic>{'title': 'Gone soon', 'body': ''});
      await notes.syncNow(); // this phone has synced before
      await settle();
      await notes.deleteNote('${saved['id']}');
      await settle();
      expect(held['${saved['id']}']!['deleted'], 1);
      // Another phone still holds it until its next sync.
      await db.into(db.notesTable).insert(NotesTableCompanion.insert(
          id: Value('${saved['id']}'), title: const Value('Gone soon'), body: const Value('')));
      await notes.syncNow();
      expect(await notes.loadNotes(), isEmpty);
    });

    test('a pull never overwrites an edit that has not reached the server', () async {
      final _Server server = online();
      server.replies[kSyncNoteCmd] = 503;
      final Map<String, dynamic> saved = await notes.saveNote(<String, dynamic>{'title': 'Mine', 'body': 'unsent'});
      await settle();
      server.replies[kListNotesCmd] = <String, dynamic>{
        'notes': <Map<String, dynamic>>[
          <String, dynamic>{'client_id': saved['id'], 'title': 'Mine', 'body': 'stale', 'updated_at': '2099-01-01T00:00:00'},
        ],
        'deleted': <String>[],
        'server_time': '2026-12-19T20:00:00',
      };
      await notes.syncNow();
      expect((await notes.loadNotes()).single['body'], 'unsent');
    });

    test('when the server holds a newer edit, the phone takes it', () async {
      final _Server server = online();
      server.replies[kSyncNoteCmd] = (Map<String, dynamic> p) => <String, dynamic>{
            'client_id': p['client_id'], 'title': 'Newer', 'body': 'from the other phone',
            'updated_at': '2099-01-01T00:00:00', 'kept_server': true,
          };
      await notes.saveNote(<String, dynamic>{'title': 'Older', 'body': 'here'});
      await settle();
      expect((await notes.loadNotes()).single['body'], 'from the other phone');
    });
  });

  group('tasks', () {
    test('a fresh install gets the tasks back', () async {
      final _Server server = online();
      server.replies['api.projects.list_personal_tasks'] = <String, dynamic>{
        'tasks': <Map<String, dynamic>>[
          <String, dynamic>{'name': 'TASK-1', 'client_id': 'sticks-m1', 'subject': 'Call the bank', 'status': 'Open', 'modified': '2026-12-19 10:00:00'},
        ],
        'server_time': '2026-12-19 10:00:01',
      };
      expect(await tasks.loadTodos(), isEmpty);
      expect(await tasks.syncNow(), isTrue);
      final Map<String, dynamic> back = (await tasks.loadTodos()).single;
      expect((back['id'], back['title']), ('sticks-m1', 'Call the bank'));
    });

    test('tasks already sent before the server kept their owner go up once again', () async {
      final _Server server = online();
      server.replies['api.projects.sync_personal_task'] = (Map<String, dynamic> p) =>
          <String, dynamic>{'name': 'TASK-${p['client_id']}', 'client_id': p['client_id'], 'status': 'Open'};
      server.replies['api.projects.list_personal_tasks'] = <String, dynamic>{'tasks': <Object>[], 'server_time': '2026-12-19 10:00:01'};
      await tasks.saveTodos(<Map<String, dynamic>>[
        <String, dynamic>{'id': 'sticks-m1', 'clientId': 'sticks-m1', 'title': 'Sent long ago'},
      ]);
      await settle();
      server.calls.clear();
      await tasks.syncNow();
      await settle();
      expect(server.of('api.projects.sync_personal_task').map((c) => c.payload['client_id']), <String>['sticks-m1']);
      server.calls.clear();
      await tasks.syncNow();
      await settle();
      expect(server.of('api.projects.sync_personal_task'), isEmpty, reason: 'once only');
    });
  });
}
