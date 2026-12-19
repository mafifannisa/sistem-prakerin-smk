import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/config/app_theme.dart';
import '../../../attendance/data/datasources/attendance_remote_datasource.dart';
import '../../../attendance/data/models/attendance_model.dart';
import '../../../attendance/presentation/pages/attendance_recap_page.dart';
import '../../../attendance/presentation/pages/izin_sakit_page.dart';
import '../../../attendance/presentation/pages/live_radar_attendance_page.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../journal/presentation/pages/journal_list_page.dart';

class DashboardPage extends StatefulWidget {
  final UserModel user;
  final PlacementModel? placement;

  const DashboardPage({
    super.key,
    required this.user,
    this.placement,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final AttendanceRemoteDataSource _attendanceDataSource = AttendanceRemoteDataSource();
  int _currentIndex = 0;
  TodayAttendanceStatus? _todayStatus;
  bool _loadingToday = true;

  @override
  void initState() {
    super.initState();
    _refreshTodayStatus();
  }

  Future<void> _refreshTodayStatus() async {
    setState(() => _loadingToday = true);
    try {
      final res = await _attendanceDataSource.getTodayStatus();
      if (mounted) {
        setState(() {
          _todayStatus = res;
          _loadingToday = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingToday = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomeView(),
          const AttendanceRecapPage(),
          const JournalListPage(),
          _buildProfileView(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: AppTheme.emerald,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_rounded),
            label: 'Riwayat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.edit_note_rounded),
            label: 'Jurnal',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeView() {
    final now = DateTime.now();
    final dateStr = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(now);
    final placement = widget.placement;
    final today = _todayStatus;
    final canCheckIn = today == null || today.canCheckIn;
    final canCheckOut = today != null && today.canCheckOut;

    return SafeArea(
      child: RefreshIndicator(
        color: AppTheme.emerald,
        onRefresh: _refreshTodayStatus,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Profile Greeting
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppTheme.emerald.withValues(alpha: 0.15),
                    child: Text(
                      widget.user.nama.isNotEmpty ? widget.user.nama[0] : 'S',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.emerald, fontSize: 18),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Halo, ${widget.user.nama}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryNavy,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${widget.user.kelas ?? 'Kelas -'} • NISN: ${widget.user.nisn}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Date & Live Status Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryNavy, AppTheme.secondaryNavy],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryNavy.withValues(alpha: 0.2),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          dateStr,
                          style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                        if (!_loadingToday && today != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: today.sudahAbsen
                                  ? AppTheme.emerald.withValues(alpha: 0.25)
                                  : Colors.amber.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              today.sudahAbsen
                                  ? (today.status ?? 'HADIR').toUpperCase()
                                  : 'BELUM PRESENSI',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Status Kehadiran Hari Ini',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    if (today != null && today.sudahAbsen) ...[
                      const SizedBox(height: 6),
                      Text(
                        today.status == 'hadir'
                            ? 'Masuk: ${today.jamMasuk ?? '-'} WIB  •  Pulang: ${today.jamPulang ?? 'Belum'}'
                            : 'Keterangan: ${today.keterangan ?? today.status}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Check-In / Check-Out Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: canCheckIn
                                ? () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => LiveRadarAttendancePage(
                                          placement: widget.placement,
                                          isCheckOut: false,
                                        ),
                                      ),
                                    );
                                    _refreshTodayStatus();
                                  }
                                : null,
                            icon: const Icon(Icons.login_rounded, size: 18),
                            label: Text(today?.sudahAbsen == true ? 'SUDAH MASUK' : 'MASUK'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.emerald,
                              disabledBackgroundColor: Colors.white24,
                              disabledForegroundColor: Colors.white60,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: canCheckOut
                                ? () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => LiveRadarAttendancePage(
                                          placement: widget.placement,
                                          isCheckOut: true,
                                        ),
                                      ),
                                    );
                                    _refreshTodayStatus();
                                  }
                                : null,
                            icon: const Icon(Icons.logout_rounded, size: 18),
                            label: Text(
                              (today?.jamPulang != null && today!.jamPulang!.isNotEmpty)
                                  ? 'SELESAI'
                                  : 'PULANG',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              disabledForegroundColor: Colors.white38,
                              side: const BorderSide(color: Colors.white30),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (canCheckIn) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: () async {
                            final submitted = await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const IzinSakitPage()),
                            );
                            if (submitted == true) {
                              _refreshTodayStatus();
                            }
                          },
                          icon: const Icon(Icons.medical_services_outlined, size: 16, color: Colors.white70),
                          label: const Text(
                            'Berhalangan hadir? Ajukan Izin / Sakit',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Active Placement Company Card
              const Text(
                'Lokasi & Status Tempat Magang',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryNavy),
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.indigo.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.business_rounded, color: AppTheme.indigo),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                placement?.namaIndustri ?? 'Belum Ditempatkan',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.primaryNavy),
                              ),
                              Text(
                                placement?.alamatIndustri ?? 'Menunggu konfirmasi industri',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildInfoItem(
                          'Radius Geofence',
                          '${placement?.radiusToleransiMeter ?? 300}m${(placement?.zones.isNotEmpty ?? false) ? ' (+${placement!.zones.length} Zona)' : ''}',
                        ),
                        _buildInfoItem(
                          'Jam Kerja',
                          '${placement?.jamMasuk != null ? placement!.jamMasuk.substring(0, 5) : '08:00'} - ${placement?.jamPulang != null ? placement!.jamPulang.substring(0, 5) : '16:00'}',
                        ),
                        _buildInfoItem(
                          'Sisa Magang',
                          placement?.sisaHariMagang != null ? '${placement!.sisaHariMagang} Hari' : '-',
                        ),
                      ],
                    ),
                    if (placement?.namaPembimbing != null) ...[
                      const Divider(height: 24),
                      Row(
                        children: [
                          const Icon(Icons.supervisor_account_rounded, size: 18, color: AppTheme.emerald),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Pembimbing: ${placement!.namaPembimbing} (${placement.noWaPembimbing ?? '-'})',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.primaryNavy),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryNavy)),
      ],
    );
  }

  Widget _buildProfileView() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Center(
              child: CircleAvatar(
                radius: 40,
                backgroundColor: AppTheme.emerald.withValues(alpha: 0.15),
                child: const Icon(Icons.person, size: 48, color: AppTheme.emerald),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.user.nama,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryNavy),
            ),
            Text(
              'NISN: ${widget.user.nisn}',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 32),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.school_outlined, color: AppTheme.primaryNavy),
                    title: const Text('Kelas & Jurusan'),
                    subtitle: Text('${widget.user.kelas ?? '-'} / ${widget.user.jurusan ?? '-'}'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.support_agent_rounded, color: AppTheme.primaryNavy),
                    title: const Text('Guru Pembimbing'),
                    subtitle: Text(
                      '${widget.placement?.namaPembimbing ?? 'Belum ditentukan'}${widget.placement?.noWaPembimbing != null ? ' • WA: ${widget.placement!.noWaPembimbing}' : ''}',
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.verified_user_outlined, color: AppTheme.emerald),
                    title: const Text('Biometrik Wajah'),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('Terdaftar', style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  await context.read<AuthCubit>().logout();
                  if (mounted) {
                    navigator.pushReplacement(
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                    );
                  }
                },
                icon: const Icon(Icons.logout, color: AppTheme.crimson),
                label: const Text('KELUAR DARI APLIKASI', style: TextStyle(color: AppTheme.crimson, fontWeight: FontWeight.bold)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.crimson),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
