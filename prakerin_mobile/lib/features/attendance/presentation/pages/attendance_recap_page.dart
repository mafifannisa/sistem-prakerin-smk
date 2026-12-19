import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/config/app_theme.dart';
import '../../data/datasources/attendance_remote_datasource.dart';
import '../../data/models/attendance_model.dart';

class AttendanceRecapPage extends StatefulWidget {
  const AttendanceRecapPage({super.key});

  @override
  State<AttendanceRecapPage> createState() => _AttendanceRecapPageState();
}

class _AttendanceRecapPageState extends State<AttendanceRecapPage> {
  final AttendanceRemoteDataSource _dataSource = AttendanceRemoteDataSource();
  late int _selectedMonth;
  late int _selectedYear;
  bool _isLoading = true;
  String? _error;
  MonthlyAttendanceRecap? _recap;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = now.month;
    _selectedYear = now.year;
    _loadRecap();
  }

  Future<void> _loadRecap() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await _dataSource.getMonthlyRecap(
        bulan: _selectedMonth,
        tahun: _selectedYear,
      );
      if (mounted) {
        setState(() {
          _recap = res;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceAll('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  void _changeMonth(int delta) {
    var m = _selectedMonth + delta;
    var y = _selectedYear;
    if (m < 1) {
      m = 12;
      y--;
    } else if (m > 12) {
      m = 1;
      y++;
    }
    setState(() {
      _selectedMonth = m;
      _selectedYear = y;
    });
    _loadRecap();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'hadir':
        return AppTheme.emerald;
      case 'izin':
        return Colors.amber.shade700;
      case 'sakit':
        return Colors.blue.shade600;
      case 'alpha':
        return AppTheme.crimson;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthName = DateFormat('MMMM yyyy', 'id_ID')
        .format(DateTime(_selectedYear, _selectedMonth));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rekap & Kalender Presensi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadRecap,
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.emerald,
        onRefresh: _loadRecap,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Month Selector
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => _changeMonth(-1),
                  ),
                  Text(
                    monthName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryNavy,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () => _changeMonth(1),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator(color: AppTheme.emerald)),
              )
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(_error!, style: const TextStyle(color: AppTheme.crimson)),
              )
            else if (_recap != null) ...[
              // Summary Stat Cards
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryNavy, AppTheme.secondaryNavy],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildSummaryMetric('Kehadiran', _recap!.persentaseKehadiran, Colors.white),
                    _buildSummaryMetric('Hadir', '${_recap!.hadir}', Colors.greenAccent),
                    _buildSummaryMetric('Izin', '${_recap!.izin}', Colors.amberAccent),
                    _buildSummaryMetric('Sakit', '${_recap!.sakit}', Colors.lightBlueAccent),
                    _buildSummaryMetric('Alpha', '${_recap!.alpha}', Colors.redAccent),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Visual Calendar Grid (FR-STAT-01)
              _buildCalendarGrid(_recap!),
              const SizedBox(height: 20),

              const Text(
                'Rincian Presensi Harian',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.primaryNavy),
              ),
              const SizedBox(height: 10),

              if (_recap!.records.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: Text('Belum ada catatan presensi pada periode ini.', style: TextStyle(color: Colors.grey)),
                  ),
                )
              else
                ..._recap!.records.map((r) {
                  final isKoreksi = (r.keterangan ?? '').toLowerCase().contains('koreksi');
                  final color = isKoreksi ? AppTheme.purple : _statusColor(r.status);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 44,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.tanggal,
                                style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryNavy),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                r.status == 'hadir'
                                    ? 'Masuk: ${r.jamMasuk ?? '-'} • Pulang: ${r.jamPulang ?? 'Belum'}'
                                    : (r.keterangan ?? 'Tidak ada keterangan'),
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isKoreksi ? 'KOREKSI' : r.status.toUpperCase(),
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryMetric(String label, String val, Color color) {
    return Column(
      children: [
        Text(val, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
      ],
    );
  }

  Widget _buildCalendarGrid(MonthlyAttendanceRecap recap) {
    final daysInMonth = DateUtils.getDaysInMonth(recap.tahun, recap.bulan);
    final firstWeekday = DateTime(recap.tahun, recap.bulan, 1).weekday; // 1=Mon..7=Sun
    final byDay = <int, AttendanceRecordModel>{};

    for (final rec in recap.records) {
      final dt = DateTime.tryParse(rec.tanggal);
      if (dt != null) {
        byDay[dt.day] = rec;
      }
    }

    final cells = <Widget>[];
    for (int i = 1; i < firstWeekday; i++) {
      cells.add(const SizedBox.shrink());
    }

    for (int day = 1; day <= daysInMonth; day++) {
      final rec = byDay[day];
      Color bg = Colors.grey.shade100;
      Color fg = AppTheme.primaryNavy;

      if (rec != null) {
        final isKoreksi = (rec.keterangan ?? '').toLowerCase().contains('koreksi');
        bg = isKoreksi ? AppTheme.purple : _statusColor(rec.status);
        fg = Colors.white;
      }

      cells.add(
        Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$day',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: fg),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text('Sen', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
              Text('Sel', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
              Text('Rab', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
              Text('Kam', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
              Text('Jum', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
              Text('Sab', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
              Text('Min', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            children: cells,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _legendDot(AppTheme.emerald, 'Hadir'),
              _legendDot(Colors.amber.shade700, 'Izin'),
              _legendDot(Colors.blue.shade600, 'Sakit'),
              _legendDot(AppTheme.crimson, 'Alpha'),
              _legendDot(AppTheme.purple, 'Koreksi'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}
