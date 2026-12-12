import 'dart:async';
import 'package:equatable/equatable.dart';

enum PushSeverity { info, success, warning, critical }

class PushNotificationMessage extends Equatable {
  const PushNotificationMessage({
    required this.id,
    required this.topic,
    required this.title,
    required this.body,
    required this.severity,
    required this.receivedAt,
    this.isRead = false,
  });

  final String id;
  final String topic;
  final String title;
  final String body;
  final PushSeverity severity;
  final DateTime receivedAt;
  final bool isRead;

  PushNotificationMessage copyWith({bool? isRead}) {
    return PushNotificationMessage(
      id: id,
      topic: topic,
      title: title,
      body: body,
      severity: severity,
      receivedAt: receivedAt,
      isRead: isRead ?? this.isRead,
    );
  }

  @override
  List<Object?> get props => [
        id,
        topic,
        title,
        body,
        severity,
        receivedAt,
        isRead,
      ];
}

class PushNotificationService {
  final StreamController<PushNotificationMessage> _controller =
      StreamController<PushNotificationMessage>.broadcast();
  final Set<String> _topics = <String>{
    'ekyc_alerts',
    'compliance_alerts',
    'sync_events',
  };
  int _msgSeq = 1;

  String deviceToken = 'fcm_live_bloc_token_9f3a8c';

  Stream<PushNotificationMessage> get onMessage => _controller.stream;

  Set<String> get subscribedTopics => Set.unmodifiable(_topics);

  bool toggleTopic(String topic) {
    if (_topics.contains(topic)) {
      _topics.remove(topic);
      return false;
    }
    _topics.add(topic);
    return true;
  }

  PushNotificationMessage? dispatch({
    required String topic,
    required String title,
    required String body,
    PushSeverity severity = PushSeverity.info,
  }) {
    if (!_topics.contains(topic)) {
      return null;
    }
    final msg = PushNotificationMessage(
      id: 'push-${_msgSeq++}',
      topic: topic,
      title: title,
      body: body,
      severity: severity,
      receivedAt: DateTime.now().toUtc(),
    );
    _controller.add(msg);
    return msg;
  }

  Future<void> dispose() => _controller.close();
}
