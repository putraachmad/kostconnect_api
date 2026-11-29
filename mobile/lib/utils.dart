import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'config.dart';

final _rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

num toNum(dynamic v) => v is num ? v : (num.tryParse(v?.toString() ?? '') ?? 0);

String rupiah(dynamic v) => _rp.format(toNum(v));

String tgl(dynamic v) {
  final d = DateTime.tryParse(v?.toString() ?? '');
  return d == null ? '-' : DateFormat('d MMM yyyy').format(d.toLocal());
}

/// URL foto dari Laravel memakai APP_URL; ganti host-nya dengan alamat server yang dipakai aplikasi.
String? fixUrl(dynamic u) {
  if (u == null) return null;
  final p = Uri.tryParse(u.toString());
  if (p == null) return null;
  return '${Config.origin}${p.path}';
}

void snack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(msg),
    backgroundColor: error ? Colors.red.shade700 : null,
  ));
}

Future<bool> confirm(BuildContext context, String title, String message) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Ya')),
      ],
    ),
  );
  return r ?? false;
}

class FieldSpec {
  final String key;
  final String label;
  final String initial;
  final bool required;
  final int lines;
  const FieldSpec(this.key, this.label, {this.initial = '', this.required = false, this.lines = 1});
}

/// Dialog form sederhana; mengembalikan Map key -> nilai, atau null jika dibatalkan.
Future<Map<String, String>?> formDialog(BuildContext context, String title, List<FieldSpec> fields) {
  return showDialog<Map<String, String>>(
    context: context,
    builder: (c) => _FormDialog(title: title, fields: fields),
  );
}

class _FormDialog extends StatefulWidget {
  final String title;
  final List<FieldSpec> fields;
  const _FormDialog({required this.title, required this.fields});

  @override
  State<_FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<_FormDialog> {
  final _form = GlobalKey<FormState>();
  late final List<TextEditingController> _c =
      widget.fields.map((f) => TextEditingController(text: f.initial)).toList();

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < widget.fields.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextFormField(
                  controller: _c[i],
                  maxLines: widget.fields[i].lines,
                  decoration: InputDecoration(labelText: widget.fields[i].label, border: const OutlineInputBorder()),
                  validator: widget.fields[i].required
                      ? (v) => (v == null || v.trim().isEmpty) ? '${widget.fields[i].label} wajib diisi' : null
                      : null,
                ),
              ),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            Navigator.pop(context, {
              for (var i = 0; i < widget.fields.length; i++) widget.fields[i].key: _c[i].text.trim(),
            });
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

/// Memuat data async dengan state loading / error (+ tombol coba lagi).
class AsyncBody extends StatefulWidget {
  final Future<dynamic> Function() loader;
  final Widget Function(BuildContext context, dynamic data, Future<void> Function() reload) builder;

  const AsyncBody({super.key, required this.loader, required this.builder});

  @override
  State<AsyncBody> createState() => _AsyncBodyState();
}

class _AsyncBodyState extends State<AsyncBody> {
  late Future<dynamic> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.loader();
  }

  Future<void> _reload() async {
    final f = widget.loader();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<dynamic>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
                const SizedBox(height: 12),
                Text(snap.error.toString(), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: _reload, child: const Text('Coba lagi')),
              ]),
            ),
          );
        }
        return widget.builder(context, snap.data, _reload);
      },
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => ListView(children: [
        const SizedBox(height: 120),
        Icon(icon, size: 56, color: Colors.grey),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
        ),
      ]);
}

class NetImage extends StatelessWidget {
  final dynamic url;
  final double? width;
  final double? height;
  const NetImage(this.url, {super.key, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    final u = fixUrl(url);
    Widget ph() => Container(
          width: width,
          height: height,
          color: Colors.blueGrey.shade50,
          child: const Icon(Icons.bed_outlined, size: 36, color: Colors.blueGrey),
        );
    if (u == null) return ph();
    return Image.network(u, width: width, height: height, fit: BoxFit.cover, errorBuilder: (_, __, ___) => ph());
  }
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'tersedia' || 'diterima' => Colors.green.shade700,
      'terisi' || 'ditolak' => Colors.red.shade700,
      _ => Colors.orange.shade800, // perawatan, menunggu
    };
    final label = status.isEmpty ? '-' : status[0].toUpperCase() + status.substring(1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}
