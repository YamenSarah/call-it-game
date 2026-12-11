import 'package:app/bedside/components/patient_look.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

final class DebugState extends Equatable {
  const new({this.patient});

  /// The patient shown at the bedside instead of the case's own, or null
  /// for the case's own patient.
  final PatientLook? patient;

  @override
  List<Object?> get props => [patient];
}

/// Staging-only tools for trying things out (`kDebugTools`). Nothing here
/// is saved or sent to the server: a reload undoes it.
class DebugCubit extends Cubit<DebugState> {
  new({this.enabled = false}) : super(const DebugState());

  /// Whether Settings shows the debug section at all.
  final bool enabled;

  /// Shows the next patient of the new set at the bedside, starting with
  /// the first and wrapping around after the last.
  void nextPatient() {
    const looks = PatientLook.newSet;
    final current = state.patient;
    final index = current == null ? -1 : looks.indexOf(current);
    emit(DebugState(patient: looks[(index + 1) % looks.length]));
  }

  /// Goes back to the case's own patient.
  void resetPatient() => emit(const DebugState());
}
