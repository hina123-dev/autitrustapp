import 'package:flutter_bloc/flutter_bloc.dart';

import 'appointment_repository.dart';
import 'appointment_state.dart';

class AppointmentCubit extends Cubit<AppointmentState> {
  final AppointmentRepository repo;

  AppointmentCubit({AppointmentRepository? repository})
      : repo = repository ?? AppointmentRepository(),
        super(const AppointmentInitial());

  Future<void> bookAppointment({
    required String doctorId,
    required DateTime startAtLocal,
    int durationMin = 30,
  }) async {
    try {
      emit(const AppointmentLoading());

      final appointmentId = await repo.requestAppointment(
        doctorId: doctorId,
        startAtLocal: startAtLocal,
        durationMin: durationMin,
      );

      emit(
        AppointmentBooked(
          appointmentId: appointmentId,
        ),
      );
    } catch (e) {
      emit(AppointmentError(e.toString()));
    }
  }

  void reset() => emit(const AppointmentInitial());
}