// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_absensi_app/core/helper/location_debugger.dart';
import 'package:flutter_absensi_app/core/helper/radius_calculate.dart';
import 'package:flutter_absensi_app/presentation/home/bloc/checkout_attendance/checkout_attendance_bloc.dart';
import 'package:flutter_absensi_app/presentation/home/bloc/get_company/get_company_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:location/location.dart';

import 'package:flutter_absensi_app/core/core.dart';
import 'package:flutter_absensi_app/presentation/home/bloc/checkin_attendance/checkin_attendance_bloc.dart';
import 'package:flutter_absensi_app/presentation/home/pages/attendance_success_page.dart';

import 'face_detector_checkin_page.dart';
import 'scanner_page.dart';

class AttendanceResultPage extends StatefulWidget {
  final bool isCheckin;
  final bool isMatch;
  final String attendanceType;
  final double? latitude;
  final double? longitude;

  const AttendanceResultPage({
    super.key,
    required this.isCheckin,
    required this.isMatch,
    required this.attendanceType,
    this.latitude,
    this.longitude,
  });

  @override
  State<AttendanceResultPage> createState() => _RecognitionResultPageState();
}

class _RecognitionResultPageState extends State<AttendanceResultPage>
    with SingleTickerProviderStateMixin {
  double? latitude;
  double? longitude;
  bool isLoadingLocation = true;
  String? locationError;
  bool isWithinRadius = false;
  double distance = 0.0;

  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  // Add timeout handling for checkout
  Timer? _checkoutTimeoutTimer;

  @override
  void initState() {
    super.initState();
    // Use passed lat/long or get current position
    if (widget.latitude != null && widget.longitude != null) {
      latitude = widget.latitude;
      longitude = widget.longitude;
      isLoadingLocation = false;
    } else {
      getCurrentPosition();
    }

    // Get company data to validate radius
    context.read<GetCompanyBloc>().add(const GetCompanyEvent.getCompany());

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.elasticOut,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _checkoutTimeoutTimer?.cancel();
    super.dispose();
  }

  Future<void> getCurrentPosition() async {
    try {
      setState(() {
        isLoadingLocation = true;
        locationError = null;
      });

      Location location = Location();

      bool serviceEnabled;
      PermissionStatus permissionGranted;
      LocationData locationData;

      serviceEnabled = await location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await location.requestService();
        if (!serviceEnabled) {
          setState(() {
            isLoadingLocation = false;
            locationError = 'Location service is disabled';
          });
          return;
        }
      }

      permissionGranted = await location.hasPermission();
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await location.requestPermission();
        if (permissionGranted != PermissionStatus.granted) {
          setState(() {
            isLoadingLocation = false;
            locationError = 'Location permission denied';
          });
          return;
        }
      }

      locationData = await location.getLocation();
      latitude = locationData.latitude;
      longitude = locationData.longitude;

      setState(() {
        isLoadingLocation = false;
      });

      // Validate radius after getting location
      _validateRadius();
    } on PlatformException catch (e) {
      setState(() {
        isLoadingLocation = false;
        locationError = e.message ?? 'Failed to get location';
      });
      if (e.code == 'IO_ERROR') {
        debugPrint(
            'A network error occurred trying to lookup the supplied coordinates: ${e.message}');
      } else {
        debugPrint('Failed to lookup coordinates: ${e.message}');
      }
    } catch (e) {
      setState(() {
        isLoadingLocation = false;
        locationError = 'An unknown error occurred';
      });
      debugPrint('An unknown error occurred: $e');
    }
  }

  void _validateRadius() {
    final companyState = context.read<GetCompanyBloc>().state;
    companyState.maybeWhen(
      success: (company) {
        if (latitude != null && longitude != null) {
          final companyLat = double.tryParse(company.latitude ?? '0') ?? 0.0;
          final companyLong = double.tryParse(company.longitude ?? '0') ?? 0.0;
          final radiusKm = double.tryParse(company.radiusKm ?? '0') ?? 0.0;

          distance = RadiusCalculate.calculateDistance(
            latitude!,
            longitude!,
            companyLat,
            companyLong,
          );

          setState(() {
            isWithinRadius = distance <= radiusKm;
          });

          // Detailed logging untuk debugging
          LocationDebugger.logLocationDetails(
            userLat: latitude!,
            userLon: longitude!,
            companyLat: companyLat,
            companyLon: companyLong,
            radiusKm: radiusKm,
            context: 'Attendance Result Page',
          );

          debugPrint(
              '🔍 Radius Unit Detection: ${LocationDebugger.detectRadiusUnit(radiusKm)}');
        }
      },
      orElse: () {
        setState(() {
          isWithinRadius = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<GetCompanyBloc, GetCompanyState>(
      listener: (context, state) {
        // When company data is loaded, validate radius
        state.maybeWhen(
          success: (_) {
            if (latitude != null && longitude != null) {
              _validateRadius();
            }
          },
          orElse: () {},
        );
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_rounded,
              color: AppColors.textPrimary,
              size: 20,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            widget.isCheckin ? 'Check In' : 'Check Out',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SpaceHeight(20),
                _buildResultCard(),
                const SpaceHeight(16),
                _buildLocationInfo(),
                const SpaceHeight(16),
                _buildActionButtons(),
                const SpaceHeight(40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    return BlocBuilder<GetCompanyBloc, GetCompanyState>(
      builder: (context, state) {
        return ScaleTransition(
          scale: _scaleAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.divider,
                  width: 1,
                ),
              ),
              child: Column(
                children: [
                  // Icon
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: (isWithinRadius
                              ? AppColors.success
                              : AppColors.warning)
                          .withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isWithinRadius
                          ? Icons.location_on_rounded
                          : Icons.location_off_rounded,
                      size: 40,
                      color: isWithinRadius
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                  ),
                  const SpaceHeight(24),

                  // Title
                  Text(
                    isWithinRadius
                        ? 'Lokasi Terverifikasi'
                        : 'Lokasi Tidak Valid',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SpaceHeight(4),

                  // Subtitle
                  Text(
                    isWithinRadius
                        ? 'Anda berada di area yang valid'
                        : 'Anda berada di luar area yang ditentukan',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SpaceHeight(20),

                  // Distance info
                  if (distance > 0)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.divider,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.straighten_rounded,
                            color: AppColors.primary,
                            size: 18,
                          ),
                          const SpaceWidth(8),
                          Text(
                            'Jarak: ${distance.toStringAsFixed(2)} km',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SpaceWidth(4),
                          state.maybeWhen(
                            success: (company) {
                              final radiusKm =
                                  double.tryParse(company.radiusKm ?? '0') ??
                                      0.0;
                              return Text(
                                '/ ${radiusKm.toStringAsFixed(2)} km',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              );
                            },
                            orElse: () => const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),

                  // Info box
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (isWithinRadius
                              ? AppColors.success
                              : AppColors.warning)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.divider,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isWithinRadius
                              ? Icons.check_circle_outline_rounded
                              : Icons.info_outline_rounded,
                          color: isWithinRadius
                              ? AppColors.success
                              : AppColors.warning,
                          size: 20,
                        ),
                        const SpaceWidth(12),
                        Expanded(
                          child: Text(
                            isWithinRadius
                                ? 'Lokasi Anda sesuai dengan area kantor'
                                : 'Pastikan Anda berada di area kantor',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLocationInfo() {
    if (isLoadingLocation) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.divider,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
            const SpaceWidth(12),
            Text(
              'Mendapatkan lokasi...',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    if (locationError != null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.divider,
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.location_off_rounded,
              color: AppColors.error,
              size: 32,
            ),
            const SpaceHeight(12),
            Text(
              'Gagal mendapatkan lokasi',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SpaceHeight(8),
            Text(
              locationError!,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SpaceHeight(16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: getCurrentPosition,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  'Coba Lagi',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.divider,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.my_location_rounded,
                  color: AppColors.primary,
                  size: 18,
                ),
              ),
              const SpaceWidth(12),
              Text(
                'Koordinat Lokasi',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SpaceHeight(16),
          _buildLocationRow(
            icon: Icons.location_on_rounded,
            label: 'Latitude',
            value: latitude?.toStringAsFixed(6) ?? '-',
          ),
          const SpaceHeight(12),
          _buildLocationRow(
            icon: Icons.location_on_rounded,
            label: 'Longitude',
            value: longitude?.toStringAsFixed(6) ?? '-',
          ),
        ],
      ),
    );
  }

  Widget _buildLocationRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 14,
          color: AppColors.textSecondary,
        ),
        const SpaceWidth(8),
        Text(
          '$label: ',
          style: GoogleFonts.inter(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // Main action button (Checkin or Checkout)
          // Only show if within radius, location is available, and no error
          if (isWithinRadius && !isLoadingLocation && locationError == null)
            widget.isCheckin ? _buildCheckinButton() : _buildCheckoutButton(),

          // Warning message if outside radius
          if (!isWithinRadius && !isLoadingLocation && locationError == null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.divider,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                    size: 20,
                  ),
                  const SpaceWidth(12),
                  Expanded(
                    child: Text(
                      'Anda berada di luar radius yang ditentukan. Check-in/Check-out tidak dapat dilanjutkan.',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Retry button for location-based
          if (widget.attendanceType.toLowerCase() == 'location_based_only' &&
              !isLoadingLocation)
            const SpaceHeight(16),
          if (widget.attendanceType.toLowerCase() == 'location_based_only' &&
              !isLoadingLocation)
            _buildRetryLocationButton(),

          // Alternative methods for other attendance types
          if (widget.attendanceType.toLowerCase() == 'face' ||
              widget.attendanceType.toLowerCase() == 'face_recognition_only')
            const SpaceHeight(16),
          if (widget.attendanceType.toLowerCase() == 'face' ||
              widget.attendanceType.toLowerCase() == 'face_recognition_only')
            _buildRetryFaceButton(),

          if (widget.attendanceType.toLowerCase() == 'qr' ||
              widget.attendanceType.toLowerCase() == 'qr_code_only')
            const SpaceHeight(16),
          if (widget.attendanceType.toLowerCase() == 'qr' ||
              widget.attendanceType.toLowerCase() == 'qr_code_only')
            _buildRetryQRButton(),
        ],
      ),
    );
  }

  Future<void> _showConfirmationDialog({
    required bool isCheckin,
    required VoidCallback onConfirm,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isCheckin
                      ? Colors.green.withValues(alpha: 0.1)
                      : Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isCheckin ? Icons.login_rounded : Icons.logout_rounded,
                  color: isCheckin ? Colors.green : Colors.blue,
                  size: 24,
                ),
              ),
              const SpaceWidth(12),
              Expanded(
                child: Text(
                  'Konfirmasi ${isCheckin ? "Check-In" : "Check-Out"}',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Apakah Anda yakin ingin melanjutkan ${isCheckin ? "check-in" : "check-out"}?',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
              ),
              const SpaceHeight(16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.grey[300]!,
                  ),
                ),
                child: Column(
                  children: [
                    _buildConfirmationInfoRow(
                      icon: Icons.location_on_rounded,
                      label: 'Lokasi',
                      value: 'Terverifikasi',
                      color: Colors.green,
                    ),
                    const SpaceHeight(8),
                    _buildConfirmationInfoRow(
                      icon: Icons.straighten_rounded,
                      label: 'Jarak',
                      value: '${distance.toStringAsFixed(2)} km',
                      color: Colors.blue,
                    ),
                    const SpaceHeight(8),
                    _buildConfirmationInfoRow(
                      icon: Icons.schedule_rounded,
                      label: 'Waktu',
                      value: DateFormat('dd MMM yyyy, HH:mm:ss')
                          .format(DateTime.now()),
                      color: Colors.orange,
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: TextButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Batal',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: isCheckin ? Colors.green : Colors.blue,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: Text(
                'Ya, Lanjutkan',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (result == true) {
      onConfirm();
    }
  }

  Widget _buildConfirmationInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SpaceWidth(8),
        Text(
          '$label: ',
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  Widget _buildCheckinButton() {
    return BlocConsumer<CheckinAttendanceBloc, CheckinAttendanceState>(
      listener: (context, state) {
        state.maybeWhen(
          orElse: () {},
          error: (message) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  message,
                  style: GoogleFonts.inter(),
                ),
                backgroundColor: AppColors.error,
              ),
            );
          },
          loaded: (responseModel) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const AttendanceSuccessPage(
                  status: 'Datang',
                ),
              ),
            );
          },
        );
      },
      builder: (context, state) {
        final isLoading = state.maybeWhen(
          loading: () => true,
          orElse: () => false,
        );

        return SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: isLoading
                ? null
                : () {
                    _showConfirmationDialog(
                      isCheckin: true,
                      onConfirm: () {
                        context.read<CheckinAttendanceBloc>().add(
                              CheckinAttendanceEvent.checkin(
                                latitude?.toString() ?? '0',
                                longitude?.toString() ?? '0',
                              ),
                            );
                      },
                    );
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: AppColors.white,
              disabledBackgroundColor: AppColors.grey.withValues(alpha: 0.3),
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
            child: isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.white),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.login_rounded,
                        color: AppColors.white,
                        size: 20,
                      ),
                      const SpaceWidth(8),
                      Text(
                        'Lanjutkan Check-In',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.white,
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildCheckoutButton() {
    return BlocConsumer<CheckoutAttendanceBloc, CheckoutAttendanceState>(
      listener: (context, state) {
        state.maybeWhen(
          orElse: () {},
          loading: () {
            // Start timeout timer when loading starts
            _checkoutTimeoutTimer?.cancel();
            _checkoutTimeoutTimer = Timer(const Duration(seconds: 30), () {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Timeout: Checkout memakan waktu terlalu lama. Silakan coba lagi.',
                      style: GoogleFonts.inter(),
                    ),
                    backgroundColor: AppColors.warning,
                    duration: const Duration(seconds: 5),
                  ),
                );
              }
            });
          },
          error: (message) {
            _checkoutTimeoutTimer?.cancel();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  message,
                  style: GoogleFonts.inter(),
                ),
                backgroundColor: AppColors.error,
              ),
            );
          },
          loaded: (responseModel) {
            _checkoutTimeoutTimer?.cancel();
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const AttendanceSuccessPage(
                  status: 'Pulang',
                ),
              ),
            );
          },
        );
      },
      builder: (context, state) {
        final isLoading = state.maybeWhen(
          loading: () => true,
          orElse: () => false,
        );

        return SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: isLoading
                ? null
                : () {
                    _showConfirmationDialog(
                      isCheckin: false,
                      onConfirm: () {
                        context.read<CheckoutAttendanceBloc>().add(
                              CheckoutAttendanceEvent.checkout(
                                latitude?.toString() ?? '0',
                                longitude?.toString() ?? '0',
                              ),
                            );
                      },
                    );
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              disabledBackgroundColor: AppColors.grey.withValues(alpha: 0.3),
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
            child: isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.white),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        color: AppColors.white,
                        size: 20,
                      ),
                      const SpaceWidth(8),
                      Text(
                        'Lanjutkan Check-Out',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.white,
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildRetryLocationButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: getCurrentPosition,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: BorderSide(color: AppColors.primary, width: 1),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        icon: const Icon(Icons.refresh_rounded, size: 18),
        label: Text(
          'Perbarui Lokasi',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildRetryFaceButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => FaceDetectorCheckinPage(
                isCheckedIn: widget.isCheckin,
                latitude: latitude,
                longitude: longitude,
              ),
            ),
          );
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: BorderSide(color: AppColors.primary, width: 1),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        icon: const Icon(Icons.face_rounded, size: 18),
        label: Text(
          'Ambil Wajah Lagi',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildRetryQRButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          context.pushReplacement(ScannerPage(isCheckin: widget.isCheckin));
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: BorderSide(color: AppColors.primary, width: 1),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
        label: Text(
          'Scan QR Code Lagi',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
