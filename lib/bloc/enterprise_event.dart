import 'package:equatable/equatable.dart';
import 'package:flutter_bloc_app/features/notifications/push_notification_service.dart';

sealed class EnterpriseEvent extends Equatable {
  const EnterpriseEvent();

  @override
  List<Object?> get props => const [];
}

final class EnterpriseStarted extends EnterpriseEvent {
  const EnterpriseStarted();
}

final class ConnectivityChanged extends EnterpriseEvent {
  const ConnectivityChanged({required this.isOnline});

  final bool isOnline;

  @override
  List<Object?> get props => [isOnline];
}

final class OfflineSyncRequested extends EnterpriseEvent {
  const OfflineSyncRequested();
}

final class PushTopicToggled extends EnterpriseEvent {
  const PushTopicToggled(this.topic);

  final String topic;

  @override
  List<Object?> get props => [topic];
}

final class PushNotificationReceived extends EnterpriseEvent {
  const PushNotificationReceived(this.message);

  final PushNotificationMessage message;

  @override
  List<Object?> get props => [message];
}

final class PushNotificationRead extends EnterpriseEvent {
  const PushNotificationRead(this.messageId);

  final String messageId;

  @override
  List<Object?> get props => [messageId];
}

final class PushSimulated extends EnterpriseEvent {
  const PushSimulated({
    required this.topic,
    required this.title,
    required this.body,
    this.severity = PushSeverity.info,
  });

  final String topic;
  final String title;
  final String body;
  final PushSeverity severity;

  @override
  List<Object?> get props => [topic, title, body, severity];
}

final class EkycSubmitted extends EnterpriseEvent {
  const EkycSubmitted({
    required this.fullName,
    required this.documentNumber,
    required this.countryCode,
    required this.livenessScore,
    required this.faceMatchScore,
  });

  final String fullName;
  final String documentNumber;
  final String countryCode;
  final double livenessScore;
  final double faceMatchScore;

  @override
  List<Object?> get props => [
        fullName,
        documentNumber,
        countryCode,
        livenessScore,
        faceMatchScore,
      ];
}

final class ComplianceScreened extends EnterpriseEvent {
  const ComplianceScreened({
    required this.subjectName,
    required this.countryCode,
    this.annualVolumeUsd = 25000,
  });

  final String subjectName;
  final String countryCode;
  final int annualVolumeUsd;

  @override
  List<Object?> get props => [subjectName, countryCode, annualVolumeUsd];
}
