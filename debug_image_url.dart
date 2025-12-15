import 'package:flutter_absensi_app/data/datasources/auth_local_datasource.dart';

void main() async {
  // Get stored auth data
  final authData = await AuthLocalDatasource().getAuthData();

  if (authData == null) {
    print('❌ No auth data found');
    return;
  }

  print('✅ Auth data found!');
  print('\n=== IMAGE URL DEBUG ===');
  print('User ID: ${authData.user?.id}');
  print('User Name: ${authData.user?.name}');
  print('Raw imageUrl: ${authData.user?.imageUrl}');
  print('Full imageUrl: ${authData.user?.fullImageUrl}');

  print('\n=== URL Analysis ===');
  final rawUrl = authData.user?.imageUrl;
  if (rawUrl != null) {
    print('Is null or empty: ${rawUrl.isEmpty}');
    print('Starts with http:// : ${rawUrl.startsWith('http://')}');
    print('Starts with https://: ${rawUrl.startsWith('https://')}');
    print('Starts with /: ${rawUrl.startsWith('/')}');
    print('Contains storage/: ${rawUrl.contains('storage/')}');
  } else {
    print('imageUrl is NULL');
  }
}
