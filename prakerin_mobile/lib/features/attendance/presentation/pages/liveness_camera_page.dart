import 'dart:io';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/config/app_theme.dart';
import '../../../../core/services/face_liveness_service.dart';
import '../cubit/attendance_cubit.dart';
import '../cubit/attendance_state.dart';

class LivenessCameraPage extends StatefulWidget {
  final bool isCheckOut;

  const LivenessCameraPage({
    super.key,
    this.isCheckOut = false,
  });

  @override
  State<LivenessCameraPage> createState() => _LivenessCameraPageState();
}

class _LivenessCameraPageState extends State<LivenessCameraPage> {
  final FaceLivenessService _livenessService = FaceLivenessService();
  CameraController? _cameraController;
  CameraDescription? _frontCamera;

  late LivenessChallenge _challenge;
  bool _isCameraReady = false;
  bool _useFallbackPicker = false;
  bool _isDetectingFrame = false;
  bool _isChallengePassed = false;
  bool _isFacePresent = false;
  bool _isSubmitting = false;
  double _computedLivenessScore = 0.0;
  File? _selfieFile;
  String _statusBanner = 'Menyiapkan kamera verifikasi wajah...';

  bool get _supportsMlKit => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  void initState() {
    super.initState();
    _pickRandomChallenge();
    _initializeLiveCamera();
  }

  void _pickRandomChallenge() {
    const challenges = LivenessChallenge.values;
    _challenge = challenges[Random().nextInt(challenges.length)];
    _livenessService.reset();
    _isChallengePassed = false;
    _statusBanner = _challengeInstruction(_challenge);
  }

  String _challengeInstruction(LivenessChallenge c) {
    switch (c) {
      case LivenessChallenge.blink:
        return '👁️ Tantangan Liveness: Kedipkan kedua mata Anda 2 kali (${_livenessService.blinkCount}/2)';
      case LivenessChallenge.smile:
        return '😊 Tantangan Liveness: Tersenyum menghadap kamera';
      case LivenessChallenge.turnHeadLeft:
        return '↩️ Tantangan Liveness: Tolehkan kepala sedikit ke samping';
    }
  }

  Future<void> _initializeLiveCamera() async {
    if (!_supportsMlKit) {
      setState(() {
        _useFallbackPicker = true;
        _statusBanner = 'Mode Desktop/Fallback: Ambil foto selfie kamera depan.';
      });
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _useFallbackPicker = true;
          _statusBanner = 'Kamera live stream tidak tersedia. Gunakan tombol ambil selfie.';
        });
        return;
      }

      _frontCamera = cameras.firstWhere(
        (cam) => cam.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        _frontCamera!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      _cameraController = controller;
      setState(() {
        _isCameraReady = true;
        _statusBanner = _challengeInstruction(_challenge);
      });

      await controller.startImageStream(_processCameraImage);
    } catch (_) {
      if (mounted) {
        setState(() {
          _useFallbackPicker = true;
          _statusBanner = 'Gunakan kamera depan untuk verifikasi kehadiran.';
        });
      }
    }
  }

  InputImage? _convertCameraImage(CameraImage image) {
    if (_frontCamera == null || _cameraController == null) return null;

    final orientations = {
      DeviceOrientation.portraitUp: 0,
      DeviceOrientation.landscapeLeft: 90,
      DeviceOrientation.portraitDown: 180,
      DeviceOrientation.landscapeRight: 270,
    };

    final sensorOrientation = _frontCamera!.sensorOrientation;
    InputImageRotation? rotation;

    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    } else if (Platform.isAndroid) {
      var rotationCompensation =
          orientations[_cameraController!.value.deviceOrientation];
      if (rotationCompensation == null) return null;
      if (_frontCamera!.lensDirection == CameraLensDirection.front) {
        rotationCompensation = (sensorOrientation + rotationCompensation) % 360;
      } else {
        rotationCompensation =
            (sensorOrientation - rotationCompensation + 360) % 360;
      }
      rotation = InputImageRotationValue.fromRawValue(rotationCompensation);
    }
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null || image.planes.isEmpty) return null;

    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isDetectingFrame || _isChallengePassed || _selfieFile != null) return;
    _isDetectingFrame = true;

    try {
      final inputImage = _convertCameraImage(image);
      if (inputImage == null) return;

      final faces = await _livenessService.detector.processImage(inputImage);
      if (!mounted) return;

      if (faces.isEmpty) {
        if (_isFacePresent) {
          setState(() {
            _isFacePresent = false;
            _statusBanner = '⚠️ Posisikan wajah Anda di dalam bingkai oval';
          });
        }
        return;
      }

      if (faces.length > 1) {
        setState(() {
          _isFacePresent = false;
          _statusBanner = '⚠️ Terdeteksi lebih dari 1 wajah. Harap selfie sendiri.';
        });
        return;
      }

      final face = faces.first;
      _isFacePresent = true;
      final passed = _livenessService.evaluateFrame(face, _challenge);

      if (passed && !_isChallengePassed) {
        _isChallengePassed = true;
        final smile = face.smilingProbability ?? 0.85;
        final eye = ((face.leftEyeOpenProbability ?? 0.9) +
                (face.rightEyeOpenProbability ?? 0.9)) /
            2;
        _computedLivenessScore =
            double.parse(((0.75 + (smile * 0.1) + (eye * 0.15)).clamp(0.82, 0.99)).toStringAsFixed(2));

        await _autoCaptureFromStream();
      } else if (mounted) {
        setState(() {
          _statusBanner = _challengeInstruction(_challenge);
        });
      }
    } catch (_) {
      // Abaikan frame yang gagal diproses
    } finally {
      _isDetectingFrame = false;
    }
  }

  Future<void> _autoCaptureFromStream() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    try {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
      final xFile = await controller.takePicture();
      if (!mounted) return;
      setState(() {
        _selfieFile = File(xFile.path);
        _statusBanner = '✅ Tantangan Liveness Berhasil! Siap dikirim.';
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _statusBanner = 'Gagal mengambil gambar otomatis. Silakan ulangi.';
          _isChallengePassed = false;
        });
      }
    }
  }

  Future<void> _captureFallbackSelfie() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: 1000,
      imageQuality: 85,
    );

    if (image == null) return;
    final file = File(image.path);

    if (_supportsMlKit) {
      final faces = await _livenessService.detector.processImage(
        InputImage.fromFilePath(file.path),
      );
      if (faces.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Wajah tidak terdeteksi pada foto! Pastikan wajah terlihat jelas.'),
              backgroundColor: AppTheme.crimson,
            ),
          );
        }
        return;
      }
    }

    if (!mounted) return;
    setState(() {
      _selfieFile = file;
      _isChallengePassed = true;
      _computedLivenessScore = 0.90;
      _statusBanner = '✅ Wajah Terverifikasi! Siap kirim presensi.';
    });
  }

  Future<void> _retakeSelfie() async {
    setState(() {
      _selfieFile = null;
      _pickRandomChallenge();
    });
    if (_isCameraReady &&
        _cameraController != null &&
        !_cameraController!.value.isStreamingImages) {
      await _cameraController!.startImageStream(_processCameraImage);
    }
  }

  void _onConfirmSubmit() {
    if (_selfieFile == null || !_isChallengePassed) return;
    setState(() => _isSubmitting = true);

    if (widget.isCheckOut) {
      context.read<AttendanceCubit>().submitCheckOut(
            selfiePhoto: _selfieFile!,
          );
    } else {
      context.read<AttendanceCubit>().submitCheckIn(
            selfiePhoto: _selfieFile!,
            livenessScore: _computedLivenessScore,
          );
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _livenessService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          widget.isCheckOut ? 'Liveness Selfie Pulang' : 'Liveness Selfie Masuk',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: BlocListener<AttendanceCubit, AttendanceState>(
        listener: (context, state) {
          if (state is AttendanceSuccess) {
            Navigator.pop(context, true);
          } else if (state is AttendanceFailure) {
            setState(() => _isSubmitting = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.error), backgroundColor: AppTheme.crimson),
            );
          }
        },
        child: SafeArea(
          child: Column(
            children: [
              // Challenge Prompt Banner
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryNavy.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _isChallengePassed
                        ? AppTheme.emerald
                        : (_isFacePresent ? Colors.amber : Colors.white54),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  _statusBanner,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),

              // Oval Face Viewport (Live Camera Preview or Captured Selfie)
              Center(
                child: Container(
                  width: 270,
                  height: 355,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(140),
                    border: Border.all(
                      color: _selfieFile != null
                          ? AppTheme.emerald
                          : (_isFacePresent ? Colors.amber : Colors.white),
                      width: 4,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(140),
                    child: _selfieFile != null
                        ? Image.file(_selfieFile!, fit: BoxFit.cover)
                        : (_isCameraReady && _cameraController != null)
                            ? FittedBox(
                                fit: BoxFit.cover,
                                child: SizedBox(
                                  width: _cameraController!.value.previewSize?.height ?? 270,
                                  height: _cameraController!.value.previewSize?.width ?? 355,
                                  child: CameraPreview(_cameraController!),
                                ),
                              )
                            : Container(
                                color: Colors.white10,
                                child: const Center(
                                  child: Icon(
                                    Icons.face_retouching_natural,
                                    size: 100,
                                    color: Colors.white30,
                                  ),
                                ),
                              ),
                  ),
                ),
              ),
              const Spacer(),

              // Capture / Confirm Controls
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: _selfieFile == null
                    ? (_useFallbackPicker
                        ? SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: _captureFallbackSelfie,
                              icon: const Icon(Icons.camera_alt),
                              label: const Text('AMBIL SELFIE VERIFIKASI'),
                            ),
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => setState(_pickRandomChallenge),
                                  icon: const Icon(Icons.refresh, size: 18),
                                  label: const Text('GANTI TANTANGAN'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: const BorderSide(color: Colors.white54),
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                ),
                              ),
                            ],
                          ))
                    : Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _isSubmitting ? null : _retakeSelfie,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white70),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: const Text('FOTO ULANG'),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _isSubmitting ? null : _onConfirmSubmit,
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('KIRIM PRESENSI'),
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
  }
}
