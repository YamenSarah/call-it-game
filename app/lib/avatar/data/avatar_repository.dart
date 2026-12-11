import 'dart:convert';

import 'package:app/avatar/models/doctor.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Which doctor the player picked. The server keeps it with the player
/// (guests too); the device keeps a copy so a returning player is never
/// asked again while the server is slow or unreachable.
abstract interface class AvatarRepository {
  /// The copy on this device, if any.
  Future<Doctor?> cached();

  /// The server's answer; null when the player has not picked yet.
  Future<Doctor?> fetch();

  /// Keeps [doctor] on the device and on the server.
  Future<void> save(Doctor doctor);
}

class HttpAvatarRepository implements AvatarRepository {
  new({required this._baseUri, http.Client? client})
    : _client = client ?? http.Client();

  final Uri _baseUri;
  final http.Client _client;

  static const String cacheKey = 'avatar';

  @override
  Future<Doctor?> cached() async {
    final prefs = await SharedPreferences.getInstance();
    return Doctor.byId(prefs.getString(cacheKey));
  }

  @override
  Future<Doctor?> fetch() async {
    final response = await _client.get(_baseUri.resolve('/api/me/profile'));
    if (response.statusCode >= 400) {
      throw AvatarRepositoryException(response.statusCode);
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final doctor = Doctor.byId(json['avatar'] as String?);
    if (doctor != null) {
      try {
        await _cache(doctor);
      } on Object {
        // Storage refused: the server's answer still counts.
      }
    }
    return doctor;
  }

  @override
  Future<void> save(Doctor doctor) async {
    try {
      await _cache(doctor);
    } on Object {
      // Private windows can refuse storage; the server still has it.
    }
    final response = await _client.put(
      _baseUri.resolve('/api/me/avatar'),
      headers: const {'content-type': 'application/json'},
      body: jsonEncode({'avatar': doctor.id}),
    );
    if (response.statusCode >= 400) {
      throw AvatarRepositoryException(response.statusCode);
    }
  }

  Future<void> _cache(Doctor doctor) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(cacheKey, doctor.id);
  }
}

class AvatarRepositoryException implements Exception {
  new(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'AvatarRepositoryException($statusCode)';
}
