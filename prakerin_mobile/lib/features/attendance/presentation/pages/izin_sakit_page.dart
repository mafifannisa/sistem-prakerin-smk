import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/config/app_theme.dart';
import '../cubit/attendance_cubit.dart';
import '../cubit/attendance_state.dart';

class IzinSakitPage extends StatefulWidget {
  const IzinSakitPage({super.key});

  @override
  State<IzinSakitPage> createState() => _IzinSakitPageState();
}

class _IzinSakitPageState extends State<IzinSakitPage> {
  final _keteranganController = TextEditingController();
  String _status = 'izin';
  File? _suratFile;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _keteranganController.dispose();
    super.dispose();
  }

  Future<void> _pickSurat(ImageSource source) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: source,
      maxWidth: 1280,
      imageQuality: 80,
    );
    if (image != null) {
      setState(() {
        _suratFile = File(image.path);
      });
    }
  }

  void _submit() {
    final ket = _keteranganController.text.trim();
    if (ket.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keterangan alasan wajib diisi minimal 5 karakter!')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    context.read<AttendanceCubit>().submitIzinSakit(
          status: _status,
          keterangan: ket,
          suratKeterangan: _suratFile,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengajuan Izin / Sakit'),
      ),
      body: BlocListener<AttendanceCubit, AttendanceState>(
        listener: (context, state) {
          if (state is AttendanceSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: AppTheme.emerald),
            );
            Navigator.pop(context, true);
          } else if (state is AttendanceFailure) {
            setState(() => _isSubmitting = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.error), backgroundColor: AppTheme.crimson),
            );
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.medical_information_outlined, color: Colors.blue.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pengajuan Izin atau Sakit berlaku untuk hari ini tanpa validasi radius lokasi industri. Lampirkan foto surat dokter atau surat izin wali.',
                        style: TextStyle(fontSize: 12, color: Colors.blue.shade900),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              const Text(
                'Kategori Ketidakhadiran *',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryNavy),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _status,
                items: const [
                  DropdownMenuItem(value: 'izin', child: Text('📋 Izin (Keperluan Keluarga / Sekolah)')),
                  DropdownMenuItem(value: 'sakit', child: Text('🤒 Sakit (Disertai Surat Dokter / Wali)')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _status = val);
                },
              ),
              const SizedBox(height: 18),

              const Text(
                'Alasan / Keterangan Lengkap *',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryNavy),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _keteranganController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Jelaskan alasan izin atau kondisi kesehatan Anda...',
                ),
              ),
              const SizedBox(height: 18),

              const Text(
                'Lampiran Foto Surat Dokter / Surat Izin',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryNavy),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    builder: (ctx) => SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ListTile(
                            leading: const Icon(Icons.camera_alt_rounded),
                            title: const Text('Foto Surat dengan Kamera'),
                            onTap: () {
                              Navigator.pop(ctx);
                              _pickSurat(ImageSource.camera);
                            },
                          ),
                          ListTile(
                            leading: const Icon(Icons.photo_library_rounded),
                            title: const Text('Pilih dari Galeri'),
                            onTap: () {
                              Navigator.pop(ctx);
                              _pickSurat(ImageSource.gallery);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: _suratFile != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.file(_suratFile!, fit: BoxFit.cover),
                        )
                      : const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.upload_file_rounded, color: Colors.grey, size: 36),
                              SizedBox(height: 8),
                              Text('Sentuh untuk melampirkan surat keterangan', style: TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text('KIRIM PENGAJUAN'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
