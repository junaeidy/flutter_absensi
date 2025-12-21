import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_absensi_app/presentation/leaves/bloc/create_leave/create_leave_bloc.dart';
import 'package:flutter_absensi_app/presentation/leaves/bloc/leave_type/leave_type_bloc.dart';
import 'package:flutter_absensi_app/presentation/leaves/bloc/leave_balance/leave_balance_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/core.dart';

class AddLeavePage extends StatefulWidget {
  const AddLeavePage({super.key});

  @override
  State<AddLeavePage> createState() => _AddLeavePageState();
}

class _AddLeavePageState extends State<AddLeavePage> {
  late final TextEditingController startDateController;
  late final TextEditingController endDateController;
  late final TextEditingController reasonController;

  int? selectedLeaveTypeId;
  File? selectedFile;
  String? selectedFileName;

  @override
  void initState() {
    startDateController = TextEditingController();
    endDateController = TextEditingController();
    reasonController = TextEditingController();
    super.initState();
    // Fetch leave types and balance when page loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<LeaveTypeBloc>().add(const LeaveTypeEvent.getLeaveTypes());
        context
            .read<LeaveBalanceBloc>()
            .add(const LeaveBalanceEvent.getLeaveBalance());
      }
    });
  }

  @override
  void dispose() {
    startDateController.dispose();
    endDateController.dispose();
    reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickImageFromGallery() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        selectedFile = File(image.path);
        selectedFileName = image.name;
      });
    }
  }

  Future<void> _pickImageFromCamera() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.camera);

    if (image != null) {
      setState(() {
        selectedFile = File(image.path);
        selectedFileName = image.name;
      });
    }
  }

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );

    if (result != null) {
      setState(() {
        selectedFile = File(result.files.single.path!);
        selectedFileName = result.files.single.name;
      });
    }
  }

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: AppColors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  'Pilih Lampiran',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SpaceHeight(20),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.photo_library_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text(
                    'Galeri',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    'Pilih gambar dari galeri',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.grey,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImageFromGallery();
                  },
                ),
                const SpaceHeight(8),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text(
                    'Kamera',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    'Ambil foto dengan kamera',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.grey,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImageFromCamera();
                  },
                ),
                const SpaceHeight(8),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.insert_drive_file_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text(
                    'Dokumen',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    'Pilih file PDF atau Word',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.grey,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickFile();
                  },
                ),
                const SpaceHeight(16),
              ],
            ),
          ),
        );
      },
    );
  }

  String formatDate(DateTime date) {
    // Langsung buat string tanggal tanpa menggunakan DateFormat untuk menghindari timezone conversion
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    debugPrint('DEBUG formatDate input: $date');
    debugPrint('DEBUG formatDate output: $year-$month-$day');

    return '$year-$month-$day';
  }

  String formatDisplayDate(DateTime date) {
    final dateFormatter = DateFormat('dd MMM yyyy', 'id_ID');
    return dateFormatter.format(date);
  }

  Future<void> _selectDate(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );

    if (picked != null) {
      setState(() {
        controller.text = formatDisplayDate(picked);
      });
    }
  }

  void _submitLeaveRequest() {
    if (selectedLeaveTypeId == null ||
        startDateController.text.isEmpty ||
        endDateController.text.isEmpty ||
        reasonController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Mohon lengkapi semua field yang wajib diisi',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: AppColors.red,
        ),
      );
      return;
    }

    // Parse the display dates back to DateTime for formatting
    final startDateParsed =
        DateFormat('dd MMM yyyy', 'id_ID').parse(startDateController.text);
    final endDateParsed =
        DateFormat('dd MMM yyyy', 'id_ID').parse(endDateController.text);

    // Buat DateTime baru dengan komponen yang sama untuk menghindari timezone issue
    final startDate = DateTime(
        startDateParsed.year, startDateParsed.month, startDateParsed.day);
    final endDate =
        DateTime(endDateParsed.year, endDateParsed.month, endDateParsed.day);

    context.read<CreateLeaveBloc>().add(
          CreateLeaveEvent.createLeave(
            leaveTypeId: selectedLeaveTypeId!,
            startDate: formatDate(startDate),
            endDate: formatDate(endDate),
            reason: reasonController.text,
            attachment: selectedFile,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        title: Text(
          'Ajukan Cuti',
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
      body: BlocListener<CreateLeaveBloc, CreateLeaveState>(
        listener: (context, state) {
          state.when(
            initial: () {},
            loading: () {},
            success: (response) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    response,
                    style: GoogleFonts.poppins(),
                  ),
                  backgroundColor: AppColors.green,
                ),
              );
              Navigator.pop(context, true);
            },
            error: (message) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    message,
                    style: GoogleFonts.poppins(),
                  ),
                  backgroundColor: AppColors.red,
                ),
              );
            },
          );
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Tipe Cuti'),
              const SpaceHeight(12),
              _buildLeaveTypeSelector(),
              const SpaceHeight(24),
              _buildSectionTitle('Rentang Tanggal'),
              const SpaceHeight(12),
              _buildDateFields(context),
              const SpaceHeight(24),
              _buildSectionTitle('Alasan'),
              const SpaceHeight(12),
              _buildReasonField(),
              const SpaceHeight(24),
              _buildSectionTitle('Lampiran (Opsional)'),
              const SpaceHeight(12),
              _buildAttachmentField(),
              const SpaceHeight(32),
              _buildSubmitButton(),
              const SpaceHeight(16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildLeaveTypeSelector() {
    return BlocBuilder<LeaveTypeBloc, LeaveTypeState>(
      builder: (context, state) {
        return state.when(
          initial: () => _buildLoadingLeaveTypes(),
          loading: () => _buildLoadingLeaveTypes(),
          success: (response) {
            final leaveTypes = response.data ?? [];
            if (leaveTypes.isEmpty) {
              return _buildEmptyLeaveTypes();
            }
            // Auto-select first leave type if none selected
            if (selectedLeaveTypeId == null && leaveTypes.isNotEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  setState(() {
                    selectedLeaveTypeId = leaveTypes.first.id;
                  });
                }
              });
            }
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                children: leaveTypes.map((type) {
                  final isSelected = type.id == selectedLeaveTypeId;
                  final icon = _getLeaveTypeIcon(type.name ?? '');
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          selectedLeaveTypeId = type.id;
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withOpacity(0.05)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.divider,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              icon,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                              size: 20,
                            ),
                            const SpaceWidth(12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    type.name ?? 'Tidak Diketahui',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  if (type.quotaDays != null)
                                    Text(
                                      'Kuota ${type.quotaDays} hari',
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (isSelected)
                              const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
          },
          error: (message) => _buildErrorLeaveTypes(message),
        );
      },
    );
  }

  IconData _getLeaveTypeIcon(String name) {
    final lowerName = name.toLowerCase();
    if (lowerName.contains('annual') || lowerName.contains('vacation')) {
      return Icons.beach_access_rounded;
    } else if (lowerName.contains('sick')) {
      return Icons.local_hospital_rounded;
    } else if (lowerName.contains('emergency')) {
      return Icons.emergency_rounded;
    } else if (lowerName.contains('unpaid')) {
      return Icons.money_off_rounded;
    }
    return Icons.event_note_rounded;
  }

  Widget _buildLoadingLeaveTypes() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildEmptyLeaveTypes() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Center(
        child: Text(
          'Tidak ada tipe cuti tersedia',
          style: GoogleFonts.poppins(color: AppColors.textSecondary),
        ),
      ),
    );
  }

  Widget _buildErrorLeaveTypes(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.error.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(
            'Gagal memuat tipe cuti',
            style: GoogleFonts.poppins(
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SpaceHeight(8),
          Text(
            message,
            style: GoogleFonts.poppins(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDateFields(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildDateField(
            context,
            controller: startDateController,
            label: 'Tanggal Mulai',
            icon: Icons.event_rounded,
          ),
        ),
        const SpaceWidth(12),
        Expanded(
          child: _buildDateField(
            context,
            controller: endDateController,
            label: 'Tanggal Selesai',
            icon: Icons.event_available_rounded,
          ),
        ),
      ],
    );
  }

  Widget _buildDateField(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          readOnly: true,
          onTap: () => _selectDate(context, controller),
          style: GoogleFonts.poppins(fontSize: 13),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
            prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
            filled: true,
            fillColor: AppColors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReasonField() {
    return TextField(
      controller: reasonController,
      maxLines: 4,
      style: GoogleFonts.poppins(fontSize: 13),
      decoration: InputDecoration(
        hintText: 'Jelaskan alasan pengajuan cuti Anda...',
        hintStyle: GoogleFonts.poppins(
          fontSize: 12,
          color: AppColors.textSecondary.withOpacity(0.6),
        ),
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.all(12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildAttachmentField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: _showAttachmentOptions,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.attachment_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SpaceWidth(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedFileName ?? 'Tidak ada file dipilih',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: selectedFileName != null
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: selectedFileName != null
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SpaceHeight(2),
                      Text(
                        'Ketuk untuk memilih file (Gambar atau PDF)',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selectedFileName != null)
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.error,
                      size: 20,
                    ),
                    onPressed: () {
                      setState(() {
                        selectedFile = null;
                        selectedFileName = null;
                      });
                    },
                  )
                else
                  const Icon(
                    Icons.cloud_upload_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
        if (selectedFile != null && _isImageFile(selectedFileName!)) ...[
          const SpaceHeight(12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              selectedFile!,
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        ],
      ],
    );
  }

  bool _isImageFile(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    return ['jpg', 'jpeg', 'png', 'gif', 'bmp'].contains(extension);
  }

  Widget _buildSubmitButton() {
    return BlocBuilder<CreateLeaveBloc, CreateLeaveState>(
      builder: (context, state) {
        final isLoading = state.maybeWhen(
          loading: () => true,
          orElse: () => false,
        );
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
            onPressed: isLoading ? null : _submitLeaveRequest,
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    'Ajukan Cuti',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        );
      },
    );
  }
}
