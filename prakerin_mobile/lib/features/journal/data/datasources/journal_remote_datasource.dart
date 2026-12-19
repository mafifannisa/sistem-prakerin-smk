import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import '../../../../core/network/api_client.dart';
import '../models/journal_model.dart';

class JournalRemoteDataSource {
  final ApiClient _client = ApiClient();

  /// Kompresi foto di sisi klien agar ukuran payload <= ~500 KB sesuai NFR PRD.
  Future<File> _compressPhotoIfNeeded(File file, int index) async {
    try {
      final length = await file.length();
      if (length <= 480 * 1024) {
        return file;
      }
      final dir = Directory.systemTemp;
      final targetPath =
          '${dir.path}${Platform.pathSeparator}compressed_jurnal_${DateTime.now().millisecondsSinceEpoch}_$index.jpg';
      final result = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: 72,
        minWidth: 1080,
        minHeight: 1080,
      );
      if (result != null) {
        return File(result.path);
      }
    } catch (_) {
      // Fallback ke file asli jika platform tidak mendukung native compressor
    }
    return file;
  }

  Future<List<JournalModel>> getJournals({int? mingguKe, String? status}) async {
    try {
      final response = await _client.dio.get(
        '/jurnal',
        queryParameters: {
          if (mingguKe != null) 'minggu_ke': mingguKe,
          if (status != null) 'status': status,
        },
      );

      if (response.data['success'] == true) {
        final rawData = response.data['data'];
        final List<dynamic> list;
        if (rawData is Map<String, dynamic>) {
          list = (rawData['jurnals'] as List<dynamic>?) ?? [];
        } else if (rawData is List<dynamic>) {
          list = rawData;
        } else {
          list = [];
        }
        return list
            .map((j) => JournalModel.fromJson(j as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception(response.data['message'] ?? 'Gagal memuat jurnal');
      }
    } on DioException catch (e) {
      final msg = e.response?.data?['message'] ?? 'Terjadi kesalahan jaringan';
      throw Exception(msg);
    }
  }

  Future<void> createJournal({
    required String tanggal,
    required int mingguKe,
    required String kegiatan,
    required int durasiJam,
    required List<File> photos,
  }) async {
    try {
      final formDataMap = <String, dynamic>{
        'tanggal': tanggal,
        'minggu_ke': mingguKe,
        'kegiatan': kegiatan,
        'durasi_jam': durasiJam,
      };

      for (int i = 0; i < photos.length; i++) {
        final compressed = await _compressPhotoIfNeeded(photos[i], i);
        formDataMap['foto_dokumentasi[$i]'] = await MultipartFile.fromFile(
          compressed.path,
          filename: 'journal_photo_$i.jpg',
        );
      }

      final formData = FormData.fromMap(formDataMap);
      final response = await _client.dio.post('/jurnal', data: formData);

      if (response.data['success'] != true) {
        throw Exception(response.data['message'] ?? 'Gagal menyimpan jurnal');
      }
    } on DioException catch (e) {
      final errors = e.response?.data?['errors'];
      String? firstValidationError;
      if (errors is Map && errors.isNotEmpty) {
        final firstVal = errors.values.first;
        if (firstVal is List && firstVal.isNotEmpty) {
          firstValidationError = firstVal.first.toString();
        }
      }
      final msg = firstValidationError ??
          e.response?.data?['message'] ??
          'Terjadi kesalahan jaringan saat upload jurnal';
      throw Exception(msg);
    }
  }

  Future<void> updateJournal({
    required int id,
    required int mingguKe,
    required String kegiatan,
    required int durasiJam,
  }) async {
    try {
      final response = await _client.dio.put(
        '/jurnal/$id',
        data: {
          'minggu_ke': mingguKe,
          'kegiatan': kegiatan,
          'durasi_jam': durasiJam,
        },
      );

      if (response.data['success'] != true) {
        throw Exception(response.data['message'] ?? 'Gagal memperbarui jurnal');
      }
    } on DioException catch (e) {
      final msg = e.response?.data?['message'] ?? 'Gagal memperbarui jurnal';
      throw Exception(msg);
    }
  }

  Future<void> deleteJournal(int id) async {
    try {
      final response = await _client.dio.delete('/jurnal/$id');
      if (response.data['success'] != true) {
        throw Exception(response.data['message'] ?? 'Gagal menghapus jurnal');
      }
    } on DioException catch (e) {
      final msg = e.response?.data?['message'] ?? 'Gagal menghapus jurnal';
      throw Exception(msg);
    }
  }
}
