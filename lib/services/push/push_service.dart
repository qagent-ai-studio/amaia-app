import 'dart:async';

import 'package:amaia/services/push/push_api.dart';
import 'package:amaia/services/push/push_message.dart';
import 'package:amaia/services/push/push_messaging.dart';
import 'package:amaia/services/push/push_notification_item.dart';
import 'package:amaia/services/push/push_preferences.dart';
import 'package:amaia/services/push/push_presenter.dart';
import 'package:amaia/services/push/push_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:logger/logger.dart';

class InboxResult {
  const InboxResult({required this.items, required this.offline});

  final List<PushNotificationItem> items;
  final bool offline;
}

abstract class InboxSource {
  ValueListenable<int> get inboxVersion;

  ValueListenable<String?> get openedNotification;

  ValueListenable<int> get unreadCount;

  Future<InboxResult> loadInbox();

  Future<void> markRead(String id);

  void consumeOpenedNotification();
}

class PushService implements InboxSource {
  PushService({
    required PushMessaging messaging,
    required PushApi api,
    required PushStore store,
    required PushPreferences preferences,
    required bool isIOS,
    PushPresenter? presenter,
    Future<void> Function()? syncSharedConfig,
    Future<void> Function()? onRemindersChange,
    Logger? logger,
    Duration registrationRetryDelay = const Duration(seconds: 30),
  })  : _messaging = messaging,
        _api = api,
        _store = store,
        _preferences = preferences,
        _isIOS = isIOS,
        _presenter = presenter,
        _syncSharedConfig = syncSharedConfig,
        _onRemindersChange = onRemindersChange,
        _logger = logger ?? Logger(),
        _registrationRetryDelay = registrationRetryDelay;

  final PushMessaging _messaging;
  final PushApi _api;
  final PushStore _store;
  final PushPreferences _preferences;
  final bool _isIOS;
  final PushPresenter? _presenter;
  final Future<void> Function()? _syncSharedConfig;
  final Future<void> Function()? _onRemindersChange;
  final Logger _logger;
  final Duration _registrationRetryDelay;
  final List<StreamSubscription<Object>> _subscriptions = [];
  String? _registeredKey;

  final ValueNotifier<int> _inboxVersion = ValueNotifier(0);
  final ValueNotifier<String?> _openedNotification = ValueNotifier(null);
  final ValueNotifier<int> _unreadCount = ValueNotifier(0);

  @override
  ValueListenable<int> get inboxVersion => _inboxVersion;

  @override
  ValueListenable<String?> get openedNotification => _openedNotification;

  @override
  ValueListenable<int> get unreadCount => _unreadCount;

  String get platform => _isIOS ? 'ios' : 'android';

  Future<void> start() async {
    _subscriptions
      ..add(_messaging.onRegistered.listen(registerDevice))
      ..add(_messaging.onMessage.listen(handleForegroundMessage))
      ..add(_messaging.onMessageOpenedApp
          .where((message) => !message.isRemindersChange)
          .listen((message) => openNotification(message.id)));

    final presenter = _presenter;
    if (!_isIOS && presenter != null) {
      await presenter.initialize(openNotification);
      final payload = await presenter.launchPayload();
      if (payload != null) await openNotification(payload);
    }

    final initial = await _messaging.getInitialMessage();
    if (initial != null && !initial.isRemindersChange) {
      await openNotification(initial.id);
    }

    if (await _preferences.phone() != null &&
        !await _preferences.permissionRequested()) {
      await _requestPermission();
    }
    await registerDevice();
    await _registerWithFirebase();
    await flushPendingReads();
    await refreshUnreadCount();
  }

  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }

  Future<void> onPhoneValidated() async {
    await _syncShared();
    await _requestPermission();
    await registerDevice();
    await _registerWithFirebase();
  }

  Future<void> registerDevice([String? newRegistrationId]) async {
    if (newRegistrationId != null) {
      await _preferences.setRegistrationId(newRegistrationId);
    }
    final phone = await _preferences.phone();
    final registrationId =
        newRegistrationId ?? await _preferences.registrationId();
    if (phone == null || registrationId == null) return;
    final key = '$phone|$registrationId';
    if (key == _registeredKey) return;
    if (await _sendRegistration(phone, registrationId)) {
      _registeredKey = key;
      return;
    }
    unawaited(_retryRegistration(phone, registrationId, key));
  }

  Future<void> handleForegroundMessage(PushMessage message) async {
    if (message.isRemindersChange) {
      await _remindersChanged();
      return;
    }
    final presenter = _presenter;
    if (!_isIOS && presenter != null) {
      try {
        await presenter.show(message);
      } catch (error) {
        _logger.w('No se pudo mostrar la notificación: $error');
      }
    }
    if (!_isIOS) await _report(message.id, PushStatus.delivered);
    _inboxVersion.value++;
    await refreshUnreadCount();
  }

  Future<void> refreshUnreadCount() async {
    final phone = await _preferences.phone();
    if (phone == null) return;
    try {
      final pending = (await _store.pendingReads()).toSet();
      final unread = await _api.fetchNotifications(phone, read: false);
      _unreadCount.value =
          unread.where((item) => !pending.contains(item.id)).length;
    } catch (error) {
      _logger.w('No se pudo actualizar la cantidad de no leídas: $error');
      await _refreshUnreadFromStore();
    }
  }

  Future<void> openNotification(String id) async {
    _openedNotification.value = id;
    await markRead(id);
  }

  @override
  void consumeOpenedNotification() {
    _openedNotification.value = null;
  }

  @override
  Future<void> markRead(String id) async {
    await _store.markReadLocally(id);
    if (!await _report(id, PushStatus.read)) {
      await _store.addPendingRead(id);
    }
    await _refreshUnreadFromStore();
  }

  Future<void> flushPendingReads() async {
    for (final id in await _store.pendingReads()) {
      if (await _report(id, PushStatus.read)) {
        await _store.removePendingRead(id);
      }
    }
  }

  @override
  Future<InboxResult> loadInbox() async {
    await flushPendingReads();
    final phone = await _preferences.phone();
    final pending = (await _store.pendingReads()).toSet();
    if (phone != null) {
      try {
        final remote = await Future.wait([
          _api.fetchNotifications(phone, read: false),
          _api.fetchNotifications(phone, read: true),
        ]);
        final items = [...remote[0], ...remote[1]]
            .map((item) =>
                pending.contains(item.id) ? item.copyWith(read: true) : item)
            .toList()
          ..sort((a, b) => b.sentAt.compareTo(a.sentAt));
        await _store.saveInbox(items);
        _unreadCount.value = items.where((item) => !item.read).length;
        return InboxResult(items: items, offline: false);
      } catch (error) {
        _logger.w('No se pudo obtener la bandeja: $error');
      }
    }
    final cached = await _store.loadInbox();
    _unreadCount.value = cached.where((item) => !item.read).length;
    return InboxResult(items: cached, offline: true);
  }

  Future<void> _remindersChanged() async {
    final onRemindersChange = _onRemindersChange;
    if (onRemindersChange == null) return;
    try {
      await onRemindersChange();
    } catch (error) {
      _logger
          .w('No se pudo sincronizar los recordatorios tras el push: $error');
    }
  }

  Future<void> _syncShared() async {
    final sync = _syncSharedConfig;
    if (sync == null) return;
    try {
      await sync();
    } catch (error) {
      _logger
          .w('No se pudo compartir la configuración con la extensión: $error');
    }
  }

  Future<void> _registerWithFirebase() async {
    try {
      await _messaging.register();
    } catch (error) {
      _logger.w('No se pudo registrar en Firebase Cloud Messaging: $error');
    }
  }

  Future<void> _retryRegistration(
      String phone, String registrationId, String key) async {
    await Future<void>.delayed(_registrationRetryDelay);
    if (key == _registeredKey) return;
    final currentPhone = await _preferences.phone();
    final currentId = await _preferences.registrationId();
    if (key != '$currentPhone|$currentId') return;
    if (await _sendRegistration(phone, registrationId)) {
      _registeredKey = key;
    }
  }

  Future<bool> _sendRegistration(String phone, String registrationId) async {
    try {
      await _api.registerDevice(
          phone: phone, fid: registrationId, platform: platform);
      return true;
    } catch (error) {
      _logger
          .w('No se pudo registrar el dispositivo para notificaciones: $error');
      return false;
    }
  }

  Future<void> _requestPermission() async {
    try {
      await _messaging.requestPermission();
    } catch (error) {
      _logger.w('No se pudo solicitar el permiso de notificaciones: $error');
    }
    await _preferences.setPermissionRequested();
  }

  Future<bool> _report(String id, PushStatus status) async {
    final phone = await _preferences.phone();
    if (phone == null) return false;
    try {
      await _api.reportStatus(phone: phone, id: id, status: status);
      return true;
    } catch (error) {
      _logger.w('No se pudo informar ${status.name} de $id: $error');
      return false;
    }
  }

  Future<void> _refreshUnreadFromStore() async {
    final cached = await _store.loadInbox();
    _unreadCount.value = cached.where((item) => !item.read).length;
  }
}

Future<bool> reportDeliveredInBackground({
  required PushMessage? message,
  required PushApi api,
  required String? phone,
  required bool isIOS,
}) async {
  if (isIOS || message == null || phone == null || phone.isEmpty) {
    return false;
  }
  try {
    await api.reportStatus(
        phone: phone, id: message.id, status: PushStatus.delivered);
    return true;
  } catch (_) {
    return false;
  }
}

class PushForegroundRefresh with WidgetsBindingObserver {
  PushForegroundRefresh(this._service);

  final PushService? Function() _service;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _service()?.refreshUnreadCount();
  }
}
