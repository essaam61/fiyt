import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import 'sync_service.dart';

/// Runs sync on start, when the network comes back, every few minutes,
/// and shortly after local writes (debounced).
class SyncScheduler {
  SyncScheduler(this._sync,
      {Connectivity? connectivity, this.interval = const Duration(minutes: 5)})
      : _connectivity = connectivity ?? Connectivity();

  final SyncService _sync;
  final Connectivity _connectivity;
  final Duration interval;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _periodic;
  Timer? _debounce;

  void start() {
    _run();
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      if (results.any((r) => r != ConnectivityResult.none)) requestSoon();
    });
    _periodic = Timer.periodic(interval, (_) => _run());
  }

  void requestSoon({Duration delay = const Duration(seconds: 3)}) {
    _debounce?.cancel();
    _debounce = Timer(delay, _run);
  }

  Future<void> _run() async {
    try {
      await _sync.sync();
    } on StateError {
      // signed out: nothing to sync
    } catch (e, s) {
      debugPrint('Sync failed: $e\n$s');
    }
  }

  void dispose() {
    _subscription?.cancel();
    _periodic?.cancel();
    _debounce?.cancel();
  }
}
