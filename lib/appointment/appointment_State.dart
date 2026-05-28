abstract class AppointmentState {
  const AppointmentState();
}

class AppointmentInitial extends AppointmentState {
  const AppointmentInitial();
}

class AppointmentLoading extends AppointmentState {
  const AppointmentLoading();
}

class AppointmentBooked extends AppointmentState {
  final String appointmentId;

  const AppointmentBooked({
    required this.appointmentId,
  });
}

class AppointmentError extends AppointmentState {
  final String message;

  const AppointmentError(this.message);
}