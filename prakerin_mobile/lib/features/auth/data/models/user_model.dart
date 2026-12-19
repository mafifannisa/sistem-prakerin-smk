class UserModel {
  final int id;
  final String nisn;
  final String nama;
  final String? kelas;
  final String? jurusan;
  final bool isFaceEnrolled;
  final String? fotoMasterWajah;

  UserModel({
    required this.id,
    required this.nisn,
    required this.nama,
    this.kelas,
    this.jurusan,
    required this.isFaceEnrolled,
    this.fotoMasterWajah,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? 0,
      nisn: json['nisn'] ?? '',
      nama: json['nama'] ?? '',
      kelas: json['kelas'],
      jurusan: json['jurusan'],
      isFaceEnrolled: json['is_face_enrolled'] == true || json['is_face_enrolled'] == 1,
      fotoMasterWajah: json['foto_master_wajah'],
    );
  }
}

class ZoneLocationModel {
  final int id;
  final String namaLokasi;
  final double latitude;
  final double longitude;
  final int radiusMeter;

  ZoneLocationModel({
    required this.id,
    required this.namaLokasi,
    required this.latitude,
    required this.longitude,
    required this.radiusMeter,
  });

  factory ZoneLocationModel.fromJson(Map<String, dynamic> json) {
    return ZoneLocationModel(
      id: json['id'] ?? 0,
      namaLokasi: json['nama_lokasi'] ?? json['nama_zone'] ?? 'Sub-Zona',
      latitude: double.tryParse(json['latitude'].toString()) ?? 0.0,
      longitude: double.tryParse(json['longitude'].toString()) ?? 0.0,
      radiusMeter: int.tryParse((json['radius_meter'] ?? json['radius'] ?? 300).toString()) ?? 300,
    );
  }
}

class PlacementModel {
  final int id;
  final String status;
  final String? tanggalMulai;
  final String? tanggalSelesai;
  final String? namaIndustri;
  final String? alamatIndustri;
  final double? latitude;
  final double? longitude;
  final int radiusToleransiMeter;
  final String jamMasuk;
  final String jamPulang;
  final List<ZoneLocationModel> zones;
  final String? namaPembimbing;
  final String? noWaPembimbing;

  PlacementModel({
    required this.id,
    required this.status,
    this.tanggalMulai,
    this.tanggalSelesai,
    this.namaIndustri,
    this.alamatIndustri,
    this.latitude,
    this.longitude,
    required this.radiusToleransiMeter,
    required this.jamMasuk,
    required this.jamPulang,
    this.zones = const [],
    this.namaPembimbing,
    this.noWaPembimbing,
  });

  int? get sisaHariMagang {
    if (tanggalSelesai == null) return null;
    final end = DateTime.tryParse(tanggalSelesai!);
    if (end == null) return null;
    final diff = end.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  factory PlacementModel.fromJson(Map<String, dynamic> json) {
    final industri = json['industri'] as Map<String, dynamic>?;
    final pembimbing = json['guru_pembimbing'] as Map<String, dynamic>?;
    final rawZones = (industri?['zones'] ?? industri?['locations']) as List<dynamic>?;

    return PlacementModel(
      id: json['id'] ?? 0,
      status: json['status'] ?? 'pending',
      tanggalMulai: json['tanggal_mulai']?.toString(),
      tanggalSelesai: json['tanggal_selesai']?.toString(),
      namaIndustri: industri?['nama_industri'],
      alamatIndustri: industri?['alamat'] ?? industri?['alamat_lengkap'],
      latitude: industri?['latitude'] != null ? double.tryParse(industri!['latitude'].toString()) : null,
      longitude: industri?['longitude'] != null ? double.tryParse(industri!['longitude'].toString()) : null,
      radiusToleransiMeter: int.tryParse((industri?['radius_toleransi_meter'] ?? 300).toString()) ?? 300,
      jamMasuk: industri?['jam_masuk'] ?? '08:00:00',
      jamPulang: industri?['jam_pulang'] ?? '16:00:00',
      zones: rawZones
              ?.map((z) => ZoneLocationModel.fromJson(z as Map<String, dynamic>))
              .toList() ??
          [],
      namaPembimbing: pembimbing?['nama'] ?? pembimbing?['nama_lengkap'],
      noWaPembimbing: pembimbing?['no_wa'],
    );
  }
}
