import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'config.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  ApiException(this.message, [this.status]);

  @override
  String toString() => message;
}

/// Klien REST API untuk backend Laravel (autentikasi Bearer token / Sanctum).
class Api {
  static String? token;
  static void Function()? onUnauthorized;

  static Uri _uri(String path, [Map<String, dynamic>? query]) {
    final q = <String, String>{};
    query?.forEach((k, v) {
      if (v != null && v.toString().isNotEmpty) q[k] = v.toString();
    });
    return Uri.parse('${Config.baseUrl}$path').replace(queryParameters: q.isEmpty ? null : q);
  }

  static Map<String, String> get _headers => {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static Map<String, String> get _jsonHeaders => {..._headers, 'Content-Type': 'application/json'};

  static Future<dynamic> _send(Future<http.Response> Function() call) async {
    try {
      final res = await call().timeout(const Duration(seconds: 25));
      return _handle(res);
    } on SocketException {
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi dan alamat server.');
    } on TimeoutException {
      throw ApiException('Server tidak merespons (timeout).');
    } on http.ClientException {
      throw ApiException('Tidak dapat terhubung ke server.');
    }
  }

  static dynamic _handle(http.Response res) {
    dynamic body;
    if (res.body.isNotEmpty) {
      try {
        body = jsonDecode(res.body);
      } catch (_) {
        body = null;
      }
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return body;

    if (res.statusCode == 401 && token != null) onUnauthorized?.call();

    var msg = 'Terjadi kesalahan (${res.statusCode}).';
    if (body is Map) {
      if (body['message'] is String) msg = body['message'] as String;
      final errs = body['errors'];
      if (errs is Map && errs.isNotEmpty) {
        final first = errs.values.first;
        if (first is List && first.isNotEmpty) msg = first.first.toString();
      }
    }
    throw ApiException(msg, res.statusCode);
  }

  static Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => http.get(_uri(path, query), headers: _headers));

  static Future<dynamic> post(String path, [Map<String, dynamic>? body]) =>
      _send(() => http.post(_uri(path), headers: _jsonHeaders, body: jsonEncode(body ?? {})));

  static Future<dynamic> put(String path, Map<String, dynamic> body) =>
      _send(() => http.put(_uri(path), headers: _jsonHeaders, body: jsonEncode(body)));

  static Future<dynamic> patch(String path, Map<String, dynamic> body) =>
      _send(() => http.patch(_uri(path), headers: _jsonHeaders, body: jsonEncode(body)));

  static Future<dynamic> delete(String path) => _send(() => http.delete(_uri(path), headers: _headers));

  /// Kirim form multipart (data kamar + foto). Untuk update dipakai method spoofing (_method=PUT).
  static Future<dynamic> multipart(String path, Map<String, String> fields, List<File> files,
      {String method = 'POST'}) {
    return _send(() async {
      final req = http.MultipartRequest('POST', _uri(path));
      req.headers.addAll(_headers);
      req.fields.addAll(fields);
      if (method != 'POST') req.fields['_method'] = method;
      for (final f in files) {
        req.files.add(await http.MultipartFile.fromPath('foto[]', f.path));
      }
      return http.Response.fromStream(await req.send());
    });
  }
}
