import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../auth_provider.dart';
import '../utils.dart';
import 'kategori_screen.dart';

/// Fitur 4 & 5: daftar kamar (foto, harga), pencarian, dan filter. (User)
class KamarListScreen extends StatefulWidget {
  const KamarListScreen({super.key});

  @override
  State<KamarListScreen> createState() => _KamarListScreenState();
}

class _KamarListScreenState extends State<KamarListScreen> {
  final _search = TextEditingController();
  String _q = '';
  Map<String, String> _filter = {};
  List _kategori = [];

  @override
  void initState() {
    super.initState();
    Api.get('/kategori').then((v) {
      if (mounted) setState(() => _kategori = v as List);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilter() async {
    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(kategori: _kategori, initial: _filter),
    );
    if (result != null) setState(() => _filter = result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cari Kamar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.category_outlined),
            tooltip: 'Kategori dan Tipe',
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const KategoriScreen(isAdmin: false))),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) => setState(() => _q = v.trim()),
                decoration: InputDecoration(
                  hintText: 'Cari nomor kamar, tipe, atau nama kos',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
                  contentPadding: EdgeInsets.zero,
                  suffixIcon: _q.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _search.clear();
                            setState(() => _q = '');
                          }),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: _filter.isNotEmpty,
              label: Text('${_filter.length}'),
              child: IconButton.filledTonal(icon: const Icon(Icons.tune), onPressed: _openFilter),
            ),
          ]),
        ),
        Expanded(
          child: AsyncBody(
            key: ValueKey('$_q|$_filter'),
            loader: () => Api.get('/kamar', query: {'q': _q, ..._filter}),
            builder: (context, data, reload) {
              final list = (data as List).cast<Map>();
              return RefreshIndicator(
                onRefresh: reload,
                child: list.isEmpty
                    ? const EmptyState(icon: Icons.search_off, text: 'Kamar tidak ditemukan. Ubah kata kunci atau filter.')
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: list.length,
                        itemBuilder: (_, i) => KamarCard(
                          kamar: list[i],
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => KamarDetailScreen(id: list[i]['id_kamar'] as int)),
                          ),
                        ),
                      ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class KamarCard extends StatelessWidget {
  final Map kamar;
  final VoidCallback onTap;
  final Widget? trailing;
  const KamarCard({super.key, required this.kamar, required this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    final tipe = kamar['tipe'] as Map?;
    final kat = tipe?['kategori'] as Map?;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        child: Row(children: [
          NetImage(kamar['foto_utama_url'], width: 110, height: 110),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Kamar ${kamar['nomor_kamar']} • ${kamar['kos']?['nama_kos'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text('${kat?['nama_kategori'] ?? ''} • ${tipe?['nama_tipe'] ?? ''}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 6),
                Text('${rupiah(kamar['harga_per_bulan'])}/bulan',
                    style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                StatusChip('${kamar['status_ketersediaan']}'),
              ]),
            ),
          ),
          if (trailing != null) trailing!,
        ]),
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  final List kategori;
  final Map<String, String> initial;
  const _FilterSheet({required this.kategori, required this.initial});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  String? _kat, _tipe, _status;
  late final TextEditingController _min = TextEditingController(text: widget.initial['harga_min'] ?? '');
  late final TextEditingController _max = TextEditingController(text: widget.initial['harga_max'] ?? '');

  @override
  void initState() {
    super.initState();
    _kat = widget.initial['id_kategori'];
    _tipe = widget.initial['id_tipe'];
    _status = widget.initial['status'];
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  List<Map> get _tipeOptions {
    final out = <Map>[];
    for (final k in widget.kategori) {
      if (_kat == null || '${k['id_kategori']}' == _kat) out.addAll((k['tipe'] as List).cast<Map>());
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Filter Kamar', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _kat,
            decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
            items: [
              const DropdownMenuItem(value: null, child: Text('Semua kategori')),
              for (final k in widget.kategori)
                DropdownMenuItem(value: '${k['id_kategori']}', child: Text('${k['nama_kategori']}')),
            ],
            onChanged: (v) => setState(() {
              _kat = v;
              _tipe = null;
            }),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _tipe,
            decoration: const InputDecoration(labelText: 'Tipe', border: OutlineInputBorder()),
            items: [
              const DropdownMenuItem(value: null, child: Text('Semua tipe')),
              for (final t in _tipeOptions)
                DropdownMenuItem(value: '${t['id_tipe']}', child: Text('${t['nama_tipe']} (${t['ukuran'] ?? '-'})')),
            ],
            onChanged: (v) => setState(() => _tipe = v),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _min,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Harga min', border: OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _max,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Harga maks', border: OutlineInputBorder()),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Ketersediaan', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: null, child: Text('Semua')),
              DropdownMenuItem(value: 'tersedia', child: Text('Tersedia')),
              DropdownMenuItem(value: 'terisi', child: Text('Terisi')),
              DropdownMenuItem(value: 'perawatan', child: Text('Perawatan')),
            ],
            onChanged: (v) => setState(() => _status = v),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: OutlinedButton(onPressed: () => Navigator.pop(context, <String, String>{}), child: const Text('Reset')),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.pop(context, <String, String>{
                  if (_kat != null) 'id_kategori': _kat!,
                  if (_tipe != null) 'id_tipe': _tipe!,
                  if (_min.text.trim().isNotEmpty) 'harga_min': _min.text.trim(),
                  if (_max.text.trim().isNotEmpty) 'harga_max': _max.text.trim(),
                  if (_status != null) 'status': _status!,
                }),
                child: const Text('Terapkan'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// Fitur 6: detail kamar beserta foto dan fasilitas.
class KamarDetailScreen extends StatelessWidget {
  final int id;
  const KamarDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Kamar')),
      body: AsyncBody(
        loader: () => Api.get('/kamar/$id'),
        builder: (context, data, reload) {
          final k = data as Map;
          final foto = (k['foto'] as List).cast<Map>();
          final tipe = k['tipe'] as Map?;
          final kat = tipe?['kategori'] as Map?;
          final kos = k['kos'] as Map?;
          final fas = (k['fasilitas'] as List).cast<Map>();
          final tersedia = k['status_ketersediaan'] == 'tersedia';

          return Column(children: [
            Expanded(
              child: ListView(children: [
                SizedBox(
                  height: 240,
                  child: foto.isEmpty
                      ? const NetImage(null, width: double.infinity, height: 240)
                      : PageView(children: [for (final f in foto) NetImage(f['url'], width: double.infinity, height: 240)]),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(
                        child: Text('Kamar ${k['nomor_kamar']} • ${kos?['nama_kos'] ?? ''}',
                            style: Theme.of(context).textTheme.titleLarge),
                      ),
                      StatusChip('${k['status_ketersediaan']}'),
                    ]),
                    const SizedBox(height: 4),
                    Text('${rupiah(k['harga_per_bulan'])} / bulan',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(height: 12),
                    _row(Icons.category_outlined, 'Kategori', '${kat?['nama_kategori'] ?? '-'}'),
                    _row(Icons.straighten, 'Tipe', '${tipe?['nama_tipe'] ?? '-'} (${tipe?['ukuran'] ?? '-'})'),
                    _row(Icons.place_outlined, 'Lokasi', '${kos?['alamat'] ?? '-'}'),
                    if ((k['deskripsi'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text('${k['deskripsi']}'),
                    ],
                    const SizedBox(height: 16),
                    Text('Fasilitas', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (fas.isEmpty)
                      const Text('Belum ada data fasilitas.', style: TextStyle(color: Colors.grey))
                    else
                      Wrap(spacing: 8, runSpacing: 6, children: [
                        for (final f in fas) Chip(avatar: const Icon(Icons.check, size: 16), label: Text('${f['nama_fasilitas']}')),
                      ]),
                  ]),
                ),
              ]),
            ),
            if (!isAdmin)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.event_available),
                      onPressed: tersedia
                          ? () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => PemesananFormScreen(kamar: k)))
                          : null,
                      label: Text(tersedia ? 'Ajukan Pemesanan' : 'Kamar tidak tersedia'),
                    ),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }

  Widget _row(IconData i, String l, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 18, color: Colors.grey),
          const SizedBox(width: 8),
          SizedBox(width: 70, child: Text(l, style: const TextStyle(color: Colors.grey))),
          Expanded(child: Text(v)),
        ]),
      );
}

/// Fitur 7: form pengajuan pemesanan kamar.
class PemesananFormScreen extends StatefulWidget {
  final Map kamar;
  const PemesananFormScreen({super.key, required this.kamar});

  @override
  State<PemesananFormScreen> createState() => _PemesananFormScreenState();
}

class _PemesananFormScreenState extends State<PemesananFormScreen> {
  DateTime? _mulai;
  final _durasi = TextEditingController(text: '1');
  final _catatan = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _durasi.dispose();
    _catatan.dispose();
    super.dispose();
  }

  int get _bulan => int.tryParse(_durasi.text) ?? 0;

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _mulai ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (d != null) setState(() => _mulai = d);
  }

  Future<void> _kirim() async {
    if (_mulai == null) return snack(context, 'Pilih tanggal mulai sewa.', error: true);
    if (_bulan < 1) return snack(context, 'Durasi sewa minimal 1 bulan.', error: true);

    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await Api.post('/pemesanan', {
        'id_kamar': widget.kamar['id_kamar'],
        'tanggal_mulai_sewa': DateFormat('yyyy-MM-dd').format(_mulai!),
        'durasi_sewa': _bulan,
        'catatan': _catatan.text.trim(),
      });
      nav.popUntil((r) => r.isFirst);
      messenger.showSnackBar(const SnackBar(content: Text('Pengajuan berhasil dikirim. Menunggu konfirmasi pemilik kos.')));
    } catch (e) {
      if (mounted) snack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = toNum(widget.kamar['harga_per_bulan']) * _bulan;
    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan Pemesanan')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.meeting_room),
            title: Text('Kamar ${widget.kamar['nomor_kamar']} • ${widget.kamar['kos']?['nama_kos'] ?? ''}'),
            subtitle: Text('${rupiah(widget.kamar['harga_per_bulan'])} / bulan'),
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: _pilihTanggal,
          child: InputDecorator(
            decoration: const InputDecoration(
                labelText: 'Tanggal mulai sewa', border: OutlineInputBorder(), suffixIcon: Icon(Icons.calendar_today)),
            child: Text(_mulai == null ? 'Pilih tanggal' : DateFormat('d MMMM yyyy').format(_mulai!)),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _durasi,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'Durasi sewa (bulan)', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _catatan,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Catatan (opsional)', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 16),
        Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Total harga'),
              Text(rupiah(total), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _kirim,
          child: _busy
              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Kirim Pengajuan'),
        ),
      ]),
    );
  }
}
