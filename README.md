# Baby Translator (Flutter + Supabase + AI)

Aplikasi bantu orang tua memahami arti tangisan bayi lewat analisis AI,
dengan arsitektur server-side yang tetap jalan walau user pindah halaman,
nutup app, atau ganti device.

## Fitur (MVP - Part 1)

- **Home**: dashboard, greeting, umur anak, quick action, reminder hari ini
- **Profile**: login/register, data orang tua (Ayah/Ibu, opsional & independen), data anak (opsional), pengaturan
- **Baby Translator**: rekam audio, upload audio, hasil analisis, riwayat analisis
- **AI Credits**: monetisasi consumable via RevenueCat, 3 credit gratis pas signup

## Arsitektur inti: kenapa analisis AI gak akan gagal walau app ditutup

```
Flutter (rekam 10-15 detik)
   -> Cek & potong 1 AI Credit + Upload audio + insert row analysis_jobs
      (atomik lewat RPC create_analysis_job - lihat bagian AI Credits)
   -> [Database Webhook Supabase - server ke server, independen dari app]
        -> Edge Function `analyze-cry`
             -> panggil Gemini 3.5 Flash (dengar audio-nya langsung, native)
             -> update row analysis_jobs (status: completed + hasil)
   -> Flutter subscribe Realtime ke row itu (route /analysis/:jobId)
      -> auto update begitu hasil selesai, walau app sempat ditutup
```

Kuncinya: **proses AI dipicu oleh Database Webhook di server**, bukan
ditunggu langsung dari koneksi HTTP Flutter. Jadi meskipun user pindah
halaman atau app di-kill sesaat setelah upload, prosesnya tetap lanjut di
server. Screen "Hasil Analisis" cuma soal baca status TERKINI dari DB +
dengerin realtime - gak peduli riwayat navigasi sebelumnya.

Ada juga fallback: Flutter tetap manggil Edge Function secara manual
(`triggerManually`) abis insert job, buat jaga-jaga kalau Database Webhook
belum sempat di-setup pas development. Edge Function-nya idempotent
(dicek status dulu sebelum proses), jadi aman dipanggil dobel.

## 1. Setup Database

Jalankan `supabase/schema.sql` di Supabase SQL Editor. Isinya bikin:
- `profiles`, `children`, `reminders`, `analysis_jobs`
- RLS policy (user cuma bisa akses data sendiri)
- Realtime diaktifkan buat `analysis_jobs`
- Storage bucket `cry-audio` (private) + policy folder-per-user

## 2. Setup Edge Function

```bash
# install Supabase CLI kalau belum ada
npm install -g supabase

supabase login
supabase link --project-ref YOUR_PROJECT_REF

# deploy function
supabase functions deploy analyze-cry --no-verify-jwt
```

> `--no-verify-jwt` dipakai karena function ini dipanggil juga oleh
> Database Webhook (bukan cuma dari client yang udah auth). Keamanan
> tetap terjaga karena function ini pakai service role key internal,
> dan cuma expose apa yang memang dimaksudkan.

### Set Gemini API key

Edge function ini sengaja dibikin khusus buat Gemini (bukan generik lagi),
karena Gemini 3.5 Flash bisa "dengar" audio secara native (multimodal),
beda sama Groq yang cuma bisa transkripsi teks doang lewat Whisper. Ini
kasih hasil klasifikasi yang jauh lebih akurat karena beneran dianalisis
dari nada/intensitas/ritme tangisannya, bukan cuma teks/metadata.

```bash
supabase secrets set GEMINI_API_KEY=your_gemini_api_key
supabase secrets set GEMINI_MODEL=gemini-3.5-flash
supabase secrets set GEMINI_MAX_OUTPUT_TOKENS=450
```

Ambil API key dari [Google AI Studio](https://aistudio.google.com/apikey).
`GEMINI_MODEL` opsional, defaultnya udah `gemini-3.5-flash` kalau gak
di-set. `GEMINI_MAX_OUTPUT_TOKENS` juga opsional (default 450, sesuai spec
350-500 token biar cepet & murah) - bisa diubah kapan aja tanpa redeploy.

Function-nya minta output JSON terstruktur langsung dari Gemini (pakai
`responseSchema`), jadi gak ada parsing teks bebas yang rapuh. Format
hasilnya sesuai spec produk:

```json
{
  "causes": [
    { "label": "Hungry", "percentage": 80 },
    { "label": "Sleepy", "percentage": 70 },
    { "label": "In pain", "percentage": 30 },
    { "label": "Wants to be held", "percentage": 10 }
  ],
  "tips": ["Tip singkat, diturunkan dari penyebab #1 (+ sedikit dari #2)"],
  "reasoning": {
    "frequency": "...",
    "pitch": "...",
    "duration": "...",
    "intensity": "...",
    "conclusion": "..."
  }
}
```

4 kemungkinan penyebab diranking (gak harus total 100%, itu independen
confidence per penyebab), tips fokus ke penyebab #1 + sedikit #2 (gak
nyentuh #3/#4), dan reasoning jelasin akustik yang mendasari kesimpulan
itu. Semua field ini di-map 1:1 ke model `AnalysisResult` di Flutter
(`lib/models/analysis_job.dart`) dan ditampilin di Hasil Analisis screen.

## 3. Setup Database Webhook (biar proses AI independen dari app)

Di Supabase Dashboard:
1. **Database > Webhooks > Create a new hook**
2. Table: `analysis_jobs`, Events: `Insert`
3. Type: **Supabase Edge Functions**, pilih function `analyze-cry`
4. Save

Sekarang setiap ada row baru di `analysis_jobs`, Edge Function otomatis
kepanggil dari server Supabase - gak lewat Flutter sama sekali.

## 4. Setup AI Credits (monetisasi Part 1, via RevenueCat)

"AI Credits" itu istilah yang ditampilin ke user (di code/DB tetep disebut
"credits" biasa). Konsumable - biaya per analisis **flat per-request**
(fix, bukan per-detik), tapi tetep **dinamis** dari sisi bisa diubah kapan
aja tanpa redeploy - diatur dari tabel `app_settings` (row `credit_pricing`),
BUKAN hardcode di kode Flutter/Edge Function:

```sql
-- Ganti kapan aja langsung dari SQL Editor/Table Editor, gak perlu redeploy:
update app_settings set value = '{"flat_cost": 1}' where key = 'credit_pricing';
```

Kalkulasi & pemotongan saldo-nya jadi 1 transaksi atomik lewat fungsi
`calculate_credit_cost()` + `create_analysis_job()` di `schema.sql` - kode
Flutter/Edge Function gak perlu tau nominal harganya sama sekali, cuma
manggil RPC dan terima hasilnya (`credits_spent` disimpen di tiap job buat
audit trail & buat nentuin jumlah refund kalau job gagal).

Signup baru otomatis dapet 3 credit gratis buat coba (di luar free trial
rekaman di bawah - dua-duanya jalan bareng).

### Free trial rekaman (sekali seumur akun, sebelum harus beli AI Credits)

Percobaan pertama user itu **gratis total** (gak potong AI Credits sama
sekali) dan **cuma sekali per akun, selamanya** - bukan per hari/bulan.
Setelah dipakai (atau kalau di-disable), user wajib punya AI Credits buat
lanjut pakai fitur ini.

Durasi rekaman JUGA beda tergantung status ini:
- **Free trial**: max 5 detik
- **Sudah pakai AI Credits**: max 15 detik

Auto-stop begitu kena durasi maksimalnya, terus langsung ke-submit -
gak perlu tekan stop manual (tetep bisa stop lebih awal kalau mau).

Batas durasi ini berlaku SAMA buat Upload Audio, bukan cuma Record - kalau
gak, orang bisa akalin batasan (dan biaya credit-nya) dengan upload file
yang lebih panjang. Di app, durasi file yang diupload di-probe dulu pakai
`audioplayers` (`AudioPlayer.setSourceBytes` + `getDuration()`) buat kasih
warning sebelum submit, TAPI validasi yang beneran mengikat itu di server
(`create_analysis_job()` nolak dengan error `RECORDING_TOO_LONG` kalau
durasinya kelewatan) - jadi tetep aman walau seandainya client-side check
dilewatin/dimodif.

Semua ini (on/off free trial-nya, dan kedua durasinya) diatur dari row
`recording_limits` di `app_settings` - berubah kapan aja tanpa redeploy:

```sql
-- Matiin free trial sepenuhnya (semua user baru langsung wajib beli AI Credits):
update app_settings set value = jsonb_set(value, '{free_trial_enabled}', 'false')
where key = 'recording_limits';

-- Ubah durasi free trial jadi 8 detik, durasi paid jadi 20 detik:
update app_settings set value = '{"free_trial_enabled": true, "free_trial_seconds": 8, "paid_max_seconds": 20}'
where key = 'recording_limits';
```

Status "udah pernah pakai free trial atau belum" dilacak per-user lewat
`credit_wallets.free_trial_used_at` (null = belum pernah). Kalau job hasil
free trial itu GAGAL diproses (misal Gemini error), status ini otomatis
di-reset jadi null lagi (lihat `refund_credit()`), jadi user gak rugi
"jatah gratis"-nya kepake buat percobaan yang gagal.

Alur pembelian:
```
User tap "Buy" di BuyCreditsScreen (paket dari RevenueCat Offerings)
   -> RevenueCat proses pembayaran via App Store/Play Store
   -> RevenueCat kirim webhook ke Edge Function `revenuecat-webhook`
   -> Function verifikasi & panggil add_purchased_credits() di DB
   -> Saldo user bertambah, Flutter liat lewat Realtime (creditsBalanceProvider)
```

Saldo **gak pernah** ditulis langsung dari Flutter - satu-satunya jalan
nambah saldo adalah lewat webhook ini (service role only, udah di-REVOKE
dari `authenticated`/`anon` di schema.sql), jadi gak bisa dicurangin user.

### Setup RevenueCat

1. Bikin project di [RevenueCat Dashboard](https://app.revenuecat.com),
   hubungin ke App Store Connect / Google Play Console
2. Bikin produk **consumable** di App Store/Play Console, misal:
   `ai_credits_10`, `ai_credits_50`, `ai_credits_100`
3. Di RevenueCat, bikin Offering dengan Package yang nunjuk ke produk
   consumable itu
4. Copy public API key (Android & iOS) dari RevenueCat > Project Settings
   > API Keys, isi ke `lib/core/app_config.dart`:
   ```dart
   static const String revenueCatApiKeyAndroid = 'goog_xxxxxxxxxxxx';
   static const String revenueCatApiKeyIOS = 'appl_xxxxxxxxxxxx';
   ```

### Deploy & setup webhook

```bash
supabase functions deploy revenuecat-webhook --no-verify-jwt

supabase secrets set REVENUECAT_WEBHOOK_SECRET=some-long-random-string
supabase secrets set CREDIT_PRODUCT_MAP='{"ai_credits_10":10,"ai_credits_50":55,"ai_credits_100":120}'
```

Di RevenueCat Dashboard > Project Settings > Integrations > Webhooks:
- URL: URL Edge Function `revenuecat-webhook` yang barusan di-deploy
- Authorization header: samain persis sama `REVENUECAT_WEBHOOK_SECRET`

> **Catatan soal testing di web**: RevenueCat SDK mobile gak jualan produk
> lewat browser (butuh produk "Web Billing" terpisah dari RevenueCat).
> Jadi pembelian AI Credits **cuma bisa ditest di build iOS/Android asli**.
> Buat testing alur consume-credit di web tanpa harus beli beneran, ada
> tombol dev-only di `BuyCreditsScreen` (`dev_grant_credits` RPC, cuma bisa
> nge-top-up wallet diri sendiri, gated `kDebugMode`) - **hapus/nonaktifin
> function `dev_grant_credits` ini sebelum rilis ke production**, karena
> selama ada, siapapun yang tau cara manggil RPC bisa dapet credit gratis
> tak terbatas.

## 5. Setup project Flutter

```bash
cd baby_translator_flutter
flutter create --platforms=web,android,ios --org com.kamu.babytranslator .
flutter pub get
```

Isi credential di `lib/core/app_config.dart`:
```dart
static const String supabaseUrl = 'https://YOUR_PROJECT_REF.supabase.co';
static const String supabaseAnonKey = 'YOUR_ANON_PUBLIC_KEY';
```

Generate app icon (dari `assets/images/icon.png`):
```bash
dart run flutter_launcher_icons
```

## 6. Jalanin & testing

### Web (prioritas testing kamu)
```bash
flutter run -d chrome
```
- Izin microphone otomatis lewat prompt browser (bukan permission_handler,
  itu cuma jalan di Android/iOS).
- `flutter run -d chrome` serve di localhost, aman buat akses mic.
- Hive cache otomatis pakai IndexedDB, gak perlu setup tambahan.

### iOS (mendekati deploy)
```bash
flutter run -d "iPhone ..."
```
Tambahin di `ios/Runner/Info.plist` (setelah `flutter create`):
```xml
<key>NSMicrophoneUsageDescription</key>
<string>Dipakai untuk merekam suara tangisan bayi</string>
```

## Struktur project

```
lib/
  core/            -> colors, theme, config, GoRouter
  models/          -> ChildModel, ReminderModel, AnalysisJob, ProfileModel
  services/        -> AuthService, StorageService, HiveService, RevenueCatService, audio bytes reader
  data/            -> repository layer (children, reminders, profile, analysis, credits)
  providers/       -> semua Riverpod provider
  screens/
    auth/          -> login, register
    home/          -> MainShell (bottom nav) + HomeScreen (dashboard)
    profile/       -> profile, data ortu (Ayah/Ibu), data anak, settings
    translator/    -> hub, record, upload, hasil analisis (resumable), riwayat
    credits/       -> BuyCreditsScreen (paket AI Credits)
supabase/
  schema.sql                    -> semua tabel + RLS + storage policy + AI Credits functions
  reset.sql                     -> drop semua buat re-run schema.sql dari nol pas development
  functions/analyze-cry/        -> Edge Function AI (Gemini 3.5 Flash, native audio input)
  functions/revenuecat-webhook/ -> Edge Function penerima webhook pembelian credit
```

## Roadmap ke depan

Ini Part 1 (Core Foundation/MVP) dari rencana besar yang lebih panjang.
Dicatat di sini biar konteksnya kebawa buat siapapun yang lanjutin project
ini (termasuk future-me/future-you). Belum ada satupun kode buat Part 2-8
di bawah ini - baru dokumentasi rencana.

### Part 2 - Daily Tracker
Target: orang tua mulai pakai app tiap hari.
- **Daily Tracker**: menyusu, susu formula, MPASI, tidur, diaper, pumping
- **Timeline**: aktivitas harian, filter berdasarkan tanggal
- **Reminder**: jadwal menyusu, tidur, MPASI (bukan cuma list statis kayak
  sekarang - ini butuh actual scheduled notification)

### Part 3 - Growth & Development
Target: monitoring tumbuh kembang.
- **Growth Tracker**: berat badan, tinggi badan, lingkar kepala, grafik pertumbuhan
- **Development**: checklist milestone (motorik kasar, motorik halus, bahasa, sosial emosional)
- **Stimulation**: rekomendasi aktivitas harian sesuai umur

### Part 4 - Health
Target: bantu orang tua jaga kesehatan anak.
- **Health Check**: risiko stunting, obesitas, underweight, overweight
- **Immunization**: jadwal, reminder, riwayat
- **Nutrisi**: MPASI guide, nutrisi sesuai usia

### Part 5 - Parenting Center
Target: jadi pusat edukasi.
- **Artikel** (kategori: menyusui, MPASI, tidur, tangisan, stunting, obesitas,
  speech delay, tantrum, screen time, kesehatan anak), **video**, **FAQ**, tips harian

### Part 6 - Intelligence System ⭐⭐⭐
Target: app kerasa "pintar". Ini yang paling butuh mikir arsitektur data
dari sekarang (histori Daily Tracker dari Part 2 jadi bahan bakarnya):
- **Pattern Detection**: pola tangisan, pola tidur, pola menyusu
- **Smart Insight** (contoh: "Bayi biasanya lapar setelah 2 jam", "Tidur
  lebih nyenyak setelah mandi")
- **Weekly Report** + **Comparison** (minggu/bulan ini vs sebelumnya)

### Part 7 - Collaboration
Target: dipakai seluruh keluarga.
- **Family Sharing**: Ibu, Ayah, Kakek, Nenek, Kakak, Pengasuh - beberapa
  akun akses 1 data anak yang sama, dengan hak akses berbeda-beda
- Ini bakal ubah model data anak dari "1 parent_id owner" (sekarang)
  jadi many-to-many (household/family_id + role per member)

### Part 8 - Premium Features (Future)
- AI Chat Parenting, Konsultasi Dokter, Growth Report PDF
- Community, AI Meal Planner, AI Sleep Coach, AI Parenting Assistant
- Kemungkinan besar ini yang jadi tier subscription di atas AI Credits
  (AI Credits buat pemakaian konsumtif kayak Baby Translator, subscription
  buat akses fitur premium yang sifatnya unlimited/ongoing)

## Yang belum di-final-kan (next iteration, masih Part 1)

- Reminder masih manual insert dari SQL/tidak ada UI tambah reminder di
  app (data model & tampilannya udah ada, form input reminder belum).
  Bisa nambahin `RemindersRepository.addReminder()` yang udah disiapin.
- Push notification buat reminder belum ada (baru nampilin list, belum
  ada actual scheduled notification).
- Belum ada UI ganti password / lupa password (service-nya udah ada:
  `AuthService.resetPassword()`).
- Pembelian AI Credits cuma bisa ditest di build iOS/Android asli (RevenueCat
  gak jualan produk lewat browser) - dev-only top-up button dipakai buat
  testing sementara di web, **wajib dicabut/di-gate sebelum production**
  (lihat catatan `dev_grant_credits` di schema.sql).
- Data child masih single-owner (`parent_id`) - bakal perlu direstruktur
  jadi household/family-based pas Part 7 (Family Sharing) digarap.
- Terms of Use & Privacy Policy (tabel `legal_documents`, isinya dalam
  Bahasa Inggris) sekarang punya link "By continuing/creating an
  account/purchasing, you agree to..." di layar Login, Register, dan
  Buy Credits (`lib/widgets/legal_links_text.dart`), yang buka
  `/legal/terms_of_use` atau `/legal/privacy_policy`. Masih ada
  placeholder `[Developer / Business Entity Name]` dan `[support email]`
  di kontennya - **wajib diisi sebelum production**. Kalau project
  Supabase kamu udah pernah di-seed pakai versi Bahasa Indonesia yang
  lama, jalanin `supabase/update_legal_documents_english.sql` sekali
  di SQL Editor buat overwrite ke versi Inggris ini (schema.sql baru
  udah otomatis pakai versi Inggris kalau kamu seed project baru).
