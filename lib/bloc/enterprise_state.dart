import 'package:equatable/equatable.dart';
import 'package:flutter_bloc_app/features/compliance/ekyc_compliance_engine.dart';
import 'package:flutter_bloc_app/features/notifications/push_notification_service.dart';
import 'package:flutter_bloc_app/features/offline/offline_sync_repository.dart';

class EnterpriseState extends Equatable {
  const EnterpriseState({
    this.isOnline = true,
    this.pendingOutbox = const <SyncOperation>[],
    this.syncedCount = 0,
    this.lastSyncedAt,
    this.pushToken = '',
    this.subscribedTopics = const <String>{},
    this.notifications = const <PushNotificationMessage>[],
    this.ekycResult,
    this.screeningReport,
    this.lastStatus = 'Enterprise services initialized',
  });

  final bool isOnline;
  final List<SyncOperation> pendingOutbox;
  final int syncedCount;
  final DateTime? lastSyncedAt;
  final String pushToken;
  final Set<String> subscribedTopics;
  final List<PushNotificationMessage> notifications;
  final EkycResult? ekycResult;
  final ScreeningReport? screeningReport;
  final String lastStatus;

  int get unreadNotifications =>
      notifications.where((msg) => !msg.isRead).length;

  EnterpriseState copyWith({
    bool? isOnline,
    List<SyncOperation>? pendingOutbox,
    int? syncedCount,
    DateTime? lastSyncedAt,
    String? pushToken,
    Set<String>? subscribedTopics,
    List<PushNotificationMessage>? notifications,
    EkycResult? ekycResult,
    ScreeningReport? screeningReport,
    String? lastStatus,
  }) {
    return EnterpriseState(
      isOnline: isOnline ?? this.isOnline,
      pendingOutbox: pendingOutbox ?? this.pendingOutbox,
      syncedCount: syncedCount ?? this.syncedCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      pushToken: pushToken ?? this.pushToken,
      subscribedTopics: subscribedTopics ?? this.subscribedTopics,
      notifications: notifications ?? this.notifications,
      ekycResult: ekycResult ?? this.ekycResult,
      screeningReport: screeningReport ?? this.screeningReport,
      lastStatus: lastStatus ?? this.lastStatus,
    );
  }

  @override
  String toString() =>
      'EnterpriseState(online: $isOnline, outbox: ${pendingOutbox.length}, '
      'unreadPush: $unreadNotifications, kyc: ${ekycResult?.status.name}, '
      'aml: ${screeningReport?.decision.name})';

  @override
  List<Object?> get props => [
        isOnline,
        pendingOutbox,
        syncedCount,
        lastSyncedAt,
        pushToken,
        subscribedTopics,
        notifications,
        ekycResult,
        screeningReport,
        lastStatus,
      ];
}
