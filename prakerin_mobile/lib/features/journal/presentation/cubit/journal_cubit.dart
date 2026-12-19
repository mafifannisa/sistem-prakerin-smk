import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/storage_service.dart';
import '../../data/datasources/journal_remote_datasource.dart';
import 'journal_state.dart';

class JournalCubit extends Cubit<JournalState> {
  final JournalRemoteDataSource _dataSource = JournalRemoteDataSource();

  JournalCubit() : super(JournalInitial());

  Future<void> fetchJournals({int? mingguKe}) async {
    emit(JournalLoading());
    try {
      final journals = await _dataSource.getJournals(mingguKe: mingguKe);
      emit(JournalLoaded(journals));
    } catch (e) {
      emit(JournalError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> createJournal({
    required String tanggal,
    required int mingguKe,
    required String kegiatan,
    required int durasiJam,
    required List<File> photos,
  }) async {
    emit(JournalLoading());
    try {
      await _dataSource.createJournal(
        tanggal: tanggal,
        mingguKe: mingguKe,
        kegiatan: kegiatan,
        durasiJam: durasiJam,
        photos: photos,
      );
      emit(const JournalOperationSuccess('Jurnal harian berhasil dikirim!'));
      await fetchJournals();
    } catch (e) {
      emit(JournalError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> saveDraftOffline({
    required String tanggal,
    required int mingguKe,
    required String kegiatan,
    required int durasiJam,
    required List<File> photos,
  }) async {
    await StorageService().addJournalDraft({
      'tanggal': tanggal,
      'minggu_ke': mingguKe,
      'kegiatan': kegiatan,
      'durasi_jam': durasiJam,
      'photo_paths': photos.map((f) => f.path).toList(),
      'saved_at': DateTime.now().toIso8601String(),
    });
    emit(const JournalOperationSuccess('Jurnal disimpan sebagai Draft Offline di perangkat.'));
  }

  Future<void> syncOfflineDrafts() async {
    final drafts = StorageService().getJournalDrafts();
    if (drafts.isEmpty) return;

    emit(JournalLoading());
    int syncedCount = 0;
    try {
      for (int i = drafts.length - 1; i >= 0; i--) {
        final d = drafts[i];
        final paths = (d['photo_paths'] as List<dynamic>? ?? [])
            .map((p) => File(p.toString()))
            .where((f) => f.existsSync())
            .toList();

        await _dataSource.createJournal(
          tanggal: d['tanggal'].toString(),
          mingguKe: int.tryParse(d['minggu_ke'].toString()) ?? 1,
          kegiatan: d['kegiatan'].toString(),
          durasiJam: int.tryParse(d['durasi_jam'].toString()) ?? 8,
          photos: paths,
        );
        await StorageService().removeJournalDraftAt(i);
        syncedCount++;
      }
      emit(JournalOperationSuccess('$syncedCount draft jurnal berhasil disinkronkan ke server!'));
      await fetchJournals();
    } catch (e) {
      emit(JournalError('Sinkronisasi berhenti ($syncedCount terkirim): ${e.toString().replaceAll('Exception: ', '')}'));
      await fetchJournals();
    }
  }

  Future<void> updateJournal({
    required int id,
    required int mingguKe,
    required String kegiatan,
    required int durasiJam,
  }) async {
    emit(JournalLoading());
    try {
      await _dataSource.updateJournal(
        id: id,
        mingguKe: mingguKe,
        kegiatan: kegiatan,
        durasiJam: durasiJam,
      );
      emit(const JournalOperationSuccess('Jurnal harian berhasil diperbarui!'));
      await fetchJournals();
    } catch (e) {
      emit(JournalError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> deleteJournal(int id) async {
    emit(JournalLoading());
    try {
      await _dataSource.deleteJournal(id);
      emit(const JournalOperationSuccess('Jurnal harian berhasil dihapus.'));
      await fetchJournals();
    } catch (e) {
      emit(JournalError(e.toString().replaceAll('Exception: ', '')));
      await fetchJournals();
    }
  }
}
