import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/config/app_theme.dart';
import '../../../dashboard/presentation/pages/dashboard_page.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class FaceEnrollmentPage extends StatefulWidget {
  const FaceEnrollmentPage({super.key});

  @override
  State<FaceEnrollmentPage> createState() => _FaceEnrollmentPageState();
}

class _FaceEnrollmentPageState extends State<FaceEnrollmentPage> {
  File? _capturedFace;
  String? _faceEmbeddingJson;
  bool _isProcessing = false;

  bool get _supportsMlKit => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> _takeSelfie() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: 1000,
      imageQuality: 85,
    );

    if (image == null) return;
    final file = File(image.path);
    String? embedding;

    if (_supportsMlKit) {
      final detector = FaceDetector(
        options: FaceDetectorOptions(
          enableClassification: true,
          enableLandmarks: true,
          performanceMode: FaceDetectorMode.accurate,
        ),
      );
      try {
        final faces = await detector.processImage(InputImage.fromFilePath(file.path));
        if (faces.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Wajah tidak terdeteksi! Pastikan wajah menghadap lurus dengan cahaya cukup.'),
                backgroundColor: AppTheme.crimson,
              ),
            );
          }
          return;
        }
        if (faces.length > 1) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Terdeteksi lebih dari satu wajah. Pastikan hanya wajah Anda di kamera.'),
                backgroundColor: AppTheme.crimson,
              ),
            );
          }
          return;
        }

        final face = faces.first;
        final box = face.boundingBox;
        embedding = jsonEncode({
          'aspect_ratio': double.parse((box.width / (box.height == 0 ? 1 : box.height)).toStringAsFixed(4)),
          'euler_y': face.headEulerAngleY,
          'euler_z': face.headEulerAngleZ,
          'left_eye_open': face.leftEyeOpenProbability,
          'right_eye_open': face.rightEyeOpenProbability,
          'enrolled_at': DateTime.now().toIso8601String(),
        });
      } finally {
        await detector.close();
      }
    }

    if (!mounted) return;
    setState(() {
      _capturedFace = file;
      _faceEmbeddingJson = embedding;
    });
  }

  void _submitEnrollment() {
    if (_capturedFace == null) return;
    setState(() => _isProcessing = true);
    context.read<AuthCubit>().enrollFace(
          _capturedFace!,
          faceEmbedding: _faceEmbeddingJson,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Perekaman Wajah Master'),
        automaticallyImplyLeading: false,
      ),
      body: BlocListener<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is Authenticated && state.user.isFaceEnrolled) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Biometrik wajah master berhasil didaftarkan!'),
                backgroundColor: AppTheme.emerald,
              ),
            );
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => DashboardPage(
                  user: state.user,
                  placement: state.placement,
                ),
              ),
            );
          } else if (state is AuthError) {
            setState(() => _isProcessing = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppTheme.crimson,
              ),
            );
          }
        },
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                const SizedBox(height: 10),
                const Text(
                  'Daftarkan Wajah Anda',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryNavy,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Foto ini diverifikasi oleh AI Face Detector sebagai data acuan setiap presensi masuk & pulang.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const Spacer(),

                // Circular Face Guide
                Center(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _capturedFace != null ? AppTheme.emerald : Colors.grey.shade300,
                        width: 4,
                      ),
                    ),
                    child: ClipOval(
                      child: _capturedFace != null
                          ? Image.file(_capturedFace!, fit: BoxFit.cover)
                          : const Center(
                              child: Icon(
                                Icons.face_retouching_natural,
                                size: 80,
                                color: Colors.grey,
                              ),
                            ),
                    ),
                  ),
                ),
                const Spacer(),

                // Instructions
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Pastikan pencahayaan cukup, tidak memakai masker/kacamata hitam, dan wajah menghadap lurus ke kamera.',
                          style: TextStyle(fontSize: 12, color: Colors.blue),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                if (_capturedFace == null)
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _takeSelfie,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('AMBIL FOTO MASTER'),
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isProcessing ? null : _takeSelfie,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text('FOTO ULANG'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isProcessing ? null : _submitEnrollment,
                          child: _isProcessing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text('SIMPAN WAJAH'),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
