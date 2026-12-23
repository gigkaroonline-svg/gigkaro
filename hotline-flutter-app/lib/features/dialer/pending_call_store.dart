import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pending_call.dart';

abstract class PendingCallStore {
  Future<PendingCallContext?> read();

  Future<void> write(PendingCallContext? value);
}

final pendingCallStoreProvider = Provider<PendingCallStore>((ref) {
  return SharedPrefsPendingCallStore();
});

class MemoryPendingCallStore implements PendingCallStore {
  MemoryPendingCallStore([PendingCallContext? initial]) : _value = initial;

  PendingCallContext? _value;

  @override
  Future<PendingCallContext?> read() async => _value;

  @override
  Future<void> write(PendingCallContext? value) async {
    _value = value;
  }
}

class SharedPrefsPendingCallStore implements PendingCallStore {
  static const _key = 'pending_call_context_v1';

  PendingCallContext? _fallback;
  var _useFallback = false;

  Future<SharedPreferences?> _prefs() async {
    if (_useFallback) return null;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      _useFallback = true;
      return null;
    }
  }

  @override
  Future<PendingCallContext?> read() async {
    final prefs = await _prefs();
    if (prefs == null) return _fallback;
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    return PendingCallContext.fromJson(Map<String, Object?>.from(decoded));
  }

  @override
  Future<void> write(PendingCallContext? value) async {
    final prefs = await _prefs();
    if (prefs == null) {
      _fallback = value;
      return;
    }
    if (value == null) {
      await prefs.remove(_key);
      return;
    }
    await prefs.setString(_key, jsonEncode(value.toJson()));
  }
}
