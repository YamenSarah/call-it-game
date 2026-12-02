import 'package:app/daily_case/models/case_models.dart';

/// The pixel icon for each kind of workup card.
extension CardArt on CardType {
  String get icon => switch (this) {
    CardType.history => 'speech',
    CardType.exam => 'stethoscope',
    CardType.labs => 'test_tube',
    CardType.imaging => 'xray',
    CardType.test => 'ecg',
  };
}
