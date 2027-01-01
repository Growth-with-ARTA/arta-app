import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config.dart';
import '../../../shared/display.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';

const _sections = [
  (
    'Yang disimpan',
    'Nama, email, dan password Anda, serta semua yang Anda catat, yaitu dompet, '
        'utang, kategori, transaksi, anggaran, tujuan, keinginan, pencocokan saldo, dan hal yang Anda minta diingat Tanya ARTA. '
        'Status keluarga, tanggungan, pekerjaan, cerita tentang penghasilan ke depan, jenis kelamin, serta tempat dan tanggal lahir hanya '
        'disimpan bila Anda mengisinya. Password disimpan dalam bentuk acak yang tidak bisa dibaca '
        'kembali. Untuk setiap perangkat yang masuk, ARTA menyimpan jenis aplikasi atau browser dan '
        'waktu terakhir aktif.',
  ),
  (
    'Dipakai untuk apa',
    'Hanya untuk menjalankan ARTA, yaitu menghitung saldo dan ringkasan Anda, '
        'menyarankan dana darurat dan pembagian uang, menyapa Anda, menampilkan umur Anda, '
        'menyamakan data di perangkat Anda, dan mengirim email tentang akun. '
        'Tidak ada iklan atau pelacak di aplikasi, dan data Anda tidak dijual.',
  ),
  (
    'Bila Anda menyetujui AI',
    'Tanpa persetujuan Anda, tidak ada data yang dikirim ke layanan AI. Bila '
        'Anda setuju, ARTA mengirim pertanyaan dan percakapan Anda, nama dompet '
        'dan kategori, angka yang dihitungnya, tujuan Anda beserta isian "Untuk apa" dan '
        '"Yang dipakai sekarang", isian "Biaya hidup sebulan" dan "Penghasilan ke depan", yang Anda simpan di "Yang ARTA tahu tentang Anda", serta catatan transaksi, nama merchant, dan ringkasan '
        'periode. Isi Jeda beli tidak dikirim. Catatan dan ringkasan itu juga dikirim tanpa menunggu Anda '
        'bertanya, untuk dibuatkan indeks pencarian yang disimpan di server '
        'ARTA dan dihapus bila persetujuan dicabut. Setelah satu '
        'minggu, periode, atau tahun berakhir, total serta nama dan angka kategorinya juga dikirim tanpa menunggu Anda, '
        'untuk ditulis menjadi insight. Penerimanya OpenRouter dan penyedia model bahasa yang '
        'dipilihnya, bisa di luar Indonesia. ARTA meminta hanya penyedia yang '
        'tidak menyimpan isinya dan tidak memakainya untuk melatih model. '
        'Bila Anda juga menyalakan Cari di internet, kata kunci seperti nama '
        'barang dikirim lewat OpenRouter ke mesin pencari Exa, yang bisa '
        'menyimpannya. Catatan, saldo, dan percakapan Anda tidak ikut dikirim '
        'ke sana. Pilihan ini mati sampai Anda menyalakannya. '
        'OpenRouter memeriksa semua permintaan untuk mencari konten pelecehan '
        'anak, dan bisa menyimpan yang dicurigai bila hukum mewajibkannya. '
        'Persetujuan bisa dicabut kapan saja di Akun, Privasi dan AI. '
        'Percakapannya disimpan di server ARTA sampai Anda menghapusnya di '
        'Tanya ARTA, juga setelah persetujuan dicabut. Yang diingat bisa Anda ubah dan hapus kapan saja. Insight disimpan sampai '
        'akun Anda dihapus. ARTA mencatat jumlah pertanyaan, insight, pencarian internet, dan biayanya per hari untuk membatasi pemakaian.',
  ),
  (
    'Siapa yang bisa melihat',
    'Di aplikasi, catatan keuangan Anda hanya tampil untuk Anda. Pengelola '
        'melihat nama, email, tanggal daftar, dan status akun untuk menyetujui '
        'pendaftaran. Pengelola juga memegang server dan databasenya, dan '
        'hanya membukanya untuk perawatan atau atas permintaan Anda.',
  ),
  (
    'Layanan pihak lain',
    'Brevo mengirim email ARTA, jadi alamat email Anda melewati layanannya. '
        'Cloudflare menyajikan versi web. Cek pembaruan di Android bertanya dan '
        'mengunduh dari GitHub, yang melihat alamat IP Anda tetapi tidak menerima data akun. '
        'Traktir kopi membuka halaman Saweria. Yang Anda isi di sana diterima '
        'Saweria, dan ARTA tidak mengirim data apa pun ke sana. '
        'Data Anda sendiri berada di server '
        'yang disewa ARTA. Salinan cadangannya juga disimpan di Google Drive '
        'milik pengelola, dan dienkripsi sebelum dikirim, jadi Google tidak '
        'bisa membaca isinya. Alamat IP dipakai sesaat untuk membatasi percobaan '
        'masuk.',
  ),
  (
    'Di perangkat Anda',
    'ARTA menyimpan salinan data di HP atau browser supaya tetap bisa dipakai '
        'tanpa internet. Salinan itu dihapus saat Anda memilih Keluar. Siapa '
        'pun yang bisa membuka perangkat Anda bisa melihatnya, jadi pakai '
        'kunci layar.',
  ),
  (
    'Berapa lama',
    'Selama akun Anda ada. Begitu Anda menghapus akun, datanya langsung hilang '
        'dari server, dan dari salinan cadangan paling lama 30 hari kemudian. '
        'Pendaftaran yang emailnya tidak diverifikasi dihapus setelah 7 hari.',
  ),
  (
    'Hak Anda',
    'Anda bisa mengubah catatan kapan saja. Di halaman Akun, Anda bisa '
        'mengunduh semua data, mengeluarkan perangkat, dan menghapus akun. '
        'Kalau tidak bisa masuk, kirim permintaannya ke alamat di bawah.',
  ),
];

/// Open to everyone, also before they have an account.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: ArtaPage(
        title: 'Kebijakan privasi',
        onBack: () => context.canPop() ? context.pop() : context.go('/'),
        children: [
          PanelColumns(
            children: [
              for (final (title, body) in [
                ..._sections,
                (
                  'Hubungi ARTA',
                  '${AppConfig.contactEmail}\n${AppConfig.contactPlace}',
                ),
              ])
                Panel(child: _Section(title, body)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Text(
              'Terakhir diperbarui 1 Januari 2027',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: artaColors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.body);

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Semantics(header: true, child: Text(title, style: text.titleMedium)),
        SelectableText(
          body,
          style: text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant),
          textAlign: prose(context),
        ),
      ],
    );
  }
}
