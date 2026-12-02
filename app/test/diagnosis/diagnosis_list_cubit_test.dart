import 'package:app/diagnosis/bloc/diagnosis_list_cubit.dart';
import 'package:app/diagnosis/data/diagnosis_repository.dart';
import 'package:app/diagnosis/models/diagnosis.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  group(DiagnosisListCubit, () {
    blocTest<DiagnosisListCubit, DiagnosisListState>(
      'loads the vocabulary into a search',
      build: () => DiagnosisListCubit(repository: FakeDiagnosisRepository()),
      act: (cubit) => cubit.load(),
      expect: () => [
        const DiagnosisListState(status: DiagnosisListStatus.loading),
        isA<DiagnosisListState>()
            .having((s) => s.status, 'status', DiagnosisListStatus.ready)
            .having(
              (s) => s.search.suggest('pneumo').single.diagnosis.name,
              'search',
              'Pneumonia',
            ),
      ],
    );

    blocTest<DiagnosisListCubit, DiagnosisListState>(
      'falls back to no suggestions when loading fails',
      build: () =>
          DiagnosisListCubit(repository: FakeDiagnosisRepository(fails: true)),
      act: (cubit) => cubit.load(),
      expect: () => [
        const DiagnosisListState(status: DiagnosisListStatus.loading),
        const DiagnosisListState(status: DiagnosisListStatus.failure),
      ],
      verify: (cubit) => expect(cubit.state.search.isEmpty, isTrue),
    );

    blocTest<DiagnosisListCubit, DiagnosisListState>(
      'treats a malformed payload as a failure',
      build: () => DiagnosisListCubit(repository: _MalformedRepository()),
      act: (cubit) => cubit.load(),
      expect: () => [
        const DiagnosisListState(status: DiagnosisListStatus.loading),
        const DiagnosisListState(status: DiagnosisListStatus.failure),
      ],
    );

    blocTest<DiagnosisListCubit, DiagnosisListState>(
      'loads only once',
      build: () => DiagnosisListCubit(repository: FakeDiagnosisRepository()),
      act: (cubit) async {
        await cubit.load();
        await cubit.load();
      },
      expect: () => [
        const DiagnosisListState(status: DiagnosisListStatus.loading),
        isA<DiagnosisListState>(),
      ],
    );
  });
}

/// What a missing `name` in the JSON does: a TypeError, not an Exception.
class _MalformedRepository implements DiagnosisRepository {
  @override
  Future<List<Diagnosis>> fetchAll() async => [
    Diagnosis.fromJson(const {'aliases': <String>[]}),
  ];
}
