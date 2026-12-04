import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// Explains what Monetra stores and where.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    const List<(String, String)> sections = <(String, String)>[
      (
        'Ringkasan',
        'Monetra adalah aplikasi pencatatan keuangan yang bekerja sepenuhnya '
            'luring. Tidak ada akun, tidak ada login, dan tidak ada server '
            'yang menerima data keuanganmu.',
      ),
      (
        'Data yang disimpan',
        'Transaksi, kategori, anggaran, target tabungan, dan pengaturan '
            'disimpan di database SQLite pada penyimpanan internal aplikasi di '
            'perangkat ini. Nominal disimpan sebagai bilangan bulat rupiah.',
      ),
      (
        'Yang tidak kami kumpulkan',
        'Monetra tidak mengumpulkan nama, email, nomor telepon, lokasi, '
            'kontak, maupun data keuanganmu. Tidak ada Firebase, tidak ada '
            'analitik, dan tidak ada iklan.',
      ),
      (
        'Izin Android',
        'Notifikasi digunakan hanya untuk pengingat lokal yang kamu aktifkan '
            '(mencatat transaksi, memeriksa anggaran, evaluasi mingguan, dan '
            'target tabungan). Galeri hanya dibuka saat kamu memilih foto '
            'profil, dan file hanya dibaca saat kamu memilih backup.',
      ),
      (
        'Berbagi data',
        'File CSV atau backup hanya dikirim ketika kamu sendiri memilih untuk '
            'membagikannya lewat menu ekspor. Monetra tidak mengunggah apa pun '
            'secara otomatis.',
      ),
      (
        'Kehilangan data',
        'Data lokal akan terhapus jika aplikasi dihapus atau data aplikasi '
            'dibersihkan dari pengaturan Android. Karena itu gunakan fitur '
            'backup secara berkala dan simpan file backup di tempat aman.',
      ),
      (
        'Kunci aplikasi',
        'PIN opsional disimpan sebagai hash SHA-256 dengan salt di perangkat. '
            'PIN asli tidak pernah disimpan dan tidak dapat dipulihkan. Jika PIN '
            'lupa, data harus dihapus melalui pengaturan Android.',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Kebijakan privasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.emerald.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.emerald.withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.shield_rounded,
                  color: AppColors.emerald,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Offline-first. Datamu tetap di perangkatmu.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.emerald,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          for (final (String title, String body) in sections) ...<Widget>[
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(body, style: theme.textTheme.bodySmall?.copyWith(height: 1.6)),
            const SizedBox(height: 18),
          ],
          Center(
            child: Text(
              'Monetra versi 1.0.0',
              style: theme.textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }
}
