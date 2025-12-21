// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:developer';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_absensi_app/presentation/home/pages/main_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

import 'package:flutter_absensi_app/core/core.dart';

import '../face_detector_painter.dart';

import '../../../../core/ml/recognition_embedding.dart';
import '../../../../core/ml/recognizer.dart';
import '../../bloc/checkin_attendance/checkin_attendance_bloc.dart';
import '../../bloc/checkout_attendance/checkout_attendance_bloc.dart';
import '../attendance_success_page.dart';
import 'camera_view_attendance_page.dart';

class FaceDetectorCheckinPage extends StatefulWidget {
  final bool isCheckedIn;
  final double? latitude;
  final double? longitude;

  const FaceDetectorCheckinPage({
    super.key,
    required this.isCheckedIn,
    this.latitude,
    this.longitude,
  });

  @override
  State<FaceDetectorCheckinPage> createState() => _FaceDetectorViewState();
}

class _FaceDetectorViewState extends State<FaceDetectorCheckinPage> {
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableContours: false,
      enableLandmarks: false,
      // enableClassification: true,
    ),
  );
  bool _canProcess = true;
  bool _isBusy = false;
  CustomPaint? _customPaint;
  var _cameraLensDirection = CameraLensDirection.front;

  late List<RecognitionEmbedding> recognitions = [];
  CameraImage? frame;

  late Recognizer recognizer;
  bool isTakePicture = false;

  @override
  void initState() {
    super.initState();
    recognizer = Recognizer();
  }

  @override
  void dispose() {
    _canProcess = false;
    _isBusy = false;
    _faceDetector.close();
    super.dispose();
  }

  void _takePicture(CameraImage cameraImage) async {
    log('📸 _takePicture called from blink detection');
    setState(() {
      frame = cameraImage;
      isTakePicture = true;
    });
    log('✅ isTakePicture set to true, frame captured');
  }

  img.Image? image;
  img.Image? capturedImage;

  performFaceRecognition(List<Face> faces) async {
    log('🔄 performFaceRecognition called with ${faces.length} faces');

    if (frame == null) {
      log('❌ Frame is null, cannot perform recognition');
      if (mounted) {
        context.showError('Gagal menangkap gambar. Silakan coba lagi.');
      }
      return;
    }

    recognitions.clear();

    try {
      image = convertNV21ToImage(frame!);
      log('🖼️  Image converted from NV21');

      image = img.copyRotate(
        image!,
        angle: _cameraLensDirection == CameraLensDirection.front ? 270 : 90,
      );
      log('🔄 Image rotated');

      for (Face face in faces) {
        Rect faceRect = face.boundingBox;
        log('👤 Processing face with bounding box: $faceRect');

        // Validate bounding box before cropping
        int x = faceRect.left.toInt().clamp(0, image!.width - 1);
        int y = faceRect.top.toInt().clamp(0, image!.height - 1);
        int width = faceRect.width.toInt();
        int height = faceRect.height.toInt();

        // Ensure crop area doesn't exceed image bounds
        if (x + width > image!.width) {
          width = image!.width - x;
        }
        if (y + height > image!.height) {
          height = image!.height - y;
        }

        if (width <= 0 || height <= 0) {
          log('❌ Invalid crop dimensions: width=$width, height=$height');
          if (mounted) {
            context.showError(
                'Wajah terlalu dekat dengan tepi. Posisikan wajah di tengah frame.');
          }
          return;
        }

        img.Image croppedFace = img.copyCrop(
          image!,
          x: x,
          y: y,
          width: width,
          height: height,
        );
        log('✂️  Face cropped successfully');

        RecognitionEmbedding recognition = recognizer.recognize(
          croppedFace,
          face.boundingBox,
        );
        log('🧠 Face recognition completed, embedding size: ${recognition.embedding.length}');

        recognitions.add(recognition);

        bool isValid = await recognizer.isValidFace(recognition.embedding);
        log('✅ Face validation result: $isValid');

        if (!mounted) return;

        // Store captured image
        capturedImage = image;

        if (isValid) {
          log('✨ Face is valid, showing success dialog');
          _showSuccessDialog();
        } else {
          log('❌ Face is invalid, showing error dialog');
          _showErrorDialog();
        }
      }
    } catch (e, stackTrace) {
      log('❌ Error in performFaceRecognition: $e');
      log('Stack trace: $stackTrace');
      if (mounted) {
        context.showError(
            'Terjadi kesalahan saat mengenali wajah. Silakan coba lagi.');
      }
    }
  }

  void _showSuccessDialog() {
    log('🎉 _showSuccessDialog called');
    if (capturedImage == null) {
      log('❌ capturedImage is null, cannot show dialog');
      return;
    }

    // Stop face detection processing
    _canProcess = false;
    log('🛑 Face detection processing stopped (success dialog)');

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (pageContext) => _FaceVerificationResultPage(
          isSuccess: true,
          capturedImage: capturedImage!,
          isCheckedIn: widget.isCheckedIn,
          latitude: widget.latitude,
          longitude: widget.longitude,
        ),
      ),
    );
  }

  void _showErrorDialog() {
    log('⚠️  _showErrorDialog called');
    if (capturedImage == null) {
      log('❌ capturedImage is null, cannot show error dialog');
      return;
    }

    // Stop face detection processing
    _canProcess = false;
    log('🛑 Face detection processing stopped (error dialog)');

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (pageContext) => _FaceVerificationResultPage(
          isSuccess: false,
          capturedImage: capturedImage!,
          isCheckedIn: widget.isCheckedIn,
          latitude: widget.latitude,
          longitude: widget.longitude,
        ),
      ),
    );
  }

  void showNotRegisteredDialogue() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Wajah Tidak Terdaftar", textAlign: TextAlign.center),
        content: const Text(
          "Wajah anda tidak terdaftar, pastikan check in dengan wajah yang sudah terdaftar",
          textAlign: TextAlign.center,
        ),
        actions: [
          Button.filled(
            onPressed: () {
              Navigator.of(context).pop();
            },
            color: Colors.red,
            label: 'Ulangi',
          ),
        ],
      ),
    );
  }

  void showRegisteredDialogue() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Wajah Anda Terdaftar", textAlign: TextAlign.center),
        content: const Text(
          "Wajah anda sudah terdaftar, silahkan lanjutkan proses check in",
          textAlign: TextAlign.center,
        ),
        actions: [
          Button.filled(
            onPressed: () {
              Navigator.of(context).pop();
            },
            label: 'Proses Check In',
          ),
        ],
      ),
    );
  }

  img.Image convertNV21ToImage(CameraImage cameraImage) {
    final width = cameraImage.width.toInt();
    final height = cameraImage.height.toInt();

    // Get Y plane and UV plane
    final yPlane = cameraImage.planes[0].bytes;
    final uvPlane = cameraImage.planes[1].bytes;

    final outImg = img.Image(height: height, width: width);

    // Convert YUV to RGB
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final yIndex = y * width + x;

        // UV plane has half resolution (subsampling)
        final uvIndex = ((y >> 1) * (width >> 1) + (x >> 1)) * 2;

        // Ensure indices are within bounds
        if (yIndex >= yPlane.length || uvIndex + 1 >= uvPlane.length) {
          continue;
        }

        final yValue = yPlane[yIndex];
        final uValue = uvPlane[uvIndex];
        final vValue = uvPlane[uvIndex + 1];

        // Convert YUV to RGB
        int r = (yValue + 1.370705 * (vValue - 128)).toInt();
        int g = (yValue - 0.337633 * (uValue - 128) - 0.698001 * (vValue - 128))
            .toInt();
        int b = (yValue + 1.732446 * (uValue - 128)).toInt();

        // Clamp values to valid RGB range
        r = r.clamp(0, 255);
        g = g.clamp(0, 255);
        b = b.clamp(0, 255);

        outImg.setPixelRgb(x, y, r, g, b);
      }
    }
    return outImg;
  }

  @override
  Widget build(BuildContext context) {
    return CameraViewAttendancePage(
      title: widget.isCheckedIn
          ? 'Kamera Absensi Datang '
          : 'Kamera Absensi Pulang',
      customPaint: _customPaint,
      onImage: _processImage,
      initialCameraLensDirection: _cameraLensDirection,
      onCameraLensDirectionChanged: (value) => _cameraLensDirection = value,
      onTakePicture: _takePicture,
    );
  }

  Future<void> _processImage(InputImage inputImage) async {
    if (!_canProcess) {
      log('⏸️  Processing stopped - _canProcess=false');
      return;
    }
    if (_isBusy) return;

    _isBusy = true;

    try {
      if (!mounted) {
        _isBusy = false;
        return;
      }

      final faces = await _faceDetector.processImage(inputImage);

      if (!mounted) {
        _isBusy = false;
        return;
      }

      if (inputImage.metadata?.size != null &&
          inputImage.metadata?.rotation != null) {
        final painter = FaceDetectorPainter(
          faces,
          inputImage.metadata!.size,
          inputImage.metadata!.rotation,
          _cameraLensDirection,
        );

        if (isTakePicture) {
          log('🎯 isTakePicture is TRUE, processing face recognition...');
          if (faces.isEmpty) {
            log('❌ No faces detected in captured image');
            if (mounted) {
              context.showError(
                "Tidak ada wajah yang terdeteksi. Pastikan wajah anda menghadap kamera dan pencahayaan yang cukup.",
              );
            }
            isTakePicture = false;
          } else {
            log('✅ ${faces.length} face(s) detected, calling performFaceRecognition');
            isTakePicture =
                false; // Reset immediately to prevent multiple calls
            performFaceRecognition(faces);
          }
        }

        _customPaint = CustomPaint(painter: painter);
      } else {
        _customPaint = null;
      }

      if (mounted) {
        setState(() {});
      }
    } catch (e, stack) {
      log("❌ Error saat proses image: $e");
      log("Stack trace: $stack");
    } finally {
      _isBusy = false;
    }
  }

  Widget _buildCheckinButton(BuildContext dialogContext) {
    return BlocConsumer<CheckinAttendanceBloc, CheckinAttendanceState>(
      listener: (context, state) {
        state.when(
          initial: () {},
          loading: () {},
          loaded: (data) {
            log('✅ Check-in berhasil: ${data.message}');
            // Navigate to success page (will close all dialogs automatically)
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => const AttendanceSuccessPage(
                  status: 'Datang',
                ),
              ),
              (route) => false,
            );
          },
          error: (message) {
            log('❌ Check-in error: $message');
            Navigator.pop(dialogContext);
            context.showError(message);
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
          height: 56,
          child: ElevatedButton(
            onPressed: isLoading
                ? null
                : () {
                    log('✅ User confirmed face match, processing check-in...');
                    log('📍 Latitude: ${widget.latitude}, Longitude: ${widget.longitude}');
                    // Trigger check-in with lat/long
                    context.read<CheckinAttendanceBloc>().add(
                          CheckinAttendanceEvent.checkin(
                            widget.latitude?.toString() ?? '0',
                            widget.longitude?.toString() ?? '0',
                          ),
                        );
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Ink(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade500, Colors.green.shade700],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                alignment: Alignment.center,
                child: isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          const SpaceWidth(8),
                          Text(
                            'Lanjutkan Check-In',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCheckoutButton(BuildContext dialogContext) {
    return BlocConsumer<CheckoutAttendanceBloc, CheckoutAttendanceState>(
      listener: (context, state) {
        state.when(
          initial: () {},
          loading: () {},
          loaded: (data) {
            log('✅ Check-out berhasil: ${data.message}');
            // Navigate to success page (will close all dialogs automatically)
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => const AttendanceSuccessPage(
                  status: 'Pulang',
                ),
              ),
              (route) => false,
            );
          },
          error: (message) {
            log('❌ Check-out error: $message');
            Navigator.pop(dialogContext);
            context.showError(message);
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
          height: 56,
          child: ElevatedButton(
            onPressed: isLoading
                ? null
                : () {
                    log('✅ User confirmed face match, processing check-out...');
                    log('📍 Latitude: ${widget.latitude}, Longitude: ${widget.longitude}');
                    // Trigger check-out with lat/long
                    context.read<CheckoutAttendanceBloc>().add(
                          CheckoutAttendanceEvent.checkout(
                            widget.latitude?.toString() ?? '0',
                            widget.longitude?.toString() ?? '0',
                          ),
                        );
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Ink(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade500, Colors.green.shade700],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                alignment: Alignment.center,
                child: isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          const SpaceWidth(8),
                          Text(
                            'Lanjutkan Check-Out',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Full-page Face Verification Result
class _FaceVerificationResultPage extends StatelessWidget {
  final bool isSuccess;
  final img.Image capturedImage;
  final bool isCheckedIn;
  final double? latitude;
  final double? longitude;

  const _FaceVerificationResultPage({
    required this.isSuccess,
    required this.capturedImage,
    required this.isCheckedIn,
    this.latitude,
    this.longitude,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
          onPressed: () {
            Navigator.pop(context);
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Catat Kehadiran',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const SpaceHeight(20),

                    // Status Icon
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: (isSuccess ? AppColors.success : AppColors.error)
                            .withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isSuccess
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        size: 48,
                        color: isSuccess ? AppColors.success : AppColors.error,
                      ),
                    ),
                    const SpaceHeight(24),

                    // Title
                    Text(
                      isSuccess ? 'Verifikasi Berhasil' : 'Wajah Tidak Cocok',
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SpaceHeight(8),

                    // Subtitle
                    Text(
                      isSuccess
                          ? 'Wajah terdeteksi dan sesuai dengan data'
                          : 'Pengenalan wajah gagal',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SpaceHeight(32),

                    // Face Preview Card
                    Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.divider,
                          width: 1,
                        ),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.memory(
                          Uint8List.fromList(img.encodeJpg(capturedImage)),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SpaceHeight(24),

                    // Info Box
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color:
                            (isSuccess ? AppColors.success : AppColors.warning)
                                .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.divider,
                          width: 1,
                        ),
                      ),
                      child: isSuccess
                          ? Row(
                              children: [
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  color: AppColors.success,
                                  size: 20,
                                ),
                                const SpaceWidth(12),
                                Expanded(
                                  child: Text(
                                    'Wajah Anda cocok dengan data yang terdaftar',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.warning_amber_rounded,
                                      color: AppColors.warning,
                                      size: 20,
                                    ),
                                    const SpaceWidth(8),
                                    Expanded(
                                      child: Text(
                                        'Wajah tidak cocok',
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SpaceHeight(8),
                                Text(
                                  '• Pastikan pencahayaan cukup\n• Posisikan wajah di tengah\n• Wajah terlihat jelas',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),

            // Action Button
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.white,
                border: Border(
                  top: BorderSide(
                    color: AppColors.divider,
                    width: 1,
                  ),
                ),
              ),
              child: isSuccess
                  ? (isCheckedIn
                      ? _buildCheckinButton(context)
                      : _buildCheckoutButton(context))
                  : _buildBackToHomeButton(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckinButton(BuildContext context) {
    return BlocConsumer<CheckinAttendanceBloc, CheckinAttendanceState>(
      listener: (context, state) {
        state.when(
          initial: () {},
          loading: () {},
          loaded: (data) {
            log('✅ Check-in berhasil: ${data.message}');
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => const AttendanceSuccessPage(
                  status: 'Datang',
                ),
              ),
              (route) => false,
            );
          },
          error: (message) {
            log('❌ Check-in error: $message');
            Navigator.pop(context);
            context.showError(message);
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
                    log('✅ User confirmed face match, processing check-in...');
                    log('📍 Latitude: $latitude, Longitude: $longitude');
                    context.read<CheckinAttendanceBloc>().add(
                          CheckinAttendanceEvent.checkin(
                            latitude?.toString() ?? '0',
                            longitude?.toString() ?? '0',
                          ),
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

  Widget _buildCheckoutButton(BuildContext context) {
    return BlocConsumer<CheckoutAttendanceBloc, CheckoutAttendanceState>(
      listener: (context, state) {
        state.when(
          initial: () {},
          loading: () {},
          loaded: (data) {
            log('✅ Check-out berhasil: ${data.message}');
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => const AttendanceSuccessPage(
                  status: 'Pulang',
                ),
              ),
              (route) => false,
            );
          },
          error: (message) {
            log('❌ Check-out error: $message');
            Navigator.pop(context);
            context.showError(message);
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
                    log('✅ User confirmed face match, processing check-out...');
                    log('📍 Latitude: $latitude, Longitude: $longitude');
                    context.read<CheckoutAttendanceBloc>().add(
                          CheckoutAttendanceEvent.checkout(
                            latitude?.toString() ?? '0',
                            longitude?.toString() ?? '0',
                          ),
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

  Widget _buildBackToHomeButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: () {
          log('🏠 User clicked back to home');
          Navigator.pop(context);
          Navigator.pop(context);
          context.pushReplacement(const MainPage());
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.error,
          foregroundColor: AppColors.white,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.home_rounded,
              color: AppColors.white,
              size: 20,
            ),
            const SpaceWidth(8),
            Text(
              'Kembali ke Beranda',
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
  }
}
