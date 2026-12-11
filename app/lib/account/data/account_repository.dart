import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// The player's account as a whole. For now players are guests, known by a
/// cookie the server sets, with their settings kept on the device.
abstract interface class AccountRepository {
  /// Forgets everything kept about this player: the server drops the guest
  /// cookie, then the device's stored settings are cleared. Throws, leaving
  /// both as they were, if the server couldn't be reached.
  Future<void> reset();
}

class HttpAccountRepository implements AccountRepository {
  new({required this.baseUri, http.Client? client})
    : _client = client ?? http.Client();

  final Uri baseUri;
  final http.Client _client;

  @override
  Future<void> reset() async {
    // JSON, so a form on another site can't reset a player (the server
    // refuses anything else).
    final response = await _client.post(
      baseUri.resolve('/api/me/reset'),
      headers: const {'content-type': 'application/json'},
      body: jsonEncode(const <String, Object>{}),
    );
    if (response.statusCode != 204) {
      throw Exception('Reset failed (${response.statusCode})');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } on Object {
      // Private windows can refuse storage; there is nothing to clear then.
    }
  }
}
