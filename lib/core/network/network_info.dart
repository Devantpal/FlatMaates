import 'dart:async';
import 'dart:io';

/// Abstraction for checking network reachability.
abstract interface class NetworkInfo {
  Future<bool> get isConnected;
}

/// Lightweight DNS-based reachability check with a short timeout.
final class DefaultNetworkInfo implements NetworkInfo {
  const DefaultNetworkInfo({this.host = ''});

  final String host;

  @override
  Future<bool> get isConnected async {
    if (host.trim().isEmpty) return true;
    try {
      final result = await InternetAddress.lookup(host)
          .timeout(const Duration(seconds: 2));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    }
  }
}
