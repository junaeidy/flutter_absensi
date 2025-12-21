import 'package:flutter/material.dart';
import 'package:flutter_absensi_app/presentation/history/blocs/get_all_attendances/get_all_attendances_bloc.dart';
import 'package:flutter_absensi_app/data/models/response/attendance_response_model.dart';
import 'package:flutter_absensi_app/presentation/history/pages/detail_history_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/core.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        context
            .read<GetAllAttendancesBloc>()
            .add(const GetAllAttendancesEvent.getAllAttendances());
      }
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF1e3c72),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _clearDateFilter() {
    setState(() {
      _selectedDate = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        title: Text(
          'Riwayat Absensi',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          if (_selectedDate != null)
            IconButton(
              icon: const Icon(
                Icons.clear_rounded,
                color: AppColors.textSecondary,
              ),
              onPressed: _clearDateFilter,
              tooltip: 'Hapus filter',
            ),
          IconButton(
            icon: const Icon(
              Icons.calendar_today_rounded,
              color: AppColors.primary,
            ),
            onPressed: () => _selectDate(context),
            tooltip: 'Pilih tanggal',
          ),
          const SpaceWidth(8),
        ],
      ),
      body: BlocBuilder<GetAllAttendancesBloc, GetAllAttendancesState>(
        builder: (context, state) {
          return state.maybeWhen(
            orElse: () => _buildEmptyState(),
            loading: () => _buildLoadingState(),
            empty: () => _buildNoDataState(),
            error: (message) => _buildErrorState(message),
            loaded: (attendances) => _buildAttendanceList(attendances),
          );
        },
      ),
    );
  }

  Future<void> _refreshData() async {
    context
        .read<GetAllAttendancesBloc>()
        .add(const GetAllAttendancesEvent.getAllAttendances());
    await Future<void>.delayed(const Duration(milliseconds: 600));
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
      ),
    );
  }

  Widget _buildEmptyState() {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.access_time_rounded,
                  color: AppColors.textDisabled,
                  size: 48,
                ),
                const SpaceHeight(16),
                Text(
                  'Pilih Tanggal',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SpaceHeight(8),
                Text(
                  'Tidak ada data absensi',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoDataState() {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.event_busy_rounded,
                  color: AppColors.textDisabled,
                  size: 48,
                ),
                const SpaceHeight(16),
                Text(
                  'Tidak Ada Data',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SpaceHeight(8),
                Text(
                  'Anda belum memiliki riwayat absensi',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoDataForSelectedDateState() {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  color: AppColors.textDisabled,
                  size: 48,
                ),
                const SpaceHeight(16),
                Text(
                  'Tidak ada data untuk tanggal ini',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SpaceHeight(8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    'Tidak ada data absensi pada ${DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate!)}',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.error,
                  size: 48,
                ),
                const SpaceHeight(16),
                Text(
                  'Gagal Memuat Data',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SpaceHeight(8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    message,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAttendanceList(List<Attendance> attendances) {
    // Filter: tampilkan semua data kecuali weekend/holiday yang tidak bekerja
    // Untuk jadwal Senin-Sabtu: Sabtu adalah hari kerja normal, hanya Minggu yang weekend
    // Jika holiday_work = true, tetap tampilkan (kerja di hari libur/weekend)
    var filteredAttendances = attendances
        .where((attendance) {
          // Jika holiday_work = true, tetap tampilkan (kerja di hari libur/minggu)
          if (attendance.holidayWork == true) return true;
          // Jika bukan holiday_work, filter out weekend dan holiday
          return attendance.isWeekend != true && attendance.isHoliday != true;
        })
        .toList();

    // Filter by selected date if any
    if (_selectedDate != null) {
      filteredAttendances = filteredAttendances.where((attendance) {
        if (attendance.date == null) return false;
        return attendance.date!.year == _selectedDate!.year &&
            attendance.date!.month == _selectedDate!.month &&
            attendance.date!.day == _selectedDate!.day;
      }).toList();

      if (filteredAttendances.isEmpty) {
        return _buildNoDataForSelectedDateState();
      }
    }

    if (filteredAttendances.isEmpty) {
      return _buildNoDataState();
    }

    // Sort by date descending (newest first)
    filteredAttendances.sort((a, b) {
      if (a.date == null && b.date == null) return 0;
      if (a.date == null) return 1;
      if (b.date == null) return -1;
      return b.date!.compareTo(a.date!);
    });

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        context
            .read<GetAllAttendancesBloc>()
            .add(const GetAllAttendancesEvent.getAllAttendances());
        await Future<void>.delayed(const Duration(milliseconds: 600));
      },
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: filteredAttendances.length,
        separatorBuilder: (context, index) => const SpaceHeight(12),
        itemBuilder: (context, index) {
          final attendance = filteredAttendances[index];
          return HistoryItemCard(attendance: attendance);
        },
      ),
    );
  }
}

// ============================================================================
// REUSABLE WIDGET: History Item Card
// ============================================================================

class HistoryItemCard extends StatelessWidget {
  final Attendance attendance;

  const HistoryItemCard({super.key, required this.attendance});

  @override
  Widget build(BuildContext context) {
    final dateFormatter = DateFormat('dd MMM yyyy', 'id_ID');
    final statusColor = _getStatusColor(attendance.status);
    final statusLabel = _getStatusLabel(attendance.status);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DetailHistoryPage(attendance: attendance),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Date and Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dateFormatter.format(attendance.date ?? DateTime.now()),
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SpaceWidth(6),
                    Text(
                      statusLabel,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SpaceHeight(12),

            // Middle Row: Check In/Out
            Row(
              children: [
                // Check In
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.login_rounded,
                        color: AppColors.attendanceIn,
                        size: 16,
                      ),
                      const SpaceWidth(8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Masuk',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            attendance.timeIn ?? '-',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Check Out
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        color: AppColors.attendanceOut,
                        size: 16,
                      ),
                      const SpaceWidth(8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Keluar',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            attendance.timeOut ?? '-',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Bottom Row: Late Info (Optional)
            if ((attendance.lateMinutes ?? 0) > 0) ...[
              const SpaceHeight(12),
              Text(
                'Terlambat ${attendance.lateMinutes} menit',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.warning,
                ),
              ),
            ] else if (attendance.status?.toLowerCase() == 'absent') ...[
              const SpaceHeight(12),
              Text(
                'Tidak ada absensi tercatat',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'on_time':
        return AppColors.success;
      case 'late':
        return AppColors.warning;
      case 'absent':
        return AppColors.error;
      default:
        return AppColors.primary;
    }
  }

  String _getStatusLabel(String? status) {
    switch (status?.toLowerCase()) {
      case 'on_time':
        return 'Tepat Waktu';
      case 'late':
        return 'Terlambat';
      case 'absent':
        return 'Tidak Hadir';
      default:
        return status ?? 'Tidak Diketahui';
    }
  }
}
