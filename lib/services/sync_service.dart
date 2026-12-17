import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/fit_state.dart';
import 'auth_service.dart';
import 'backup_zip.dart';
import 'crypto_service.dart';
import 'local_store.dart';
import 'media_store.dart';
import 'supabase_config.dart';

enum SyncStatus {
  idle,
  offlineQueued,
  syncing,
  synced,
  error,
}

class SyncResult {
  const SyncResult({
    required this.pushed,
    required this.pulled,
    required this.pending,
    required this.message,
    this.ok = true,
  });

  final int pushed;
  final int pulled;
  final int pending;
  final String message;
  final bool ok;
}

class SyncQueueItem {
  const SyncQueueItem({
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.encryptedPayload,
    required this.nonce,
    required this.keyVersion,
    required this.rev,
    required this.clientUpdatedAt,
    this.deletedAt,
  });

  final String entityType;
  final String entityId;
  final String operation; // 'upsert' | 'delete'
  final String encryptedPayload;
  final String nonce;
  final int keyVersion;
  final int rev;
  final String clientUpdatedAt;
  final String? deletedAt;

  String get compositeKey => '$entityType:$entityId';

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) => SyncQueueItem(
        entityType: json['entityType'] as String,
        entityId: json['entityId'] as String,
        operation: json['operation'] as String? ?? 'upsert',
        encryptedPayload: json['encryptedPayload'] as String,
        nonce: json['nonce'] as String,
        keyVersion: (json['keyVersion'] as num?)?.toInt() ?? 1,
        rev: (json['rev'] as num?)?.toInt() ?? 1,
        clientUpdatedAt: json['clientUpdatedAt'] as String,
        deletedAt: json['deletedAt'] as String?,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'entityType': entityType,
        'entityId': entityId,
        'operation': operation,
        'encryptedPayload': encryptedPayload,
        'nonce': nonce,
        'keyVersion': keyVersion,
        'rev': rev,
        'clientUpdatedAt': clientUpdatedAt,
        if (deletedAt != null) 'deletedAt': deletedAt,
      };
}

/// Manages TREN's offline change queue, E2EE encrypted sync, private Storage
/// encrypted photo/backup uploads, and multi-device Realtime notifications.
class SyncService extends ChangeNotifier {
  SyncService._();

  static final SyncService instance = SyncService._();

  static const _queueKey = 'sync_queue_v1';
  static const _hashesKey = 'sync_hashes_v1';
  static const _deviceIdKey = 'device_id_v1';
  static const _lastSyncKey = 'last_sync_iso_v1';
  static const _revKey = 'sync_rev_counter_v1';

  final List<SyncQueueItem> _queue = <SyncQueueItem>[];
  final Map<String, String> _knownHashes = <String, String>{};

  RealtimeChannel? _realtime;
  Timer? _debounce;
  bool _initialized = false;
  bool _fitListenerAttached = false;

  SyncStatus status = SyncStatus.idle;
  String? lastSyncIso;
  String? lastError;
  String? statusDetail;
  int _revCounter = 0;
  String _deviceId = '';

  List<SyncQueueItem> get pendingItems => List.unmodifiable(_queue);
  int get pendingCount => _queue.length;
  String get deviceId => _deviceId;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await CryptoService.instance.ensureInitialized();
    _loadPersistedQueue();

    if (!_fitListenerAttached) {
      _fitListenerAttached = true;
      fit.addListener(_onFitChanged);
    }

    if (AuthService.instance.isSignedIn && SupabaseConfig.isReady) {
      subscribeRealtime();
    }
  }

  /// Reloads queue state from [Store] (helpful in unit tests with fresh stores).
  void reloadFromStore() {
    _loadPersistedQueue();
    notifyListeners();
  }

  void _loadPersistedQueue() {
    _deviceId = Store.instance.note(_deviceIdKey) ?? '';
    if (_deviceId.isEmpty) {
      _deviceId = _generateDeviceId();
      Store.instance.setNote(_deviceIdKey, _deviceId);
    }

    lastSyncIso = Store.instance.note(_lastSyncKey);
    _revCounter = int.tryParse(Store.instance.note(_revKey) ?? '0') ?? 0;

    _queue.clear();
    final rawQueue = Store.instance.note(_queueKey);
    if (rawQueue != null && rawQueue.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawQueue) as List<dynamic>;
        for (final entry in decoded) {
          if (entry is Map) {
            _queue.add(SyncQueueItem.fromJson(entry.cast<String, dynamic>()));
          }
        }
      } catch (_) {}
    }

    _knownHashes.clear();
    final rawHashes = Store.instance.note(_hashesKey);
    if (rawHashes != null && rawHashes.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawHashes) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is String) _knownHashes[k] = v;
        });
      } catch (_) {}
    }

    if (_queue.isNotEmpty) {
      status = SyncStatus.offlineQueued;
    }
  }

  String _generateDeviceId() {
    final rng = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  void _saveQueueState() {
    Store.instance.setNote(
      _queueKey,
      jsonEncode(_queue.map((e) => e.toJson()).toList(growable: false)),
    );
    Store.instance.setNote(_hashesKey, jsonEncode(_knownHashes));
    Store.instance.setNote(_revKey, '$_revCounter');
    if (lastSyncIso != null) {
      Store.instance.setNote(_lastSyncKey, lastSyncIso!);
    }
  }

  void _onFitChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () {
      unawaited(queueLocalDeltaFromFit());
    });
  }

  String _digest(Map<String, dynamic> map) => jsonEncode(Store.finite(map));

  Map<String, ({String type, String id, Map<String, dynamic> data})> _extractEntitiesFromFit() {
    final raw = Store.finite(fit.toJson()) as Map<String, dynamic>;
    final out = <String, ({String type, String id, Map<String, dynamic> data})>{};

    final profileMap = (raw['profile'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    out['profile:profile'] = (type: 'profile', id: 'profile', data: profileMap);

    void collectList(String rawKey, String entityType, String Function(Map<String, dynamic>, int) idOf) {
      final list = raw[rawKey];
      if (list is! List) return;
      for (var i = 0; i < list.length; i++) {
        final item = list[i];
        if (item is Map) {
          final m = item.cast<String, dynamic>();
          final id = idOf(m, i);
          out['$entityType:$id'] = (type: entityType, id: id, data: m);
        }
      }
    }

    collectList('sessions', 'workout', (m, i) => (m['id']?.toString() ?? m['date']?.toString() ?? 'w_$i'));
    collectList('routines', 'routine', (m, i) => (m['id']?.toString() ?? 'r_$i'));
    collectList('custom', 'custom_exercise', (m, i) => (m['id']?.toString() ?? 'ex_$i'));
    collectList('places', 'place', (m, i) => (m['id']?.toString() ?? 'p_$i'));
    collectList('measures', 'body_measure', (m, i) => (m['id']?.toString() ?? 'bm_$i'));
    collectList('bodyweight', 'bodyweight', (m, i) => (m['date']?.toString() ?? 'bw_$i'));
    collectList('noteFolders', 'note_folder', (m, i) => (m['id']?.toString() ?? 'nf_$i'));
    collectList('notes', 'note', (m, i) => (m['id']?.toString() ?? 'n_$i'));
    collectList('moments', 'moment', (m, i) => (m['id']?.toString() ?? 'm_$i'));
    collectList('passes', 'gym_pass', (m, i) => (m['id']?.toString() ?? 'gp_$i'));

    const entityRootKeys = <String>{
      'profile',
      'sessions',
      'routines',
      'custom',
      'places',
      'measures',
      'bodyweight',
      'noteFolders',
      'notes',
      'moments',
      'passes',
    };
    final settingsData = <String, dynamic>{};
    raw.forEach((k, v) {
      if (!entityRootKeys.contains(k)) {
        settingsData[k] = v;
      }
    });
    out['settings:settings'] = (type: 'settings', id: 'settings', data: settingsData);
    return out;
  }

  /// Diffs current [fit] state, encrypts changed/deleted entities client-side with AES-256-GCM,
  /// and writes them into the persistent offline queue. Returns the number of newly queued changes.
  Future<int> queueLocalDeltaFromFit() async {
    await CryptoService.instance.ensureInitialized();
    final current = _extractEntitiesFromFit();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    var queued = 0;

    for (final entry in current.entries) {
      final composite = entry.key;
      final entity = entry.value;
      final digest = _digest(entity.data);
      if (_knownHashes[composite] == digest) continue;

      _revCounter++;
      final envelope = await CryptoService.instance.encryptJson(entity.data);
      _upsertQueueItem(
        SyncQueueItem(
          entityType: entity.type,
          entityId: entity.id,
          operation: 'upsert',
          encryptedPayload: envelope.ciphertextB64,
          nonce: envelope.nonceB64,
          keyVersion: envelope.keyVersion,
          rev: _revCounter,
          clientUpdatedAt: nowIso,
        ),
      );
      _knownHashes[composite] = digest;
      queued++;
    }

    // Track entity deletions since last known snapshot (excluding singletons).
    final deletedKeys = _knownHashes.keys
        .where((k) => !k.startsWith('profile:') && !k.startsWith('settings:') && !current.containsKey(k))
        .toList();
    for (final composite in deletedKeys) {
      final parts = composite.split(':');
      if (parts.length < 2) continue;
      final entityType = parts.first;
      final entityId = parts.sublist(1).join(':');
      _revCounter++;
      final tombstone = await CryptoService.instance.encryptJson({'deleted': true, 'id': entityId});
      _upsertQueueItem(
        SyncQueueItem(
          entityType: entityType,
          entityId: entityId,
          operation: 'delete',
          encryptedPayload: tombstone.ciphertextB64,
          nonce: tombstone.nonceB64,
          keyVersion: tombstone.keyVersion,
          rev: _revCounter,
          clientUpdatedAt: nowIso,
          deletedAt: nowIso,
        ),
      );
      _knownHashes.remove(composite);
      queued++;
    }

    if (queued > 0) {
      _saveQueueState();
      if (status != SyncStatus.syncing) {
        status = SyncStatus.offlineQueued;
      }
      statusDetail = '${_queue.length} encrypted changes queued offline';
      notifyListeners();
    }
    return queued;
  }

  void _upsertQueueItem(SyncQueueItem item) {
    final idx = _queue.indexWhere((e) => e.compositeKey == item.compositeKey);
    if (idx >= 0) {
      _queue[idx] = item;
    } else {
      _queue.add(item);
    }
  }

  /// Synchronizes queued local encrypted changes and pulls remote multi-device updates.
  Future<SyncResult> syncNow() async {
    await queueLocalDeltaFromFit();

    final auth = AuthService.instance;
    final client = SupabaseConfig.clientOrNull;
    if (!auth.isSignedIn || client == null) {
      status = _queue.isEmpty ? SyncStatus.idle : SyncStatus.offlineQueued;
      statusDetail = 'Offline / Guest Mode · ${_queue.length} queued locally';
      notifyListeners();
      return SyncResult(
        pushed: 0,
        pulled: 0,
        pending: _queue.length,
        message: 'Saved locally (${_queue.length} pending cloud sync).',
      );
    }

    if (!CryptoService.instance.isUnlocked) {
      return SyncResult(
        pushed: 0,
        pulled: 0,
        pending: _queue.length,
        message: 'Unlock encryption key before syncing personal fitness data.',
        ok: false,
      );
    }

    status = SyncStatus.syncing;
    lastError = null;
    notifyListeners();

    var pushed = 0;
    var pulled = 0;

    try {
      // 1. Push encrypted batches through sync-push Edge Function.
      while (_queue.isNotEmpty) {
        final batch = _queue.take(100).toList(growable: false);
        final res = await client.functions.invoke(
          'sync-push',
          body: <String, dynamic>{
            'deviceId': _deviceId,
            'deviceName': 'TREN Android',
            'items': batch.map((e) => e.toJson()).toList(growable: false),
          },
        );
        if (res.status < 200 || res.status >= 300) {
          throw Exception('Sync push failed (${res.status})');
        }
        final data = res.data is Map ? (res.data as Map).cast<String, dynamic>() : const <String, dynamic>{};
        final accepted = ((data['accepted'] as List?) ?? const []).cast<String>().toSet();
        if (accepted.isEmpty && batch.isNotEmpty) {
          throw Exception('Server accepted 0 items');
        }
        _queue.removeWhere((item) => accepted.contains(item.compositeKey));
        pushed += accepted.length;
        _saveQueueState();
      }

      // 2. Pull remote encrypted updates since lastSyncIso.
      final pullRes = await client.functions.invoke(
        'sync-pull',
        body: <String, dynamic>{
          if (lastSyncIso != null) 'since': lastSyncIso,
        },
      );
      if (pullRes.status < 200 || pullRes.status >= 300) {
        throw Exception('Sync pull failed (${pullRes.status})');
      }
      final pullJson = pullRes.data is Map ? (pullRes.data as Map).cast<String, dynamic>() : const <String, dynamic>{};
      final changes = (pullJson['changes'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
      pulled = await _mergeRemoteChanges(changes);

      lastSyncIso = pullJson['serverTime'] as String? ?? DateTime.now().toUtc().toIso8601String();
      _saveQueueState();
      status = SyncStatus.synced;
      statusDetail = 'Synced ($pushed pushed, $pulled updated)';
      notifyListeners();

      return SyncResult(
        pushed: pushed,
        pulled: pulled,
        pending: _queue.length,
        message: statusDetail!,
      );
    } catch (e) {
      status = SyncStatus.error;
      lastError = e.toString();
      statusDetail = 'Sync paused: $e';
      _saveQueueState();
      notifyListeners();
      return SyncResult(
        pushed: pushed,
        pulled: pulled,
        pending: _queue.length,
        message: statusDetail!,
        ok: false,
      );
    }
  }

  Future<int> _mergeRemoteChanges(Map<String, dynamic> changes) async {
    final snapshot = jsonDecode(jsonEncode(Store.finite(fit.toJson()))) as Map<String, dynamic>;
    var mergedCount = 0;

    Future<Map<String, dynamic>?> decryptRow(Map<String, dynamic> row) async {
      final cipher = row['encrypted_payload'] as String?;
      final nonce = row['nonce'] as String?;
      if (cipher == null || nonce == null || cipher.isEmpty || nonce.isEmpty) return null;
      return CryptoService.instance.decryptJson(
        EncryptedEnvelope(
          ciphertextB64: cipher,
          nonceB64: nonce,
          keyVersion: (row['key_version'] as num?)?.toInt() ?? 1,
        ),
      );
    }

    final profileRows = (changes['profiles'] as List?) ?? const [];
    if (profileRows.isNotEmpty) {
      final latest = (profileRows.last as Map).cast<String, dynamic>();
      if (latest['device_id'] != _deviceId) {
        final dec = await decryptRow(latest);
        if (dec != null) {
          snapshot['profile'] = dec;
          mergedCount++;
        }
      }
    }

    final settingsRows = (changes['user_settings_snapshots'] as List?) ?? const [];
    if (settingsRows.isNotEmpty) {
      final latest = (settingsRows.last as Map).cast<String, dynamic>();
      if (latest['device_id'] != _deviceId) {
        final dec = await decryptRow(latest);
        if (dec != null) {
          snapshot.addAll(dec);
          mergedCount++;
        }
      }
    }

    Future<void> mergeList(String table, String snapKey, String Function(Map<String, dynamic>) idOf) async {
      final rows = (changes[table] as List?) ?? const [];
      if (rows.isEmpty) return;
      final list = ((snapshot[snapKey] as List?) ?? <dynamic>[])
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
      final byId = <String, Map<String, dynamic>>{
        for (final item in list) idOf(item): item,
      };
      for (final rawRow in rows) {
        final row = (rawRow as Map).cast<String, dynamic>();
        if (row['device_id'] == _deviceId) continue;
        final id = row['id'] as String?;
        if (id == null) continue;
        if (row['deleted_at'] != null) {
          byId.remove(id);
          mergedCount++;
          continue;
        }
        final dec = await decryptRow(row);
        if (dec != null) {
          byId[id] = dec;
          mergedCount++;
        }
      }
      snapshot[snapKey] = byId.values.toList();
    }

    await mergeList('workouts', 'sessions', (m) => m['id']?.toString() ?? m['date']?.toString() ?? '');
    await mergeList('routines', 'routines', (m) => m['id']?.toString() ?? '');
    await mergeList('exercises_custom', 'custom', (m) => m['id']?.toString() ?? '');
    await mergeList('places', 'places', (m) => m['id']?.toString() ?? '');
    await mergeList('body_measures', 'measures', (m) => m['id']?.toString() ?? '');
    await mergeList('bodyweight_entries', 'bodyweight', (m) => m['date']?.toString() ?? '');
    await mergeList('note_folders', 'noteFolders', (m) => m['id']?.toString() ?? '');
    await mergeList('notes', 'notes', (m) => m['id']?.toString() ?? '');
    await mergeList('moments', 'moments', (m) => m['id']?.toString() ?? '');
    await mergeList('gym_passes', 'passes', (m) => m['id']?.toString() ?? '');

    if (mergedCount > 0) {
      fit.tryApplyBackup(snapshot);
    }
    return mergedCount;
  }

  /// Stores the Argon2id-wrapped DEK recovery metadata in `recovery_key_metadata`.
  Future<bool> uploadRecoveryMetadata(RecoveryBundle bundle) async {
    final client = SupabaseConfig.clientOrNull;
    final userId = AuthService.instance.userId;
    if (client == null || userId == null) return false;
    await client.from('recovery_key_metadata').upsert(
          bundle.toSupabaseRow(userId),
          onConflict: 'user_id',
        );
    return true;
  }

  /// Downloads existing recovery metadata so a user on a new device can unlock their DEK.
  Future<RecoveryBundle?> fetchRecoveryMetadata() async {
    final client = SupabaseConfig.clientOrNull;
    final userId = AuthService.instance.userId;
    if (client == null || userId == null) return null;
    final row = await client.from('recovery_key_metadata').select().eq('user_id', userId).maybeSingle();
    if (row == null) return null;
    return RecoveryBundle.fromSupabaseRow(row);
  }

  /// Encrypts and uploads a progress photo to private bucket `progress-photos`.
  Future<String?> uploadEncryptedPhoto(String localMediaName, String momentId) async {
    final client = SupabaseConfig.clientOrNull;
    final userId = AuthService.instance.userId;
    if (client == null || userId == null || !CryptoService.instance.isUnlocked) return null;
    final plainBytes = await MediaStore.readBytes(localMediaName);
    if (plainBytes == null || plainBytes.isEmpty) return null;
    final encrypted = await CryptoService.instance.encryptBytes(plainBytes);
    final objectPath = '$userId/$momentId.enc';
    await client.storage.from('progress-photos').uploadBinary(
          objectPath,
          encrypted,
          fileOptions: const FileOptions(contentType: 'application/octet-stream', upsert: true),
        );
    return objectPath;
  }

  /// Creates an AES-256-GCM encrypted full backup archive and uploads it to private Storage.
  Future<String?> uploadEncryptedFullBackup() async {
    final client = SupabaseConfig.clientOrNull;
    final userId = AuthService.instance.userId;
    if (client == null || userId == null || !CryptoService.instance.isUnlocked) return null;

    final zipBytes = await buildBackupZip();
    final encrypted = await CryptoService.instance.encryptBytes(zipBytes);
    final objectPath = '$userId/tren-backup-${DateTime.now().toUtc().millisecondsSinceEpoch}.trenbak.enc';
    await client.storage.from('encrypted-backups').uploadBinary(
          objectPath,
          encrypted,
          fileOptions: const FileOptions(contentType: 'application/octet-stream', upsert: true),
        );
    statusDetail = 'Encrypted cloud backup uploaded';
    notifyListeners();
    return objectPath;
  }

  /// Downloads, decrypts, and restores the newest encrypted cloud backup from private Storage.
  Future<bool> restoreLatestEncryptedBackup() async {
    final client = SupabaseConfig.clientOrNull;
    final userId = AuthService.instance.userId;
    if (client == null || userId == null || !CryptoService.instance.isUnlocked) return false;

    final files = await client.storage.from('encrypted-backups').list(path: userId);
    final encFiles = files.where((f) => f.name.endsWith('.enc')).toList()
      ..sort((a, b) => b.name.compareTo(a.name));
    if (encFiles.isEmpty) return false;

    final encryptedBytes = await client.storage
        .from('encrypted-backups')
        .download('$userId/${encFiles.first.name}');
    final zipBytes = await CryptoService.instance.decryptBytes(encryptedBytes);
    if (!looksLikeZip(zipBytes)) return false;
    final ok = await restoreBackupZip(zipBytes);
    if (ok) {
      statusDetail = 'Restored encrypted backup ${encFiles.first.name}';
      notifyListeners();
    }
    return ok;
  }

  void subscribeRealtime() {
    final client = SupabaseConfig.clientOrNull;
    final userId = AuthService.instance.userId;
    if (client == null || userId == null || _realtime != null) return;

    _realtime = client.channel('tren-sync-$userId')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        callback: (payload) {
          final record = payload.newRecord.isNotEmpty ? payload.newRecord : payload.oldRecord;
          if (record['user_id'] == userId && record['device_id'] != _deviceId) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(seconds: 2), () => unawaited(syncNow()));
          }
        },
      )
      ..subscribe();
  }

  void unsubscribeRealtime() {
    _realtime?.unsubscribe();
    _realtime = null;
  }

  void clearOfflineQueue() {
    _queue.clear();
    _knownHashes.clear();
    lastSyncIso = null;
    Store.instance.setNote(_queueKey, '');
    Store.instance.setNote(_hashesKey, '');
    Store.instance.setNote(_lastSyncKey, '');
    status = SyncStatus.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    unsubscribeRealtime();
    if (_fitListenerAttached) {
      fit.removeListener(_onFitChanged);
      _fitListenerAttached = false;
    }
    super.dispose();
  }
}
