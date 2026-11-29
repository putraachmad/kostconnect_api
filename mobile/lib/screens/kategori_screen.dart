import 'package:flutter/material.dart';

import '../api.dart';
import '../utils.dart';

/// Fitur 3: User melihat, Admin mengelola kategori dan tipe kamar (master data).
class KategoriScreen extends StatefulWidget {
  final bool isAdmin;
  const KategoriScreen({super.key, required this.isAdmin});

  @override
  State<KategoriScreen> createState() => _KategoriScreenState();
}

class _KategoriScreenState extends State<KategoriScreen> {
  int _ver = 0;

  void _refresh() => setState(() => _ver++);

  Future<void> _run(Future<dynamic> Function() action, String okMsg) async {
    try {
      await action();
      if (mounted) snack(context, okMsg);
      _refresh();
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    }
  }

  Future<void> _formKategori([Map? k]) async {
    final r = await formDialog(context, k == null ? 'Tambah Kategori' : 'Ubah Kategori', [
      FieldSpec('nama_kategori', 'Nama kategori', initial: '${k?['nama_kategori'] ?? ''}', required: true),
      FieldSpec('deskripsi', 'Deskripsi', initial: '${k?['deskripsi'] ?? ''}', lines: 2),
    ]);
    if (r == null) return;
    await _run(
      () => k == null ? Api.post('/kategori', r) : Api.put('/kategori/${k['id_kategori']}', r),
      'Kategori disimpan.',
    );
  }

  Future<void> _formTipe(Map kategori, [Map? t]) async {
    final r = await formDialog(context, t == null ? 'Tambah Tipe' : 'Ubah Tipe', [
      FieldSpec('nama_tipe', 'Nama tipe', initial: '${t?['nama_tipe'] ?? ''}', required: true),
      FieldSpec('ukuran', 'Ukuran (mis. 3x4 m)', initial: '${t?['ukuran'] ?? ''}'),
      FieldSpec('deskripsi', 'Deskripsi', initial: '${t?['deskripsi'] ?? ''}', lines: 2),
    ]);
    if (r == null) return;
    final body = {...r, 'id_kategori': kategori['id_kategori']};
    await _run(
      () => t == null ? Api.post('/tipe', body) : Api.put('/tipe/${t['id_tipe']}', body),
      'Tipe disimpan.',
    );
  }

  Future<void> _hapusKategori(Map k) async {
    if (!await confirm(context, 'Hapus kategori', 'Hapus kategori ${k['nama_kategori']}?')) return;
    await _run(() => Api.delete('/kategori/${k['id_kategori']}'), 'Kategori dihapus.');
  }

  Future<void> _hapusTipe(Map t) async {
    if (!await confirm(context, 'Hapus tipe', 'Hapus tipe ${t['nama_tipe']}?')) return;
    await _run(() => Api.delete('/tipe/${t['id_tipe']}'), 'Tipe dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final admin = widget.isAdmin;
    return Scaffold(
      appBar: AppBar(title: Text(admin ? 'Kelola Kategori dan Tipe' : 'Kategori dan Tipe Kamar')),
      floatingActionButton: admin
          ? FloatingActionButton.extended(
              onPressed: () => _formKategori(), icon: const Icon(Icons.add), label: const Text('Kategori'))
          : null,
      body: AsyncBody(
        key: ValueKey(_ver),
        loader: () => Api.get('/kategori'),
        builder: (context, data, reload) {
          final list = (data as List).cast<Map>();
          return RefreshIndicator(
            onRefresh: reload,
            child: list.isEmpty
                ? const EmptyState(icon: Icons.category_outlined, text: 'Belum ada kategori kamar.')
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final k = list[i];
                      final tipe = (k['tipe'] as List).cast<Map>();
                      return Card(
                        child: ExpansionTile(
                          initiallyExpanded: true,
                          title: Text('${k['nama_kategori']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: (k['deskripsi'] ?? '').toString().isEmpty ? null : Text('${k['deskripsi']}'),
                          children: [
                            if (tipe.isEmpty)
                              const ListTile(title: Text('Belum ada tipe.', style: TextStyle(color: Colors.grey))),
                            for (final t in tipe)
                              ListTile(
                                dense: true,
                                leading: const Icon(Icons.straighten),
                                title: Text('${t['nama_tipe']}'),
                                subtitle: Text([
                                  if ((t['ukuran'] ?? '').toString().isNotEmpty) '${t['ukuran']}',
                                  if ((t['deskripsi'] ?? '').toString().isNotEmpty) '${t['deskripsi']}',
                                ].join(' • ')),
                                trailing: admin
                                    ? PopupMenuButton<String>(
                                        onSelected: (v) => v == 'ubah' ? _formTipe(k, t) : _hapusTipe(t),
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                                          PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                                        ],
                                      )
                                    : null,
                              ),
                            if (admin)
                              OverflowBar(children: [
                                TextButton.icon(
                                    onPressed: () => _formTipe(k), icon: const Icon(Icons.add), label: const Text('Tipe')),
                                TextButton(onPressed: () => _formKategori(k), child: const Text('Ubah kategori')),
                                TextButton(
                                  onPressed: () => _hapusKategori(k),
                                  style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
                                  child: const Text('Hapus'),
                                ),
                              ]),
                          ],
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
