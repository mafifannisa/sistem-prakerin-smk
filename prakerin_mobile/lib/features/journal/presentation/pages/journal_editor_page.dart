import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/config/app_theme.dart';
import '../../data/models/journal_model.dart';
import '../cubit/journal_cubit.dart';
import '../cubit/journal_state.dart';

class JournalEditorPage extends StatefulWidget {
  final JournalModel? existingJournal;

  const JournalEditorPage({
    super.key,
    this.existingJournal,
  });

  @override
  State<JournalEditorPage> createState() => _JournalEditorPageState();
}

class _JournalEditorPageState extends State<JournalEditorPage> {
  late final TextEditingController _kegiatanController;
  late final TextEditingController _durasiController;
  late final TextEditingController _mingguKeController;
  late String _tanggal;
  final List<File> _photos = [];
  bool _isSubmitting = false;

  bool get _isEditMode => widget.existingJournal != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingJournal;
    _kegiatanController = TextEditingController(text: existing?.kegiatan ?? '');
    _durasiController = TextEditingController(
      text: existing != null ? existing.durasiJam.round().toString() : '8',
    );
    _mingguKeController = TextEditingController(
      text: existing != null ? existing.mingguKe.toString() : '1',
    );
    _tanggal = existing?.tanggal ?? DateFormat('yyyy-MM-dd').format(DateTime.now());
  }

  @override
  void dispose() {
    _kegiatanController.dispose();
    _durasiController.dispose();
    _mingguKeController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (_photos.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maksimal 3 foto dokumentasi per kegiatan.')),
      );
      return;
    }

    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: source,
      maxWidth: 1280,
      imageQuality: 80,
    );

    if (image != null) {
      setState(() {
        _photos.add(File(image.path));
      });
    }
  }

  void _showPhotoSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: AppTheme.emerald),
                title: const Text('Ambil dari Kamera'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: AppTheme.indigo),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _removePhoto(int index) {
    setState(() {
      _photos.removeAt(index);
    });
  }

  bool _validateInputs({bool requirePhoto = true}) {
    final kegiatan = _kegiatanController.text.trim();
    final durasi = int.tryParse(_durasiController.text.trim());
    final mingguKe = int.tryParse(_mingguKeController.text.trim());

    if (kegiatan.length < 20) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Deskripsi kegiatan minimal 20 karakter!')),
      );
      return false;
    }

    if (durasi == null || durasi < 1 || durasi > 16) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Durasi kerja harus berupa angka bulat antara 1 s/d 16 jam.')),
      );
      return false;
    }

    if (mingguKe == null || mingguKe < 1 || mingguKe > 30) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minggu ke- harus antara 1 s/d 30.')),
      );
      return false;
    }

    if (!_isEditMode && requirePhoto && _photos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wajib melampirkan minimal 1 foto dokumentasi pekerjaan!')),
      );
      return false;
    }

    return true;
  }

  void _submitJournal() {
    if (!_validateInputs()) return;

    final kegiatan = _kegiatanController.text.trim();
    final durasi = int.parse(_durasiController.text.trim());
    final mingguKe = int.parse(_mingguKeController.text.trim());

    setState(() => _isSubmitting = true);

    if (_isEditMode) {
      context.read<JournalCubit>().updateJournal(
            id: widget.existingJournal!.id,
            mingguKe: mingguKe,
            kegiatan: kegiatan,
            durasiJam: durasi,
          );
    } else {
      context.read<JournalCubit>().createJournal(
            tanggal: _tanggal,
            mingguKe: mingguKe,
            kegiatan: kegiatan,
            durasiJam: durasi,
            photos: _photos,
          );
    }
  }

  void _saveAsOfflineDraft() {
    if (!_validateInputs(requirePhoto: false)) return;

    final kegiatan = _kegiatanController.text.trim();
    final durasi = int.parse(_durasiController.text.trim());
    final mingguKe = int.parse(_mingguKeController.text.trim());

    context.read<JournalCubit>().saveDraftOffline(
          tanggal: _tanggal,
          mingguKe: mingguKe,
          kegiatan: kegiatan,
          durasiJam: durasi,
          photos: _photos,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Jurnal Harian' : 'Tulis Jurnal Harian'),
      ),
      body: BlocListener<JournalCubit, JournalState>(
        listener: (context, state) {
          if (state is JournalOperationSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: AppTheme.emerald),
            );
            Navigator.pop(context, true);
          } else if (state is JournalError) {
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
              // Tanggal & Minggu Ke
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Tanggal Kegiatan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryNavy)),
                        const SizedBox(height: 6),
                        TextFormField(
                          initialValue: _tanggal,
                          enabled: !_isEditMode,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.calendar_today, size: 18),
                          ),
                          onChanged: (val) => _tanggal = val,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Minggu Ke-', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryNavy)),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _mingguKeController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            hintText: '1',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Durasi Jam Kerja
              const Text('Durasi Kerja (Jam Bulat, 1-16)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryNavy)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _durasiController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Misal: 8',
                  prefixIcon: Icon(Icons.timer_outlined, size: 18),
                ),
              ),
              const SizedBox(height: 18),

              // Deskripsi Kegiatan
              const Text('Deskripsi Kegiatan & Pekerjaan * (Min. 20 Karakter)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryNavy)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _kegiatanController,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Jelaskan rincian pekerjaan atau materi yang dipelajari hari ini secara lengkap...',
                ),
              ),
              const SizedBox(height: 18),

              if (!_isEditMode) ...[
                // Foto Dokumentasi (Maks 3)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Dokumentasi Foto (Maks 3)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryNavy)),
                    Text('${_photos.length}/3 Foto', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 10),

                SizedBox(
                  height: 100,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      ...List.generate(_photos.length, (idx) {
                        return Stack(
                          children: [
                            Container(
                              margin: const EdgeInsets.only(right: 12),
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                image: DecorationImage(
                                  image: FileImage(_photos[idx]),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 16,
                              child: GestureDetector(
                                onTap: () => _removePhoto(idx),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, size: 14, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                      if (_photos.length < 3)
                        InkWell(
                          onTap: _showPhotoSourceSheet,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_outlined, color: AppTheme.emerald),
                                SizedBox(height: 4),
                                Text('Tambah', style: TextStyle(fontSize: 11, color: AppTheme.emerald, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
              ],

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitJournal,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : Text(_isEditMode ? 'SIMPAN PERUBAHAN JURNAL' : 'KIRIM JURNAL HARIAN'),
                ),
              ),

              if (!_isEditMode) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _isSubmitting ? null : _saveAsOfflineDraft,
                    icon: const Icon(Icons.cloud_off_rounded, size: 18),
                    label: const Text('Sinyal Lemah? Simpan Draft Offline'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryNavy,
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
