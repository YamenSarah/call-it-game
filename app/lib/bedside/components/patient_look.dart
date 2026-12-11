/// The bedside patient sprites. Each is a 66x72 patch drawn over the empty
/// bed in `ward_room.png` at [PatientLook.offsetX], [PatientLook.offsetY]
/// (both images come from the same PixelLab scene, so they line up exactly).
enum PatientLook {
  olderWoman('older_woman'),
  manDarkHair('man_dark_hair'),
  youngWoman('young_woman'),
  olderMan('older_man'),
  womanBob('woman_bob'),
  manBeard('man_beard'),
  manGlasses('man_glasses'),
  olderManBald('older_man_bald'),
  olderWomanGlasses('older_woman_glasses'),
  womanCurly('woman_curly'),
  womanHijab('woman_hijab'),
  womanPonytail('woman_ponytail'),
  youngManCurly('young_man_curly');

  new(this.fileName);

  /// The JSON value (`CaseView.patient`) and the file name without `.png`.
  final String fileName;

  String get assetPath => 'bedside/patients/$fileName.png';

  /// A readable name for the staging debug tools: "older man bald".
  String get label => fileName.replaceAll('_', ' ');

  /// The second, newer set of patients (PR 21). The staging debug tools
  /// cycle through these only.
  static const List<PatientLook> newSet = [
    manBeard,
    manGlasses,
    olderManBald,
    olderWomanGlasses,
    womanCurly,
    womanHijab,
    womanPonytail,
    youngManCurly,
  ];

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
      final pool = switch ((female, older)) {
        (true, true) => const [olderWoman, olderWomanGlasses],
        (true, false) => const [
          youngWoman,
          womanBob,
          womanCurly,
          womanHijab,
          womanPonytail,
        ],
        (false, true) => const [olderMan, olderManBald],
        (false, false) => const [
          manDarkHair,
          youngManCurly,
          manGlasses,
          manBeard,
        ],
      };
      return pool[hash % pool.length];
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
