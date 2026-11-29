import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../auth_provider.dart';
import '../utils.dart';
import 'kategori_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('KostConnect'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
            onPressed: () async {
              if (await confirm(context, 'Keluar', 'Yakin ingin keluar dari akun?')) {
                await auth.logout();
              }
            },
          ),
        ],
      ),
      body: AsyncBody(
        loader: () => Api.get('/dashboard'),
        builder: (context, data, reload) {
          final kos = (data['kos'] as List).cast<Map>();
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Halo, ${auth.nama}', style: Theme.of(context).textTheme.titleLarge),
                Text(auth.isAdmin ? 'Admin / Pemilik Kos' : 'Pencari Kos', style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 12),
                Row(children: [
                  _stat(context, Icons.hourglass_top, '${data['pemesanan_menunggu']}',
                      auth.isAdmin ? 'Pesanan menunggu' : 'Pengajuan menunggu'),
                  const SizedBox(width: 12),
                  _stat(context, Icons.notifications_active_outlined, '${data['notifikasi_belum_dibaca']}', 'Notifikasi baru'),
                ]),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.category_outlined),
                    title: Text(auth.isAdmin ? 'Kelola Kategori dan Tipe Kamar' : 'Kategori dan Tipe Kamar'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => KategoriScreen(isAdmin: auth.isAdmin))),
                  ),
                ),
                const SizedBox(height: 8),
                Text('Informasi Kos', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (kos.isEmpty)
                  const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Belum ada data kos.')))
                else
                  for (final k in kos) _kosCard(k),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _stat(BuildContext context, IconData icon, String value, String label) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ]),
              ),
            ]),
          ),
        ),
      );

  Widget _kosCard(Map k) {
    final min = k['kamar_min_harga_per_bulan'];
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        NetImage(k['foto_url'], width: double.infinity, height: 150),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${k['nama_kos']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('${k['alamat']}', style: const TextStyle(color: Colors.grey)),
            if ((k['deskripsi'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('${k['deskripsi']}'),
            ],
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: [
              Chip(label: Text('Kos ${k['jenis_kos']}'), visualDensity: VisualDensity.compact),
              Chip(
                  label: Text('${k['kamar_tersedia_count']} dari ${k['kamar_count']} kamar tersedia'),
                  visualDensity: VisualDensity.compact),
              if (min != null) Chip(label: Text('Mulai ${rupiah(min)}/bulan'), visualDensity: VisualDensity.compact),
            ]),
          ]),
        ),
      ]),
    );
  }
}
