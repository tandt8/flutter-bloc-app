import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc_app/bloc/enterprise_bloc.dart';
import 'package:flutter_bloc_app/bloc/enterprise_event.dart';
import 'package:flutter_bloc_app/bloc/enterprise_state.dart';
import 'package:flutter_bloc_app/features/compliance/ekyc_compliance_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EnterpriseBloc', () {
    blocTest<EnterpriseBloc, EnterpriseState>(
      'queues eKYC offline and auto-syncs with push alert when back online',
      build: EnterpriseBloc.new,
      act: (bloc) async {
        bloc
          ..add(const EnterpriseStarted())
          ..add(const ConnectivityChanged(isOnline: false))
          ..add(
            const EkycSubmitted(
              fullName: 'Nguyen Minh Anh',
              documentNumber: 'VN88492014',
              countryCode: 'VN',
              livenessScore: 0.95,
              faceMatchScore: 0.93,
            ),
          )
          ..add(const ConnectivityChanged(isOnline: true));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      },
      verify: (bloc) {
        expect(bloc.state.isOnline, isTrue);
        expect(bloc.state.pendingOutbox, isEmpty);
        expect(bloc.state.syncedCount, 1);
        expect(bloc.state.ekycResult?.status, EkycStatus.verified);
        expect(bloc.state.screeningReport?.decision, ComplianceDecision.clear);
        expect(bloc.state.notifications.length, greaterThanOrEqualTo(2));
      },
    );

    blocTest<EnterpriseBloc, EnterpriseState>(
      'blocks sanctioned subject in Compliance Screening and emits critical push',
      build: EnterpriseBloc.new,
      act: (bloc) async {
        bloc
          ..add(const EnterpriseStarted())
          ..add(
            const ComplianceScreened(
              subjectName: 'Ivan Volkov',
              countryCode: 'KP',
              annualVolumeUsd: 250000,
            ),
          );
        await Future<void>.delayed(const Duration(milliseconds: 50));
      },
      verify: (bloc) {
        expect(bloc.state.screeningReport?.decision, ComplianceDecision.blocked);
        expect(bloc.state.screeningReport?.riskScore, 100);
        expect(
          bloc.state.screeningReport?.matchedLists,
          contains('OFAC / UN Sanctions Watchlist'),
        );
        expect(bloc.state.unreadNotifications, 1);
      },
    );

    blocTest<EnterpriseBloc, EnterpriseState>(
      'toggles push topic subscription and mutes unsubscribed topics',
      build: EnterpriseBloc.new,
      act: (bloc) async {
        bloc
          ..add(const EnterpriseStarted())
          ..add(const PushTopicToggled('sync_events'))
          ..add(
            const PushSimulated(
              topic: 'sync_events',
              title: 'Muted event',
              body: 'Should not arrive',
            ),
          );
        await Future<void>.delayed(const Duration(milliseconds: 30));
      },
      verify: (bloc) {
        expect(bloc.state.subscribedTopics.contains('sync_events'), isFalse);
        expect(bloc.state.notifications, isEmpty);
      },
    );
  });
}
