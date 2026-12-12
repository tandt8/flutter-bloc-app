import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_bloc_app/bloc/enterprise_bloc.dart';
import 'package:flutter_bloc_app/bloc/enterprise_event.dart';
import 'package:flutter_bloc_app/bloc/enterprise_state.dart';
import 'package:flutter_bloc_app/features/compliance/ekyc_compliance_engine.dart';
import 'package:flutter_bloc_app/features/notifications/push_notification_service.dart';
import 'package:material_ui/material_ui.dart';

class OfflinePushTab extends StatelessWidget {
  const OfflinePushTab({super.key});

  static const List<String> _allTopics = <String>[
    'ekyc_alerts',
    'compliance_alerts',
    'sync_events',
    'security_notices',
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EnterpriseBloc, EnterpriseState>(
      builder: (context, state) {
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          state.isOnline
                              ? Icons.cloud_done_rounded
                              : Icons.cloud_off_rounded,
                          color: state.isOnline
                              ? const Color(0xFF34D399)
                              : const Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Offline-First Sync Engine',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Switch(
                          key: const Key('connectivity_switch'),
                          value: state.isOnline,
                          onChanged: (online) => context
                              .read<EnterpriseBloc>()
                              .add(ConnectivityChanged(isOnline: online)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Status: ${state.isOnline ? 'ONLINE' : 'OFFLINE (Outbox Queue Active)'} • '
                      'Pending: ${state.pendingOutbox.length} • Synced: ${state.syncedCount}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          key: const Key('sync_now_button'),
                          onPressed: state.isOnline
                              ? () => context
                                  .read<EnterpriseBloc>()
                                  .add(const OfflineSyncRequested())
                              : null,
                          icon: const Icon(Icons.sync_rounded),
                          label: const Text('Sync Outbox Now'),
                        ),
                        OutlinedButton.icon(
                          key: const Key('simulate_push_button'),
                          onPressed: () => context.read<EnterpriseBloc>().add(
                                const PushSimulated(
                                  topic: 'security_notices',
                                  title: 'Device Session Verified',
                                  body: 'Encrypted key rotation completed.',
                                  severity: PushSeverity.info,
                                ),
                              ),
                          icon: const Icon(Icons.notifications_active_rounded),
                          label: const Text('Simulate Push'),
                        ),
                      ],
                    ),
                    if (state.pendingOutbox.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Queued Outbox Operations:',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      for (final op in state.pendingOutbox)
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.schedule_send_rounded),
                          title: Text('${op.id} • ${op.type}'),
                          subtitle: Text(op.payload.toString()),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.notifications_rounded,
                          color: Color(0xFF818CF8),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Push Notifications (${state.unreadNotifications} unread)',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Device Token: ${state.pushToken}',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: Colors.white54,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final topic in _allTopics)
                          FilterChip(
                            label: Text(topic),
                            selected: state.subscribedTopics.contains(topic),
                            onSelected: (_) => context
                                .read<EnterpriseBloc>()
                                .add(PushTopicToggled(topic)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (state.notifications.isEmpty)
                      const Text(
                        'No push messages yet. Run eKYC, Compliance, or Simulate Push.',
                        style: TextStyle(color: Colors.white54),
                      )
                    else
                      for (final msg in state.notifications)
                        ListTile(
                          dense: true,
                          leading: Icon(
                            msg.isRead
                                ? Icons.mark_email_read_rounded
                                : Icons.mark_email_unread_rounded,
                            color: _severityColor(msg.severity),
                          ),
                          title: Text(msg.title),
                          subtitle: Text('[${msg.topic}] ${msg.body}'),
                          trailing: msg.isRead
                              ? null
                              : TextButton(
                                  onPressed: () => context
                                      .read<EnterpriseBloc>()
                                      .add(PushNotificationRead(msg.id)),
                                  child: const Text('Mark Read'),
                                ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Color _severityColor(PushSeverity severity) {
    return switch (severity) {
      PushSeverity.critical => const Color(0xFFEF4444),
      PushSeverity.warning => const Color(0xFFF59E0B),
      PushSeverity.success => const Color(0xFF34D399),
      PushSeverity.info => const Color(0xFF38BDF8),
    };
  }
}

class EkycComplianceTab extends StatefulWidget {
  const EkycComplianceTab({super.key});

  @override
  State<EkycComplianceTab> createState() => _EkycComplianceTabState();
}

class _EkycComplianceTabState extends State<EkycComplianceTab> {
  final TextEditingController _nameController =
      TextEditingController(text: 'Nguyen Minh Anh');
  final TextEditingController _docController =
      TextEditingController(text: 'VN88492014');
  final TextEditingController _countryController =
      TextEditingController(text: 'VN');
  double _liveness = 0.94;
  double _faceMatch = 0.91;

  @override
  void dispose() {
    _nameController.dispose();
    _docController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EnterpriseBloc, EnterpriseState>(
      builder: (context, state) {
        final kyc = state.ekycResult;
        final aml = state.screeningReport;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.verified_user_rounded,
                          color: Color(0xFF38BDF8),
                        ),
                        SizedBox(width: 10),
                        Text(
                          'eKYC Verification & AML/PEP Screening',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('ekyc_name_input'),
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Full Name (try "Ivan Volkov" or "Senator Ray")',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            key: const Key('ekyc_doc_input'),
                            controller: _docController,
                            decoration: const InputDecoration(
                              labelText: 'ID / Passport Number',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            key: const Key('ekyc_country_input'),
                            controller: _countryController,
                            decoration: const InputDecoration(
                              labelText: 'Country (VN, US, KP)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text('Liveness Score: ${(_liveness * 100).round()}%'),
                    Slider(
                      value: _liveness,
                      onChanged: (v) => setState(() => _liveness = v),
                    ),
                    Text('Face Match Score: ${(_faceMatch * 100).round()}%'),
                    Slider(
                      value: _faceMatch,
                      onChanged: (v) => setState(() => _faceMatch = v),
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          key: const Key('submit_ekyc_button'),
                          onPressed: () => context.read<EnterpriseBloc>().add(
                                EkycSubmitted(
                                  fullName: _nameController.text,
                                  documentNumber: _docController.text,
                                  countryCode: _countryController.text,
                                  livenessScore: _liveness,
                                  faceMatchScore: _faceMatch,
                                ),
                              ),
                          icon: const Icon(Icons.fingerprint_rounded),
                          label: Text(
                            state.isOnline
                                ? 'Verify eKYC + Screen AML'
                                : 'Queue eKYC Offline',
                          ),
                        ),
                        OutlinedButton.icon(
                          key: const Key('screen_compliance_button'),
                          onPressed: () => context.read<EnterpriseBloc>().add(
                                ComplianceScreened(
                                  subjectName: _nameController.text,
                                  countryCode: _countryController.text,
                                  annualVolumeUsd: 120000,
                                ),
                              ),
                          icon: const Icon(Icons.policy_rounded),
                          label: const Text('Run Compliance Screening'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (kyc != null) ...[
              const SizedBox(height: 14),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.badge_rounded,
                    color: kyc.status == EkycStatus.verified
                        ? const Color(0xFF34D399)
                        : const Color(0xFFF59E0B),
                  ),
                  title: Text(
                    'eKYC ${kyc.verificationId}: ${kyc.status.name.toUpperCase()}',
                  ),
                  subtitle: Text(
                    '${kyc.fullName} (${kyc.documentNumber} / ${kyc.countryCode})\n'
                    '${kyc.reasons.join(' • ')}',
                  ),
                ),
              ),
            ],
            if (aml != null) ...[
              const SizedBox(height: 14),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.shield_rounded,
                    color: aml.decision == ComplianceDecision.blocked
                        ? const Color(0xFFEF4444)
                        : aml.decision ==
                                ComplianceDecision.enhancedDueDiligence
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF34D399),
                  ),
                  title: Text(
                    'Compliance ${aml.caseId}: ${aml.decision.name.toUpperCase()} '
                    '(Risk ${aml.riskScore}/100)',
                  ),
                  subtitle: Text(
                    '${aml.subjectName} (${aml.countryCode})\n'
                    'Matches: ${aml.matchedLists.join(', ')}',
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
