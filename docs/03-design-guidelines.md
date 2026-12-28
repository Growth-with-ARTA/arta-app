# Panduan desain

## Karakter

Hitam, tenang, dan nyaris satu warna, dengan kaca sebagai bahannya. Angka dan satu tombol putih adalah yang paling terang di layar; warna hanya muncul bila membawa arti. Geraknya "juicy": hidup, halus, tidak lambat. Nadanya tetap terpercaya, jelas, dan menyemangati; bukan terminal trading.

Acuan dari pengelola adalah sebuah video (tidak disimpan di repo). Yang diambil kesannya, bukan tata letaknya:

- ruang hitam dengan panel kaca netral, tanpa cahaya berwarna;
- label kecil abu di atas angka atau judul besar;
- satu tombol utama putih per kartu;
- lembar buram yang mengambang sedikit dari tepi, isinya menajam sambil naik.

Pengelola menyetujui arah hitam netral pada 2026-12-24 dan meminta kacanya diperkuat. Di hari yang sama pengelola meminta tata letak yang seimbang dan tidak ada judul atau sapaan yang mengambang tanpa wadah.

## Palet

Hanya tema gelap. Sumbernya `lib/shared/theme.dart`; ubah keduanya bersama. Kontras teks, termasuk di atas lembar, diuji di `test/core_test.dart`.

| Peran | Warna | Dipakai untuk |
|---|---|---|
| Latar | `#000000` | layar |
| Kaca | putih 13% di sudut terang, 4,5% di sudut redup | panel; pilihan aktif 30% dan 14% |
| Isian | hitam 28% dengan tepi putih 12% | kolom form, tampak cekung di panel |
| Tombol kedua | putih 12% | tombol selain yang utama |
| Lembar | `#141416` 60% di atas latar yang diburamkan | lembar bawah |
| Teks | `#FFFFFF` | judul, angka, isi |
| Teks pendukung | `#B4B4BA` | label, keterangan |
| Utama | `#FFFFFF`, teks `#0A0A0B` | tombol utama |
| Kabar baik | `#6FD3A8` | naik, selesai, tersambung |
| Perhatian | `#F2B84B` | antrean, tenggat, koin di logo |
| Error | `#FF9C9C` | kegagalan dan tindakan merusak |
| Fokus | `#4B9BF5` | cincin fokus kolom dan tombol; biru tidak dipakai untuk hal lain |

Jangan menambah cahaya atau gradasi **berwarna**. Itu yang membuat versi pertama terasa ramai dan murah.

## Permukaan

Semua ada di `lib/shared/surfaces.dart`. Kaca hanya terlihat sebagai kaca bila ada sesuatu di belakangnya, dan itu tugas `Ambient`.

- `Ambient`: ruang hitam di belakang semua layar, berisi siluet gunungan dari logo yang jauh dan tidak fokus. Siluet itu diam saat isi digulir. Terangnya paling banyak 15%. Digambar sekali per ukuran layar lalu dipakai ulang; memburamkannya di setiap frame adalah beban terbesar di web.
- `Glass`: lapisan tipis yang lebih terang di sudut kiri atas, dan tepi 1 px yang menangkap cahaya. Tanpa bayangan: di atas hitam tidak terlihat, tetapi butuh satu pemburaman per panel. Latarnya sudah buram, jadi panel biasa tidak memakai `BackdropFilter`.
- `Panel`: kartu dari `Glass`, sudut halus (superellipse) 28, jarak antar kartu 12, tepi layar 16.
- `PanelRow`: baris daftar minimal 64 dp, seluruh baris bisa diketuk. Jarak isi dari tepi kartu selalu 20, di semua kartu.
- Kepala halaman (`ArtaPage`): judul, tombol kembali, dan tindakan ada di kartunya sendiri. `status` mengisi baris bawahnya, selebar kartu. `note` adalah satu keterangan di bawah judul dan mulai sejajar dengan huruf pertama judul, bukan dengan tombol kembali. Tombol mata tidak di sini, melainkan tab di tepi kanan (`AmountsTab`, diminta pengelola 2026-12-26). Lebarnya 32, sama dengan ruang kosong di samping teks kartu, jadi tidak menutupi nominal, dan ikonnya redup karena ketukan di sana hanya mengeluarkannya. Bentuk melayangnya lingkaran 56 dengan ikon terang; ia boleh menutupi isi, karena pengguna yang menaruhnya.
- `showArtaSheet` (blur 36) dan pil navigasi (blur 24): hanya keduanya yang memburamkan isi di belakangnya, karena di belakangnya ada tulisan yang bergerak. Sudut 36, jarak 8 dari tepi, latar diredupkan 50%. Banyak `BackdropFilter` membuat Flutter web tersendat.
- Pil navigasi (`lib/app/adaptive_shell.dart`): tinggi 60, enam menu sama lebar tanpa tulisan. Tiap bagian minimal 48 dp, jadi tepinya menyempit di layar 360. Penanda bergeser ke tab yang terbuka. Isi halaman memudar di belakangnya.
- Sidebar: 232 px saat terbuka, 72 px saat ditutup. Ikon tidak berpindah tempat, hanya namanya yang hilang dan menjadi tooltip. Pilihannya diingat per perangkat (`FactName.sidebar`).
- `Segments`: dua atau tiga pilihan pendek dalam satu baris, dengan penanda yang sama. `Choices` dan `PeriodDayField` (`lib/shared/inputs.dart`): pilihan yang semuanya terlihat, minimal 48 dp. `Choices` tersusun dua kolom sama lebar (satu kolom dengan teks besar); sisa ganjil mengisi satu baris penuh. `MoneyField` memberi titik ribuan saat mengetik.
- `AmountRow` (`lib/shared/sync_widgets.dart`): baris daftar dengan nominal di kanan. `MoneyRow` memakainya untuk dompet dan transaksi, dengan tanda sinkron.
- Ikon kategori bawaan dipilih dari namanya (`category.dart`); kategori buatan pengguna memakai ikon label.
- `PlanCalendar` (`lib/features/plan/ui/plan_calendar.dart`): satu bulan, mulai Senin. Titik berarti satu rencana, garis berarti lebih dari satu; isinya terbuka di bawah kalender. Di layar 360 lebar tiap hari sekitar 46, bukan 48, karena tujuh hari berbagi satu baris.
- `HomeCard` (`lib/features/home/ui/home_card.dart`): satu kartu tebal di Beranda untuk tanggal, sapaan, avatar, total uang, total utang dan posisi bersih (di layar lebar ketiganya sebaris), dan sinkron terakhir. Diminta pengelola 2026-12-24 dengan kartu bank tiga dimensi sebagai acuan kesan. Kedalamannya dari sisi kartu setebal 8, gunungan yang tercetak, dan kilau putih; warnanya tetap netral. Kartunya diam: gerak miringnya dihapus atas permintaan pengelola 2026-12-25. Hanya kartu ini yang tiga dimensi. Sapaannya 20 dan total uangnya 36, dengan "Mas" atau "Mba" bila jenis kelamin diisi, lalu nama depan saja (`greet` di `account_repository.dart`).
- Bagian di Beranda (`overview_panels.dart`): nominal dan persentase selalu tertulis, batang hanya membantu membandingkan. Nilai negatif tidak punya batang dan diberi satu kalimat penjelas. Sisa yang belum dialokasikan lebih redup.
- `ShareBar` dengan `mark`: garis tegak di posisi pembanding, dipakai di 50/30/20. Batang dan garisnya putih; tidak ada warna untuk "di atas" atau "di bawah". Kalimat di bawahnya membandingkan persen yang tampil, jadi 30% tidak pernah disebut di atas 30%.
- 7 Tangga (`ladder_screen.dart`): keadaan tiap tangga selalu tertulis di samping ikonnya. Hijau hanya untuk yang sudah terpenuhi; yang belum terpenuhi tetap netral. Hanya tangga saat ini yang punya tombol.
- Rencana alokasi (`allocation_screen.dart`): setiap nominal punya alasan di bawahnya, dan yang sudah tercatat ditulis di samping sarannya. Kekurangan ditulis netral, tanpa warna peringatan.
- Grafik (`compounding_screen.dart`): batang bertumpuk per tahun, setoran abu (`outline`) dan hasil pengembangan putih, dengan celah 2 px di antaranya. Tidak memakai hijau, karena simulasi bukan kabar baik. Keterangan warnanya menyatu dengan nominalnya, sumbunya diringkas ("400 jt"), dan semua angka juga ada di daftar per tahun di bawahnya. Untuk pembaca layar, grafik adalah satu kalimat.
- Grafik harga (`price_screen.dart`): satu garis putih dengan isian tipis. Naik atau turun ditulis dengan kata dan panah, tanpa warna, karena dolar yang naik bukan kabar baik bagi semua orang. Nilai tiap titik muncul saat ditunjuk atau diketuk, jam hanya pada rentang hari dan minggu, dan untuk pembaca layar grafiknya satu kalimat.
- Di bawah tulisan AI, semua dasar dan keterangannya masuk ke satu `Fold` yang tertutup sampai diketuk (permintaan pengelola 2026-12-28). Draf transaksi dan tanda jawaban terpotong tetap terlihat.
- Gaya kalimat: tanpa `&`, `{}`, `/`, dan titik dua di dalam kalimat antarmuka (permintaan pengelola 2026-12-28). Kecuali 50/30/20 dan nama yang ditulis pengguna.
- Sumber jawaban (`conversation_screen.dart`): satu baris per sumber di dalam lipatan itu, minimal 48 dp, dengan nomornya. Ketukan membuka lembar berisi teksnya; catatan punya tombol **Buka transaksi**.
- `SyncStatus` (`lib/shared/sync_widgets.dart`): satu baris di kepala halaman tentang keadaan data, keadaannya di kiri dan rinciannya di kanan; ketuk untuk menyinkron atau membuka yang perlu dicek.
- `quietButton` untuk tindakan kedua, `dangerButton` hanya untuk konfirmasi yang merusak.

## Gerak

Semua durasi lewat `motion()` di `lib/shared/motion.dart`, sehingga menjadi nol bila sistem meminta kurangi gerakan.

| Gerak | Durasi | Kurva |
|---|---|---|
| Pembukaan (`Splash`): logo terbentuk, lalu memberi jalan ke layar | 2.600 ms, 560 ms | `easeInOutCubic` |
| Masuk layar (`Entrance`): memudar dan naik 16 dp, berurutan tiap 70 ms, paling banyak delapan bagian pertama | 420 ms | `easeOutCubic` |
| Tekan (`Pressable`): mengecil ke 0,97 lalu memantul | 90 ms turun, 320 ms lepas | `easeOutBack` |
| Lembar naik dan turun | 380 ms, 240 ms | `easeOutCubic` |
| Isi lembar menajam (`BlurIn`) | 420 ms | `easeOutCubic` |
| Angka bergulir (`RollingCount`) | 320 ms | `easeOutCubic` |
| Sidebar dibuka dan ditutup | 280 ms | `easeOutCubic` |
| Batang bagian di Beranda memanjang dari kiri; batang grafik tumbuh dari bawah | 420 ms | `easeOutCubic` |

Gerak tidak boleh menunda angka terbaca atau menghalangi ketukan.

## Laws of UX

Dipakai sebagai alasan keputusan, bukan hiasan. Sumber: [lawsofux.com](https://lawsofux.com/).

| Hukum | Penerapannya di ARTA |
|---|---|
| Aesthetic-Usability | Satu sistem warna, sudut, dan jarak di semua layar |
| Jakob | Pola yang sudah dikenal: tombol kembali di kiri atas, avatar membuka Akun, "Lupa password?" di bawah kolomnya |
| Fitts | Tombol utama 54 dp selebar kartu; seluruh baris dan kartu bisa diketuk; tindakan lembar ada di bawah, dekat ibu jari |
| Hick, Choice Overload | Satu tombol putih per kartu; pilihan lain lebih redup atau di lembar |
| Miller, Chunking | Paling banyak tiga angka ringkasan sebaris; isi dikelompokkan per kartu |
| Common Region, Proximity | Kartu menjadi batas kelompok; di dalamnya jarak lebih rapat daripada antar kartu |
| Von Restorff | Putih, hijau, kuning, dan merah jarang muncul, jadi langsung terlihat |
| Doherty | Umpan balik tekan di bawah 100 ms; kerangka isi saat memuat, bukan layar kosong |
| Goal-Gradient | Petunjuk panjang password berubah menjadi centang saat terpenuhi; onboarding menunjukkan langkah ke berapa |
| Peak-End | Setiap keputusan ditutup dengan kabar yang menyebut hasilnya |
| Tesler, Postel | Aplikasi merapikan masukan (spasi di email), bukan memarahi pengguna |

Saat menambah layar, isi tabel ini hanya bila keputusannya memang berubah.

## Library UI

Diperiksa 2026-12-24. Kesan premium datang dari token dan gerak di atas, bukan dari paket komponen.

| Paket | Keputusan |
|---|---|
| [`skeletonizer`](https://pub.dev/packages/skeletonizer) 3.0.0 | **dipakai**: kerangka isi saat memuat, dibuat dari widget aslinya |
| `RoundedSuperellipseBorder` (bawaan Flutter) | **dipakai**: sudut halus ala iOS tanpa paket tambahan |
| [`fl_chart`](https://pub.dev/packages/fl_chart) 1.3.2 | **dipakai** sejak F4.4 untuk grafik Simulator, lalu grafik harga. Indikator, 50/30/20, dan alokasi cukup memakai `ShareBar` |
| [`shadcn_ui`](https://pub.dev/packages/shadcn_ui) 0.61.2 | tidak: cocok versinya, tetapi membawa gaya sendiri yang harus dilawan |
| [`forui`](https://pub.dev/packages/forui) 0.28.1 | tidak: butuh Flutter 3.50, proyek ini 3.47 |
| [`liquid_glass_widgets`](https://pub.dev/packages/liquid_glass_widgets) 1.32.1 | tidak: di web jatuh ke efek yang lebih sederhana, padahal pengguna iOS memakai web |
| `phosphor_flutter` 2.1.0 | tidak: tidak diperbarui sejak 2024 dan tidak ditandai mendukung web |

## Tipografi

**[Figtree](https://github.com/erikdkennedy/figtree)** karya Erik Kennedy dan para pembuat Figtree, lisensi SIL Open Font License 1.1 (gratis dipakai dan dibundel). Bobot 400, 500, 600, 700 ada di `assets/fonts/` beserta `OFL.txt`, sehingga web tidak mengambil font dari pihak ketiga. Kredit tampil di lembar "Tentang dan kredit" dan di halaman lisensi aplikasi.

Ukurannya sengaja kecil dan ringan (pengelola, 2026-12-25: huruf yang lama terasa gendut): isi 14, judul baris 15, judul halaman 28, total uang 31. Angka dan judul besar berbobot 600 dengan jarak huruf sedikit rapat; judul baris dan tombol 500. Bobot 700 tidak dipakai. Judul halaman ikut membesar sampai 150%; lebih dari itu katanya terpotong di lebar HP.

Paragraf yang selebar kartu dan biasanya tiga baris atau lebih memakai rata kiri-kanan (`prose` di `lib/shared/display.dart`, diminta pengelola 2026-12-25): kebijakan privasi, catatan penutup, penjelasan di lembar, dan penafsiran insight. Tetap rata kiri: judul, label, baris daftar, galat, teks satu atau dua baris, dan percakapan. Di layar di bawah 340 dan saat huruf diperbesar, semuanya rata kiri, karena jarak antarkatanya jadi bolong.

## Ikon

- Di aplikasi: Material Icons varian `rounded` yang terisi, kecil dan abu; warna hanya untuk status.
- Ikon aplikasi dan logo: lihat di bawah.

## Logo

Sebuah **gunungan** yang terbaca sebagai huruf "A". Dalam wayang, gunungan membuka dan menutup cerita; di sini ia membuka aplikasi.

- **Dua sisi, satu puncak.** "Arta" berasal dari *artha* (Jawa Kuno dari Sanskerta), yang berarti harta sekaligus makna atau tujuan. Sisi putih adalah yang sudah dimiliki; sisi kaca adalah yang dituju.
- Ruang di antara kedua kaki berbentuk puncak yang lebih kecil: tumbuh dari dalam.
- Tidak ada koin, grafik, atau tulisan di logo. Warnanya hanya putih.

Aturan pakai: di atas latar gelap; sisi terang selalu di kiri; jangan diputar, diberi warna, atau diberi garis tepi. Di latar terang, pakai hitam `#0A0A0B` dengan kepekatan yang sama.

Disetujui pengelola pada 2026-12-24. Bentuknya digambar di tiga tempat yang harus diubah bersama: `lib/shared/mark.dart`, `web/index.html`, dan `tool/make_icons.py` (semua ukuran ikon; butuh Pillow).

**Pembukaan.** Satu adegan 2,6 detik. Pengelola meminta yang dramatis, menilai 3,4 detik terlalu lama, dan menyetujui adegannya (2026-12-24). Semua cahayanya putih.

| Waktu | Yang terjadi |
|---|---|
| 0 sampai 0,84 dtk | garis cahaya terbentang di cakrawala |
| 0,38 sampai 1,22 dtk | dua pasang garis tipis merambat dari tanah dan bertemu di puncak |
| 1,15 sampai 1,85 dtk | cahaya mengisi kedua sisi dari bawah |
| 1,57 sampai 2,18 dtk | kedua sisi menutup seperti gerbang, dengan kilau dari balik gunung |
| 2,1 sampai 2,6 dtk | sisi kanan mengendap menjadi kaca, lalu layar pertama muncul |

Adegannya ada di dua tempat dengan waktu yang sama: `lib/app/opening.dart` dan CSS di `web/index.html`. Di web ia sudah berjalan selama Flutter dimuat, lalu Flutter melanjutkan dari titik yang sama. Ketukan melewatinya setelah Flutter siap. Pembukaan tidak menunggu jaringan, hanya diputar saat aplikasi mulai (bukan saat kembali dari latar), dan dilewati bila sistem meminta kurangi gerakan. Ini lebih lama dari [anjuran Android](https://developer.android.com/develop/ui/views/launch/splash-screen) (1 detik) secara sadar. Layar luncur bawaan Android 12 dibuat hitam polos supaya logo tidak muncul dua kali.

## Bahasa

- Tanpa tanda kurung di teks aplikasi. Pakai koma, titik tengah, atau kalimat: "Tanggal lahir, opsional" (diminta pengelola 2026-12-25).
- Indonesia yang lugas. Istilah produk seperti "compounding" dan "insight" boleh, dengan penjelasan saat pertama muncul.
- Tidak menghakimi: "Keinginan 38%, di atas pembanding 30%", bukan "Anda boros".
- Data, estimasi, asumsi, dan saran diberi penanda yang berbeda.
- Uang: `Rp1.250.000`. Tanggal: `23 Des 2026`. Persentase tanpa desimal berlebihan.

## Prinsip tampilan

- Beranda terbaca dalam beberapa detik: total uang, ke mana perginya, apa yang perlu perhatian.
- Nominal adalah input utama di form transaksi.
- Grafik hanya bila membantu, selalu dengan judul, periode, satuan, dan nilai yang bisa dibaca.
- Tampilkan nominal bersama persentase.
- Konfirmasi untuk tindakan yang merusak; urungkan untuk tindakan sehari-hari.

## State wajib per layar

Default, loading, kosong (menjelaskan cara memulai), error (dengan coba lagi), sukses, nonaktif, validasi.

Tambahan untuk data offline: menunggu sinkron, gagal sinkron, konflik, dan waktu sinkron terakhir.

Tambahan untuk AI: sedang menjawab, gagal dari penyedia, percakapan kosong, kuota habis, belum menyetujui, dan keterangan batasan jawaban.

## Aksesibilitas

- Di web, semantik diaktifkan saat start dengan `SemanticsBinding.instance.ensureSemantics()`.
- Kontras teks minimal 4,5:1, dihitung juga terhadap lembar kaca di atas tombol putih.
- Target sentuh minimal 48 × 48 dp.
- Teks diperbesar sampai 200% tanpa terpotong.
- Status tidak hanya lewat warna.
- Form memakai label, bukan hanya placeholder.
- Bisa dipakai dengan keyboard di desktop.
- Hormati pengaturan kurangi gerakan.

## Responsif

| Lebar | Tata letak |
|---|---|
| di bawah 900 px | navigasi pil mengambang |
| 900 px ke atas | sidebar, bisa ditutup |
| 1000 px ke atas | juga daftar dan detail berdampingan di Dompet, Transaksi, Insight, dan Tanya ARTA |

Halaman memakai seluruh lebar layar; tidak ada kolom yang mengambang di tengah (diminta pengelola 2026-12-25). `PanelColumns` (`lib/shared/page.dart`) menyusun panel dalam satu sampai tiga kolom, masing-masing minimal 380. Daftar di samping isi paling lebar dua perlima ruangnya. Gelembung percakapan paling lebar 720 supaya barisnya tetap nyaman dibaca. Layar masuk, onboarding, dan lembar tetap sempit.

Tabel berubah menjadi daftar di layar sempit.
