import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

class AuthProvider extends ChangeNotifier {
  Map<String, dynamic>? user;

  bool get isLoggedIn => Api.token != null && user != null;
  bool get isAdmin => user?['peran'] == 'admin';
  String get nama => (user?['nama_lengkap'] ?? '').toString();

  Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    final t = p.getString('token');
    final u = p.getString('user');
    if (t != null && u != null) {
      Api.token = t;
      user = Map<String, dynamic>.from(jsonDecode(u) as Map);
    }
    Api.onUnauthorized = () => _clear();
  }

  Future<void> login(String email, String password) async {
    final r = await Api.post('/login', {'email': email, 'password': password});
    Api.token = r['token'] as String;
    user = Map<String, dynamic>.from(r['user'] as Map);
    final p = await SharedPreferences.getInstance();
    await p.setString('token', Api.token!);
    await p.setString('user', jsonEncode(user));
    notifyListeners();
  }

  Future<void> register(Map<String, dynamic> body) => Api.post('/register', body);

  Future<void> logout() async {
    try {
      await Api.post('/logout');
    } catch (_) {}
    await _clear();
  }

  Future<void> _clear() async {
    Api.token = null;
    user = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('user');
    notifyListeners();
  }
}
