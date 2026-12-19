<?php

namespace Tests\Feature;

use App\Models\Industri;
use App\Models\Jurusan;
use App\Models\Kelas;
use App\Models\KoreksiAbsensi;
use App\Models\PenempatanMagang;
use App\Models\Sertifikat;
use App\Models\Siswa;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\URL;
use Tests\TestCase;

class SecurityAndWebIntegrityTest extends TestCase
{
    use RefreshDatabase;

    protected User $admin;
    protected User $pembimbing;
    protected Siswa $siswa;
    protected Industri $industri;
    protected PenempatanMagang $penempatan;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('public');

        $jurusan = Jurusan::create(['nama_jurusan' => 'Rekayasa Perangkat Lunak', 'kode_jurusan' => 'RPL']);
        $kelas = Kelas::create(['nama_kelas' => 'XII RPL 1', 'jurusan_id' => $jurusan->id]);

        $this->admin = User::create([
            'username' => 'admin_tu',
            'password' => Hash::make('password123'),
            'nama_lengkap' => 'Admin Tata Usaha',
            'role' => 'admin',
            'is_active' => true,
        ]);

        $this->pembimbing = User::create([
            'username' => 'guru_bimbing',
            'password' => Hash::make('password123'),
            'nama_lengkap' => 'Drs. Pembimbing',
            'role' => 'guru_pembimbing',
            'is_active' => true,
        ]);

        $this->industri = Industri::create([
            'nama_industri' => 'PT. Semen Nusantara',
            'nib' => '9876543210001',
            'alamat' => 'Jl. Raya Industri No. 1',
            'kota' => 'Tuban',
            'provinsi' => 'Jawa Timur',
            'no_telp' => '0356111222',
            'latitude' => -6.89452000,
            'longitude' => 112.05834000,
            'radius_toleransi_meter' => 300,
            'is_active' => true,
        ]);

        $this->siswa = Siswa::create([
            'nisn' => '0059998887',
            'nama' => 'Ahmad Siswa',
            'email' => 'ahmad@smkn3tuban.sch.id',
            'tempat_lahir' => 'Tuban',
            'tanggal_lahir' => '2008-03-10',
            'no_wa' => '081299998888',
            'alamat' => 'Tuban Kota',
            'jurusan_id' => $jurusan->id,
            'kelas_id' => $kelas->id,
            'password' => Hash::make('password123'),
            'device_id' => 'bound-device-1',
            'device_model' => 'Pixel 8',
            'is_face_enrolled' => true,
            'is_active' => true,
        ]);

        $this->penempatan = PenempatanMagang::create([
            'siswa_id' => $this->siswa->id,
            'industri_id' => $this->industri->id,
            'guru_pembimbing_id' => $this->pembimbing->id,
            'tahun_ajaran' => '2026/2027',
            'semester' => 'Ganjil',
            'status' => 'ongoing',
            'tanggal_mulai' => now()->subDays(10),
            'tanggal_selesai' => now()->addDays(50),
        ]);
    }

    public function test_all_registered_routes_point_to_existing_controller_methods(): void
    {
        foreach (Route::getRoutes() as $route) {
            $action = $route->getActionName();
            if (str_contains($action, '@')) {
                [$class, $method] = explode('@', $action);
                $this->assertTrue(
                    method_exists($class, $method),
                    "Route [{$route->uri()}] points to missing method {$class}@{$method}"
                );
            }
        }
    }

    public function test_siswa_token_cannot_approve_own_koreksi_absensi(): void
    {
        $koreksi = KoreksiAbsensi::create([
            'siswa_id' => $this->siswa->id,
            'penempatan_magang_id' => $this->penempatan->id,
            'tanggal' => now()->toDateString(),
            'jenis_koreksi' => 'masuk',
            'jam_diajukan' => '08:00:00',
            'alasan' => 'Sinyal hilang di area pabrik.',
            'status' => 'pending',
        ]);

        $siswaToken = $this->siswa->createToken('siswa')->plainTextToken;

        $listResponse = $this->withHeader('Authorization', "Bearer {$siswaToken}")
            ->getJson('/api/v1/pembimbing/koreksi');
        $listResponse->assertStatus(403)
            ->assertJsonPath('error_code', 'FORBIDDEN_ROLE');

        $approveResponse = $this->withHeader('Authorization', "Bearer {$siswaToken}")
            ->postJson("/api/v1/pembimbing/koreksi/{$koreksi->id}/action", [
                'action' => 'approve',
            ]);
        $approveResponse->assertStatus(403)
            ->assertJsonPath('error_code', 'FORBIDDEN_ROLE');

        $this->assertDatabaseHas('koreksi_absensis', [
            'id' => $koreksi->id,
            'status' => 'pending',
        ]);
    }

    public function test_staff_can_login_and_auth_me_matches_placement_schema(): void
    {
        $staffLogin = $this->postJson('/api/v1/auth/staff-login', [
            'username' => 'guru_bimbing',
            'password' => 'password123',
        ]);
        $staffLogin->assertStatus(200)
            ->assertJsonPath('data.staff.role', 'guru_pembimbing');

        $siswaToken = $this->siswa->createToken('siswa')->plainTextToken;
        $meResponse = $this->withHeader('Authorization', "Bearer {$siswaToken}")
            ->getJson('/api/v1/auth/me');

        $meResponse->assertStatus(200)
            ->assertJsonPath('data.penempatan.industri.nama_industri', 'PT. Semen Nusantara')
            ->assertJsonPath('data.penempatan.guru_pembimbing.nama', 'Drs. Pembimbing');
    }

    public function test_check_in_blocked_when_gps_accuracy_is_too_low(): void
    {
        $token = $this->siswa->createToken('siswa')->plainTextToken;
        $selfie = UploadedFile::fake()->image('selfie.jpg');

        $response = $this->withHeader('Authorization', "Bearer {$token}")
            ->postJson('/api/v1/absensi/check-in', [
                'latitude' => -6.894520,
                'longitude' => 112.058340,
                'accuracy' => 120.5,
                'foto_selfie' => $selfie,
            ]);

        $response->assertStatus(422)
            ->assertJsonPath('error_code', 'LOW_GPS_ACCURACY');
    }

    public function test_admin_can_reset_device_binding_and_manage_multi_zone_locations(): void
    {
        // 1. Admin reset device binding siswa
        $this->actingAs($this->admin)
            ->post(route('admin.data-siswa.reset-device', $this->siswa->id), [
                'reset_face' => '1',
            ])
            ->assertRedirect();

        $this->siswa->refresh();
        $this->assertNull($this->siswa->device_id);
        $this->assertFalse($this->siswa->is_face_enrolled);

        // 2. Admin adds a sub-zone 2km away (Plant II)
        $this->actingAs($this->admin)
            ->post(route('admin.data-industri.locations.store', $this->industri->id), [
                'nama_lokasi' => 'Plant II Gudang Timur',
                'latitude' => -6.910000,
                'longitude' => 112.075000,
                'radius_meter' => 350,
            ])
            ->assertRedirect();

        $this->assertDatabaseHas('industri_locations', [
            'industri_id' => $this->industri->id,
            'nama_lokasi' => 'Plant II Gudang Timur',
        ]);

        // 3. Siswa checks location inside Plant II sub-zone -> allowed!
        \Illuminate\Support\Facades\Auth::forgetGuards();
        $token = $this->siswa->createToken('new-device')->plainTextToken;
        $checkZone = $this->withHeader('Authorization', "Bearer {$token}")
            ->postJson('/api/v1/absensi/check-location', [
                'latitude' => -6.910100,
                'longitude' => 112.075100,
                'accuracy' => 12.0,
            ]);

        $checkZone->assertStatus(200)
            ->assertJsonPath('data.is_within_radius', true)
            ->assertJsonPath('data.zone_name', 'Plant II Gudang Timur');
    }

    public function test_certificate_download_requires_eligibility_and_valid_signature(): void
    {
        // Unsigned public download blocked with 403
        $this->get("/sertifikat/view/{$this->penempatan->id}")
            ->assertStatus(403);

        // Signed URL still blocked while certificate not issued & placement ongoing
        $signedUrl = URL::temporarySignedRoute(
            'sertifikat.public-download',
            now()->addHour(),
            ['id' => $this->penempatan->id]
        );
        $this->get($signedUrl)->assertStatus(403);

        // Student web download blocked while ongoing without issued certificate
        $this->withSession(['siswa_id' => $this->siswa->id])
            ->get(route('siswa.download.sertifikat.pdf'))
            ->assertRedirect();

        // Once certificate is officially issued, signed URL succeeds
        $nilai = \App\Models\Nilai::create([
            'penempatan_magang_id' => $this->penempatan->id,
            'nilai_sikap' => 85,
            'nilai_keterampilan' => 88,
            'nilai_pengetahuan' => 86,
            'nilai_akhir' => 86.3,
            'predikat' => 'A',
        ]);
        Sertifikat::create([
            'penempatan_magang_id' => $this->penempatan->id,
            'nilai_id' => $nilai->id,
            'nomor_sertifikat' => 'SERT/2026/0001',
            'file_path' => 'sertifikat/dummy.pdf',
            'tanggal_terbit' => now(),
            'status' => 'issued',
            'generated_by' => $this->admin->id,
        ]);

        $this->get($signedUrl)->assertStatus(200);
    }

    public function test_web_journal_submission_defaults_to_pending_status(): void
    {
        $foto = UploadedFile::fake()->image('kegiatan.jpg');

        $this->withSession(['siswa_id' => $this->siswa->id])
            ->post(route('siswa.laporan.jurnal'), [
                'tanggal' => now()->toDateString(),
                'minggu_ke' => 2,
                'kegiatan' => 'Melakukan kalibrasi peralatan laboratorium kimia industri.',
                'durasi_jam' => 8,
                'bukti_foto' => $foto,
            ])
            ->assertRedirect();

        $this->assertDatabaseHas('jurnal_harians', [
            'siswa_id' => $this->siswa->id,
            'status' => 'pending',
        ]);
    }

    public function test_admin_can_assign_kepala_jurusan_from_guru_list(): void
    {
        $guru = \App\Models\Guru::create([
            'user_id' => $this->pembimbing->id,
            'nip' => '198501012010011009',
            'nama' => 'Drs. Pembimbing',
            'jabatan' => 'guru_pembimbing',
            'is_active' => true,
        ]);

        $jurusan = Jurusan::first();

        $this->actingAs($this->admin)
            ->put(route('admin.data-jurusan.update', $jurusan->id), [
                'kode_jurusan' => $jurusan->kode_jurusan,
                'nama_jurusan' => $jurusan->nama_jurusan,
                'kepala_jurusan_guru_id' => $guru->id,
                'deskripsi' => 'Jurusan RPL Terpadu',
                'is_active' => '1',
            ])
            ->assertRedirect();

        $this->assertDatabaseHas('jurusans', [
            'id' => $jurusan->id,
            'kepala_jurusan' => 'Drs. Pembimbing',
        ]);

        $this->assertDatabaseHas('gurus', [
            'id' => $guru->id,
            'jurusan_id' => $jurusan->id,
            'jabatan' => 'kepala_jurusan',
        ]);

        $this->assertDatabaseHas('users', [
            'id' => $this->pembimbing->id,
            'role' => 'kepala_jurusan',
        ]);
    }
}
