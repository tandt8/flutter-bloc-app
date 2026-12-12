import 'package:equatable/equatable.dart';

enum SyncStatus { pending, synced, failed }

class SyncOperation extends Equatable {
  const SyncOperation({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
    this.status = SyncStatus.pending,
  });

  final String id;
  final String type;
  final Map<String, Object?> payload;
  final DateTime createdAt;
  final SyncStatus status;

  SyncOperation copyWith({SyncStatus? status}) {
    return SyncOperation(
      id: id,
      type: type,
      payload: payload,
      createdAt: createdAt,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [id, type, payload, createdAt, status];
}

class OfflineSyncRepository {
  final Map<String, Object?> _localCache = <String, Object?>{};
  final List<SyncOperation> _outbox = <SyncOperation>[];
  int _seq = 1;

  bool isOnline = true;
  DateTime? lastSyncedAt;

  List<SyncOperation> get pendingOperations =>
      _outbox.where((op) => op.status == SyncStatus.pending).toList();

  Map<String, Object?> get cacheSnapshot => Map.unmodifiable(_localCache);

  void writeCache(String key, Object? value) {
    _localCache[key] = value;
  }

  T? readCache<T>(String key) => _localCache[key] as T?;

  SyncOperation enqueue(String type, Map<String, Object?> payload) {
    final op = SyncOperation(
      id: 'sync-${_seq++}',
      type: type,
      payload: Map<String, Object?>.unmodifiable(payload),
      createdAt: DateTime.now().toUtc(),
    );
    _outbox.add(op);
    _localCache['last_outbox_${op.id}'] = payload;
    return op;
  }

  Future<List<SyncOperation>> syncPending(
    Future<void> Function(SyncOperation op) handler,
  ) async {
    if (!isOnline) {
      return const <SyncOperation>[];
    }
    final synced = <SyncOperation>[];
    for (var i = 0; i < _outbox.length; i++) {
      final op = _outbox[i];
      if (op.status != SyncStatus.pending) {
        continue;
      }
      await handler(op);
      final done = op.copyWith(status: SyncStatus.synced);
      _outbox[i] = done;
      synced.add(done);
    }
    if (synced.isNotEmpty) {
      lastSyncedAt = DateTime.now().toUtc();
    }
    return synced;
  }
}
