import '../models/model.dart';

class AssessmentState {
  final bool loading;
  final String? error;
  final AssessmentResult? result;

  const AssessmentState({
    this.loading = false,
    this.error,
    this.result,
  });

  AssessmentState copyWith({
    bool? loading,
    String? error,
    AssessmentResult? result,
  }) {
    return AssessmentState(
      loading: loading ?? this.loading,
      error: error, // pass null to clear error
      result: result ?? this.result,
    );
  }
}
