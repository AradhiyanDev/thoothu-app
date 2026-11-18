enum FormStatus { idle, submitting, success, failure }

extension FormStatusX on FormStatus {
  bool get isIdle => this == FormStatus.idle;
  bool get isSubmitting => this == FormStatus.submitting;
  bool get isSuccess => this == FormStatus.success;
  bool get isFailure => this == FormStatus.failure;
}
