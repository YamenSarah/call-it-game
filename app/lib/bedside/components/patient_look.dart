/// The bedside patient sprites. Each is a 66x72 patch drawn over the empty
/// bed in `ward_room.png` at [PatientLook.offsetX], [PatientLook.offsetY]
/// (both images come from the same PixelLab scene, so they line up exactly).
enum PatientLook {
  olderWoman('older_woman'),
  manDarkHair('man_dark_hair'),
  youngWoman('young_woman'),
  olderMan('older_man'),
  womanBob('woman_bob');

  new(this.fileName);

  /// The JSON value (`CaseView.patient`) and the file name without `.png`.
  final String fileName;

  String get assetPath => 'bedside/patients/$fileName.png';

  /// Where the patch sits on the 192x144 ward room, in art pixels.
  static const double offsetX = 64;
  static const double offsetY = 24;
  static const double width = 66;
  static const double height = 72;

  /// The look named by [name]; else one that fits the age and sex in the
  /// chief complaint ("62-year-old man ..."); else a stable pick from
  /// [caseId]. The same case always shows the same patient.
  static PatientLook resolve({
    required String caseId,
    String? name,
    String? chiefComplaint,
  }) {
    for (final look in values) {
      if (look.fileName == name) return look;
    }
    final hash = _hash(caseId);
    final match = _ageAndSex.firstMatch(chiefComplaint ?? '');
    if (match != null) {
      final age = int.parse(match.group(1)!);
      final female = const {
        'woman',
        'female',
        'lady',
      }.contains(match.group(2)!.toLowerCase());
      final older = age >= 55;
      return switch ((female, older)) {
        (true, true) => olderWoman,
        (true, false) => hash.isEven ? youngWoman : womanBob,
        (false, true) => olderMan,
        (false, false) => manDarkHair,
      };
    }
    return values[hash % values.length];
  }

  static final RegExp _ageAndSex = RegExp(
    r'(\d+)[- ]year[- ]old (man|woman|male|female|lady)\b',
    caseSensitive: false,
  );

  static int _hash(String value) {
    var hash = 0;
    for (final unit in value.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash;
  }
}
