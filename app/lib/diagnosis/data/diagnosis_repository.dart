import 'dart:convert';

import 'package:app/diagnosis/models/diagnosis.dart';
import 'package:http/http.dart' as http;

/// Loads the diagnosis vocabulary for the call box's suggestions.
abstract interface class DiagnosisRepository {
  Future<List<Diagnosis>> fetchAll();
}

class HttpDiagnosisRepository implements DiagnosisRepository {
  new({required this._baseUri, http.Client? client})
    : _client = client ?? http.Client();

  final Uri _baseUri;
  final http.Client _client;

  @override
  Future<List<Diagnosis>> fetchAll() async {
    final response = await _client.get(_baseUri.resolve('/api/diagnoses'));
    if (response.statusCode >= 400) {
      throw DiagnosisRepositoryException(response.statusCode);
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return [
      for (final entry in json['diagnoses'] as List<dynamic>)
        Diagnosis.fromJson(entry as Map<String, dynamic>),
    ];
  }
}

class DiagnosisRepositoryException implements Exception {
  new(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'DiagnosisRepositoryException($statusCode)';
}
