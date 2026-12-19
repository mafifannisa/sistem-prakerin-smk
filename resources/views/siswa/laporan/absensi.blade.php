@extends('layouts.siswa')

@section('title', 'Absensi Harian')

@section('header_breadcrumb', 'Laporan / Absensi')
@section('header_title', 'ABSENSI HARIAN')

@section('content')
<div class="p-0">
    <!-- Alert Messages -->
    @if(session('success'))
        <div class="mb-6 bg-green-50 border border-green-200 rounded-xl p-4 flex items-center gap-3">
            <svg class="w-6 h-6 text-green-600 flex-shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z"/>
            </svg>
            <span class="text-green-700">{{ session('success') }}</span>
        </div>
    @endif
    
    @if(session('error'))
        <div class="mb-6 bg-red-50 border border-red-200 rounded-xl p-4 flex items-center gap-3">
            <svg class="w-6 h-6 text-red-600 flex-shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 8v4m0 4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z"/>
            </svg>
            <span class="text-red-700">{{ session('error') }}</span>
        </div>
    @endif

    <!-- LOCK MESSAGE: Jika Belum Boleh Absen -->
    @if(!isset($bolehAbsen) || !$bolehAbsen)
        <div class="bg-red-50 border-2 border-red-200 rounded-2xl p-8 mb-8">
            <div class="flex items-start gap-4">
                <div class="w-16 h-16 bg-red-100 rounded-2xl flex items-center justify-center flex-shrink-0">
                    <svg class="w-10 h-10 text-red-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 15v2m-6 4h12a2 2 0 002-2v-6a2 2 0 00-2-2H6a2 2 0 00-2 2v6a2 2 0 002 2zm10-10V7a4 4 0 00-8 0v4h8z"/>
                    </svg>
                </div>
                <div class="flex-1">
                    <h3 class="text-xl font-bold text-red-800 mb-2">🔒 Absensi Terkunci</h3>
                    <p class="text-red-700 mb-4">{{ $pesanLock ?? 'Anda belum dapat mengakses absensi.' }}</p>
                    
                    @if(!$penempatan)
                        <div class="bg-white rounded-xl p-4 border border-red-200">
                            <p class="text-sm text-red-600 font-semibold mb-2">📌 Yang Perlu Dilakukan:</p>
                            <ol class="text-sm text-red-700 space-y-1 list-decimal list-inside">
                                <li>Buka menu <strong>Cek Status Magang</strong></li>
                                <li>Pilih mitra magang yang diinginkan</li>
                                <li>Ajukan pengajuan tempat magang</li>
                                <li>Tunggu approval dari TU dan Pimpinan</li>
                                <li>Setelah disetujui, absensi akan terbuka otomatis</li>
                            </ol>
                            <a href="{{ route('siswa.cek-status') }}" 
                               class="inline-block mt-4 px-6 py-3 bg-red-600 hover:bg-red-700 text-white font-semibold rounded-xl transition">
                                📍 Buka Cek Status Magang
                            </a>
                        </div>
                    @elseif($penempatan->status === 'pending')
                        <div class="bg-white rounded-xl p-4 border border-yellow-200">
                            <p class="text-sm text-yellow-700 font-semibold mb-2">⏳ Status Pengajuan:</p>
                            <div class="flex items-center gap-3 mb-3">
                                <span class="px-4 py-2 bg-yellow-100 text-yellow-700 text-sm font-bold rounded-full">
                                    {{ ucfirst($penempatan->status) }}
                                </span>
                                <span class="text-sm text-yellow-600">
                                    {{ $penempatan->industri->nama_industri ?? '-' }}
                                </span>
                            </div>
                            <p class="text-sm text-yellow-700">
                                Pengajuan Anda sedang diverifikasi. Absensi akan terbuka setelah mendapat approval.
                            </p>
                        </div>
                    @elseif($penempatan->status === 'rejected')
                        <div class="bg-white rounded-xl p-4 border border-red-200">
                            <p class="text-sm text-red-700 font-semibold mb-2">❌ Pengajuan Ditolak</p>
                            <p class="text-sm text-red-600 mb-3">
                                {{ $penempatan->catatan_industri ?? 'Silakan hubungi TU untuk informasi lebih lanjut.' }}
                            </p>
                            <a href="{{ route('siswa.cek-status') }}" 
                               class="inline-block px-6 py-3 bg-red-600 hover:bg-red-700 text-white font-semibold rounded-xl transition">
                                🔄 Ajukan Ulang
                            </a>
                        </div>
                    @endif
                </div>
            </div>
        </div>
    @else
        <!-- FORM ABSENSI NORMAL (Jika Sudah Boleh Absen) -->
        <!-- Info Card -->
        <div class="bg-blue-50 border border-blue-200 rounded-2xl p-6 mb-8">
            <div class="flex items-start gap-4">
                <div class="w-12 h-12 bg-blue-100 rounded-xl flex items-center justify-center flex-shrink-0">
                    <svg class="w-6 h-6 text-blue-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M13 16h-1v-4h-1m1-4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z"/>
                    </svg>
                </div>
                <div>
                    <h3 class="font-bold text-gray-800 mb-2">Informasi Absensi</h3>
                    <ul class="text-sm text-gray-600 space-y-1">
                        <li>• Isi absensi setiap hari saat berada di lokasi tempat magang (GPS browser wajib diizinkan untuk status Hadir)</li>
                        <li>• Waktu masuk & pulang dicatat otomatis berdasarkan waktu server (anti-manipulasi jam)</li>
                        <li>• Upload foto selfie / surat keterangan sebagai bukti</li>
                        <li>• ⚠️ <strong class="text-red-600">Jika tidak mengisi absensi pada hari kerja, otomatis tercatat Alpha</strong></li>
                    </ul>
                </div>
            </div>
        </div>

        <!-- Centered Layout -->
        <div class="max-w-2xl mx-auto mb-8">
            <!-- Form Absensi -->
            <div class="bg-white rounded-2xl shadow-sm border border-gray-100 p-6">
                <h2 class="text-xl font-bold text-gray-800 mb-6">📝 Isi Absensi Hari Ini</h2>
                
                @if($sudahAbsenHariIni)
                    <div class="text-center py-8">
                        <div class="w-20 h-20 bg-green-100 rounded-full flex items-center justify-center mx-auto mb-4">
                            <svg class="w-10 h-10 text-green-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z"/>
                            </svg>
                        </div>
                        <h3 class="font-bold text-gray-800 mb-2">Presensi Hari Ini Selesai</h3>
                        <p class="text-sm text-gray-500">
                            Status: <strong class="uppercase">{{ $absensiHariIni->status ?? '-' }}</strong>
                            @if(!empty($absensiHariIni?->jam_masuk))
                                • Masuk: <strong>{{ $absensiHariIni->jam_masuk }}</strong>
                            @endif
                            @if(!empty($absensiHariIni?->jam_pulang))
                                • Pulang: <strong>{{ $absensiHariIni->jam_pulang }}</strong>
                            @endif
                        </p>
                    </div>
                @elseif(!empty($menungguAbsenPulang))
                    <div class="mb-6 bg-emerald-50 border border-emerald-200 rounded-xl p-4 text-sm text-emerald-800">
                        ✅ Anda sudah presensi masuk hari ini pada pukul <strong>{{ $absensiHariIni->jam_masuk }} WIB</strong>. Silakan tekan tombol di bawah saat jam pulang magang.
                    </div>
                    <form action="{{ route('siswa.laporan.absensi') }}" method="POST" enctype="multipart/form-data" class="space-y-4">
                        @csrf
                        <input type="hidden" name="latitude" id="gps_lat">
                        <input type="hidden" name="longitude" id="gps_lng">
                        <input type="hidden" name="accuracy" id="gps_acc">

                        <div id="gpsStatusBanner" class="text-xs px-4 py-2.5 rounded-xl bg-gray-100 text-gray-600 font-medium">
                            📡 Mendeteksi titik koordinat GPS perangkat...
                        </div>

                        <div>
                            <label class="block text-sm font-semibold text-gray-700 mb-2">
                                Foto Bukti Pulang (Opsional)
                            </label>
                            <input type="file" name="bukti_foto" accept="image/*"
                                   class="w-full px-4 py-2.5 border border-gray-300 rounded-xl text-sm">
                        </div>

                        <button type="submit"
                                class="w-full bg-emerald-600 hover:bg-emerald-700 text-white font-semibold py-3 px-4 rounded-xl transition duration-200">
                            🏁 Catat Presensi Pulang Sekarang (Waktu Server)
                        </button>
                    </form>
                @else
                    <form action="{{ route('siswa.laporan.absensi') }}" method="POST" enctype="multipart/form-data" class="space-y-4">
                        @csrf
                        <input type="hidden" name="latitude" id="gps_lat">
                        <input type="hidden" name="longitude" id="gps_lng">
                        <input type="hidden" name="accuracy" id="gps_acc">

                        <div id="gpsStatusBanner" class="text-xs px-4 py-2.5 rounded-xl bg-gray-100 text-gray-600 font-medium">
                            📡 Mendeteksi titik koordinat GPS perangkat...
                        </div>
                        
                        <!-- Tanggal (Read-Only) -->
                        <div>
                            <label class="block text-sm font-semibold text-gray-700 mb-2">
                                Tanggal & Jam Server
                            </label>
                            <div class="relative">
                                <input type="text" readonly
                                       value="{{ now()->format('Y-m-d') }} (Jam dicatat otomatis dari server)"
                                       class="w-full px-4 py-3 bg-gray-100 border border-gray-300 rounded-xl text-gray-500 cursor-not-allowed">
                            </div>
                        </div>
                        
                        <!-- Status Kehadiran -->
                        <div>
                            <label class="block text-sm font-semibold text-gray-700 mb-2">
                                Status Kehadiran *
                            </label>
                            <select name="status" required 
                                    class="w-full px-4 py-3 border border-gray-300 rounded-xl focus:outline-none focus:ring-2 focus:ring-blue-500">
                                <option value="">-- Pilih Status --</option>
                                <option value="hadir">✅ Hadir (Validasi GPS Lokasi Magang)</option>
                                <option value="izin">📋 Izin</option>
                                <option value="sakit">🤒 Sakit</option>
                            </select>
                        </div>
                        
                        <!-- Keterangan -->
                        <div>
                            <label class="block text-sm font-semibold text-gray-700 mb-2">
                                Keterangan (Opsional / Wajib diisi untuk Izin & Sakit)
                            </label>
                            <textarea name="keterangan" rows="3" 
                                      placeholder="Contoh: Kegiatan hari ini, atau alasan izin/sakit..."
                                      class="w-full px-4 py-3 border border-gray-300 rounded-xl focus:outline-none focus:ring-2 focus:ring-blue-500"></textarea>
                        </div>
                        
                        <!-- Foto Bukti -->
                        <div>
                            <label class="block text-sm font-semibold text-gray-700 mb-2">
                                Foto Selfie / Surat Keterangan *
                            </label>
                            <div class="border-2 border-dashed border-gray-300 rounded-xl p-6 text-center hover:border-blue-500 transition">
                                <input type="file" name="bukti_foto" accept="image/*" required 
                                       id="fotoPreview" 
                                       class="hidden" 
                                       onchange="previewImage(this)">
                                <label for="fotoPreview" class="cursor-pointer">
                                    <svg class="w-12 h-12 mx-auto mb-3 text-gray-400" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 16l4.586-4.586a2 2 0 012.828 0L16 16m-2-2l1.586-1.586a2 2 0 012.828 0L20 14m-6-6h.01M6 20h12a2 2 0 002-2V6a2 2 0 00-2-2H6a2 2 0 00-2 2v12a2 2 0 002 2z"/>
                                    </svg>
                                    <p class="text-sm text-gray-600 mb-1">Klik untuk upload foto</p>
                                    <p class="text-xs text-gray-400">Max 2MB (JPG, PNG)</p>
                                </label>
                                <img id="preview" class="hidden mt-4 max-h-48 mx-auto rounded-lg shadow-md">
                            </div>
                        </div>
                        
                        <!-- Submit Button -->
                        <button type="submit" 
                                class="w-full bg-blue-500 hover:bg-blue-600 text-white font-semibold py-3 px-4 rounded-xl transition duration-200">
                            📤 Kirim Presensi Masuk
                        </button>
                        
                        <p class="text-xs text-gray-500 text-center">
                            Pastikan data yang diisi sudah benar
                        </p>
                    </form>
                @endif
            </div>
        </div>
    @endif
</div>

<!-- Script Preview Image -->
<script>
function previewImage(input) {
    const preview = document.getElementById('preview');
    const file = input.files[0];
    
    if (file) {
        if (file.size > 2 * 1024 * 1024) {
            alert('Ukuran foto maksimal 2MB!');
            input.value = '';
            return;
        }
        
        const reader = new FileReader();
        reader.onload = function(e) {
            preview.src = e.target.result;
            preview.classList.remove('hidden');
        }
        reader.readAsDataURL(file);
    } else {
        preview.src = '';
        preview.classList.add('hidden');
    }
}

document.addEventListener('DOMContentLoaded', function () {
    const latInput = document.getElementById('gps_lat');
    const lngInput = document.getElementById('gps_lng');
    const accInput = document.getElementById('gps_acc');
    const banner = document.getElementById('gpsStatusBanner');
    if (!latInput || !banner) return;

    if (!navigator.geolocation) {
        banner.textContent = '⚠️ Browser Anda tidak mendukung GPS Geolocation. Gunakan Aplikasi Mobile Prakerin.';
        banner.className = 'text-xs px-4 py-2.5 rounded-xl bg-red-50 text-red-700 font-medium';
        return;
    }

    navigator.geolocation.getCurrentPosition(
        function (pos) {
            latInput.value = pos.coords.latitude;
            lngInput.value = pos.coords.longitude;
            accInput.value = pos.coords.accuracy;
            banner.textContent = `✅ Lokasi GPS aktif (${pos.coords.latitude.toFixed(5)}, ${pos.coords.longitude.toFixed(5)} • Akurasi ±${Math.round(pos.coords.accuracy)}m)`;
            banner.className = 'text-xs px-4 py-2.5 rounded-xl bg-emerald-50 text-emerald-700 font-medium';
        },
        function () {
            banner.textContent = '⚠️ Izin lokasi GPS belum aktif. Untuk presensi Hadir wajib izinkan akses lokasi (Izin/Sakit tetap bisa dikirim).';
            banner.className = 'text-xs px-4 py-2.5 rounded-xl bg-amber-50 text-amber-700 font-medium';
        },
        { enableHighAccuracy: true, timeout: 10000 }
    );
});
</script>
@endsection