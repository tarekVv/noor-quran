import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

enum SecureNetworkErrorKind {
  untrustedUrl,
  timeout,
  payloadTooLarge,
  httpError,
  offline,
  invalidFormat,
}

class SecureNetworkException implements Exception {
  const SecureNetworkException(this.kind, this.message);

  final SecureNetworkErrorKind kind;
  final String message;

  @override
  String toString() => 'SecureNetworkException(${kind.name}): $message';
}

/// Centralized network security boundary enforcing:
/// - Strict HTTPS-only transport (TLS)
/// - Explicit API & audio CDN host allowlists
/// - Anti-SSRF protection (blocks loopback, private LAN, link-local, userInfo, non-443 ports)
/// - Hard response size caps and request timeouts
class SecureNetwork {
  const SecureNetwork._();

  static const int maxUrlLength = 1024;
  static const int defaultMaxJsonBytes = 2 * 1024 * 1024;
  static const Duration defaultTimeout = Duration(seconds: 12);

  static const Set<String> allowedApiHosts = {
    'www.mp3quran.net',
    'mp3quran.net',
    'cdn.jsdelivr.net',
  };

  static const Set<String> allowedAudioHostSuffixes = {
    'mp3quran.net',
    'qurango.net',
    // radiojar.com serves Cairo & Saudi Quran Radio; resolvePlayableAudioUri
    // upgrades its 302 Location redirect from http:// to https:// before playback
    // so zero cleartext HTTP traffic is ever emitted.
    'radiojar.com',
    'qurancdn.com',
    'everyayah.com',
    'quranicaudio.com',
  };

  static final RegExp _controlChars = RegExp(r'[\x00-\x1F\x7F\s]');

  /// Validates an API URL strictly against HTTPS, anti-SSRF rules, and [allowedApiHosts].
  static Uri validateApiUri(String raw) {
    final uri = _parseBaseUri(raw);
    if (uri.scheme != 'https') {
      throw const SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'Only HTTPS API endpoints are permitted.',
      );
    }
    final host = uri.host.toLowerCase();
    if (!allowedApiHosts.contains(host)) {
      throw SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'Blocked untrusted API host: $host',
      );
    }
    return uri;
  }

  /// Validates an audio/radio streaming URL strictly against HTTPS and
  /// [allowedAudioHostSuffixes]. Upgrades `http://` only for allowlisted hosts.
  static Uri validateAudioUri(String raw) {
    var uri = _parseBaseUri(raw);
    final host = uri.host.toLowerCase();
    if (!_matchesHostSuffix(host, allowedAudioHostSuffixes)) {
      throw SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'Blocked untrusted audio host: $host',
      );
    }
    if (uri.scheme == 'http') {
      uri = uri.replace(scheme: 'https', port: 443);
    }
    if (uri.scheme != 'https') {
      throw const SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'Only HTTPS audio streams are permitted.',
      );
    }
    return uri;
  }

  /// Resolves `radiojar.com` `302` redirects without following them over
  /// cleartext HTTP, upgrading `Location: http://nXX.radiojar.com/...` to
  /// pure `https://` while strictly validating the redirect target against
  /// [allowedAudioHostSuffixes] and anti-SSRF rules.
  static Future<Uri> resolvePlayableAudioUri(
    String rawUrl, {
    http.Client? client,
    bool forceProbe = false,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final uri = validateAudioUri(rawUrl);
    final host = uri.host.toLowerCase();
    final isRadioJar = host == 'radiojar.com' || host.endsWith('.radiojar.com');
    if (!isRadioJar || (kIsWeb && !forceProbe)) {
      return uri;
    }

    final ownsClient = client == null;
    final activeClient = client ?? http.Client();
    try {
      final request = http.Request('GET', uri)
        ..followRedirects = false
        ..headers['User-Agent'] = 'NoorQuranApp/1.0';
      final streamed = await activeClient.send(request).timeout(timeout);
      final location = streamed.headers['location']?.trim();
      final status = streamed.statusCode;
      // Immediately cancel without draining the live audio body.
      final sub = streamed.stream.listen((_) {});
      unawaited(sub.cancel());

      if (status >= 300 && status < 400 && location != null && location.isNotEmpty) {
        final resolved = uri.resolve(location);
        return validateAudioUri(resolved.toString());
      }
      return uri;
    } on SecureNetworkException {
      rethrow;
    } on TimeoutException {
      return uri;
    } on SocketException {
      return uri;
    } on http.ClientException {
      return uri;
    } finally {
      if (ownsClient) {
        activeClient.close();
      }
    }
  }

  /// Fetches JSON from an allowlisted HTTPS endpoint with hard timeout and byte cap.
  static Future<dynamic> getJson(
    String rawUrl, {
    http.Client? client,
    Duration timeout = defaultTimeout,
    int maxBytes = defaultMaxJsonBytes,
  }) async {
    final uri = validateApiUri(rawUrl);
    final ownsClient = client == null;
    final activeClient = client ?? http.Client();
    try {
      final request = http.Request('GET', uri)
        ..headers['Accept'] = 'application/json'
        ..headers['User-Agent'] = 'NoorQuranApp/1.0';
      final streamed = await activeClient.send(request).timeout(timeout);
      if (streamed.statusCode != 200) {
        throw SecureNetworkException(
          SecureNetworkErrorKind.httpError,
          'HTTP ${streamed.statusCode} from ${uri.host}',
        );
      }

      final declaredLength = streamed.contentLength;
      if (declaredLength != null && declaredLength > maxBytes) {
        throw SecureNetworkException(
          SecureNetworkErrorKind.payloadTooLarge,
          'Response exceeded $maxBytes bytes limit.',
        );
      }

      final bytes = <int>[];
      await for (final chunk in streamed.stream.timeout(timeout)) {
        if (bytes.length + chunk.length > maxBytes) {
          throw SecureNetworkException(
            SecureNetworkErrorKind.payloadTooLarge,
            'Streamed response exceeded $maxBytes bytes limit.',
          );
        }
        bytes.addAll(chunk);
      }

      try {
        return jsonDecode(utf8.decode(bytes));
      } on FormatException catch (e) {
        throw SecureNetworkException(
          SecureNetworkErrorKind.invalidFormat,
          'Invalid JSON payload: ${e.message}',
        );
      }
    } on SecureNetworkException {
      rethrow;
    } on TimeoutException {
      throw const SecureNetworkException(
        SecureNetworkErrorKind.timeout,
        'Network request timed out.',
      );
    } on SocketException catch (e) {
      throw SecureNetworkException(
        SecureNetworkErrorKind.offline,
        e.message,
      );
    } on http.ClientException catch (e) {
      throw SecureNetworkException(
        SecureNetworkErrorKind.offline,
        e.message,
      );
    } finally {
      if (ownsClient) {
        activeClient.close();
      }
    }
  }

  static Uri _parseBaseUri(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty ||
        trimmed.length > maxUrlLength ||
        _controlChars.hasMatch(trimmed)) {
      throw const SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'Malformed or oversized URL.',
      );
    }
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority || uri.host.isEmpty) {
      throw const SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'Invalid URL syntax.',
      );
    }
    if (uri.userInfo.isNotEmpty) {
      throw const SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'URLs with embedded credentials are blocked.',
      );
    }
    if (uri.hasPort && uri.port != 443 && uri.port != 80) {
      throw SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'Non-standard port blocked: ${uri.port}',
      );
    }
    if (uri.hasPort && uri.scheme == 'https' && uri.port != 443) {
      throw SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'HTTPS port must be 443.',
      );
    }
    if (_isPrivateOrLocalHost(uri.host)) {
      throw SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'Private or local network host blocked: ${uri.host}',
      );
    }
    return uri;
  }

  static bool _matchesHostSuffix(String host, Set<String> suffixes) {
    for (final suffix in suffixes) {
      if (host == suffix || host.endsWith('.$suffix')) return true;
    }
    return false;
  }

  static bool _isPrivateOrLocalHost(String rawHost) {
    final host = rawHost.toLowerCase();
    if (host == 'localhost' ||
        host.endsWith('.localhost') ||
        host.endsWith('.local') ||
        host == '::1' ||
        host == '[::1]') {
      return true;
    }
    // IPv6 literals
    if (host.contains(':')) {
      final clean = host.replaceAll('[', '').replaceAll(']', '');
      if (clean == '::' ||
          clean.startsWith('fc') ||
          clean.startsWith('fd') ||
          clean.startsWith('fe80:')) {
        return true;
      }
      return true; // Reject raw IPv6 literals for defense-in-depth.
    }
    // IPv4 literals
    final parts = host.split('.');
    if (parts.length == 4 && parts.every((p) => int.tryParse(p) != null)) {
      return true; // Reject all raw IPv4 literals (loopback, LAN, metadata).
    }
    return false;
  }
}
