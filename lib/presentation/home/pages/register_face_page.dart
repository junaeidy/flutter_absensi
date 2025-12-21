import 'dart:developer';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

import 'package:flutter_absensi_app/core/core.dart';

import 'attandences/camera_view_attendance_page.dart';

import '../../../core/ml/recognition_embedding.dart';
import '../../../core/ml/recognizer.dart';
import '../bloc/update_user_register_face/update_user_register_face_bloc.dart';
import 'main_page.dart';

class RegisterFacePage extends StatefulWidget {
  const RegisterFacePage({super.key});

  @override
  State<RegisterFacePage> createState() => _RegisterFacePageState();
}

class _RegisterFacePageState extends State<RegisterFacePage> {
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableContours: false,
      enableLandmarks: false,
    ),
  );
  bool _canProcess = true;
  bool _isBusy = false;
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
    _faceDetector.close();
    super.dispose();
  }

  void _takePicture(CameraImage cameraImage) async {
    log('🎯 _takePicture called');
    setState(() {
      frame = cameraImage;
      currentCameraImage = cameraImage; // Store the camera image for processing
      isTakePicture = true;
    });
    log('📸 Frame captured, isTakePicture = $isTakePicture, currentCameraImage = ${currentCameraImage != null}');
  }

  img.Image? image;
  img.Image? capturedImage;
  List<double>? capturedEmbedding;
  CameraImage? currentCameraImage;

  performFaceRegistration(List<Face> faces) async {
    log('🔄 performFaceRegistration called with ${faces.length} faces');
    recognitions.clear();

    // Use currentCameraImage from the stream
    if (currentCameraImage == null) {
      log('❌ No camera image available');
      if (mounted) {
        context.showError("Gagal mengambil gambar. Silakan coba lagi.");
      }
      return;
    }

    try {
      image = convertNV21ToImage(currentCameraImage!);
      log('🖼️  Image converted from CameraImage');
    } catch (e) {
      log('❌ Error converting image: $e');
      if (mounted) {
        context.showError("Gagal memproses gambar. Silakan coba lagi.");
      }
      return;
    }

    image = img.copyRotate(
      image!,
      angle: _cameraLensDirection == CameraLensDirection.front ? 270 : 90,
    );
    log('🔄 Image rotated');

    for (Face face in faces) {
      Rect faceRect = face.boundingBox;
      log('👤 Processing face with bounding box: $faceRect');

      img.Image croppedFace = img.copyCrop(
        image!,
        x: faceRect.left.toInt(),
        y: faceRect.top.toInt(),
        width: faceRect.width.toInt(),
        height: faceRect.height.toInt(),
      );
      log('✂️  Face cropped');

      RecognitionEmbedding recognition = recognizer.recognize(
        croppedFace,
        face.boundingBox,
      );
      log('🧠 Face recognition completed, embedding size: ${recognition.embedding.length}');

      recognitions.add(recognition);

      if (!mounted) return;

      // For registration, we don't need to validate against existing face
      // Just check if we got a valid embedding (non-empty)
      if (recognition.embedding.isNotEmpty) {
        log('✨ Face embedding generated successfully, preparing to show dialog');
        // Store captured data for dialog
        capturedImage = image;
        capturedEmbedding = recognition.embedding;

        // Show confirmation dialog
        log('📱 Showing confirmation dialog');
        _showConfirmationDialog();
      } else {
        log('❌ Failed to generate face embedding');
        context.showError("Gagal memproses wajah. Silakan coba lagi.");
      }
    }
  }

  void _showConfirmationDialog() {
    log('🎭 _showConfirmationDialog called');
    if (capturedImage == null) {
      log('❌ capturedImage is null, cannot show dialog');
      return;
    }

    log('✅ Showing dialog with captured image');
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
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

              // Title
              Text(
                'Konfirmasi Foto Wajah',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SpaceHeight(20),

              // Captured Image
              Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary,
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.1),
                      blurRadius: 10,
                      spreadRadius: 0,
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.memory(
                  Uint8List.fromList(img.encodeJpg(capturedImage!)),
                  fit: BoxFit.cover,
                ),
              ),
              const SpaceHeight(16),

              // Description
              Text(
                'Pastikan wajah Anda terlihat jelas pada foto di atas',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SpaceHeight(24),

              // Buttons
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
                          onTap: () {
                            log('🔄 User clicked Ulangi button');
                            Navigator.pop(dialogContext);
                            setState(() {
                              capturedImage = null;
                              capturedEmbedding = null;
                            });
                          },
                          child: Center(
                            child: Text(
                              'Ulangi',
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
                            log('✅ User clicked Daftar button');
                            Navigator.pop(dialogContext);
                            // Register face embedding
                            if (capturedEmbedding != null) {
                              log('📤 Sending face embedding to backend, size: ${capturedEmbedding!.length}');
                              final embeddingString =
                                  capturedEmbedding!.join(',');
                              log('📝 Embedding string preview: ${embeddingString.substring(0, embeddingString.length > 100 ? 100 : embeddingString.length)}...');
                              context.read<UpdateUserRegisterFaceBloc>().add(
                                    UpdateUserRegisterFaceEvent
                                        .updateProfileRegisterFace(
                                      embeddingString,
                                      null,
                                    ),
                                  );
                            } else {
                              log('❌ capturedEmbedding is null!');
                            }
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

  img.Image convertNV21ToImage(CameraImage cameraImage) {
    final width = cameraImage.width.toInt();
    final height = cameraImage.height.toInt();

    // Get Y plane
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
    return BlocListener<UpdateUserRegisterFaceBloc,
        UpdateUserRegisterFaceState>(
      listener: (context, state) {
        state.maybeWhen(
          orElse: () {},
          loading: () {},
          success: (user) {
            if (!mounted) return;

            final navigator = Navigator.of(context);
            context.showSuccess("Wajah berhasil didaftarkan!");

            Future.delayed(const Duration(seconds: 2), () {
              if (mounted) {
                navigator.pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const MainPage()),
                  (route) => false,
                );
              }
            });
          },
          error: (message) {
            context.showError(message);
          },
        );
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              // Camera View with built-in face overlay
              CameraViewAttendancePage(
                title: 'Daftar Wajah',
                customPaint: null,
                onImage: _processImage,
                initialCameraLensDirection: _cameraLensDirection,
                onCameraLensDirectionChanged: (value) =>
                    _cameraLensDirection = value,
                onTakePicture: _takePicture,
              ),

              // Bottom Instructions
              Positioned(
                bottom: 100,
                left: 0,
                right: 0,
                child: _buildBottomInstructions(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomInstructions() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lightbulb_outline,
            size: 18,
            color: Colors.white,
          ),
          const SpaceWidth(8),
          Flexible(
            child: Text(
              'Pencahayaan cukup • Tanpa masker/kacamata',
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _processImage(InputImage inputImage) async {
    if (!_canProcess) return;
    if (_isBusy) return;
    _isBusy = true;

    final faces = await _faceDetector.processImage(inputImage);
    log('🔍 Detected ${faces.length} faces');

    if (isTakePicture) {
      log('🎯 isTakePicture is TRUE, processing face registration...');
      if (!mounted) {
        isTakePicture = false;
        return;
      }

      if (faces.isEmpty) {
        log('❌ No faces detected');
        context.showError(
          "Tidak ada wajah yang terdeteksi. Pastikan wajah anda menghadap kamera.",
        );
        isTakePicture = false;
      } else if (faces.length > 1) {
        log('⚠️  Multiple faces detected: ${faces.length}');
        context.showError(
          "Terdeteksi lebih dari 1 wajah. Pastikan hanya wajah anda yang terlihat.",
        );
        isTakePicture = false;
      } else {
        log('✅ Single face detected, calling performFaceRegistration');
        isTakePicture = false; // Reset immediately to prevent multiple calls
        performFaceRegistration(faces);
      }
    }

    _isBusy = false;
    if (mounted) {
      setState(() {});
    }
  }
}
