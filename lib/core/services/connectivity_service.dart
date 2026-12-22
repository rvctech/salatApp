import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Connectivity is used **only** to inform the UI whether an internet
/// connection is present. Salat never needs the network to function.
abstract interface class ConnectivityService {
  Future<bool> isOnline();
  Stream<bool> watchOnline();
}

class ConnectivityPlusService implements ConnectivityService {
  ConnectivityPlusService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  static bool _online(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);

  @override
  Future<bool> isOnline() async {
    try {
      return _online(await _connectivity.checkConnectivity());
    } catch (_) {
      // If the platform cannot answer, assume online and stay quiet rather
      // than showing a misleading offline banner.
      return true;
    }
  }

  @override
  Stream<bool> watchOnline() async* {
    try {
      yield await isOnline();
      yield* _connectivity.onConnectivityChanged.map(_online);
    } catch (_) {
      yield true;
    }
  }
}

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityPlusService();
});

/// Emits whether the device currently has a network connection. Purely
/// informational: all features work offline.
final onlineStatusProvider = StreamProvider<bool>((ref) {
  return ref.watch(connectivityServiceProvider).watchOnline();
}, isAutoDispose: true);
