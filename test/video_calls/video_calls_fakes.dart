import 'package:amaia/services/video_calls/video_call.dart';
import 'package:amaia/services/video_calls/video_calls_repository.dart';
import 'package:flutter/foundation.dart';

VideoCall videoCall(
  String uuid, {
  DateTime? start,
  String title = 'Reserva de Videollamada',
  String comment = '',
}) =>
    VideoCall(
      uuid: uuid,
      title: title,
      start: (start ?? DateTime(2027, 3, 10, 10, 30)).toUtc(),
      comment: comment,
    );

class FakeVideoCalls implements VideoCallsSource {
  FakeVideoCalls([List<VideoCall> items = const []])
      : _calls = ValueNotifier(items);

  final ValueNotifier<List<VideoCall>> _calls;
  final List<String> cancelled = [];
  VideoCallCancelOutcome outcome = VideoCallCancelOutcome.done;
  int syncs = 0;

  @override
  ValueListenable<List<VideoCall>> get calls => _calls;

  set items(List<VideoCall> value) => _calls.value = value;

  @override
  Future<void> sync() async => syncs++;

  @override
  Future<VideoCallCancelOutcome> cancel(VideoCall call) async {
    cancelled.add(call.uuid);
    if (outcome == VideoCallCancelOutcome.done ||
        outcome == VideoCallCancelOutcome.gone) {
      _calls.value = [
        for (final item in _calls.value)
          if (item.uuid != call.uuid) item,
      ];
    }
    return outcome;
  }
}
