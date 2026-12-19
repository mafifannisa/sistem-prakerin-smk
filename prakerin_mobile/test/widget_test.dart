import 'package:flutter_test/flutter_test.dart';
import 'package:prakerin_mobile/core/services/location_service.dart';
import 'package:prakerin_mobile/features/attendance/data/models/attendance_model.dart';
import 'package:prakerin_mobile/features/auth/data/models/user_model.dart';
import 'package:prakerin_mobile/features/journal/data/models/journal_model.dart';

void main() {
  test('Haversine distance calculation test', () {
    final locationService = LocationService();
    final distance = locationService.calculateDistance(
      -6.894520,
      112.058340,
      -6.897120,
      112.064500,
    );

    expect(distance, greaterThan(500));
    expect(distance, lessThan(2000));
  });

  test('PlacementModel parses multi-zone locations and pembimbing', () {
    final placement = PlacementModel.fromJson({
      'id': 10,
      'status': 'ongoing',
      'tanggal_mulai': '2026-08-01',
      'tanggal_selesai': '2027-01-31',
      'industri': {
        'nama_industri': 'PT. Teknologi Nusantara',
        'alamat': 'Tuban',
        'latitude': -6.89452,
        'longitude': 112.05834,
        'radius_toleransi_meter': 300,
        'jam_masuk': '08:00:00',
        'jam_pulang': '16:00:00',
        'zones': [
          {
            'id': 1,
            'nama_lokasi': 'Plant II Bengkel',
            'latitude': -6.8961,
            'longitude': 112.0602,
            'radius_meter': 400,
          }
        ],
      },
      'guru_pembimbing': {
        'nama': 'Drs. Haryanto',
        'no_wa': '0812345678',
      },
    });

    expect(placement.namaIndustri, 'PT. Teknologi Nusantara');
    expect(placement.zones.length, 1);
    expect(placement.zones.first.namaLokasi, 'Plant II Bengkel');
    expect(placement.zones.first.radiusMeter, 400);
    expect(placement.namaPembimbing, 'Drs. Haryanto');
  });

  test('MonthlyAttendanceRecap and TodayAttendanceStatus parse API payloads', () {
    final today = TodayAttendanceStatus.fromJson({
      'tanggal': '2026-12-19',
      'server_time': '08:05:00',
      'sudah_absen': true,
      'absensi': {
        'status': 'hadir',
        'jam_masuk': '07:50:12',
        'jam_pulang': null,
      },
    });

    expect(today.canCheckIn, isFalse);
    expect(today.canCheckOut, isTrue);

    final recap = MonthlyAttendanceRecap.fromJson({
      'periode': {'bulan': 12, 'tahun': 2026},
      'summary': {
        'total': 10,
        'hadir': 8,
        'izin': 1,
        'sakit': 1,
        'alpha': 0,
        'persentase_kehadiran': '80%',
      },
      'records': [
        {
          'id': 1,
          'tanggal': '2026-12-19',
          'status': 'hadir',
          'jam_masuk': '07:50:12',
        }
      ],
    });

    expect(recap.hadir, 8);
    expect(recap.persentaseKehadiran, '80%');
    expect(recap.records.length, 1);
  });

  test('JournalModel parses journal with multi-photos', () {
    final journal = JournalModel.fromJson({
      'id': 99,
      'tanggal': '2026-12-19',
      'minggu_ke': 4,
      'kegiatan': 'Melakukan konfigurasi router MikroTik dan VLAN.',
      'durasi_jam': 8,
      'status': 'pending',
      'fotos': [
        {'id': 1, 'url': 'http://localhost/storage/jurnal/1.jpg'},
      ],
    });

    expect(journal.id, 99);
    expect(journal.durasiJam, 8.0);
    expect(journal.fotos.length, 1);
  });
}
