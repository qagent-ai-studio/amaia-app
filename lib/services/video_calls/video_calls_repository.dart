import 'dart:async';

import 'package:amaia/services/push/push_preferences.dart';
import 'package:amaia/services/video_calls/video_call.dart';
import 'package:amaia/services/video_calls/video_calls_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:logger/logger.dart';

enum VideoCallCancelOutcome { done, gone, locked, offline, failed }

abstract class VideoCallsSource {
  ValueListenable<List<VideoCall>> get calls;

  Future<void> sync();

  Future<VideoCallCancelOutcome> cancel(VideoCall call);
}

VideoCallsRepository? videoCallsRepository;

VideoCallsRepository createVideoCallsRepository() {
  final repository = VideoCallsRepository(
    api: VideoCallsApi.fromEnv(),
    phone: SharedPushPreferences().phone,
  );
  videoCallsRepository = repository;
  return repository;
}

Future<void> syncVideoCalls(VideoCallsSource? source) async {
  if (source == null) return;
  try {
    await source.sync();
  } catch (error) {
    Logger().w('No se pudo actualizar las videollamadas: $error');
  }
}

class VideoCallsForegroundSync with WidgetsBindingObserver {
  VideoCallsForegroundSync(this._source);

  final VideoCallsSource? Function() _source;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) syncVideoCalls(_source());
  }
}

class VideoCallsRepository implements VideoCallsSource {
  VideoCallsRepository({
    required VideoCallsApi api,
    required Future<String?> Function() phone,
    Logger? logger,
  })  : _api = api,
        _phone = phone,
        _logger = logger ?? Logger();

  final VideoCallsApi _api;
  final Future<String?> Function() _phone;
  final Logger _logger;
  final ValueNotifier<List<VideoCall>> _calls = ValueNotifier(const []);
  Future<void>? _running;

  @override
  ValueListenable<List<VideoCall>> get calls => _calls;

  @override
  Future<void> sync() {
    return _running ??= _sync().whenComplete(() => _running = null);
  }

  @override
  Future<VideoCallCancelOutcome> cancel(VideoCall call) async {
    final outcome = await _cancel(call);
    if (outcome == VideoCallCancelOutcome.done ||
        outcome == VideoCallCancelOutcome.gone) {
      _calls.value = [
        for (final item in _calls.value)
          if (item.uuid != call.uuid) item,
      ];
    }
    if (outcome != VideoCallCancelOutcome.offline) unawaited(sync());
    return outcome;
  }

  Future<VideoCallCancelOutcome> _cancel(VideoCall call) async {
    try {
      await _api.cancel(call.uuid);
      return VideoCallCancelOutcome.done;
    } on VideoCallsApiException catch (error) {
      _logger.w('No se pudo cancelar la videollamada ${call.uuid}: $error');
      if (error.isNetwork) return VideoCallCancelOutcome.offline;
      return switch (error.status) {
        404 => VideoCallCancelOutcome.gone,
        409 => VideoCallCancelOutcome.locked,
        _ => VideoCallCancelOutcome.failed,
      };
    }
  }

  Future<void> _sync() async {
    final phone = await _phone();
    if (phone == null) {
      _calls.value = const [];
      return;
    }
    try {
      final calls = await _api.list(phone)
        ..sort((a, b) => a.start.compareTo(b.start));
      _calls.value = List.unmodifiable(calls);
    } on VideoCallsApiException catch (error) {
      _logger.w('No se pudo cargar las videollamadas: $error');
    }
  }
}
