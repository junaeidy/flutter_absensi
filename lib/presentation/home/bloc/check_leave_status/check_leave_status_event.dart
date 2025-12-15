part of 'check_leave_status_bloc.dart';

@freezed
class CheckLeaveStatusEvent with _$CheckLeaveStatusEvent {
  const factory CheckLeaveStatusEvent.started() = _Started;
  const factory CheckLeaveStatusEvent.checkStatus() = _CheckStatus;
}
