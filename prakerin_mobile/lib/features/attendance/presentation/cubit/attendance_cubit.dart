import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/location_service.dart';
import '../../data/datasources/attendance_remote_datasource.dart';
import '../../data/models/attendance_model.dart';
import 'attendance_state.dart';

class AttendanceCubit extends Cubit<AttendanceState> {
  final AttendanceRemoteDataSource _dataSource = AttendanceRemoteDataSource();
  final LocationService _locationService = LocationService();

  AttendanceCubit() : super(AttendanceInitial());

  Future<TodayAttendanceStatus?> fetchTodayStatus() async {
    try {
      final today = await _dataSource.getTodayStatus();
      emit(TodayStatusLoaded(today));
      return today;
    } catch (_) {
      return null;
    }
  }

  Future<MonthlyAttendanceRecap?> fetchMonthlyRecap({
    required int bulan,
    required int tahun,
  }) async {
    emit(AttendanceLoading());
    try {
      final recap = await _dataSource.getMonthlyRecap(bulan: bulan, tahun: tahun);
      emit(MonthlyRecapLoaded(recap));
      return recap;
    } catch (e) {
      emit(AttendanceFailure(e.toString().replaceAll('Exception: ', '')));
      return null;
    }
  }

  Future<void> checkCurrentLocation() async {
    emit(AttendanceLoading());
    try {
      final position = await _locationService.getCurrentPosition();
      if (position == null) {
        emit(const AttendanceFailure('Gagal mendapatkan lokasi GPS. Pastikan izin lokasi aktif.'));
        return;
      }

      if (position.isMocked) {
        emit(const AttendanceFailure('Terdeteksi Fake GPS / Mock Location aktif pada perangkat Anda!'));
        return;
      }

      final result = await _dataSource.checkLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
      );

      emit(GeofenceChecked(userPosition: position, geofenceResult: result));
    } catch (e) {
      emit(AttendanceFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> submitCheckIn({
    required File selfiePhoto,
    double? livenessScore,
  }) async {
    emit(AttendanceLoading());
    try {
      final position = await _locationService.getCurrentPosition();
      if (position == null) {
        emit(const AttendanceFailure('Gagal membaca koordinat GPS saat presensi.'));
        return;
      }

      await _dataSource.submitCheckIn(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        selfiePhoto: selfiePhoto,
        isMockLocation: position.isMocked,
        livenessScore: livenessScore,
      );

      emit(const AttendanceSuccess('Presensi Masuk Berhasil Dicatat!'));
    } catch (e) {
      emit(AttendanceFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> submitCheckOut({
    required File selfiePhoto,
  }) async {
    emit(AttendanceLoading());
    try {
      final position = await _locationService.getCurrentPosition();
      if (position == null) {
        emit(const AttendanceFailure('Gagal membaca koordinat GPS saat presensi pulang.'));
        return;
      }

      await _dataSource.submitCheckOut(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        selfiePhoto: selfiePhoto,
        isMockLocation: position.isMocked,
      );

      emit(const AttendanceSuccess('Presensi Pulang Berhasil Dicatat!'));
    } catch (e) {
      emit(AttendanceFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> submitIzinSakit({
    required String status,
    required String keterangan,
    File? suratKeterangan,
  }) async {
    emit(AttendanceLoading());
    try {
      await _dataSource.submitIzinSakit(
        status: status,
        keterangan: keterangan,
        suratKeterangan: suratKeterangan,
      );
      emit(AttendanceSuccess('Pengajuan ${status.toUpperCase()} berhasil dikirim!'));
    } catch (e) {
      emit(AttendanceFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> submitEmergencyKoreksi({
    required String tanggal,
    required String jenisKoreksi,
    required String jamDiajukan,
    required String alasan,
    File? buktiLampiran,
  }) async {
    emit(AttendanceLoading());
    try {
      await _dataSource.submitEmergencyKoreksi(
        tanggal: tanggal,
        jenisKoreksi: jenisKoreksi,
        jamDiajukan: jamDiajukan,
        alasan: alasan,
        buktiLampiran: buktiLampiran,
      );
      emit(const AttendanceSuccess('Tiket koreksi presensi darurat berhasil dikirim ke Guru Pembimbing!'));
    } catch (e) {
      emit(AttendanceFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }
}
