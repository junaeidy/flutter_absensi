import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_absensi_app/core/helper/location_debugger.dart';
import 'package:flutter_absensi_app/core/helper/radius_calculate.dart';
import 'package:flutter_absensi_app/data/datasources/auth_local_datasource.dart';
import 'package:flutter_absensi_app/presentation/home/bloc/get_company/get_company_bloc.dart';
import 'package:flutter_absensi_app/presentation/home/bloc/is_checkedin/is_checkedin_bloc.dart';
import 'package:flutter_absensi_app/presentation/home/bloc/check_leave_status/check_leave_status_bloc.dart';
import 'package:flutter_absensi_app/presentation/home/pages/attandences/face_detector_checkin_page.dart';
import 'package:flutter_absensi_app/presentation/home/pages/attandences/attendance_result_page.dart';
import 'package:flutter_absensi_app/presentation/leaves/pages/leave_page.dart';
import 'package:flutter_absensi_app/presentation/overtimes/pages/overtime_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:location/location.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/core.dart';
import '../../profile/bloc/get_user/get_user_bloc.dart';
import 'register_face_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  String? faceEmbedding;
  double? latitude;
  double? longitude;

  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _cardController;

  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _cardAnimation;

  @override
  void initState() {
    super.initState();

    _initializeAnimations();
    _initializeFaceEmbedding();

    context.read<IsCheckedinBloc>().add(const IsCheckedinEvent.isCheckedIn());
    context.read<GetCompanyBloc>().add(const GetCompanyEvent.getCompany());
    context.read<GetUserBloc>().add(const GetUserEvent.getUser());
    context
        .read<CheckLeaveStatusBloc>()
        .add(const CheckLeaveStatusEvent.checkStatus());

    getCurrentPosition();
    _startAnimations();
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _cardController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _cardAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _cardController,
      curve: Curves.easeOutBack,
    ));
  }

  void _startAnimations() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _fadeController.forward();
      }
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _slideController.forward();
      }
    });

    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) {
        _cardController.forward();
      }
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _cardController.dispose();
    super.dispose();
  }

  // Helper method to normalize attendance type
  String _normalizeAttendanceType(String? type) {
    if (type == null || type.isEmpty) return 'location_based_only';

    final normalized = type.toLowerCase().trim();

    // Handle various possible formats from backend
    if (normalized.contains('hybrid') ||
        normalized.contains('gps_and_face') ||
        normalized.contains('location_and_face') ||
        normalized == 'gps and face') {
      return 'hybrid';
    } else if (normalized.contains('face') &&
        !normalized.contains('location') &&
        !normalized.contains('gps')) {
      return 'face_recognition_only';
    } else {
      return 'location_based_only';
    }
  }

  Future<void> getCurrentPosition() async {
    try {
      Location location = Location();
      bool serviceEnabled;
      PermissionStatus permissionGranted;
      LocationData locationData;

      serviceEnabled = await location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await location.requestService();
        if (!serviceEnabled) return;
      }

      permissionGranted = await location.hasPermission();
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await location.requestPermission();
        if (permissionGranted != PermissionStatus.granted) return;
      }

      locationData = await location.getLocation();
      latitude = locationData.latitude;
      longitude = locationData.longitude;
      setState(() {});
    } on PlatformException catch (e) {
      if (e.code == 'IO_ERROR') {
        debugPrint('Network error occurred: ${e.message}');
      } else {
        debugPrint('Failed to lookup coordinates: ${e.message}');
      }
    } catch (e) {
      debugPrint('Unknown error occurred: $e');
    }
  }

  Future<void> _initializeFaceEmbedding() async {
    try {
      final authData = await AuthLocalDatasource().getAuthData();
      setState(() {
        faceEmbedding = authData?.user?.faceEmbedding;
      });
    } catch (e) {
      debugPrint('Error fetching auth data: $e');
      setState(() {
        faceEmbedding = null;
      });
    }
  }

  Future<void> _onRefresh() async {
    // Refresh all data
    context.read<GetUserBloc>().add(const GetUserEvent.getUser());
    context.read<GetCompanyBloc>().add(const GetCompanyEvent.getCompany());
    context.read<IsCheckedinBloc>().add(const IsCheckedinEvent.isCheckedIn());

    // Refresh face embedding
    await _initializeFaceEmbedding();

    // Wait a bit for the blocs to process
    await Future.delayed(const Duration(milliseconds: 500));

    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              children: [
                // Header Section
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20.0, vertical: 16.0),
                    color: AppColors.white,
                    child: _buildHeader(),
                  ),
                ),

                const SpaceHeight(20),

                // Time Card Section (Attendance Card)
                SlideTransition(
                  position: _slideAnimation,
                  child: ScaleTransition(
                    scale: _cardAnimation,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: _buildTimeCard(),
                    ),
                  ),
                ),

                const SpaceHeight(16),

                // Leave Status Warning (if on leave)
                BlocBuilder<CheckLeaveStatusBloc, CheckLeaveStatusState>(
                  builder: (context, state) {
                    final isOnLeave = state.maybeWhen(
                      loaded: (data) => data.onLeave ?? false,
                      orElse: () => false,
                    );

                    if (!isOnLeave) return const SizedBox.shrink();

                    final leaveInfo = state.maybeWhen(
                      loaded: (data) => data.leaveInfo,
                      orElse: () => null,
                    );

                    if (leaveInfo == null) return const SizedBox.shrink();

                    return SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        margin: const EdgeInsets.only(
                          left: 16.0,
                          right: 16.0,
                          bottom: 16.0,
                        ),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.warning,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.event_busy_rounded,
                                color: AppColors.primary,
                                size: 24,
                              ),
                            ),
                            const SpaceWidth(16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Anda Sedang Cuti',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SpaceHeight(4),
                                  Text(
                                    '${leaveInfo.leaveType ?? "-"} (${_formatDate(leaveInfo.startDate)} s/d ${_formatDate(leaveInfo.endDate)})',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey[700],
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SpaceHeight(16),

                // Menu Grid Section
                SlideTransition(
                  position: _slideAnimation,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: _buildMenuGrid(),
                  ),
                ),

                const SpaceHeight(16),

                // Announcement Section
                SlideTransition(
                  position: _slideAnimation,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: _buildAnnouncementSection(),
                  ),
                ),

                // Bottom padding for navigation bar clearance
                const SpaceHeight(80),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return FutureBuilder(
      future: AuthLocalDatasource().getAuthData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingHeader();
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return _buildFallbackHeader();
        }

        final authData = snapshot.data!;
        final user = authData.user;
        final position = authData.position?.name ?? 'Guru';

        return Column(
          children: [
            // Top Bar: School Name + Notification
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.school_rounded,
                        size: 24,
                        color: AppColors.primary,
                      ),
                    ),
                    const SpaceWidth(12),
                    Text(
                      'Sekolahin',
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: Icon(
                      Icons.notifications_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                    onPressed: () {
                      // TODO: Navigate to notifications
                    },
                  ),
                ),
              ],
            ),

            const SpaceHeight(16),

            // Teacher Profile Section
            Row(
              children: [
                // Profile Photo
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: AppColors.primary,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(32),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: user?.fullImageUrl != null &&
                            user!.fullImageUrl!.isNotEmpty
                        ? Image.network(
                            user.fullImageUrl!,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 56,
                                height: 56,
                                color: AppColors.surface,
                                child: Icon(
                                  Icons.person,
                                  size: 32,
                                  color: AppColors.textSecondary,
                                ),
                              );
                            },
                          )
                        : Container(
                            width: 56,
                            height: 56,
                            color: AppColors.surface,
                            child: Icon(
                              Icons.person,
                              size: 32,
                              color: AppColors.textSecondary,
                            ),
                          ),
                  ),
                ),

                const SpaceWidth(16),

                // Name & Role
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'User',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SpaceHeight(4),
                      Text(
                        position,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SpaceHeight(16),

            // Date & Time
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SpaceWidth(8),
                  Expanded(
                    child: StreamBuilder<DateTime>(
                      stream: Stream.periodic(
                          const Duration(seconds: 1), (_) => DateTime.now()),
                      builder: (context, snapshot) {
                        final now = snapshot.data ?? DateTime.now();
                        final dateString =
                            DateFormat('EEEE, d MMMM yyyy', 'id_ID')
                                .format(now);
                        final timeString = DateFormat('HH:mm:ss').format(now);
                        return Text(
                          '$dateString - $timeString WIB',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFallbackHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: const Icon(
                  Icons.person,
                  size: 28,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SpaceWidth(16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, User',
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SpaceHeight(4),
                Text(
                  'Have a productive day!',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(28),
            ),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ),
          ),
          const SpaceWidth(16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 20,
                  width: 120,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SpaceHeight(8),
                Container(
                  height: 14,
                  width: 180,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeCard() {
    // Fokus hanya pada Card Absensi - tanpa jam besar dan jam kerja
    return _buildAttendanceCard();
  }

  Widget _buildMenuGrid() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.grid_view_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              const SpaceWidth(8),
              Text(
                'Menu',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SpaceHeight(16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            crossAxisSpacing: 12,
            mainAxisSpacing: 16,
            childAspectRatio: 0.72,
            children: [
              _buildMenuButton(
                icon: Icons.checklist_rounded,
                label: 'Absensi\nSiswa',
                color: AppColors.primary,
                onPressed: () {
                  // TODO: Navigate to student attendance
                },
              ),
              _buildMenuButton(
                icon: Icons.people_rounded,
                label: 'Data\nSiswa',
                color: AppColors.success,
                onPressed: () {
                  // TODO: Navigate to student data
                },
              ),
              _buildMenuButton(
                icon: Icons.grade_rounded,
                label: 'Penilaian',
                color: AppColors.warning,
                onPressed: () {
                  // TODO: Navigate to grades
                },
              ),
              _buildMenuButton(
                icon: Icons.assignment_rounded,
                label: 'PR\nTugas',
                color: Color(0xFF9C27B0),
                onPressed: () {
                  // TODO: Navigate to assignments
                },
              ),
              _buildMenuButton(
                icon: Icons.schedule_rounded,
                label: 'Jadwal',
                color: Color(0xFFFF6B6B),
                onPressed: () {
                  // TODO: Navigate to schedule
                },
              ),
              _buildMenuButton(
                icon: Icons.description_rounded,
                label: 'Cuti',
                color: Color(0xFF00BCD4),
                onPressed: () async {
                  await _checkBackendAndNavigate(() {
                    context.push(const LeavePage());
                  });
                },
              ),
              _buildMenuButton(
                icon: Icons.access_time_rounded,
                label: 'Lembur',
                color: AppColors.info,
                onPressed: () async {
                  await _checkBackendAndNavigate(() {
                    context.push(const OvertimePage());
                  });
                },
              ),
              _buildMenuButton(
                icon: Icons.campaign_rounded,
                label: 'Pengumuman',
                color: Color(0xFFFF9800),
                onPressed: () {
                  // TODO: Navigate to announcements
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
                height: 1.15,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceButton({required bool isCheckIn}) {
    return BlocBuilder<GetCompanyBloc, GetCompanyState>(
      builder: (context, state) {
        final latitudePoint = state.maybeWhen(
          orElse: () => 0.0,
          success: (data) => double.parse(data.latitude!),
        );
        final longitudePoint = state.maybeWhen(
          orElse: () => 0.0,
          success: (data) => double.parse(data.longitude!),
        );
        final radiusPoint = state.maybeWhen(
          orElse: () => 0.0,
          success: (data) => double.parse(data.radiusKm!),
        );
        final attendanceType = state.maybeWhen(
          orElse: () => 'location_based_only',
          success: (data) {
            final raw = data.attendanceType;
            return _normalizeAttendanceType(raw);
          },
        );

        return BlocBuilder<IsCheckedinBloc, IsCheckedinState>(
          builder: (context, state) {
            final isCheckedin = state.maybeWhen(
              orElse: () => false,
              success: (data) => data.isCheckedin,
            );
            final isCheckout = state.maybeWhen(
              orElse: () => false,
              success: (data) => data.isCheckedout,
            );

            return _buildModernAttendanceButton(
              isCheckIn: isCheckIn,
              isCheckedin: isCheckedin,
              isCheckout: isCheckout,
              onPressed: () => _handleAttendance(
                isCheckIn: isCheckIn,
                isCheckedin: isCheckedin,
                isCheckout: isCheckout,
                latitudePoint: latitudePoint,
                longitudePoint: longitudePoint,
                radiusPoint: radiusPoint,
                attendanceType: attendanceType,
              ),
            );
          },
        );
      },
    );
  }

  // New Modern Attendance Card Widget
  Widget _buildAttendanceCard() {
    return BlocBuilder<GetCompanyBloc, GetCompanyState>(
      builder: (context, state) {
        final latitudePoint = state.maybeWhen(
          orElse: () => 0.0,
          success: (data) => double.parse(data.latitude!),
        );
        final longitudePoint = state.maybeWhen(
          orElse: () => 0.0,
          success: (data) => double.parse(data.longitude!),
        );
        final radiusPoint = state.maybeWhen(
          orElse: () => 0.0,
          success: (data) => double.parse(data.radiusKm!),
        );
        final attendanceType = state.maybeWhen(
          orElse: () => 'location_based_only',
          success: (data) {
            final raw = data.attendanceType;
            return _normalizeAttendanceType(raw);
          },
        );

        return BlocBuilder<IsCheckedinBloc, IsCheckedinState>(
          builder: (context, checkinState) {
            final isCheckedin = checkinState.maybeWhen(
              orElse: () => false,
              success: (data) => data.isCheckedin,
            );
            final isCheckout = checkinState.maybeWhen(
              orElse: () => false,
              success: (data) => data.isCheckedout,
            );

            return BlocBuilder<CheckLeaveStatusBloc, CheckLeaveStatusState>(
              builder: (context, leaveState) {
                final isOnLeave = leaveState.maybeWhen(
                  loaded: (data) => data.onLeave ?? false,
                  orElse: () => false,
                );

                final timeIn = checkinState.maybeWhen(
                  orElse: () => null,
                  success: (data) => data.timeIn,
                );
                final timeOut = checkinState.maybeWhen(
                  orElse: () => null,
                  success: (data) => data.timeOut,
                );

                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(alpha: 0.08),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(0),
                    child: Row(
                      children: [
                        // Left Column - Check In
                        Expanded(
                          child: _buildAttendanceColumn(
                            label: 'Absen Masuk',
                            showRealtimeClock: !isCheckedin,
                            timeValue: timeIn,
                            icon: Icons.login_rounded,
                            buttonText: 'Check In',
                            isCheckIn: true,
                            isDisabled: isCheckedin || isOnLeave,
                            isOnLeave: isOnLeave,
                            onPressed: () => _handleAttendance(
                              isCheckIn: true,
                              isCheckedin: isCheckedin,
                              isCheckout: isCheckout,
                              latitudePoint: latitudePoint,
                              longitudePoint: longitudePoint,
                              radiusPoint: radiusPoint,
                              attendanceType: attendanceType,
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        // Divider
                        Container(
                          height: 120,
                          width: 1,
                          color: AppColors.grey.withValues(alpha: 0.3),
                        ),
                        const SizedBox(width: 24),
                        // Right Column - Check Out
                        Expanded(
                          child: _buildAttendanceColumn(
                            label: 'Absen Keluar',
                            showRealtimeClock: !isCheckout,
                            timeValue: timeOut,
                            icon: Icons.logout_rounded,
                            buttonText: 'Check Out',
                            isCheckIn: false,
                            isDisabled: !isCheckedin || isCheckout || isOnLeave,
                            isOnLeave: isOnLeave,
                            onPressed: () => _handleAttendance(
                              isCheckIn: false,
                              isCheckedin: isCheckedin,
                              isCheckout: isCheckout,
                              latitudePoint: latitudePoint,
                              longitudePoint: longitudePoint,
                              radiusPoint: radiusPoint,
                              attendanceType: attendanceType,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // Attendance Column Widget with Realtime Clock
  Widget _buildAttendanceColumn({
    required String label,
    required bool showRealtimeClock,
    String? timeValue,
    required IconData icon,
    required String buttonText,
    required bool isCheckIn,
    required bool isDisabled,
    required bool isOnLeave,
    required VoidCallback onPressed,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Label
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        // Time Display (Realtime or placeholder)
        _buildTimeDisplay(showRealtimeClock, timeValue),
        const SizedBox(height: 16),
        // Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: isDisabled ? null : onPressed,
            icon: Icon(
              isOnLeave ? Icons.event_busy_rounded : icon,
              size: 20,
            ),
            label: Text(
              isOnLeave ? 'Cuti' : buttonText,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1976D2),
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.grey.withValues(alpha: 0.3),
              disabledForegroundColor: AppColors.textSecondary,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: isDisabled ? 0 : 2,
            ),
          ),
        ),
      ],
    );
  }

  // Time Display Widget - Show actual time or --:--:--
  Widget _buildTimeDisplay(bool showRealtimeClock, String? timeValue) {
    // Jika ada data waktu dari API, tampilkan
    if (timeValue != null && timeValue.isNotEmpty) {
      return Text(
        timeValue,
        style: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
          letterSpacing: 1,
        ),
      );
    }

    // Jika belum ada data, tampilkan placeholder
    return Text(
      '--:--:--',
      style: GoogleFonts.poppins(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColors.textSecondary,
        letterSpacing: 1,
      ),
    );
  }

  Widget _buildAnnouncementSection() {
    // Dummy data for announcements - can be replaced with real data from API
    final announcements = [
      {
        'title': 'Rapat Guru Semester Genap',
        'description':
            'Rapat koordinasi guru untuk semester genap akan dilaksanakan pada Senin besok',
        'date': '18 Des 2025',
        'image': Icons.event,
      },
      {
        'title': 'Pengumuman Libur Semester',
        'description':
            'Libur semester akan dimulai pada tanggal 23 Desember 2025',
        'date': '15 Des 2025',
        'image': Icons.celebration,
      },
      {
        'title': 'Pelatihan Kurikulum Merdeka',
        'description':
            'Workshop implementasi kurikulum merdeka untuk seluruh guru',
        'date': '10 Des 2025',
        'image': Icons.school,
      },
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.campaign_rounded,
                    size: 24,
                    color: AppColors.primary,
                  ),
                  const SpaceWidth(8),
                  Text(
                    'Pengumuman',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () {
                  // TODO: Navigate to all announcements
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(48, 32),
                ),
                child: Text(
                  'Lihat Semua',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SpaceHeight(12),
          SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: announcements.length,
              separatorBuilder: (context, index) => const SpaceWidth(12),
              itemBuilder: (context, index) {
                final announcement = announcements[index];
                return _buildAnnouncementCard(
                  icon: announcement['image'] as IconData,
                  title: announcement['title'] as String,
                  description: announcement['description'] as String,
                  date: announcement['date'] as String,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncementCard({
    required IconData icon,
    required String title,
    required String description,
    required String date,
  }) {
    return InkWell(
      onTap: () {
        // TODO: Navigate to announcement detail
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.divider,
            width: 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const SpaceWidth(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SpaceHeight(4),
                  Text(
                    description,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Spacer(),
                  Text(
                    date,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleAttendance({
    required bool isCheckIn,
    required bool isCheckedin,
    required bool isCheckout,
    required double latitudePoint,
    required double longitudePoint,
    required double radiusPoint,
    required String attendanceType,
  }) async {
    try {
      // FIRST: Check if user is on leave
      final leaveState = context.read<CheckLeaveStatusBloc>().state;
      final isOnLeave = leaveState.maybeWhen(
        loaded: (data) => data.onLeave ?? false,
        orElse: () => false,
      );

      if (isOnLeave) {
        final leaveInfo = leaveState.maybeWhen(
          loaded: (data) => data.leaveInfo,
          orElse: () => null,
        );

        if (leaveInfo != null) {
          _showLeaveWarningDialog(
            leaveType: leaveInfo.leaveType ?? '-',
            startDate: leaveInfo.startDate ?? '-',
            endDate: leaveInfo.endDate ?? '-',
            reason: leaveInfo.reason ?? '-',
            isCheckIn: isCheckIn,
          );
          return;
        }
      }

      // Check face embedding FIRST for Face attendance type
      if (attendanceType == 'face_recognition_only' ||
          attendanceType == 'hybrid') {
        if (faceEmbedding == null || faceEmbedding!.isEmpty) {
          _showRegisterFaceDialog();
          return;
        }
      }

      // THEN check location and other validations
      final distanceKm = RadiusCalculate.calculateDistance(
        latitude ?? 0.0,
        longitude ?? 0.0,
        latitudePoint,
        longitudePoint,
      );

      // Log detail untuk debugging
      LocationDebugger.logLocationDetails(
        userLat: latitude ?? 0.0,
        userLon: longitude ?? 0.0,
        companyLat: latitudePoint,
        companyLon: longitudePoint,
        radiusKm: radiusPoint,
        context: 'Home Page - Attendance Check',
      );

      debugPrint(
          '🔍 Radius Unit Detection: ${LocationDebugger.detectRadiusUnit(radiusPoint)}');

      final position = await Geolocator.getCurrentPosition();

      if (position.isMocked) {
        debugPrint('❌ Fake GPS detected');
        _showFakeGpsDialog();
        return;
      }

      debugPrint(
          '🎯 Distance check: $distanceKm km (allowed: $radiusPoint km)');

      if (distanceKm > radiusPoint &&
          (attendanceType == 'location_based_only' ||
              attendanceType == 'hybrid')) {
        debugPrint('❌ Out of area: $distanceKm km > $radiusPoint km');
        _showOutOfAreaDialog(
          distance: distanceKm,
          allowedRadius: radiusPoint,
        );
        return;
      }

      if (isCheckIn) {
        if (isCheckedin) {
          _showModernDialog(
            'Sudah Check In',
            'Anda sudah melakukan check in hari ini.',
            Icons.check_circle_rounded,
            Colors.green,
          );
          return;
        }
      } else {
        if (!isCheckedin) {
          _showModernDialog(
            'Perlu Check In',
            'Silakan lakukan check in terlebih dahulu sebelum check out.',
            Icons.info_rounded,
            Colors.blue,
          );
          return;
        }
        if (isCheckout) {
          _showModernDialog(
            'Sudah Check Out',
            'Anda sudah melakukan check out hari ini.',
            Icons.check_circle_rounded,
            Colors.green,
          );
          return;
        }
      }

      _navigateToAttendance(attendanceType, isCheckIn);
    } catch (e) {
      _showModernDialog(
        'Error',
        'Terjadi kesalahan: $e',
        Icons.error_rounded,
        AppColors.error,
      );
    }
  }

  void _showModernDialog(
      String title, String message, IconData icon, Color color) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: AppColors.white,
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: color.withValues(alpha: 0.2),
                  ),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 32,
                ),
              ),
              const SpaceHeight(16),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SpaceHeight(8),
              Text(
                message,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SpaceHeight(24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'OK',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _checkBackendAndNavigate(Function navigate) async {
    // Show loading indicator
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      ),
    );

    // Check backend connection
    final isConnected = await BackendConnectionHelper.checkBackendSocket();

    // Close loading dialog
    if (mounted) {
      Navigator.pop(context);
    }

    if (!mounted) return;

    if (isConnected) {
      // Backend is reachable, proceed with navigation
      navigate();
    } else {
      // Backend is not reachable, show error dialog
      BackendConnectionDialog.show(
        context,
        customMessage: 'Tidak dapat terhubung ke backend saat ini',
      );
    }
  }

  Future<void> _navigateToAttendance(
      String attendanceType, bool isCheckIn) async {
    await _checkBackendAndNavigate(() {
      if (attendanceType == 'face_recognition_only' ||
          attendanceType == 'hybrid') {
        context.push(FaceDetectorCheckinPage(
          isCheckedIn: isCheckIn,
          latitude: latitude,
          longitude: longitude,
        ));
      } else {
        // For location_based_only and other types, pass lat/long
        context.push(AttendanceResultPage(
          isCheckin: isCheckIn,
          isMatch: true,
          attendanceType: attendanceType,
          latitude: latitude,
          longitude: longitude,
        ));
      }
    });
  }

  void _showRegisterFaceDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Icon(
                  Icons.face_rounded,
                  color: AppColors.primary,
                  size: 32,
                ),
              ),
              const SpaceHeight(16),
              Text(
                'Registrasi Wajah Diperlukan',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
                textAlign: TextAlign.center,
              ),
              const SpaceHeight(8),
              Text(
                'Anda perlu mendaftarkan wajah terlebih dahulu sebelum menggunakan absensi wajah. Apakah Anda ingin mendaftar sekarang?',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
              const SpaceHeight(24),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.pop(context),
                          child: Center(
                            child: Text(
                              'Nanti',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[700],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SpaceWidth(12),
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.primary.withOpacity(0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            Navigator.pop(context);
                            context.push(const RegisterFacePage());
                          },
                          child: Center(
                            child: Text(
                              'Daftar',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFakeGpsDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: Colors.white,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.red.withOpacity(0.1),
                      Colors.red.withOpacity(0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(60),
                  border: Border.all(
                    color: Colors.red.withOpacity(0.2),
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.gps_off_rounded,
                  color: Colors.red[700],
                  size: 48,
                ),
              ),
              const SpaceHeight(24),
              Text(
                'Fake GPS Terdeteksi!',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey[900],
                ),
                textAlign: TextAlign.center,
              ),
              const SpaceHeight(12),
              Text(
                'Sistem mendeteksi bahwa HP Anda menggunakan aplikasi fake GPS atau mock location.',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[700],
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SpaceHeight(8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.orange.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: Colors.orange[700],
                      size: 20,
                    ),
                    const SpaceWidth(12),
                    Expanded(
                      child: Text(
                        'Harap nonaktifkan fake GPS terlebih dahulu untuk melanjutkan absensi.',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.orange[800],
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SpaceHeight(28),
              Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.red[600]!,
                      Colors.red[700]!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.pop(context),
                    child: Center(
                      child: Text(
                        'Mengerti',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOutOfAreaDialog({
    required double distance,
    required double allowedRadius,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: AppColors.white,
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.2),
                  ),
                ),
                child: Icon(
                  Icons.location_off_rounded,
                  color: AppColors.warning,
                  size: 48,
                ),
              ),
              const SpaceHeight(20),
              Text(
                'Lokasi Di Luar Area!',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SpaceHeight(8),
              Text(
                'Anda berada di luar jangkauan area absensi yang telah ditentukan oleh kantor.',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SpaceHeight(16),
              // Distance information box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.straighten_rounded,
                          color: AppColors.error,
                          size: 18,
                        ),
                        const SpaceWidth(8),
                        Text(
                          'Informasi Jarak',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SpaceHeight(12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Jarak Anda:',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${distance.toStringAsFixed(2)} km',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                    const SpaceHeight(6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Radius Maksimal:',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${allowedRadius.toStringAsFixed(2)} km',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                    const SpaceHeight(6),
                    Container(
                      width: double.infinity,
                      height: 1,
                      color: AppColors.divider,
                    ),
                    const SpaceHeight(6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Kelebihan Jarak:',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${(distance - allowedRadius).toStringAsFixed(2)} km',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SpaceHeight(12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.primary,
                      size: 18,
                    ),
                    const SpaceWidth(12),
                    Expanded(
                      child: Text(
                        'Harap mendekat ke lokasi kantor untuk dapat melakukan absensi.',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SpaceHeight(24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.warning,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Mengerti',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLeaveWarningDialog({
    required String leaveType,
    required String startDate,
    required String endDate,
    required String reason,
    required bool isCheckIn,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: AppColors.white,
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Icon(
                  Icons.event_busy_rounded,
                  color: AppColors.primary,
                  size: 48,
                ),
              ),
              const SpaceHeight(20),
              Text(
                'Sedang Dalam Periode Cuti',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SpaceHeight(8),
              Text(
                'Anda tidak dapat melakukan ${isCheckIn ? "check-in" : "check-out"} saat sedang dalam periode cuti yang telah disetujui.',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SpaceHeight(16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  children: [
                    _buildLeaveInfoRow(
                      icon: Icons.category_rounded,
                      label: 'Jenis Cuti',
                      value: leaveType,
                    ),
                    const SpaceHeight(12),
                    _buildLeaveInfoRow(
                      icon: Icons.calendar_today_rounded,
                      label: 'Periode',
                      value:
                          '${_formatDate(startDate)} s/d ${_formatDate(endDate)}',
                    ),
                    const SpaceHeight(12),
                    _buildLeaveInfoRow(
                      icon: Icons.description_rounded,
                      label: 'Alasan',
                      value: reason,
                    ),
                  ],
                ),
              ),
              const SpaceHeight(24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Mengerti',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeaveInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: AppColors.primary,
        ),
        const SpaceWidth(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SpaceHeight(4),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Format date string to DD-MM-YYYY format
  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return '-';

    try {
      // Try to parse the date string
      DateTime date = DateTime.parse(dateString);
      // Format to DD-MM-YYYY
      return DateFormat('dd-MM-yyyy').format(date);
    } catch (e) {
      // If parsing fails, return the original string
      return dateString;
    }
  }

  Widget _buildModernMenuButton({
    required IconData icon,
    required String label,
    required String subtitle,
    required LinearGradient gradient,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradient.colors.first.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SpaceHeight(8),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            // const SpaceHeight(2),
            // Text(
            //   subtitle,
            //   style: GoogleFonts.poppins(
            //     fontSize: 11,
            //     fontWeight: FontWeight.w400,
            //     color: Colors.white.withOpacity(0.8),
            //   ),
            //   textAlign: TextAlign.center,
            // ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernAttendanceButton({
    required bool isCheckIn,
    required bool isCheckedin,
    required bool isCheckout,
    required VoidCallback onPressed,
  }) {
    return BlocBuilder<CheckLeaveStatusBloc, CheckLeaveStatusState>(
      builder: (context, state) {
        final isOnLeave = state.maybeWhen(
          loaded: (data) => data.onLeave ?? false,
          orElse: () => false,
        );

        final bool isDisabled =
            isCheckIn ? isCheckedin : !isCheckedin || isCheckout;

        // Disable button if on leave
        final bool shouldDisable = isDisabled || isOnLeave;

        final String label = isCheckIn ? 'Check In' : 'Check Out';
        final IconData icon =
            isCheckIn ? Icons.login_rounded : Icons.logout_rounded;

        final LinearGradient gradient = isCheckIn
            ? const LinearGradient(
                colors: [Color(0xFF4CAF50), Color(0xFF45A049)])
            : const LinearGradient(
                colors: [Color(0xFFF44336), Color(0xFFE57373)]);

        final LinearGradient disabledGradient = const LinearGradient(
            colors: [Color(0xFFBDBDBD), Color(0xFF9E9E9E)]);

        return GestureDetector(
          onTap: shouldDisable ? null : onPressed,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: shouldDisable ? disabledGradient : gradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: shouldDisable
                      ? Colors.grey.withOpacity(0.3)
                      : gradient.colors.first.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    isOnLeave ? Icons.event_busy_rounded : icon,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SpaceHeight(8),
                Text(
                  isOnLeave ? 'Sedang Cuti' : label,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SpaceHeight(2),
              ],
            ),
          ),
        );
      },
    );
  }
}
