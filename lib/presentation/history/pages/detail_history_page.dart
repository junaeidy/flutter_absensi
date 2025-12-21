import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_absensi_app/data/models/response/attendance_response_model.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/core.dart';

class DetailHistoryPage extends StatefulWidget {
  final Attendance attendance;

  const DetailHistoryPage({super.key, required this.attendance});

  @override
  State<DetailHistoryPage> createState() => _DetailHistoryPageState();
}

class _DetailHistoryPageState extends State<DetailHistoryPage> {
  final ScrollController _scrollController = ScrollController();
  bool _isScrolled = false;
  String? _checkinAddress;
  String? _checkoutAddress;
  bool _isLoadingCheckinAddress = false;
  bool _isLoadingCheckoutAddress = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadAddresses();
  }

  Future<void> _loadAddresses() async {
    // Parse coordinates
    double? latIn;
    double? lonIn;
    double? latOut;
    double? lonOut;

    try {
      if (widget.attendance.latlonIn != null) {
        final parts = widget.attendance.latlonIn!.split(',');
        if (parts.length == 2) {
          latIn = double.tryParse(parts[0].trim());
          lonIn = double.tryParse(parts[1].trim());
        }
      }
      if (widget.attendance.latlonOut != null) {
        final parts = widget.attendance.latlonOut!.split(',');
        if (parts.length == 2) {
          latOut = double.tryParse(parts[0].trim());
          lonOut = double.tryParse(parts[1].trim());
        }
      }
    } catch (e) {
      // Handle parse error
    }

    // Load check-in address
    if (latIn != null && lonIn != null) {
      setState(() => _isLoadingCheckinAddress = true);
      final address = await _getAddressFromCoordinates(latIn, lonIn);
      setState(() {
        _checkinAddress = address;
        _isLoadingCheckinAddress = false;
      });
    }

    // Load check-out address
    if (latOut != null && lonOut != null) {
      setState(() => _isLoadingCheckoutAddress = true);
      final address = await _getAddressFromCoordinates(latOut, lonOut);
      setState(() {
        _checkoutAddress = address;
        _isLoadingCheckoutAddress = false;
      });
    }
  }

  Future<String?> _getAddressFromCoordinates(
      double latitude, double longitude) async {
    try {
      final url = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?format=json&lat=$latitude&lon=$longitude&addressdetails=1');

      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'FlutterAbsensiApp/1.0',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final address = data['address'];

        // Build full address with postal code
        List<String> addressParts = [];

        if (address['road'] != null) {
          addressParts.add(address['road']);
        }
        if (address['suburb'] != null || address['village'] != null) {
          addressParts.add(
              address['suburb'] ?? address['village'] ?? address['hamlet']);
        }
        if (address['city'] != null ||
            address['town'] != null ||
            address['city_district'] != null) {
          addressParts.add(
              address['city'] ?? address['town'] ?? address['city_district']);
        }
        if (address['state'] != null) {
          addressParts.add(address['state']);
        }
        if (address['postcode'] != null) {
          addressParts.add(address['postcode']);
        }

        return addressParts.join(', ');
      }
    } catch (e) {
      // Handle error silently
    }
    return null;
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.offset > 50 && !_isScrolled) {
      setState(() {
        _isScrolled = true;
      });
    } else if (_scrollController.offset <= 50 && _isScrolled) {
      setState(() {
        _isScrolled = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormatter = DateFormat('EEEE, dd MMMM yyyy', 'id_ID');
    final statusColor = _getStatusColor(widget.attendance.status);
    final statusLabel = _getStatusLabel(widget.attendance.status);

    // Parse latitude and longitude from attendance data
    double? latIn;
    double? lonIn;
    double? latOut;
    double? lonOut;

    try {
      if (widget.attendance.latlonIn != null) {
        final parts = widget.attendance.latlonIn!.split(',');
        if (parts.length == 2) {
          latIn = double.tryParse(parts[0].trim());
          lonIn = double.tryParse(parts[1].trim());
        }
      }
      if (widget.attendance.latlonOut != null) {
        final parts = widget.attendance.latlonOut!.split(',');
        if (parts.length == 2) {
          latOut = double.tryParse(parts[0].trim());
          lonOut = double.tryParse(parts[1].trim());
        }
      }
    } catch (e) {
      // Handle parse error
    }

    // Use check-in location as default map center
    final hasCheckinLocation = latIn != null && lonIn != null;
    final hasCheckoutLocation = latOut != null && lonOut != null;
    final mapCenter = hasCheckinLocation
        ? LatLng(latIn, lonIn)
        : const LatLng(-6.2088, 106.8456); // Default to Jakarta

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        title: Text(
          'Detail Absensi',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date and Status Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dateFormatter
                        .format(widget.attendance.date ?? DateTime.now()),
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SpaceHeight(8),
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
            ),

            const SpaceHeight(12),

            // Time Info Card
            Container(
              width: double.infinity,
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
                    children: [
                      Expanded(
                        child: _buildTimeInfo(
                          'Masuk',
                          widget.attendance.timeIn ?? '-',
                          Icons.login_rounded,
                          AppColors.attendanceIn,
                        ),
                      ),
                      const SpaceWidth(12),
                      Expanded(
                        child: _buildTimeInfo(
                          'Keluar',
                          widget.attendance.timeOut ?? '-',
                          Icons.logout_rounded,
                          AppColors.attendanceOut,
                        ),
                      ),
                    ],
                  ),
                  if ((widget.attendance.lateMinutes ?? 0) > 0 ||
                      (widget.attendance.earlyLeaveMinutes ?? 0) > 0) ...[
                    const SpaceHeight(12),
                    const Divider(height: 1, color: AppColors.divider),
                    const SpaceHeight(12),
                    Row(
                      children: [
                        if ((widget.attendance.lateMinutes ?? 0) > 0)
                          Expanded(
                            child: _buildLateInfo(
                              'Terlambat',
                              '${widget.attendance.lateMinutes} menit',
                              Icons.schedule_rounded,
                              AppColors.warning,
                            ),
                          ),
                        if ((widget.attendance.lateMinutes ?? 0) > 0 &&
                            (widget.attendance.earlyLeaveMinutes ?? 0) > 0)
                          const SpaceWidth(12),
                        if ((widget.attendance.earlyLeaveMinutes ?? 0) > 0)
                          Expanded(
                            child: _buildLateInfo(
                              'Pulang Cepat',
                              '${widget.attendance.earlyLeaveMinutes} menit',
                              Icons.timelapse_rounded,
                              AppColors.warning,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SpaceHeight(12),
            // Map and Location Card
            if (hasCheckinLocation || hasCheckoutLocation)
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(8),
                        topRight: Radius.circular(8),
                      ),
                      child: SizedBox(
                        height: 200,
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: mapCenter,
                            initialZoom: 15.0,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.sekolahin.app',
                            ),
                            MarkerLayer(
                              markers: [
                                if (hasCheckinLocation)
                                  Marker(
                                    width: 70.0,
                                    height: 70.0,
                                    point: LatLng(latIn, lonIn),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.attendanceIn,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Masuk',
                                            style: GoogleFonts.poppins(
                                              fontSize: 8,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.location_on,
                                          color: AppColors.attendanceIn,
                                          size: 32,
                                        ),
                                      ],
                                    ),
                                  ),
                                if (hasCheckoutLocation)
                                  Marker(
                                    width: 70.0,
                                    height: 70.0,
                                    point: LatLng(latOut, lonOut),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.attendanceOut,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Keluar',
                                            style: GoogleFonts.poppins(
                                              fontSize: 8,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.location_on,
                                          color: AppColors.attendanceOut,
                                          size: 32,
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_checkinAddress != null ||
                        _checkoutAddress != null ||
                        _isLoadingCheckinAddress ||
                        _isLoadingCheckoutAddress)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (hasCheckinLocation) ...[
                              _buildAddressInfo(
                                'Lokasi Masuk',
                                _checkinAddress,
                                _isLoadingCheckinAddress,
                                AppColors.attendanceIn,
                              ),
                              if (hasCheckoutLocation) const SpaceHeight(12),
                            ],
                            if (hasCheckoutLocation)
                              _buildAddressInfo(
                                'Lokasi Keluar',
                                _checkoutAddress,
                                _isLoadingCheckoutAddress,
                                AppColors.attendanceOut,
                              ),
                          ],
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

  Widget _buildTimeInfo(String label, String time, IconData icon, Color color) {
    return Row(
      children: [
        Icon(
          icon,
          color: color,
          size: 16,
        ),
        const SpaceWidth(8),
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
              const SpaceHeight(2),
              Text(
                time,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLateInfo(
      String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Icon(
          icon,
          color: color,
          size: 14,
        ),
        const SpaceWidth(6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAddressInfo(
      String label, String? address, bool isLoading, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.location_on,
              color: color,
              size: 14,
            ),
            const SpaceWidth(6),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SpaceHeight(6),
        if (isLoading)
          Text(
            'Memuat alamat...',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          )
        else if (address != null)
          Text(
            address,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          )
        else
          Text(
            'Alamat tidak tersedia',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.textDisabled,
              fontStyle: FontStyle.italic,
            ),
          ),
      ],
    );
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'on_time':
        return AppColors.green;
      case 'late':
        return Colors.orange;
      case 'absent':
        return AppColors.red;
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
