import 'dart:developer' as dev;
import 'radius_calculate.dart';

class LocationDebugger {
  /// Log detailed location and radius information
  static void logLocationDetails({
    required double userLat,
    required double userLon,
    required double companyLat,
    required double companyLon,
    required double radiusKm,
    required String context,
  }) {
    final distance = RadiusCalculate.calculateDistance(
      userLat,
      userLon,
      companyLat,
      companyLon,
    );

    final distanceInMeters = distance * 1000;
    final radiusInMeters = radiusKm * 1000;
    final isWithinRadius = distance <= radiusKm;

    dev.log('=== 📍 LOCATION DEBUG INFO ($context) ===');
    dev.log('👤 User Location:');
    dev.log('   Latitude: $userLat');
    dev.log('   Longitude: $userLon');
    dev.log('');
    dev.log('🏢 Company Location:');
    dev.log('   Latitude: $companyLat');
    dev.log('   Longitude: $companyLon');
    dev.log('');
    dev.log('📏 Distance Calculation:');
    dev.log(
        '   Distance: ${distance.toStringAsFixed(4)} km (${distanceInMeters.toStringAsFixed(2)} m)');
    dev.log(
        '   Allowed Radius: ${radiusKm.toStringAsFixed(4)} km (${radiusInMeters.toStringAsFixed(2)} m)');
    dev.log('');
    dev.log('✅ Result:');
    dev.log('   Within Radius: $isWithinRadius');
    if (!isWithinRadius) {
      final excess = distance - radiusKm;
      final excessMeters = excess * 1000;
      dev.log(
          '   ⚠️  Outside by: ${excess.toStringAsFixed(4)} km (${excessMeters.toStringAsFixed(2)} m)');
    }
    dev.log('=========================================');
  }

  /// Check if radius value might be in wrong unit
  static String detectRadiusUnit(double radiusValue) {
    if (radiusValue < 1) {
      return 'Likely in KILOMETERS (${radiusValue} km = ${(radiusValue * 1000).toStringAsFixed(0)} m)';
    } else if (radiusValue >= 1 && radiusValue < 10) {
      return 'Could be KILOMETERS (${radiusValue} km)';
    } else if (radiusValue >= 10 && radiusValue < 1000) {
      return 'Could be METERS (should convert: ${radiusValue} m = ${(radiusValue / 1000).toStringAsFixed(3)} km)';
    } else {
      return 'Likely in METERS (should convert: ${radiusValue} m = ${(radiusValue / 1000).toStringAsFixed(3)} km)';
    }
  }
}
