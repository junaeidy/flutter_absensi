part of 'check_leave_status_bloc.dart';

@freezed
class CheckLeaveStatusState with _$CheckLeaveStatusState {
  const factory CheckLeaveStatusState.initial() = _Initial;
  const factory CheckLeaveStatusState.loading() = _Loading;
  const factory CheckLeaveStatusState.loaded(
      LeaveStatusResponseModel responseModel) = _Loaded;
  const factory CheckLeaveStatusState.error(String message) = _Error;
}
