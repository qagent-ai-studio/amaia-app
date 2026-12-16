import 'dart:async';
import 'dart:convert';

import 'package:amaia/services/push/push_api.dart';
import 'package:amaia/services/push/push_message.dart';
import 'package:amaia/services/push/push_messaging.dart';
import 'package:amaia/services/push/push_preferences.dart';
import 'package:amaia/services/push/push_presenter.dart';
import 'package:amaia/services/push/push_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FakeMessaging implements PushMessaging {
  final StreamController<String> registered = StreamController.broadcast();
  final StreamController<PushMessage> messages = StreamController.broadcast();
  final StreamController<PushMessage> opened = StreamController.broadcast();
  PushMessage? initial;
  int registerCalls = 0;
  int permissionRequests = 0;
  String? idOnRegister;

  @override
  Future<void> register() async {
    registerCalls++;
    final id = idOnRegister;
    if (id != null) registered.add(id);
  }

  @override
  Stream<String> get onRegistered => registered.stream;

  @override
  Stream<PushMessage> get onMessage => messages.stream;

  @override
  Stream<PushMessage> get onMessageOpenedApp => opened.stream;

  @override
  Future<PushMessage?> getInitialMessage() async => initial;

  @override
  Future<void> requestPermission() async {
    permissionRequests++;
  }
}

class FakePreferences implements PushPreferences {
  FakePreferences({this.storedPhone, this.storedRegistrationId});

  String? storedPhone;
  String? storedRegistrationId;
  bool requested = false;

  @override
  Future<String?> phone() async => storedPhone;

  @override
  Future<bool> permissionRequested() async => requested;

  @override
  Future<void> setPermissionRequested() async {
    requested = true;
  }

  @override
  Future<String?> registrationId() async => storedRegistrationId;

  @override
  Future<void> setRegistrationId(String id) async {
    storedRegistrationId = id;
  }
}

class FakePresenter implements PushPresenter {
  final List<PushMessage> shown = [];
  void Function(String id)? onTap;
  String? payload;

  @override
  Future<void> initialize(void Function(String id) onTap) async {
    this.onTap = onTap;
  }

  @override
  Future<String?> launchPayload() async => payload;

  @override
  Future<void> show(PushMessage message) async {
    shown.add(message);
  }
}

class FakeServer {
  final List<http.Request> requests = [];
  bool online = true;
  int tokenFailures = 0;
  List<Map<String, Object?>> notifications = [];

  List<Map<String, dynamic>> get statusBodies => requests
      .where((r) => r.url.path == '/status')
      .map((r) => jsonDecode(r.body) as Map<String, dynamic>)
      .toList();

  List<Map<String, dynamic>> get tokenBodies => requests
      .where((r) => r.url.path == '/token')
      .map((r) => jsonDecode(r.body) as Map<String, dynamic>)
      .toList();

  PushApi api() => PushApi(
        client: MockClient((request) async {
          if (!online) throw http.ClientException('sin conexion');
          requests.add(request);
          if (request.url.path == '/token' && tokenFailures > 0) {
            tokenFailures--;
            return http.Response('', 500);
          }
          if (request.url.path == '/notifications') {
            final query = jsonDecode(request.body) as Map<String, dynamic>;
            final filtered = notifications
                .where((n) => n['read'] == query['read'])
                .take(query['limit'] as int)
                .toList();
            return http.Response.bytes(
                utf8.encode(jsonEncode({'notifications': filtered})), 200);
          }
          return http.Response('', 200);
        }),
        tokenUrl: 'https://api.test/token',
        statusUrl: 'https://api.test/status',
        notificationsUrl: 'https://api.test/notifications',
      );
}

Future<PushStore> memoryStore() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onCreate: (db, _) => PushStore.createTables(db),
      ));
  return PushStore(() async => db);
}
