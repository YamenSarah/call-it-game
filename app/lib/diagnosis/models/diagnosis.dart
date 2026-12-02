import 'package:equatable/equatable.dart';

/// One entry of the diagnosis vocabulary (shared/diagnoses/diagnoses.json):
/// a display [name] and the other names it goes by. The list is the same
/// for every player and day, so it never hints at today's answer.
class Diagnosis extends Equatable {
  const new({required this.name, this.aliases = const []});

  factory fromJson(Map<String, dynamic> json) => Diagnosis(
    name: json['name'] as String,
    aliases: [
      for (final alias in json['aliases'] as List<dynamic>? ?? const [])
        alias as String,
    ],
  );

  final String name;
  final List<String> aliases;

  @override
  List<Object?> get props => [name, aliases];
}
