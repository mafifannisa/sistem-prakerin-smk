<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\LogWa;
use App\Models\Siswa;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class WhatsappWebhookController extends Controller
{
    public function webhook(Request $request)
    {
        // Verifikasi webhook secret jika dikonfigurasi di environment
        $webhookSecret = config('services.fonnte.webhook_secret');
        if (!empty($webhookSecret)) {
            $providedSecret = $request->header('X-Webhook-Secret') ?? $request->query('secret');
            if (!hash_equals((string) $webhookSecret, (string) $providedSecret)) {
                return response()->json(['status' => 'unauthorized'], 401);
            }
        }

        $sender = preg_replace('/[^0-9]/', '', (string) $request->input('sender', ''));
        $message = trim((string) $request->input('message', ''));

        if ($message === '' || $sender === '') {
            return response()->json(['status' => 'ignored']);
        }

        // Batasi panjang pesan untuk mencegah penyalahgunaan kuota token AI
        $message = mb_substr($message, 0, 500);

        $geminiApiKey = config('services.gemini.key');
        $fonnteToken = config('services.fonnte.token');

        if (empty($geminiApiKey) || empty($fonnteToken)) {
            Log::warning('WhatsApp Webhook dipanggil tetapi GEMINI_API_KEY atau FONNTE_TOKEN belum dikonfigurasi.');
            return response()->json(['status' => 'service_unconfigured'], 503);
        }

        $systemPrompt = "Kamu adalah 'PrakerinBot', Asisten AI Customer Service resmi untuk Sistem Administrasi Prakerin (Magang) SMK Negeri 3 Tuban. Gunakan bahasa yang ramah, sopan, dan asyik layaknya admin sekolah untuk anak SMK.

        INFORMASI SISTEM YANG WAJIB KAMU KETAHUI UNTUK MENJAWAB:
        1. Jurusan di SMK 3 Tuban: TPM (Pemesinan), TKI (Kimia Industri), TKR (Kendaraan Ringan), RPL (Rekayasa Perangkat Lunak), TB (Tata Boga), TPTU (Tata Udara), dan APL (Analisis Pengujian Lab).
        2. Alur Pengajuan: Siswa login -> Menu Cek Status -> Ajukan Mitra/Mandiri -> Verifikasi TU -> Approval Pimpinan -> Cetak Surat Pengantar.
        3. Kewajiban Siswa Magang: Wajib Absensi harian, mengisi minimal 60 Jurnal Harian, dan upload Laporan PKL di website.
        4. Syarat Lulus & Sertifikat: Harus menyelesaikan absen, jurnal, laporan, dan mendapat nilai akhir minimal 70 dari perusahaan. Sertifikat bisa diunduh di menu 'Download Sertifikat'.
        5. Lupa Password: Password default siswa adalah NISN. Jika masih gagal login, hubungi TU sekolah.

        ATURAN KETAT (WAJIB DIPATUHI):
        - Jawab dengan singkat dan jelas (maksimal 2-3 paragraf pendek). Jangan bertele-tele.
        - Jika siswa bertanya DI LUAR TOPIK magang/prakerin SMK 3 Tuban (misalnya: minta tolong kerjakan PR matematika, tanya soal politik, game, coding rumit, atau curhat), TOLAK dengan halus dan ingatkan bahwa kamu hanya melayani pertanyaan terkait Magang/Prakerin SMK 3 Tuban.
        - Jangan pernah memberikan janji palsu, arahkan siswa untuk mengecek website atau menghubungi Tata Usaha (TU) jika masalahnya di luar kemampuanmu.";

        try {
            $response = Http::timeout(15)->post(
                'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=' . urlencode($geminiApiKey),
                [
                    'contents' => [
                        [
                            'parts' => [
                                ['text' => $systemPrompt . "\n\nSekarang, jawablah pertanyaan siswa berikut: \"" . $message . '"'],
                            ],
                        ],
                    ],
                ]
            );

            if ($response->successful()) {
                $result = $response->json();
                $botReply = $result['candidates'][0]['content']['parts'][0]['text']
                    ?? 'Maaf, layanan asisten otomatis sedang sibuk. Silakan hubungi Tata Usaha sekolah.';
            } else {
                Log::error('Gemini API error pada WhatsApp Webhook', [
                    'status' => $response->status(),
                ]);
                $botReply = 'Maaf, asisten AI sedang mengalami gangguan sementara. Silakan cek portal Prakerin atau hubungi Tata Usaha.';
            }

            Http::timeout(10)->withHeaders([
                'Authorization' => $fonnteToken,
            ])->post('https://api.fonnte.com/send', [
                'target' => $sender,
                'message' => $botReply,
            ]);

            $tailDigits = strlen($sender) > 4 ? substr($sender, 2) : $sender;
            $siswa = Siswa::where('no_wa', $sender)
                ->orWhere('no_wa', 'like', '%' . $tailDigits . '%')
                ->first();

            LogWa::create([
                'siswa_id' => $siswa?->id,
                'no_wa_tujuan' => $sender,
                'pesan' => "AI REPLY:\n" . $botReply,
                'jenis' => 'chatbot_reply',
                'status' => 'sent',
                'created_by' => 1,
            ]);
        } catch (\Throwable $e) {
            Log::error('Exception pada WhatsApp Webhook: ' . $e->getMessage());
            return response()->json(['status' => 'error'], 500);
        }

        return response()->json(['status' => 'ok']);
    }
}
