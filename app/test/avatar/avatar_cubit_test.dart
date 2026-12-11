import 'package:app/avatar/bloc/avatar_cubit.dart';
import 'package:app/avatar/models/doctor.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  group(AvatarCubit, () {
    AvatarCubit cubitOn(FakeAvatarRepository repository) {
      final cubit = AvatarCubit(repository: repository);
      addTearDown(cubit.close);
      return cubit;
    }

    test('a new player has not picked, so the picker is due', () async {
      final cubit = cubitOn(FakeAvatarRepository());
      expect(cubit.state.needsPick, isFalse, reason: 'not loaded yet');
      await cubit.load();
      expect(cubit.state.doctor, isNull);
      expect(cubit.state.needsPick, isTrue);
      expect(cubit.state.shown, Doctor.fallback);
    });

    test("the server's pick wins over the device copy", () async {
      final cubit = cubitOn(
        FakeAvatarRepository(server: Doctor.doctor4, device: Doctor.doctor2),
      );
      await cubit.load();
      expect(
        cubit.state,
        const AvatarState(doctor: Doctor.doctor4, loaded: true, answered: true),
      );
    });

    test('the device copy stands in when the server is down', () async {
      final cubit = cubitOn(
        FakeAvatarRepository(device: Doctor.doctor6, failFetch: true),
      );
      await cubit.load();
      expect(cubit.state.doctor, Doctor.doctor6);
      expect(cubit.state.needsPick, isFalse);
    });

    test('no picker when neither the server nor the device can tell', () async {
      final cubit = cubitOn(FakeAvatarRepository(failFetch: true));
      await cubit.load();
      expect(cubit.state.loaded, isTrue);
      expect(cubit.state.doctor, isNull);
      expect(cubit.state.needsPick, isFalse);
      expect(cubit.state.shown, Doctor.fallback);
    });

    test('a device pick the server lacks is sent up', () async {
      final repository = FakeAvatarRepository(device: Doctor.doctor3);
      final cubit = cubitOn(repository);
      await cubit.load();
      expect(cubit.state.doctor, Doctor.doctor3);
      expect(repository.saved, [Doctor.doctor3]);
    });

    test('a pick shows at once and is saved', () async {
      final repository = FakeAvatarRepository();
      final cubit = cubitOn(repository);
      await cubit.load();
      await cubit.pick(Doctor.doctor5);
      expect(
        cubit.state,
        const AvatarState(doctor: Doctor.doctor5, loaded: true, answered: true),
      );
      expect(repository.saved, [Doctor.doctor5]);
    });

    test('a slow load does not undo a pick made meanwhile', () async {
      final cubit = cubitOn(FakeAvatarRepository(server: Doctor.doctor2));
      final loading = cubit.load();
      await cubit.pick(Doctor.doctor5);
      await loading;
      expect(cubit.state.doctor, Doctor.doctor5);
    });
  });

  group(Doctor, () {
    test('is found by its server id, and only by that', () {
      for (final doctor in Doctor.values) {
        expect(Doctor.byId(doctor.id), doctor);
      }
      expect(Doctor.byId('doctor_7'), isNull);
      expect(Doctor.byId(null), isNull);
    });
  });
}
