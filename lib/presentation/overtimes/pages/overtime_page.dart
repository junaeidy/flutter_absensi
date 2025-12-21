import 'package:flutter/material.dart';
import 'package:flutter_absensi_app/presentation/overtimes/blocs/get_overtimes/get_overtimes_bloc.dart';
import 'package:flutter_absensi_app/presentation/overtimes/blocs/get_overtime_status/get_overtime_status_bloc.dart';
import 'package:flutter_absensi_app/presentation/home/bloc/check_leave_status/check_leave_status_bloc.dart';
import 'package:flutter_absensi_app/presentation/overtimes/pages/checkin_checkout_overtime_page.dart';
import 'package:flutter_absensi_app/data/models/response/overtime_response_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/core.dart';

class OvertimePage extends StatefulWidget {
  const OvertimePage({super.key});

  @override
  State<OvertimePage> createState() => _OvertimePageState();
}

class _OvertimePageState extends State<OvertimePage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      context
          .read<GetOvertimesBloc>()
          .add(const GetOvertimesEvent.getOvertimes());
      context
          .read<GetOvertimeStatusBloc>()
          .add(const GetOvertimeStatusEvent.getOvertimeStatus());
      context
          .read<CheckLeaveStatusBloc>()
          .add(const CheckLeaveStatusEvent.checkStatus());
    });
  }

  Future<void> _refreshData() async {
    context
        .read<GetOvertimesBloc>()
        .add(const GetOvertimesEvent.getOvertimes());
    context
        .read<GetOvertimeStatusBloc>()
        .add(const GetOvertimeStatusEvent.getOvertimeStatus());
    context
        .read<CheckLeaveStatusBloc>()
        .add(const CheckLeaveStatusEvent.checkStatus());
    await Future<void>.delayed(const Duration(milliseconds: 600));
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
      await navigate();
    } else {
      // Backend is not reachable, show error dialog
      BackendConnectionDialog.show(
        context,
        customMessage: 'Tidak dapat terhubung ke backend saat ini',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        title: Text(
          'Manajemen Lembur',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildLeaveStatusBanner(),
              const SpaceHeight(16),
              _buildOvertimeActions(),
              const SpaceHeight(16),
              _buildHistorySection(),
              const SpaceHeight(24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOvertimeActions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: BlocBuilder<GetOvertimeStatusBloc, GetOvertimeStatusState>(
        builder: (context, state) {
          return state.maybeWhen(
            orElse: () => _buildActionButtons('not_started', null),
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: CircularProgressIndicator(),
              ),
            ),
            loaded: (status) => _buildActionButtons(
                status.status ?? 'not_started', status.data),
            error: (message) => _buildErrorState(message),
          );
        },
      ),
    );
  }

  Widget _buildActionButtons(String status, Overtime? overtimeData) {
    return BlocBuilder<CheckLeaveStatusBloc, CheckLeaveStatusState>(
      builder: (context, leaveState) {
        final isOnLeave = leaveState.maybeWhen(
          loaded: (data) => data.onLeave ?? false,
          orElse: () => false,
        );

        final bool canCheckIn = status == 'not_started' && !isOnLeave;
        final bool canCheckOut = status == 'in_progress' && !isOnLeave;
        final bool isCompleted = status == 'completed';

        // Determine single primary action
        String actionLabel = '';
        Color actionColor = AppColors.primary;
        IconData actionIcon = Icons.access_time_rounded;
        VoidCallback? onActionPressed;

        if (canCheckIn) {
          actionLabel = 'Mulai Lembur';
          actionColor = AppColors.primary;
          actionIcon = Icons.login_rounded;
          onActionPressed = () async {
            await _checkBackendAndNavigate(() async {
              final result = await context.push(
                const CheckInCheckOutOvertimePage(isCheckIn: true),
              );
              if (result == true && context.mounted) {
                _refreshData();
              }
            });
          };
        } else if (canCheckOut) {
          actionLabel = 'Akhiri Lembur';
          actionColor = AppColors.primary;
          actionIcon = Icons.logout_rounded;
          onActionPressed = overtimeData != null
              ? () async {
                  await _checkBackendAndNavigate(() async {
                    final result = await context.push(
                      CheckInCheckOutOvertimePage(
                        isCheckIn: false,
                        overtimeId: overtimeData.id,
                        overtimeData: overtimeData,
                      ),
                    );
                    if (result == true && context.mounted) {
                      _refreshData();
                    }
                  });
                }
              : null;
        } else if (isCompleted) {
          actionLabel = 'Selesai';
          actionColor = AppColors.grey;
          actionIcon = Icons.check_circle_rounded;
          onActionPressed = null;
        } else if (isOnLeave) {
          actionLabel = 'Sedang Cuti';
          actionColor = AppColors.grey;
          actionIcon = Icons.event_busy_rounded;
          onActionPressed = null;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.access_time_filled_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SpaceWidth(16),
                Expanded(
                  child: Text(
                    'Status Lembur',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _getStatusLabel(status),
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _getStatusColor(status),
                    ),
                  ),
                ),
              ],
            ),
            const SpaceHeight(16),

            // Content Section
            Text(
              _getStatusMessage(status),
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),

            // Show start time if in progress
            if (status == 'in_progress' && overtimeData?.startTime != null) ...[
              const SpaceHeight(8),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SpaceWidth(8),
                  Text(
                    'Mulai: ${overtimeData!.startTime} WIB',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],

            // Completion message if completed
            if (isCompleted) ...[
              const SpaceHeight(12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.pending_actions_rounded,
                      color: Colors.orange,
                      size: 18,
                    ),
                    const SpaceWidth(12),
                    Expanded(
                      child: Text(
                        'Lembur selesai, menunggu persetujuan',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.orange,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SpaceHeight(16),

            // Single Primary Action Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: onActionPressed != null
                      ? actionColor
                      : AppColors.grey.withOpacity(0.3),
                  foregroundColor:
                      onActionPressed != null ? Colors.white : AppColors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: onActionPressed != null ? 0 : 0,
                ),
                onPressed: onActionPressed,
                icon: Icon(actionIcon, size: 20),
                label: Text(
                  actionLabel,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildErrorState(String message) {
    return Column(
      children: [
        const Icon(
          Icons.error_outline_rounded,
          color: AppColors.red,
          size: 32,
        ),
        const SpaceHeight(12),
        Text(
          message,
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: AppColors.red,
          ),
          textAlign: TextAlign.center,
        ),
        const SpaceHeight(12),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: _refreshData,
          child: Text(
            'Retry',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Riwayat Lembur',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SpaceHeight(16),
        BlocBuilder<GetOvertimesBloc, GetOvertimesState>(
          builder: (context, state) {
            return state.maybeWhen(
              orElse: () => _buildEmptyHistory(),
              loading: () => _buildLoadingHistory(),
              empty: () => _buildNoDataHistory(),
              error: (message) => _buildErrorHistory(message),
              loaded: (overtimes) => _buildHistoryList(overtimes),
            );
          },
        ),
      ],
    );
  }

  Widget _buildLoadingHistory() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildEmptyHistory() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Icon(
            Icons.history_rounded,
            color: AppColors.primary,
            size: 48,
          ),
          const SpaceHeight(16),
          Text(
            'Belum Ada Riwayat',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SpaceHeight(8),
          Text(
            'Riwayat lembur Anda akan muncul di sini',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNoDataHistory() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Icon(
            Icons.inbox_rounded,
            color: AppColors.warning,
            size: 48,
          ),
          const SpaceHeight(16),
          Text(
            'Tidak Ada Data Lembur',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SpaceHeight(8),
          Text(
            'Anda belum mengajukan lembur',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorHistory(String message) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 48,
          ),
          const SpaceHeight(16),
          Text(
            'Gagal Memuat Riwayat',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SpaceHeight(8),
          Text(
            message,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList(List<Overtime> overtimes) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: overtimes.length,
      separatorBuilder: (context, index) => const SpaceHeight(16),
      itemBuilder: (context, index) {
        final overtime = overtimes[index];
        return _buildOvertimeCard(overtime);
      },
    );
  }

  Widget _buildOvertimeCard(Overtime overtime) {
    final dateFormatter = DateFormat('EEE, dd MMM yyyy', 'id_ID');
    final statusColor = _getOvertimeStatusColor(overtime.status);
    final statusLabel = _getOvertimeStatusLabel(overtime.status);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _getOvertimeStatusIcon(overtime.status),
                  color: statusColor,
                  size: 24,
                ),
              ),
              const SpaceWidth(16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      overtime.date != null
                          ? dateFormatter.format(DateTime.parse(overtime.date!))
                          : '-',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SpaceHeight(4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        statusLabel,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SpaceHeight(16),
          const Divider(height: 1),
          const SpaceHeight(16),
          Row(
            children: [
              Expanded(
                child: _buildTimeInfo(
                  'Waktu Mulai',
                  overtime.startTime ?? '-',
                  Icons.login_rounded,
                  AppColors.primary,
                ),
              ),
              const SpaceWidth(16),
              Expanded(
                child: _buildTimeInfo(
                  'Waktu Selesai',
                  overtime.endTime ?? '-',
                  Icons.logout_rounded,
                  AppColors.primary,
                ),
              ),
            ],
          ),
          if (overtime.reason != null && overtime.reason!.isNotEmpty) ...[
            const SpaceHeight(16),
            _buildInfoRow('Alasan', overtime.reason!, Icons.notes_rounded),
          ],
          if (overtime.notes != null && overtime.notes!.isNotEmpty) ...[
            const SpaceHeight(12),
            _buildInfoRow(
                'Catatan', overtime.notes!, Icons.description_rounded),
          ],
          if (overtime.approvedAt != null) ...[
            const SpaceHeight(12),
            _buildInfoRow(
              'Disetujui Pada',
              DateFormat('dd MMM yyyy, HH:mm', 'id_ID')
                  .format(overtime.approvedAt!),
              Icons.check_circle_rounded,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimeInfo(String label, String time, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SpaceWidth(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  time,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 18),
          const SpaceWidth(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SpaceHeight(4),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getStatusMessage(String status) {
    switch (status) {
      case 'not_started':
        return 'Siap untuk mulai lembur';
      case 'in_progress':
        return 'Lembur sedang berlangsung';
      case 'completed':
        return 'Menunggu persetujuan';
      default:
        return 'Status tidak diketahui';
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'not_started':
        return 'Belum Mulai';
      case 'in_progress':
        return 'Sedang Berlangsung';
      case 'completed':
        return 'Selesai';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'not_started':
        return AppColors.primary; // Soft blue
      case 'in_progress':
        return const Color(0xFF10B981); // Soft green
      case 'completed':
        return Colors.orange;
      default:
        return AppColors.primary;
    }
  }

  Widget _buildLeaveStatusBanner() {
    return BlocBuilder<CheckLeaveStatusBloc, CheckLeaveStatusState>(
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

        return Container(
          margin: const EdgeInsets.only(
            bottom: 16.0,
          ),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.warning.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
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
        );
      },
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

  Color _getOvertimeStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'approved':
        return AppColors.green;
      case 'rejected':
        return AppColors.red;
      case 'pending':
        return Colors.orange;
      default:
        return AppColors.primary;
    }
  }

  String _getOvertimeStatusLabel(String? status) {
    switch (status?.toLowerCase()) {
      case 'approved':
        return 'Disetujui';
      case 'rejected':
        return 'Ditolak';
      case 'pending':
        return 'Menunggu';
      default:
        return status ?? 'Tidak Diketahui';
    }
  }

  IconData _getOvertimeStatusIcon(String? status) {
    switch (status?.toLowerCase()) {
      case 'approved':
        return Icons.check_circle_rounded;
      case 'rejected':
        return Icons.cancel_rounded;
      case 'pending':
        return Icons.pending_actions_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }
}
