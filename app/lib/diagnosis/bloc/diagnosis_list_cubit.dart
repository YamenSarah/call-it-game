import 'package:app/diagnosis/data/diagnosis_repository.dart';
import 'package:app/diagnosis/search/diagnosis_search.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum DiagnosisListStatus { initial, loading, ready, failure }

final class DiagnosisListState extends Equatable {
  const new({
    this.status = DiagnosisListStatus.initial,
    this.search = DiagnosisSearch.empty,
  });

  final DiagnosisListStatus status;

  /// Empty until the list loads, and after a failure: the call box then
  /// works as plain text entry.
  final DiagnosisSearch search;

  @override
  List<Object?> get props => [status, search];
}

/// Loads the diagnosis vocabulary once per session. Suggestions are a help,
/// not a rule: nothing here changes how a call is judged.
class DiagnosisListCubit extends Cubit<DiagnosisListState> {
  new({required this._repository}) : super(const DiagnosisListState());

  final DiagnosisRepository _repository;

  Future<void> load() async {
    if (state.status == DiagnosisListStatus.loading ||
        state.status == DiagnosisListStatus.ready) {
      return;
    }
    emit(const DiagnosisListState(status: DiagnosisListStatus.loading));
    try {
      final diagnoses = await _repository.fetchAll();
      emit(
        DiagnosisListState(
          status: DiagnosisListStatus.ready,
          search: DiagnosisSearch(diagnoses),
        ),
      );
    } on Object {
      // Any failure, including a malformed payload (a TypeError), leaves
      // the call box as plain text entry.
      emit(const DiagnosisListState(status: DiagnosisListStatus.failure));
    }
  }
}
