import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiFailure implements Exception {
  const ApiFailure(this.message, this.status);
  final String message;
  final int status;
  @override
  String toString() => message;
}

class DriverApi {
  DriverApi({http.Client? client, FlutterSecureStorage? storage})
      : _client = client ?? http.Client(),
        storage = storage ?? const FlutterSecureStorage();

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL', defaultValue: 'http://10.0.2.2:3001/api');
  final http.Client _client;
  final FlutterSecureStorage storage;
  String? _accessToken;
  String? _refreshToken;

  Future<bool> restore() async {
    _accessToken = await storage.read(key: 'accessToken');
    _refreshToken = await storage.read(key: 'refreshToken');
    return _accessToken != null && _refreshToken != null;
  }

  Future<List<Map<String, dynamic>>> login(String email, String password) async {
    final result = await _request('POST', '/auth/login',
        body: {'email': email.trim(), 'password': password}, authenticated: false);
    await storage.write(key: 'loginToken', value: result['loginToken'] as String);
    return (result['companies'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<void> selectCompany(int companyId) async {
    final loginToken = await storage.read(key: 'loginToken');
    if (loginToken == null) throw const ApiFailure('Sign in again', 401);
    final result = await _request('POST', '/auth/switch-company',
        body: {'companyId': companyId}, token: loginToken);
    _accessToken = result['accessToken'] as String;
    _refreshToken = result['refreshToken'] as String;
    await storage.write(key: 'accessToken', value: _accessToken);
    await storage.write(key: 'refreshToken', value: _refreshToken);
    await storage.write(key: 'companyId', value: '$companyId');
    await storage.delete(key: 'loginToken');
  }

  Future<void> logout() async {
    final token = _refreshToken;
    if (token != null) {
      try { await _request('POST', '/auth/logout', body: {'refreshToken': token}, authenticated: false); } catch (_) {}
    }
    _accessToken = null;
    _refreshToken = null;
    await storage.deleteAll();
  }

  Future<dynamic> get(String path) => _request('GET', path);
  Future<dynamic> post(String path, Map<String, dynamic> body) => _request('POST', path, body: body);

  Future<List<int>> downloadBytes(String path, {bool retry = true}) async {
    final response = await _client.get(Uri.parse('$baseUrl$path'), headers: {
      if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
    });
    if (response.statusCode == 401 && retry && await _refresh()) return downloadBytes(path, retry: false);
    if (response.statusCode != 200) throw ApiFailure('Document download failed', response.statusCode);
    return response.bodyBytes;
  }

  Future<dynamic> _request(String method, String path, {
    Map<String, dynamic>? body, bool authenticated = true, String? token,
    bool retry = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{'Content-Type': 'application/json'};
    final bearer = token ?? (authenticated ? _accessToken : null);
    if (bearer != null) headers['Authorization'] = 'Bearer $bearer';
    final response = await _client.send(http.Request(method, uri)
      ..headers.addAll(headers)
      ..body = body == null ? '' : jsonEncode(body)).then(http.Response.fromStream);
    if (response.statusCode == 401 && authenticated && retry && await _refresh()) {
      return _request(method, path, body: body, retry: false);
    }
    dynamic decoded;
    try { decoded = response.body.isEmpty ? null : jsonDecode(response.body); }
    catch (_) { decoded = null; }
    if (response.statusCode >= 400) {
      final message = decoded is Map ? decoded['message'] : null;
      throw ApiFailure(message is List ? message.join(', ') : message?.toString() ?? 'Request failed', response.statusCode);
    }
    return decoded;
  }

  Future<bool> _refresh() async {
    final token = _refreshToken;
    if (token == null) return false;
    try {
      final result = await _request('POST', '/auth/refresh',
          body: {'refreshToken': token}, authenticated: false);
      _accessToken = result['accessToken'] as String;
      _refreshToken = result['refreshToken'] as String;
      await storage.write(key: 'accessToken', value: _accessToken);
      await storage.write(key: 'refreshToken', value: _refreshToken);
      return true;
    } on SocketException { rethrow; }
    catch (_) { return false; }
  }
}
