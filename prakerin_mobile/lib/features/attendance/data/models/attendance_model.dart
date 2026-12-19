class GeofenceCheckResult {
  final bool isWithinRadius;
  final double nearestDistanceMeters;
  final String zoneName;
  final int allowedRadius;
  final double? gpsAccuracyMeters;
  final bool canCheckIn;
  final bool canCheckOut;
  final String message;

  GeofenceCheckResult({
    required this.isWithinRadius,
    required this.nearestDistanceMeters,
    required this.zoneName,
    required this.allowedRadius,
    this.gpsAccuracyMeters,
    required this.canCheckIn,
    required this.canCheckOut,
    required this.message,
  });

  factory GeofenceCheckResult.fromJson(Map<String, dynamic> json) {
    return GeofenceCheckResult(
      isWithinRadius: json['is_within_radius'] == true,
      nearestDistanceMeters: (json['nearest_distance_meters'] as num?)?.toDouble() ?? 0.0,
      zoneName: json['zone_name'] ?? 'Zona Industri',
      allowedRadius: int.tryParse((json['allowed_radius'] ?? 300).toString()) ?? 300,
      gpsAccuracyMeters: (json['gps_accuracy_meters'] as num?)?.toDouble(),
      canCheckIn: json['can_check_in'] == true,
      canCheckOut: json['can_check_out'] == true,
      message: json['message'] ?? '',
    );
  }
}

class TodayAttendanceStatus {
  final String tanggal;
  final String serverTime;
  final bool sudahAbsen;
  final String? status;
  final String? jamMasuk;
  final String? jamPulang;
  final String? keterangan;
  final String? fotoMasukUrl;
  final String? fotoPulangUrl;

  TodayAttendanceStatus({
    required this.tanggal,
    required this.serverTime,
    required this.sudahAbsen,
    this.status,
    this.jamMasuk,
    this.jamPulang,
    this.keterangan,
    this.fotoMasukUrl,
    this.fotoPulangUrl,
  });

  bool get canCheckIn => !sudahAbsen;
  bool get canCheckOut => sudahAbsen && status == 'hadir' && (jamPulang == null || jamPulang!.isEmpty);

  factory TodayAttendanceStatus.fromJson(Map<String, dynamic> json) {
    final absensi = json['absensi'] as Map<String, dynamic>?;

    return TodayAttendanceStatus(
      tanggal: json['tanggal'] ?? '',
      serverTime: json['server_time'] ?? '',
      sudahAbsen: json['sudah_absen'] == true,
      status: absensi?['status'],
      jamMasuk: absensi?['jam_masuk'],
      jamPulang: absensi?['jam_pulang'],
      keterangan: absensi?['keterangan'],
      fotoMasukUrl: absensi?['foto_masuk_url'],
      fotoPulangUrl: absensi?['foto_pulang_url'],
    );
  }
}

class AttendanceRecordModel {
  final int id;
  final String tanggal;
  final String status;
  final String? jamMasuk;
  final String? jamPulang;
  final double? jarakMeter;
  final String? keterangan;

  AttendanceRecordModel({
    required this.id,
    required this.tanggal,
    required this.status,
    this.jamMasuk,
    this.jamPulang,
    this.jarakMeter,
    this.keterangan,
  });

  factory AttendanceRecordModel.fromJson(Map<String, dynamic> json) {
    return AttendanceRecordModel(
      id: json['id'] ?? 0,
      tanggal: json['tanggal'] ?? '',
      status: json['status'] ?? 'alpha',
      jamMasuk: json['jam_masuk'],
      jamPulang: json['jam_pulang'],
      jarakMeter: (json['jarak_meter'] as num?)?.toDouble(),
      keterangan: json['keterangan'],
    );
  }
}

class MonthlyAttendanceRecap {
  final int bulan;
  final int tahun;
  final int total;
  final int hadir;
  final int izin;
  final int sakit;
  final int alpha;
  final String persentaseKehadiran;
  final List<AttendanceRecordModel> records;

  MonthlyAttendanceRecap({
    required this.bulan,
    required this.tahun,
    required this.total,
    required this.hadir,
    required this.izin,
    required this.sakit,
    required this.alpha,
    required this.persentaseKehadiran,
    required this.records,
  });

  factory MonthlyAttendanceRecap.fromJson(Map<String, dynamic> json) {
    final periode = json['periode'] as Map<String, dynamic>? ?? {};
    final summary = json['summary'] as Map<String, dynamic>? ?? {};
    final rawRecords = json['records'] as List<dynamic>? ?? [];

    return MonthlyAttendanceRecap(
      bulan: periode['bulan'] ?? DateTime.now().month,
      tahun: periode['tahun'] ?? DateTime.now().year,
      total: summary['total'] ?? 0,
      hadir: summary['hadir'] ?? 0,
      izin: summary['izin'] ?? 0,
      sakit: summary['sakit'] ?? 0,
      alpha: summary['alpha'] ?? 0,
      persentaseKehadiran: summary['persentase_kehadiran']?.toString() ?? '0%',
      records: rawRecords
          .map((r) => AttendanceRecordModel.fromJson(r as Map<String, dynamic>))
          .toList(),
    );
  }
}
