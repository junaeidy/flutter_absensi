import 'package:bloc/bloc.dart';
import 'package:flutter_absensi_app/data/datasources/attendance_remote_datasource.dart';
import 'package:flutter_absensi_app/data/models/response/leave_status_response_model.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'check_leave_status_bloc.freezed.dart';
part 'check_leave_status_event.dart';
part 'check_leave_status_state.dart';

class CheckLeaveStatusBloc
    extends Bloc<CheckLeaveStatusEvent, CheckLeaveStatusState> {
  final AttendanceRemoteDatasource datasource;
  
  CheckLeaveStatusBloc(
    this.datasource,
  ) : super(const _Initial()) {
    on<_CheckStatus>((event, emit) async {
      emit(const _Loading());
      final result = await datasource.checkLeaveStatus();
      result.fold(
        (error) => emit(_Error(error)),
        (response) => emit(_Loaded(response)),
      );
    });
  }
}
