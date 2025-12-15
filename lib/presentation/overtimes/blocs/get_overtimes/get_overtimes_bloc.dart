import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'dart:developer' as developer;

import 'package:flutter_absensi_app/data/datasources/overtime_remote_datasource.dart';
import 'package:flutter_absensi_app/data/models/response/overtime_response_model.dart';

part 'get_overtimes_bloc.freezed.dart';
part 'get_overtimes_event.dart';
part 'get_overtimes_state.dart';

class GetOvertimesBloc extends Bloc<GetOvertimesEvent, GetOvertimesState> {
  final OvertimeRemoteDatasource datasource;
  GetOvertimesBloc(
    this.datasource,
  ) : super(const _Initial()) {
    on<_GetOvertimes>((event, emit) async {
      try {
        emit(const _Loading());
        developer.log('Getting overtimes for month: ${event.month}',
            name: 'GetOvertimesBloc');
        final result = await datasource.getOvertimes(month: event.month);
        result.fold(
          (l) {
            developer.log('Error getting overtimes: $l',
                name: 'GetOvertimesBloc');
            emit(_Error(l));
          },
          (r) {
            developer.log(
                'Successfully got overtimes: ${r.data?.length ?? 0} items',
                name: 'GetOvertimesBloc');
            if (r.data == null || r.data!.isEmpty) {
              emit(const _Empty());
            } else {
              emit(_Loaded(r.data!));
            }
          },
        );
      } catch (e) {
        developer.log('Exception in GetOvertimes event: $e',
            name: 'GetOvertimesBloc');
        emit(_Error('Unexpected error: $e'));
      }
    });
  }
}
