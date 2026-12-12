import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_bloc_app/bloc/enterprise_event.dart';
import 'package:flutter_bloc_app/bloc/enterprise_state.dart';
import 'package:flutter_bloc_app/features/compliance/ekyc_compliance_engine.dart';
import 'package:flutter_bloc_app/features/notifications/push_notification_service.dart';
import 'package:flutter_bloc_app/features/offline/offline_sync_repository.dart';

class EnterpriseBloc extends Bloc<EnterpriseEvent, EnterpriseState> {
  EnterpriseBloc({
    OfflineSyncRepository? offlineRepo,
    PushNotificationService? pushService,
    EkycComplianceEngine? complianceEngine,
  })  : _offlineRepo = offlineRepo ?? OfflineSyncRepository(),
        _pushService = pushService ?? PushNotificationService(),
        _engine = complianceEngine ?? EkycComplianceEngine(),
        super(const EnterpriseState()) {
    on<EnterpriseStarted>(_onStarted);
    on<ConnectivityChanged>(_onConnectivityChanged);
    on<OfflineSyncRequested>(_onSyncRequested);
    on<PushTopicToggled>(_onTopicToggled);
    on<PushNotificationReceived>(_onPushReceived);
    on<PushNotificationRead>(_onPushRead);
    on<PushSimulated>(_onPushSimulated);
    on<EkycSubmitted>(_onEkycSubmitted);
    on<ComplianceScreened>(_onComplianceScreened);

    _pushSub = _pushService.onMessage.listen(
      (msg) => add(PushNotificationReceived(msg)),
    );
  }

  final OfflineSyncRepository _offlineRepo;
  final PushNotificationService _pushService;
  final EkycComplianceEngine _engine;
  StreamSubscription<PushNotificationMessage>? _pushSub;

  void _onStarted(EnterpriseStarted event, Emitter<EnterpriseState> emit) {
    emit(
      state.copyWith(
        isOnline: _offlineRepo.isOnline,
        pushToken: _pushService.deviceToken,
        subscribedTopics: _pushService.subscribedTopics,
        pendingOutbox: _offlineRepo.pendingOperations,
        lastStatus: 'Offline cache, Push, eKYC & Compliance ready',
      ),
    );
  }

  Future<void> _onConnectivityChanged(
    ConnectivityChanged event,
    Emitter<EnterpriseState> emit,
  ) async {
    _offlineRepo.isOnline = event.isOnline;
    emit(
      state.copyWith(
        isOnline: event.isOnline,
        lastStatus: event.isOnline
            ? 'Back online — syncing queued operations'
            : 'Offline mode — writes queued in local outbox',
      ),
    );
    if (event.isOnline && _offlineRepo.pendingOperations.isNotEmpty) {
      await _flushOutbox(emit);
    }
  }

  Future<void> _onSyncRequested(
    OfflineSyncRequested event,
    Emitter<EnterpriseState> emit,
  ) async {
    if (!_offlineRepo.isOnline) {
      emit(state.copyWith(lastStatus: 'Cannot sync while offline'));
      return;
    }
    await _flushOutbox(emit);
  }

  void _onTopicToggled(PushTopicToggled event, Emitter<EnterpriseState> emit) {
    final enabled = _pushService.toggleTopic(event.topic);
    emit(
      state.copyWith(
        subscribedTopics: _pushService.subscribedTopics,
        lastStatus:
            '${enabled ? 'Subscribed' : 'Unsubscribed'}: ${event.topic}',
      ),
    );
  }

  void _onPushReceived(
    PushNotificationReceived event,
    Emitter<EnterpriseState> emit,
  ) {
    emit(
      state.copyWith(
        notifications: <PushNotificationMessage>[
          event.message,
          ...state.notifications,
        ],
      ),
    );
  }

  void _onPushRead(PushNotificationRead event, Emitter<EnterpriseState> emit) {
    final updated = state.notifications
        .map((m) => m.id == event.messageId ? m.copyWith(isRead: true) : m)
        .toList();
    emit(state.copyWith(notifications: updated));
  }

  void _onPushSimulated(PushSimulated event, Emitter<EnterpriseState> emit) {
    final sent = _pushService.dispatch(
      topic: event.topic,
      title: event.title,
      body: event.body,
      severity: event.severity,
    );
    emit(
      state.copyWith(
        lastStatus: sent != null
            ? 'Push sent on ${event.topic}'
            : 'Topic ${event.topic} is muted',
      ),
    );
  }

  void _onEkycSubmitted(EkycSubmitted event, Emitter<EnterpriseState> emit) {
    final payload = <String, Object?>{
      'fullName': event.fullName,
      'documentNumber': event.documentNumber,
      'countryCode': event.countryCode,
      'livenessScore': event.livenessScore,
      'faceMatchScore': event.faceMatchScore,
    };
    _offlineRepo.writeCache('latest_ekyc_draft', payload);

    if (!_offlineRepo.isOnline) {
      _offlineRepo.enqueue('ekyc_submit', payload);
      emit(
        state.copyWith(
          pendingOutbox: _offlineRepo.pendingOperations,
          lastStatus: 'Offline: eKYC cached & queued for auto-sync',
        ),
      );
      return;
    }

    _processEkycAndScreen(payload, emit);
  }

  void _onComplianceScreened(
    ComplianceScreened event,
    Emitter<EnterpriseState> emit,
  ) {
    final payload = <String, Object?>{
      'subjectName': event.subjectName,
      'countryCode': event.countryCode,
      'annualVolumeUsd': event.annualVolumeUsd,
    };
    if (!_offlineRepo.isOnline) {
      _offlineRepo.enqueue('compliance_screen', payload);
      emit(
        state.copyWith(
          pendingOutbox: _offlineRepo.pendingOperations,
          lastStatus: 'Offline: Compliance check queued in outbox',
        ),
      );
      return;
    }

    _processCompliance(payload, emit);
  }

  Future<void> _flushOutbox(Emitter<EnterpriseState> emit) async {
    final synced = await _offlineRepo.syncPending((op) async {
      if (op.type == 'ekyc_submit') {
        _processEkycAndScreen(op.payload, emit);
      } else if (op.type == 'compliance_screen') {
        _processCompliance(op.payload, emit);
      }
    });
    if (synced.isEmpty) {
      emit(state.copyWith(lastStatus: 'Outbox already up to date'));
      return;
    }
    _pushService.dispatch(
      topic: 'sync_events',
      title: 'Offline Outbox Synced',
      body: 'Replayed ${synced.length} queued operation(s) cleanly.',
      severity: PushSeverity.success,
    );
    emit(
      state.copyWith(
        pendingOutbox: _offlineRepo.pendingOperations,
        syncedCount: state.syncedCount + synced.length,
        lastSyncedAt: _offlineRepo.lastSyncedAt,
        lastStatus: 'Synced ${synced.length} queued operation(s)',
      ),
    );
  }

  void _processEkycAndScreen(
    Map<String, Object?> payload,
    Emitter<EnterpriseState> emit,
  ) {
    final kyc = _engine.verifyIdentity(
      fullName: payload['fullName']! as String,
      documentNumber: payload['documentNumber']! as String,
      countryCode: payload['countryCode']! as String,
      livenessScore: (payload['livenessScore']! as num).toDouble(),
      faceMatchScore: (payload['faceMatchScore']! as num).toDouble(),
    );
    final aml = _engine.screenCompliance(
      subjectName: kyc.fullName,
      countryCode: kyc.countryCode,
    );
    _offlineRepo.writeCache('latest_ekyc_result', kyc.verificationId);
    _pushService.dispatch(
      topic: 'ekyc_alerts',
      title: 'eKYC ${kyc.status.name.toUpperCase()} (${kyc.verificationId})',
      body: '${kyc.fullName} — AML: ${aml.decision.name} (Risk ${aml.riskScore}/100)',
      severity: aml.decision == ComplianceDecision.blocked
          ? PushSeverity.critical
          : kyc.status == EkycStatus.verified
              ? PushSeverity.success
              : PushSeverity.warning,
    );
    emit(
      state.copyWith(
        ekycResult: kyc,
        screeningReport: aml,
        lastStatus: 'eKYC ${kyc.status.name} + AML ${aml.decision.name}',
      ),
    );
  }

  void _processCompliance(
    Map<String, Object?> payload,
    Emitter<EnterpriseState> emit,
  ) {
    final report = _engine.screenCompliance(
      subjectName: payload['subjectName']! as String,
      countryCode: payload['countryCode']! as String,
      annualVolumeUsd: (payload['annualVolumeUsd'] as int?) ?? 25000,
    );
    _pushService.dispatch(
      topic: 'compliance_alerts',
      title: 'Compliance ${report.decision.name.toUpperCase()} (${report.caseId})',
      body: '${report.subjectName} (${report.countryCode}) risk ${report.riskScore}/100',
      severity: report.decision == ComplianceDecision.blocked
          ? PushSeverity.critical
          : report.decision == ComplianceDecision.enhancedDueDiligence
              ? PushSeverity.warning
              : PushSeverity.success,
    );
    emit(
      state.copyWith(
        screeningReport: report,
        lastStatus: 'Screened ${report.subjectName}: ${report.decision.name}',
      ),
    );
  }

  @override
  Future<void> close() async {
    await _pushSub?.cancel();
    await _pushService.dispose();
    return super.close();
  }
}
