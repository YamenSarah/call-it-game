/// The six doctors a player can pick to be in the office: three men and
/// three women, told apart by skin, hair, build and scrubs rather than by a
/// gender question (Yamen, Dec 11, 2026). The server keeps which one by
/// [id]; the art is under `assets/images/office/characters/` (the office
/// sprite sheet) and `assets/images/avatars/` (face and picker preview).
enum Doctor {
  doctor1(
    'doctor_1',
    'Short dark brown hair, warm tan skin, light blue scrubs.',
  ),
  doctor2(
    'doctor_2',
    'Black beard and glasses, deep brown skin, sage green scrubs.',
  ),
  doctor3('doctor_3', 'Curly copper hair, fair skin, navy scrubs.'),
  doctor4('doctor_4', 'Blonde ponytail, light skin, dusty pink scrubs.'),
  doctor5('doctor_5', 'Curly black bun, brown skin, teal scrubs.'),
  doctor6('doctor_6', 'Navy hijab, olive skin, burgundy scrubs.');

  new(this.id, this.description);

  /// What the server stores, and the art's file name.
  final String id;

  /// What a screen reader says for this doctor.
  final String description;

  /// The doctor today's players already know: the intern from before
  /// avatars. Stands in until a player picks.
  static const Doctor fallback = doctor1;

  /// The office sprite sheet, under `assets/images/`.
  String get sheetImage => 'office/characters/$id.png';

  /// Its layout, under `assets/`.
  String get sheetLayout => 'images/office/characters/$id.json';

  /// The face for the picker grid.
  String get faceAsset => 'assets/images/avatars/${id}_face.png';

  /// A strip of frames for the picker's preview (`DoctorPreview`).
  String get previewAsset => 'assets/images/avatars/${id}_preview.png';

  /// The doctor with this server id, or null for anything else.
  static Doctor? byId(String? id) {
    for (final doctor in values) {
      if (doctor.id == id) return doctor;
    }
    return null;
  }
}
