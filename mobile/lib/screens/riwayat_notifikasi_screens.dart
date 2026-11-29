import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../auth_provider.dart';
import '../utils.dart';

/// Fitur 12: riwayat pemesanan (User: milik sendiri, Admin: untuk kamar di kosnya).
class RiwayatScreen extends StatelessWidget {
  const RiwayatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Pemesanan')),
      body: AsyncBody(
        loader: () => Api.get('/pemesanan'),
        builder: (context, data, reload) {
          final list = (data as List).cast<Map>();
          return RefreshIndicator(
            onRefresh: reload,
            child: list.isEmpty
                ? const EmptyState(icon: Icons.history, text: 'Belum ada riwayat pemesanan.')
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: list.length,
                    itemBuilder: (_, i) => PemesananCard(p: list[i], showPenyewa: isAdmin),
                  ),
          );
        },
      ),
    );
  }
}

class PemesananCard extends StatelessWidget {
  final Map p;
  final bool showPenyewa;
  final Widget? actions;
  const PemesananCard({super.key, required this.p, this.showPenyewa = false, this.actions});

  @override
  Widget build(BuildContext context) {
    final kamar = p['kamar'] as Map?;
    final kos = kamar?['kos'] as Map?;
    final penyewa = p['penyewa'] as Map?;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text('Kamar ${kamar?['nomor_kamar'] ?? '-'} • ${kos?['nama_kos'] ?? ''}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            StatusChip('${p['status_pemesanan']}'),
          ]),
          const SizedBox(height: 6),
          if (showPenyewa && penyewa != null)
            Text('Penyewa: ${penyewa['nama_lengkap']} (${penyewa['no_telepon']})'),
          Text('Mulai sewa: ${tgl(p['tanggal_mulai_sewa'])} • ${p['durasi_sewa']} bulan'),
          Text('Total: ${rupiah(p['total_harga'])}', style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('Diajukan: ${tgl(p['tanggal_pemesanan'])}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          if ((p['catatan'] ?? '').toString().isNotEmpty) Text('Catatan: ${p['catatan']}'),
          if (p['status_pemesanan'] == 'ditolak' && (p['alasan_penolakan'] ?? '').toString().isNotEmpty)
            Text('Alasan penolakan: ${p['alasan_penolakan']}', style: TextStyle(color: Colors.red.shade700)),
          if (actions != null) ...[const SizedBox(height: 8), actions!],
        ]),
      ),
    );
  }
}

/// Fitur 11: notifikasi status pemesanan. Membuka layar ini menandai notifikasi sudah dibaca.
class NotifikasiScreen extends StatelessWidget {
  const NotifikasiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: AsyncBody(
        loader: () => Api.get('/notifikasi'),
        builder: (context, data, reload) {
          final list = (data as List).cast<Map>();
          return RefreshIndicator(
            onRefresh: reload,
            child: list.isEmpty
                ? const EmptyState(icon: Icons.notifications_none, text: 'Belum ada notifikasi.')
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final n = list[i];
                      final baru = n['status_baca'] == 'belum';
                      return ListTile(
                        tileColor: baru ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.4) : null,
                        leading: Icon(baru ? Icons.notifications_active : Icons.notifications_none),
                        title: Text('${n['judul']}', style: TextStyle(fontWeight: baru ? FontWeight.bold : FontWeight.normal)),
                        subtitle: Text('${n['pesan']}\n${tgl(n['tanggal_kirim'])}'),
                        isThreeLine: true,
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
