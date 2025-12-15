import 'package:flutter_absensi_app/data/datasources/auth_local_datasource.dart';

void main() async {
  // Get stored auth data
  final authData = await AuthLocalDatasource().getAuthData();

  if (authData == null) {
    print('❌ No auth data found');
    return;
  }

  print('✅ Auth data found!');
  print('\n=== USER DATA ===');
  print('User ID: ${authData.user?.id}');
  print('User Name: ${authData.user?.name}');
  print('Shift Kerja ID: ${authData.user?.shiftKerjaId}');

  print('\n=== SHIFT KERJA (from user.shift_kerja) ===');
  if (authData.user?.shiftKerja != null) {
    print('ID: ${authData.user!.shiftKerja!.id}');
    print('Name: ${authData.user!.shiftKerja!.name}');
    print('Start Time: ${authData.user!.shiftKerja!.startTime}');
    print('End Time: ${authData.user!.shiftKerja!.endTime}');
  } else {
    print('❌ No shift_kerja data in user');
  }

  print('\n=== DEFAULT SHIFT ===');
  if (authData.defaultShift != null) {
    print('ID: ${authData.defaultShift!.id}');
    print('Name: ${authData.defaultShift!.name}');
  } else {
    print('❌ No default_shift data');
  }

  print('\n=== DEFAULT SHIFT DETAIL ===');
  if (authData.defaultShiftDetail != null) {
    print('ID: ${authData.defaultShiftDetail!.id}');
    print('Name: ${authData.defaultShiftDetail!.name}');
    print('Start Time: ${authData.defaultShiftDetail!.startTime}');
    print('End Time: ${authData.defaultShiftDetail!.endTime}');
  } else {
    print('❌ No default_shift_detail data');
  }

  print('\n=== CURRENT LOGIC RESULT ===');
  String startTime = '08:00';
  String endTime = '17:00';

  // Simulate the current logic
  if (authData.user?.shiftKerja?.startTime != null) {
    startTime = authData.user!.shiftKerja!.startTime!;
    print('Using user.shift_kerja.start_time: $startTime');
  } else if (authData.defaultShiftDetail?.startTime != null) {
    // This will fail because startTime is DateTime, not String
    print(
        '⚠️ Trying to use defaultShiftDetail.startTime (DateTime): ${authData.defaultShiftDetail!.startTime}');
  } else {
    print('Using default: $startTime');
  }

  if (authData.user?.shiftKerja?.endTime != null) {
    endTime = authData.user!.shiftKerja!.endTime!;
    print('Using user.shift_kerja.end_time: $endTime');
  } else if (authData.defaultShiftDetail?.endTime != null) {
    print(
        '⚠️ Trying to use defaultShiftDetail.endTime (DateTime): ${authData.defaultShiftDetail!.endTime}');
  } else {
    print('Using default: $endTime');
  }

  print('\n=== DISPLAYED TIME ===');
  print('Start: $startTime');
  print('End: $endTime');
}
