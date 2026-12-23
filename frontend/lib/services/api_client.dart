import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../core/config/app_config.dart';
import '../core/utils/app_logger.dart';
import 'local_cache_service.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final String? code;
  final String? traceId;
  final bool isOffline;
  final DateTime? retryAt;

  const ApiException({
    required this.statusCode,
    required this.message,
    this.code,
    this.traceId,
    this.isOffline = false,
    this.retryAt,
  });

  @override
  String toString() => message;
}

class RateLimitNotice {
  final String scope;
  final String actionLabel;
  final DateTime until;

  const RateLimitNotice({
    required this.scope,
    required this.actionLabel,
    required this.until,
  });
}

class _EtagCacheEntry {
  final String etag;
  final Map<String, dynamic> body;

  const _EtagCacheEntry({required this.etag, required this.body});
}

class ApiClient {
  static const Duration defaultTimeout = Duration(seconds: 20);
  static const Duration outageCooldown = Duration(seconds: 45);

  final http.Client _client;
  final FirebaseAuth _auth;
  final String baseUrl;
  final Uuid _uuid;
  final LocalCacheService _localCache;
  final Future<void> Function(String? uid)? _onAccountDisabled;
  final Map<String, _EtagCacheEntry> _etagCache = {};
  String? _cachedOwnerUid;
  DateTime? _lastUnavailableAt;
  Timer? _recoveryTimer;
  final void Function(String uid)? _onReconnect;
  final Future<void> Function(String uid)? _onSessionRevoked;
  final _reads = <(String?, Uri, bool), Future<Map<String, dynamic>>>{};
  final _limits = <String, DateTime>{};
  final void Function(RateLimitNotice?)? onWait;
  Future<String?>? _refresh;
  int _generation = 0;
  int _session = 0;
  int _failures = 0;
  bool _disposed = false;
  bool _background = false;
  bool _reloadingEmail = false;
  void setBackground(bool background) {
    if (background == _background) return;
    _background = background;
    if (background) {
      _recoveryTimer?.cancel();
      _recoveryTimer = null;
    } else if (_lastUnavailableAt != null) {
      unawaited(_probeConnection());
    }
  }

  Future<void> _reloadEmail(String uid) async {
    final user = _auth.currentUser;
    if (_reloadingEmail || user == null || user.uid != uid) return;
    _reloadingEmail = true;
    try {
      await user.reload();
    } catch (_) {
      // Keep the current session if Firebase cannot refresh the user.
    } finally {
      _reloadingEmail = false;
    }
  }

  String? _blockedUid;
  DateTime? _blockedUntil;

  String _action(String method, Uri uri) {
    if (uri.path.contains('/delete-request')) return 'deleteVilla';
    if (uri.path.endsWith('/accept') || uri.path.endsWith('/reject')) {
      return 'reviewJoin';
    }
    final path = uri.path
        .replaceFirst(RegExp(r'/villas/[^/]+$'), '/villas/:id')
        .replaceFirst(RegExp(r'/villas/[^/]+/'), '/villas/:id/')
        .replaceFirst(RegExp(r'/join-requests/[^/]+/'), '/join-requests/:id/')
        .replaceFirstMapped(
          RegExp(r'/(members|expenses|invitations)/[^/]+'),
          (m) => '/${m[1]}/:id',
        );
    return '$method:$path';
  }

  String _actionLabel(String scope, String method, Uri uri) {
    switch (scope) {
      case 'ip':
      case 'read':
      case 'config':
        return 'Refreshing data';
      case 'auth':
        return 'Signing in';
      case 'write':
        return 'Saving changes';
      case 'deleteVilla':
        return 'Deleting villa';
      case 'reviewJoin':
        return 'Reviewing join requests';
    }
    final path = uri.path;
    if (path.contains('/payments')) return 'Recording payments';
    if (path.endsWith('/revoke')) return 'Revoking expenses';
    if (path.contains('/expenses')) return 'Adding expenses';
    if (path.contains('/invitations/join')) return 'Joining a villa';
    if (path.contains('/invitations')) return 'Managing invitations';
    if (path.contains('/users/profile')) return 'Updating profile';
    if (path.contains('/villas')) return 'Managing villas';
    if (method == 'GET') return 'Refreshing data';
    return 'That action';
  }

  void _checkWait(String method, Uri uri) {
    final now = DateTime.now();
    _limits.removeWhere((_, end) => !end.isAfter(now));
    for (final scope in [
      'ip',
      if (method == 'PUBLIC')
        'config'
      else ...[
        'auth',
        method == 'GET' ? 'read' : 'write',
        _action(method, uri),
      ],
    ]) {
      final until = _limits[scope];
      if (until != null) {
        _limited(scope, _actionLabel(scope, method, uri), until);
      }
    }
  }

  Never _limited(String scope, String label, DateTime until) {
    final seconds = (until.difference(DateTime.now()).inMilliseconds / 1000)
        .ceil()
        .clamp(1, 600);
    if (!_disposed) {
      onWait?.call(
        RateLimitNotice(scope: scope, actionLabel: label, until: until),
      );
    }
    throw ApiException(
      statusCode: 429,
      code: 'RATE_LIMITED',
      retryAt: until,
      message: 'Please wait $seconds seconds before trying again.',
    );
  }

  void _recordWait(http.Response response, String method, Uri uri) {
    if (response.statusCode != 429) return;
    final scope = response.headers['x-ratelimit-scope'] ?? 'ip';
    final key =
        const {'ip', 'auth', 'read', 'write', 'config'}.contains(scope)
            ? scope
            : _action(method, uri);
    final seconds = (int.tryParse(response.headers['retry-after'] ?? '') ?? 60)
        .clamp(1, 600);
    final end = DateTime.now().add(Duration(seconds: seconds));
    _limits[key] = end;
    _limited(scope, _actionLabel(scope, method, uri), end);
  }

  Future<String?> _token(User user, bool force, int generation) async {
    final session = _session;
    try {
      if (!force || generation != _generation) {
        return await (_refresh ?? user.getIdToken());
      }
      return await (_refresh ??= user
          .getIdToken(true)
          .then((token) {
            if (session == _session) _generation++;
            return token;
          })
          .whenComplete(() {
            if (session == _session) _refresh = null;
          }));
    } on FirebaseAuthException catch (e) {
      if (session != _session || _auth.currentUser?.uid != user.uid) {
        throw const ApiException(
          statusCode: 401,
          code: 'SESSION_CHANGED',
          message: 'Account changed.',
        );
      }
      if (const {
        'user-token-expired',
        'invalid-user-token',
        'user-disabled',
        'user-not-found',
      }.contains(e.code)) {
        _pauseSession(user.uid, revoked: true);
        throw const ApiException(
          statusCode: 401,
          code: 'SESSION_REVOKED',
          message: 'Please sign in again.',
        );
      }
      _markUnavailable();
      throw const ApiException(
        statusCode: 503,
        code: 'SERVER_UNAVAILABLE',
        message: 'Could not verify your session. Try again shortly.',
      );
    }
  }

  void _pauseSession(String uid, {required bool revoked}) {
    if (_blockedUid == uid && _blockedUntil!.isAfter(DateTime.now())) return;
    _blockedUid = uid;
    _blockedUntil = DateTime.now().add(const Duration(minutes: 1));
    if (revoked) unawaited(_onSessionRevoked?.call(uid));
  }

  bool _handlingDisabledAccount = false;

  ApiClient({
    this.onWait,
    http.Client? client,
    FirebaseAuth? auth,
    String? baseUrl,
    Uuid? uuid,
    LocalCacheService? localCache,
    Future<void> Function(String uid)? onSessionRevoked,
    Future<void> Function(String? uid)? onAccountDisabled,
    void Function(String uid)? onReconnect,
  }) : _client = client ?? http.Client(),
       _auth = auth ?? FirebaseAuth.instance,
       baseUrl = baseUrl ?? AppConfig.apiBaseUrl,
       _uuid = uuid ?? const Uuid(),
       _localCache = localCache ?? LocalCacheService(),
       _onAccountDisabled = onAccountDisabled,
       _onSessionRevoked = onSessionRevoked,
       _onReconnect = onReconnect;

  bool get isInOutageCooldown {
    final last = _lastUnavailableAt;
    if (last == null) return false;
    return _recoveryTimer != null ||
        DateTime.now().difference(last) < outageCooldown;
  }

  void _markUnavailable() {
    if (_disposed || _recoveryTimer != null) return;
    _lastUnavailableAt = DateTime.now();
    if (_background || _onReconnect == null || _auth.currentUser == null) {
      return;
    }
    final delay = [45, 90, 180, 300][_failures.clamp(0, 3)];
    _failures++;
    _recoveryTimer = Timer(Duration(seconds: delay), _probeConnection);
  }

  Future<void> _probeConnection() async {
    _recoveryTimer = null;
    final uid = _auth.currentUser?.uid;
    if (uid == null || _lastUnavailableAt == null) return;
    try {
      await get('/me');
      if (_auth.currentUser?.uid == uid) _markOnline();
    } on ApiException catch (e) {
      if (e.code == 'SERVER_UNAVAILABLE' ||
          (e.statusCode >= 502 && e.statusCode <= 504)) {
        if (_auth.currentUser?.uid == uid && _lastUnavailableAt != null) {
          _markUnavailable();
        }
      } else {
        // Server responded (e.g. 401/403/429); stop automatic outage probing.
        clearOutageCooldown();
      }
    } catch (_) {
      if (_auth.currentUser?.uid == uid && _lastUnavailableAt != null) {
        _markUnavailable();
      }
    }
  }

  void _markOnline() {
    if (_lastUnavailableAt == null) return;
    clearOutageCooldown();
    final uid = _auth.currentUser?.uid;
    if (uid != null) _onReconnect?.call(uid);
  }

  void clearOutageCooldown() {
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
    _failures = 0;
    _lastUnavailableAt = null;
  }

  void dispose() {
    _disposed = true;

    clearOutageCooldown();
    _client.close();
  }

  void _syncCacheOwner(String uid) {
    if (_cachedOwnerUid == uid) return;
    if (_cachedOwnerUid != null && _cachedOwnerUid != uid) {
      _etagCache.clear();
    }
    _session++;
    _refresh = null;
    _reads.clear();
    _limits.removeWhere((k, _) => k != 'ip' && k != 'auth' && k != 'config');
    if (!_disposed) onWait?.call(null);
    _blockedUid = null;
    clearOutageCooldown();
    _cachedOwnerUid = uid;
  }

  Future<Map<String, String>> _headers({
    bool forceRefresh = false,
    int generation = 0,
    required String traceId,
    String? expectedUid,
    String? idempotencyKey,
    String? ifNoneMatch,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw ApiException(
        statusCode: 401,
        message: 'User not logged in',
        code: 'UNAUTHORIZED',
        traceId: traceId,
      );
    }

    if (expectedUid != null && user.uid != expectedUid) {
      throw ApiException(
        statusCode: 401,
        code: 'SESSION_CHANGED',
        message: 'Session changed. Please log in again.',
        traceId: traceId,
      );
    }

    final requestUid = expectedUid ?? user.uid;
    _syncCacheOwner(requestUid);
    if (_blockedUid == requestUid && _blockedUntil!.isAfter(DateTime.now())) {
      throw const ApiException(
        statusCode: 401,
        code: 'AUTH_PAUSED',
        message:
            'Session verification paused. Try again in a minute or sign in again.',
      );
    }
    final token = await _token(user, forceRefresh, generation);
    if (_auth.currentUser?.uid != requestUid) {
      throw ApiException(
        statusCode: 401,
        code: 'SESSION_CHANGED',
        message: 'Session changed. Please log in again.',
        traceId: traceId,
      );
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
      'X-Request-Id': traceId,
      if (idempotencyKey != null && idempotencyKey.isNotEmpty)
        'Idempotency-Key': idempotencyKey,
      if (ifNoneMatch != null && ifNoneMatch.isNotEmpty)
        'If-None-Match': ifNoneMatch,
    };
  }

  Uri _uri(String path, [Map<String, String?>? query]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final raw = Uri.parse('$baseUrl$normalizedPath');
    if (query == null || query.isEmpty) {
      return raw;
    }

    final filtered = <String, String>{};
    for (final entry in query.entries) {
      final value = entry.value;
      if (value != null && value.isNotEmpty) {
        filtered[entry.key] = value;
      }
    }
    return raw.replace(queryParameters: filtered.isEmpty ? null : filtered);
  }

  Future<Map<String, dynamic>> _sendWithTokenRetry(
    String method,
    Uri uri,
    Future<http.Response> Function(Map<String, String> headers) send, {
    String? idempotencyKey,
    String? ifNoneMatch,
    bool persist = false,
  }) async {
    final traceId = _uuid.v4().substring(0, 8);
    final stopwatch = Stopwatch()..start();
    final requestUid = _auth.currentUser?.uid;

    if (requestUid != null) _syncCacheOwner(requestUid);
    _checkWait(method, uri);
    final session = _session;
    final generation = _generation;
    var headers = await _headers(
      traceId: traceId,
      expectedUid: requestUid,
      idempotencyKey: idempotencyKey,
      ifNoneMatch: ifNoneMatch,
    );

    final requestTimeout =
        method == 'GET' ? const Duration(seconds: 10) : defaultTimeout;
    late http.Response response;
    try {
      response = await send(headers).timeout(requestTimeout);

      if (response.statusCode == 401 &&
          !response.body.contains('SESSION_REVOKED')) {
        if (session != _session || _auth.currentUser?.uid != requestUid) {
          throw ApiException(
            statusCode: 401,
            code: 'SESSION_CHANGED',
            message: 'Session changed. Please log in again.',
            traceId: traceId,
          );
        }
        headers = await _headers(
          forceRefresh: true,
          generation: generation,
          traceId: traceId,
          expectedUid: requestUid,
          idempotencyKey: idempotencyKey,
          ifNoneMatch: ifNoneMatch,
        );
        response = await send(headers).timeout(requestTimeout);
      }

      if (session != _session || _auth.currentUser?.uid != requestUid) {
        throw ApiException(
          statusCode: 401,
          code: 'SESSION_CHANGED',
          message: 'Session changed. Please log in again.',
          traceId: traceId,
        );
      }
    } on ApiException {
      rethrow;
    } catch (e, stack) {
      stopwatch.stop();
      if (_session == session && _auth.currentUser?.uid == requestUid) {
        _markUnavailable();
      }
      final offlineLike =
          e is http.ClientException || e.toString().contains('SocketException');
      AppLogger.error(
        '[API] Network/Server error on $method ${uri.path} (${stopwatch.elapsedMilliseconds}ms) [trace:$traceId]',
        e,
        stack,
      );
      throw ApiException(
        statusCode: 503,
        code: 'SERVER_UNAVAILABLE',
        isOffline: offlineLike,
        message:
            offlineLike
                ? 'No internet connection. Please check your network and try again.'
                : "We're having trouble reaching FlatLedger right now. We'll be right back!",
        traceId: traceId,
      );
    }

    stopwatch.stop();
    AppLogger.info(
      '[API] $method ${uri.path} -> ${response.statusCode} (${stopwatch.elapsedMilliseconds}ms) [trace:$traceId]',
    );

    _recordWait(response, method, uri);
    if (response.statusCode == 403 &&
        requestUid != null &&
        response.body.contains('EMAIL_NOT_VERIFIED')) {
      unawaited(_reloadEmail(requestUid));
    }
    if (response.statusCode == 401 && requestUid != null) {
      _pauseSession(
        requestUid,
        revoked: response.body.contains('SESSION_REVOKED'),
      );
    }
    if (response.statusCode < 400) _markOnline();

    if (response.statusCode == 304) {
      if (session != _session || _auth.currentUser?.uid != requestUid) {
        throw ApiException(
          statusCode: 401,
          code: 'SESSION_CHANGED',
          message: 'Session changed. Please log in again.',
          traceId: traceId,
        );
      }
      final cached = _etagCache[uri.toString()];
      if (cached != null) {
        return cached.body;
      }
    }

    final decoded = _decodeResponse(response, traceId, requestUid: requestUid);

    if (session != _session || _auth.currentUser?.uid != requestUid) {
      throw ApiException(
        statusCode: 401,
        code: 'SESSION_CHANGED',
        message: 'Session changed. Please log in again.',
        traceId: traceId,
      );
    }

    if (method == 'GET') {
      final etag = response.headers['etag'] ?? '';
      if (etag.isNotEmpty) {
        _etagCache[uri.toString()] = _EtagCacheEntry(etag: etag, body: decoded);
      }
      final ownerUid = requestUid ?? _cachedOwnerUid;
      if (persist && ownerUid != null) {
        unawaited(
          _localCache.writeJson(ownerUid, uri.toString(), {
            'etag': etag,
            'savedAtMs': DateTime.now().millisecondsSinceEpoch,
            'body': decoded,
          }),
        );
      }
    } else {
      _reads.clear();
      _invalidateRelatedEtagCache(uri.path);
    }

    return decoded;
  }

  void _invalidateRelatedEtagCache(String mutationPath) {
    final segments =
        mutationPath.split('/').where((s) => s.isNotEmpty).toList();
    final apiIdx = segments.indexOf('api');
    final rel = apiIdx >= 0 ? segments.sublist(apiIdx + 1) : segments;

    if (rel.isNotEmpty && rel[0] == 'villas') {
      final villaId = rel.length >= 2 ? rel[1] : null;
      _etagCache.removeWhere(
        (k, _) =>
            k.endsWith('/villas') ||
            (villaId != null && k.contains('/villas/$villaId')),
      );
      if (_cachedOwnerUid != null) {
        final villasUri = _uri('/villas').toString();
        unawaited(_localCache.remove(_cachedOwnerUid!, villasUri));
        if (villaId != null) {
          final homeUri = _uri('/villas/$villaId/home').toString();
          unawaited(_localCache.remove(_cachedOwnerUid!, homeUri));
        }
      }
      return;
    }

    if (rel.isNotEmpty && rel[0] == 'users') {
      _etagCache.removeWhere(
        (k, _) => k.contains('/users') || k.endsWith('/me'),
      );
      return;
    }

    if (rel.isNotEmpty && rel[0] == 'invitations') {
      _etagCache.removeWhere(
        (k, _) => k.contains('/join-requests') || k.endsWith('/villas'),
      );
      return;
    }

    _etagCache.clear();
  }

  /// Reads warm-start JSON stored locally for [path] (if present for current UID)
  /// and hydrates the in-memory ETag entry so the next live GET revalidates.
  Future<Map<String, dynamic>?> getCached(
    String path, {
    Map<String, String?>? query,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    _syncCacheOwner(uid);

    final uriStr = _uri(path, query).toString();
    final mem = _etagCache[uriStr];
    if (mem != null) return mem.body;

    final stored = await _localCache.readJson(uid, uriStr);
    if (_auth.currentUser?.uid != uid || _cachedOwnerUid != uid) return null;
    if (stored == null) return null;

    final body = stored['body'];
    if (body is! Map<String, dynamic>) return null;
    final etag = stored['etag'] as String? ?? '';
    if (etag.isNotEmpty) {
      _etagCache[uriStr] = _EtagCacheEntry(etag: etag, body: body);
    }
    return body;
  }

  /// Like [getCached], returning the cached response body merged with its
  /// persisted `savedAtMs` timestamp when available so UI can show cache age.
  Future<Map<String, dynamic>?> getCachedWithMeta(
    String path, {
    Map<String, String?>? query,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    _syncCacheOwner(uid);

    final uriStr = _uri(path, query).toString();
    final stored = await _localCache.readJson(uid, uriStr);
    if (_auth.currentUser?.uid != uid || _cachedOwnerUid != uid) return null;
    if (stored != null && stored['body'] is Map<String, dynamic>) {
      final body = Map<String, dynamic>.from(
        stored['body'] as Map<String, dynamic>,
      );
      final savedAtMs = stored['savedAtMs'];
      if (savedAtMs is num) {
        body['savedAtMs'] = savedAtMs.toInt();
      }
      final etag = stored['etag'] as String? ?? '';
      if (etag.isNotEmpty) {
        _etagCache[uriStr] = _EtagCacheEntry(etag: etag, body: body);
      }
      return body;
    }
    final mem = _etagCache[uriStr];
    return mem?.body;
  }

  void clearCache({String? uid, bool preservePending = false}) {
    _session++;
    _reads.clear();
    _refresh = null;
    clearOutageCooldown();
    _etagCache.clear();
    _limits.removeWhere((k, _) => k != 'ip' && k != 'auth' && k != 'config');
    if (!_disposed) onWait?.call(null);
    final targetUid = uid ?? _cachedOwnerUid ?? _auth.currentUser?.uid;
    if (targetUid != null && targetUid.isNotEmpty) {
      unawaited(
        _localCache.clearUser(targetUid, preservePending: preservePending),
      );
    }
    _cachedOwnerUid = null;
  }

  Future<Map<String, dynamic>> getPublic(
    String path, {
    Map<String, String?>? query,
  }) async {
    final uri = _uri(path, query);
    _checkWait('PUBLIC', uri);
    final traceId = _uuid.v4().substring(0, 8);
    try {
      final response = await _client
          .get(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'X-Request-Id': traceId,
            },
          )
          .timeout(const Duration(seconds: 8));
      _recordWait(response, 'PUBLIC', uri);
      return _decodeResponse(response, traceId);
    } on ApiException {
      rethrow;
    } catch (e, stack) {
      AppLogger.error(
        '[API] Public GET ${uri.path} failed [trace:$traceId]',
        e,
        stack,
      );
      throw ApiException(
        statusCode: 503,
        code: 'SERVER_UNAVAILABLE',
        message:
            "We're having trouble reaching FlatLedger right now. We'll be right back!",
        traceId: traceId,
      );
    }
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String?>? query,
    bool persist = false,
  }) {
    final uri = _uri(path, query);
    final uid = _auth.currentUser?.uid;
    if (uid != null) _syncCacheOwner(uid);
    final cachedEtag = _etagCache[uri.toString()]?.etag;
    final key = (uid, uri, persist);
    final current = _reads[key];
    if (current != null) return current;
    late final Future<Map<String, dynamic>> future;
    future = _sendWithTokenRetry(
      'GET',
      uri,
      (headers) => _client.get(uri, headers: headers),
      ifNoneMatch: cachedEtag,
      persist: persist,
    ).whenComplete(() {
      if (identical(_reads[key], future)) _reads.remove(key);
    });
    return _reads[key] = future;
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) {
    final uri = _uri(path);
    final encoded = jsonEncode(body ?? const <String, dynamic>{});
    return _sendWithTokenRetry(
      'POST',
      uri,
      (headers) => _client.post(uri, headers: headers, body: encoded),
      idempotencyKey: idempotencyKey,
    );
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) {
    final uri = _uri(path);
    final encoded = jsonEncode(body ?? const <String, dynamic>{});
    return _sendWithTokenRetry(
      'PATCH',
      uri,
      (headers) => _client.patch(uri, headers: headers, body: encoded),
    );
  }

  Future<Map<String, dynamic>> delete(String path) {
    final uri = _uri(path);
    return _sendWithTokenRetry(
      'DELETE',
      uri,
      (headers) => _client.delete(uri, headers: headers),
    );
  }

  Map<String, dynamic> _decodeResponse(
    http.Response response,
    String traceId, {
    String? requestUid,
  }) {
    final bodyText = response.body.trim();
    Map<String, dynamic> decoded = {};
    if (bodyText.isNotEmpty) {
      dynamic parsed;
      try {
        parsed = jsonDecode(bodyText);
      } on FormatException {
        if (response.statusCode < 400) rethrow;
      }
      if (parsed is Map<String, dynamic>) {
        decoded = parsed;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    if (response.statusCode >= 502 &&
        response.statusCode <= 504 &&
        decoded['code'] != 'MAINTENANCE_READ_ONLY') {
      _markUnavailable();
      AppLogger.error(
        '[API] Upstream ${response.statusCode} [trace:$traceId]: $bodyText',
      );
      throw ApiException(
        statusCode: response.statusCode,
        code: 'SERVER_UNAVAILABLE',
        message: "We'll be right back! The server is temporarily unavailable.",
        traceId: (decoded['traceId'] as String?) ?? traceId,
      );
    }

    if (response.statusCode == 403 && decoded['code'] == 'ACCOUNT_DISABLED') {
      final disabledUid =
          requestUid ?? _cachedOwnerUid ?? _auth.currentUser?.uid;
      clearCache(uid: disabledUid);
      if (_onAccountDisabled != null && !_handlingDisabledAccount) {
        _handlingDisabledAccount = true;
        unawaited(
          _onAccountDisabled.call(disabledUid).whenComplete(() {
            _handlingDisabledAccount = false;
          }),
        );
      }
    }

    final message =
        (decoded['error'] as String?) ??
        (decoded['detail'] as String?) ??
        'Request failed with status ${response.statusCode}';
    throw ApiException(
      statusCode: response.statusCode,
      message: message,
      code: decoded['code'] as String?,
      traceId: (decoded['traceId'] as String?) ?? traceId,
    );
  }
}
