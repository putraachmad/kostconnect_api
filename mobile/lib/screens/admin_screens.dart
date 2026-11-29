import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../utils.dart';
import 'kamar_screens.dart';
import 'riwayat_notifikasi_screens.dart';

/// Fitur 8 & 10: Admin mengelola data kamar dan status ketersediaan.
class KelolaKamarScreen extends StatefulWidget {
  const KelolaKamarScreen({super.key});

  @override
  State<KelolaKamarScreen> createState() => _KelolaKamarScreenState();
}

class _KelolaKamarScreenState extends State<KelolaKamarScreen> {
  int _ver = 0;

  void _refresh() => setState(() => _ver++);

  Future<void> _openForm([Map? kamar]) async {
    final ok = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => KamarFormScreen(kamar: kamar)));
    if (ok == true) _refresh();
  }

  Future<void> _ubahStatus(Map k) async {
    final pilih = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text('Status kamar ${k['nomor_kamar']}'),
        children: [
          for (final s in const ['tersedia', 'terisi', 'perawatan'])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, s),
              child: Row(children: [
                Icon(k['status_ketersediaan'] == s ? Icons.radio_button_checked : Icons.radio_button_off, size: 20),
                const SizedBox(width: 10),
                Text(s[0].toUpperCase() + s.substring(1)),
              ]),
            ),
        ],
      ),
    );
    if (pilih == null || pilih == k['status_ketersediaan']) return;
    try {
      await Api.patch('/kamar/${k['id_kamar']}/status', {'status_ketersediaan': pilih});
      if (mounted) snack(context, 'Status kamar diperbarui.');
      _refresh();
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    }
  }

  Future<void> _hapus(Map k) async {
    if (!await confirm(context, 'Hapus kamar', 'Hapus kamar ${k['nomor_kamar']}? Tindakan ini tidak dapat dibatalkan.')) return;
    try {
      await Api.delete('/kamar/${k['id_kamar']}');
      if (mounted) snack(context, 'Kamar dihapus.');
      _refresh();
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Kamar')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kamar'),
      ),
      body: AsyncBody(
        key: ValueKey(_ver),
        loader: () => Api.get('/kamar'),
        builder: (context, data, reload) {
          final list = (data as List).cast<Map>();
          return RefreshIndicator(
            onRefresh: reload,
            child: list.isEmpty
                ? const EmptyState(icon: Icons.meeting_room_outlined, text: 'Belum ada kamar. Tekan "Tambah Kamar".')
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final k = list[i];
                      return KamarCard(
                        kamar: k,
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => KamarDetailScreen(id: k['id_kamar'] as int))),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'ubah') _openForm(k);
                            if (v == 'status') _ubahStatus(k);
                            if (v == 'hapus') _hapus(k);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'ubah', child: Text('Ubah data')),
                            PopupMenuItem(value: 'status', child: Text('Ubah status ketersediaan')),
                            PopupMenuItem(value: 'hapus', child: Text('Hapus')),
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

/// Form tambah/ubah kamar (tipe, nomor, harga, fasilitas, foto).
class KamarFormScreen extends StatelessWidget {
  final Map? kamar;
  const KamarFormScreen({super.key, this.kamar});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(kamar == null ? 'Tambah Kamar' : 'Ubah Kamar')),
      body: AsyncBody(
        loader: () => Future.wait([Api.get('/kos-saya'), Api.get('/kategori'), Api.get('/fasilitas')]),
        builder: (context, data, reload) {
          final d = data as List;
          return _KamarForm(kos: d[0] as List, kategori: d[1] as List, fasilitas: d[2] as List, kamar: kamar);
        },
      ),
    );
  }
}

class _KamarForm extends StatefulWidget {
  final List kos, kategori, fasilitas;
  final Map? kamar;
  const _KamarForm({required this.kos, required this.kategori, required this.fasilitas, this.kamar});

  @override
  State<_KamarForm> createState() => _KamarFormState();
}

class _KamarFormState extends State<_KamarForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nomor;
  late final TextEditingController _harga;
  late final TextEditingController _desk;
  int? _idKos;
  int? _idTipe;
  String _status = 'tersedia';
  final Set<int> _fas = {};
  final List<File> _fotoBaru = [];
  late List<Map> _fotoLama;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final k = widget.kamar;
    _nomor = TextEditingController(text: '${k?['nomor_kamar'] ?? ''}');
    _harga = TextEditingController(text: k == null ? '' : toNum(k['harga_per_bulan']).round().toString());
    _desk = TextEditingController(text: '${k?['deskripsi'] ?? ''}');
    _idKos = k?['id_kos'] as int? ?? (widget.kos.length == 1 ? widget.kos.first['id_kos'] as int : null);
    _idTipe = k?['id_tipe'] as int?;
    _status = '${k?['status_ketersediaan'] ?? 'tersedia'}';
    _fotoLama = ((k?['foto'] as List?) ?? []).cast<Map>().toList();
    for (final f in ((k?['fasilitas'] as List?) ?? []).cast<Map>()) {
      _fas.add(f['id_fasilitas'] as int);
    }
  }

  @override
  void dispose() {
    _nomor.dispose();
    _harga.dispose();
    _desk.dispose();
    super.dispose();
  }

  Future<void> _pilihFoto() async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 80);
    if (picked.isNotEmpty) setState(() => _fotoBaru.addAll(picked.map((x) => File(x.path))));
  }

  Future<void> _hapusFotoLama(Map f) async {
    if (!await confirm(context, 'Hapus foto', 'Hapus foto ini dari kamar?')) return;
    try {
      await Api.delete('/foto/${f['id_foto']}');
      setState(() => _fotoLama.remove(f));
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    }
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final nav = Navigator.of(context);
    final fields = <String, String>{
      'id_kos': '$_idKos',
      'id_tipe': '$_idTipe',
      'nomor_kamar': _nomor.text.trim(),
      'harga_per_bulan': _harga.text.trim(),
      'deskripsi': _desk.text.trim(),
      'status_ketersediaan': _status,
    };
    var i = 0;
    for (final id in _fas) {
      fields['fasilitas[$i]'] = '$id';
      i++;
    }
    try {
      if (widget.kamar == null) {
        await Api.multipart('/kamar', fields, _fotoBaru);
      } else {
        await Api.multipart('/kamar/${widget.kamar!['id_kamar']}', fields, _fotoBaru, method: 'PUT');
      }
      nav.pop(true);
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tipeItems = <DropdownMenuItem<int>>[
      for (final k in widget.kategori)
        for (final t in (k['tipe'] as List).cast<Map>())
          DropdownMenuItem(
            value: t['id_tipe'] as int,
            child: Text('${k['nama_kategori']} • ${t['nama_tipe']} (${t['ukuran'] ?? '-'})', overflow: TextOverflow.ellipsis),
          ),
    ];

    return Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        if (widget.kos.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('Anda belum memiliki data kos.', style: TextStyle(color: Colors.red)),
          ),
        DropdownButtonFormField<int>(
          initialValue: _idKos,
          decoration: const InputDecoration(labelText: 'Kos', border: OutlineInputBorder()),
          items: [
            for (final k in widget.kos) DropdownMenuItem(value: k['id_kos'] as int, child: Text('${k['nama_kos']}')),
          ],
          onChanged: (v) => setState(() => _idKos = v),
          validator: (v) => v == null ? 'Pilih kos' : null,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          initialValue: _idTipe,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Kategori dan tipe kamar',
            border: const OutlineInputBorder(),
            helperText: tipeItems.isEmpty ? 'Tambahkan kategori dan tipe terlebih dahulu.' : null,
          ),
          items: tipeItems,
          onChanged: (v) => setState(() => _idTipe = v),
          validator: (v) => v == null ? 'Pilih tipe kamar' : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _nomor,
          maxLength: 10,
          decoration: const InputDecoration(labelText: 'Nomor / kode kamar', border: OutlineInputBorder()),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Nomor kamar wajib diisi' : null,
        ),
        TextFormField(
          controller: _harga,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Harga per bulan (Rp)', border: OutlineInputBorder()),
          validator: (v) => (num.tryParse(v ?? '') == null) ? 'Masukkan harga berupa angka' : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _desk,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Deskripsi', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _status,
          decoration: const InputDecoration(labelText: 'Status ketersediaan', border: OutlineInputBorder()),
          items: const [
            DropdownMenuItem(value: 'tersedia', child: Text('Tersedia')),
            DropdownMenuItem(value: 'terisi', child: Text('Terisi')),
            DropdownMenuItem(value: 'perawatan', child: Text('Perawatan')),
          ],
          onChanged: (v) => setState(() => _status = v ?? 'tersedia'),
        ),
        const SizedBox(height: 16),
        Text('Fasilitas', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final f in widget.fasilitas.cast<Map>())
            FilterChip(
              label: Text('${f['nama_fasilitas']}'),
              selected: _fas.contains(f['id_fasilitas']),
              onSelected: (s) => setState(() => s ? _fas.add(f['id_fasilitas'] as int) : _fas.remove(f['id_fasilitas'])),
            ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Text('Foto kamar', style: Theme.of(context).textTheme.titleMedium)),
          OutlinedButton.icon(onPressed: _pilihFoto, icon: const Icon(Icons.add_photo_alternate_outlined), label: const Text('Tambah foto')),
        ]),
        const SizedBox(height: 8),
        if (_fotoLama.isNotEmpty || _fotoBaru.isNotEmpty)
          SizedBox(
            height: 96,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final f in _fotoLama)
                _thumb(NetImage(f['url'], width: 96, height: 96), f['is_utama'] == true, () => _hapusFotoLama(f)),
              for (final f in _fotoBaru)
                _thumb(Image.file(f, width: 96, height: 96, fit: BoxFit.cover), false, () => setState(() => _fotoBaru.remove(f))),
            ]),
          )
        else
          const Text('Belum ada foto. Foto pertama otomatis menjadi foto utama.', style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy ? null : _simpan,
          child: _busy
              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Simpan'),
        ),
      ]),
    );
  }

  Widget _thumb(Widget img, bool utama, VoidCallback onRemove) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Stack(children: [
          ClipRRect(borderRadius: BorderRadius.circular(8), child: img),
          if (utama)
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
                child: const Text('Utama', style: TextStyle(color: Colors.white, fontSize: 10)),
              ),
            ),
          Positioned(
            right: 0,
            top: 0,
            child: InkWell(
              onTap: onRemove,
              child: const CircleAvatar(radius: 11, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 14, color: Colors.white)),
            ),
          ),
        ]),
      );
}

/// Fitur 9: daftar pemesanan masuk; Admin menerima atau menolak.
class PesananMasukScreen extends StatefulWidget {
  const PesananMasukScreen({super.key});

  @override
  State<PesananMasukScreen> createState() => _PesananMasukScreenState();
}

class _PesananMasukScreenState extends State<PesananMasukScreen> {
  int _ver = 0;

  Future<void> _terima(Map p) async {
    if (!await confirm(context, 'Terima pemesanan',
        'Terima pemesanan kamar ${p['kamar']?['nomor_kamar']}? Status kamar akan menjadi Terisi.')) {
      return;
    }
    try {
      await Api.post('/pemesanan/${p['id_pemesanan']}/terima');
      if (mounted) snack(context, 'Pemesanan diterima. Notifikasi dikirim ke penyewa.');
      setState(() => _ver++);
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    }
  }

  Future<void> _tolak(Map p) async {
    final r = await formDialog(context, 'Tolak pemesanan', const [
      FieldSpec('alasan_penolakan', 'Alasan penolakan', required: true, lines: 3),
    ]);
    if (r == null) return;
    try {
      await Api.post('/pemesanan/${p['id_pemesanan']}/tolak', {'alasan_penolakan': r['alasan_penolakan']});
      if (mounted) snack(context, 'Pemesanan ditolak. Notifikasi dikirim ke penyewa.');
      setState(() => _ver++);
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pemesanan Masuk')),
      body: AsyncBody(
        key: ValueKey(_ver),
        loader: () => Api.get('/pemesanan', query: {'status': 'menunggu'}),
        builder: (context, data, reload) {
          final list = (data as List).cast<Map>();
          return RefreshIndicator(
            onRefresh: reload,
            child: list.isEmpty
                ? const EmptyState(icon: Icons.inbox_outlined, text: 'Tidak ada pemesanan yang menunggu.')
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final p = list[i];
                      return PemesananCard(
                        p: p,
                        showPenyewa: true,
                        actions: Row(children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _tolak(p),
                              icon: const Icon(Icons.close),
                              label: const Text('Tolak'),
                              style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => _terima(p),
                              icon: const Icon(Icons.check),
                              label: const Text('Terima'),
                            ),
                          ),
                        ]),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
