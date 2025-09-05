import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

/// ======
/// CONFIG
/// ======

enum FieldType { text, number, datetime }

class FieldConfig {
  final String key;        // nama kolom di API
  final String label;      // label di UI
  final FieldType type;    // tipe input
  final bool readOnly;     // untuk field yang tidak boleh diubah manual (mis: total auto, atau log)
  FieldConfig(this.key, this.label, this.type, {this.readOnly = false});
}

class ResourceConfig {
  final String title;      // judul tab
  final String endpoint;   // segmen endpoint laravel (tanpa '/api')
  final String idKey;      // nama kolom id (id_obat, id_pasien, dst)
  final IconData icon;     // ikon tab
  final List<FieldConfig> fields;
  final bool creatable;
  final bool updatable;
  final bool deletable;

  const ResourceConfig({
    required this.title,
    required this.endpoint,
    required this.idKey,
    required this.icon,
    required this.fields,
    this.creatable = true,
    this.updatable = true,
    this.deletable = true,
  });
}

/// Semua resource sesuai ERD
final List<ResourceConfig> resources = [
  ResourceConfig(
    title: "Pasien",
    endpoint: "pasien",
    idKey: "id_pasien",
    icon: Icons.person,
    fields: [
      FieldConfig("nama", "Nama", FieldType.text),
      FieldConfig("alamat", "Alamat", FieldType.text),
      FieldConfig("no_hp", "No. HP", FieldType.text),
    ],
  ),
  ResourceConfig(
    title: "Kasir",
    endpoint: "kasir",
    idKey: "id_kasir",
    icon: Icons.badge,
    fields: [
      FieldConfig("nama", "Nama", FieldType.text),
      FieldConfig("username", "Username", FieldType.text),
      FieldConfig("password", "Password", FieldType.text),
    ],
  ),
  ResourceConfig(
    title: "Distributor",
    endpoint: "distributor",
    idKey: "id_distributor",
    icon: Icons.local_shipping,
    fields: [
      FieldConfig("nama", "Nama", FieldType.text),
      FieldConfig("alamat", "Alamat", FieldType.text),
      FieldConfig("no_hp", "No. HP", FieldType.text),
    ],
  ),
  ResourceConfig(
    title: "Obat",
    endpoint: "obat",
    idKey: "id_obat",
    icon: Icons.medication,
    fields: [
      FieldConfig("nama_obat", "Nama Obat", FieldType.text),
      FieldConfig("satuan", "Satuan", FieldType.text),
      FieldConfig("harga", "Harga", FieldType.number),
      FieldConfig("stok", "Stok", FieldType.number),
    ],
  ),
  ResourceConfig(
    title: "Pembelian",
    endpoint: "pembelian",
    idKey: "id_pembelian",
    icon: Icons.shopping_bag,
    fields: [
      FieldConfig("id_distributor", "ID Distributor", FieldType.number),
      FieldConfig("tanggal_beli", "Tanggal Beli", FieldType.datetime),
    ],
  ),
  ResourceConfig(
    title: "Detail Pembelian",
    endpoint: "detail_pembelian",
    idKey: "id_detail_pembelian",
    icon: Icons.receipt_long,
    fields: [
      FieldConfig("id_pembelian", "ID Pembelian", FieldType.number),
      FieldConfig("id_obat", "ID Obat", FieldType.number),
      FieldConfig("harga_beli", "Harga Beli", FieldType.number),
      FieldConfig("jumlah", "Jumlah", FieldType.number),
    ],
  ),
  ResourceConfig(
    title: "Penjualan",
    endpoint: "penjualan",
    idKey: "id_penjualan",
    icon: Icons.point_of_sale,
    fields: [
      FieldConfig("id_pasien", "ID Pasien", FieldType.number),
      FieldConfig("id_kasir", "ID Kasir", FieldType.number),
      FieldConfig("tanggal_jual", "Tanggal Jual", FieldType.datetime),
      FieldConfig("total", "Total", FieldType.number),
    ],
  ),
  ResourceConfig(
    title: "Detail Penjualan",
    endpoint: "detail_penjualan",
    idKey: "id_detail_pembelian", // sesuai nama tabelmu di gambar: apotek_detail_penjualan pakai id_detail_pembelian (cek API)
    icon: Icons.receipt,
    fields: [
      FieldConfig("id_penjualan", "ID Penjualan", FieldType.number),
      FieldConfig("id_obat", "ID Obat", FieldType.number),
      FieldConfig("jumlah", "Jumlah", FieldType.number),
      FieldConfig("harga_jual", "Harga Jual", FieldType.number),
    ],
  ),
  ResourceConfig(
    title: "Log Stok",
    endpoint: "log_stok",
    idKey: "id_log",
    icon: Icons.history,
    fields: [
      FieldConfig("id_obat", "ID Obat", FieldType.number, readOnly: true),
      FieldConfig("stok_before", "Stok Before", FieldType.number, readOnly: true),
      FieldConfig("stok_after", "Stok After", FieldType.number, readOnly: true),
      FieldConfig("waktu", "Waktu", FieldType.datetime, readOnly: true),
    ],
    creatable: false, // log dibuat otomatis oleh trigger/logic backend
    updatable: false,
    deletable: false,
  ),
];

/// ==========
/// UI + LOGIC
/// ==========

class ApotekPage extends StatefulWidget {
  final String baseUrl;
  const ApotekPage({super.key, required this.baseUrl});

  @override
  State<ApotekPage> createState() => _ApotekPageState();
}

class _ApotekPageState extends State<ApotekPage> with TickerProviderStateMixin {
  late final TabController _tabController;
  final Map<String, List> _cache = {}; // caching list per resource title
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: resources.length, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      _fetchCurrent();
    });
    // auto load tab pertama
    _fetchCurrent();
  }

  ResourceConfig get current => resources[_tabController.index];

  Future<void> _fetchCurrent() async {
    await _fetchList(current);
    setState(() {});
  }

  Future<void> _fetchList(ResourceConfig rc) async {
    setState(() => _loading = true);
    final url = Uri.parse("${widget.baseUrl}/api/${rc.endpoint}");
    final res = await http.get(url);
    setState(() => _loading = false);

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      if (data is List) {
        _cache[rc.title] = data;
      } else if (data is Map && data["data"] is List) {
        // kalau pakai Laravel Resource/Pagination
        _cache[rc.title] = List.from(data["data"]);
      } else {
        _cache[rc.title] = [];
      }
    } else {
      _showSnack("Gagal load ${rc.title} (${res.statusCode})", isErr: true);
    }
  }

  // === ADDED: pindah tab dan buka form dengan preset ===
  void _goToTab(String endpoint, {Map<String, dynamic>? preset}) {
    final idx = resources.indexWhere((r) => r.endpoint == endpoint);
    if (idx < 0) return;
    _tabController.animateTo(idx);
    if (preset != null) {
      // beri delay supaya tab sudah aktif, lalu buka form dialog dengan existing = preset
      Future.delayed(const Duration(milliseconds: 300), () {
        _showFormDialog(resources[idx], existing: preset);
      });
    }
  }

  Future<void> _createItem(ResourceConfig rc, Map<String, dynamic> payload) async {
    final url = Uri.parse("${widget.baseUrl}/api/${rc.endpoint}");
    setState(() => _loading = true);
    final res = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
    setState(() => _loading = false);

    if (res.statusCode == 201 || res.statusCode == 200) {
      // parse response kalau ada
      dynamic data;
      try {
        data = jsonDecode(res.body);
      } catch (e) {
        data = null;
      }

      _showSnack("${rc.title} berhasil ditambahkan");
      await _fetchList(rc);
      setState(() {});

      // === AUTO REDIRECT / preset sesuai permintaanmu ===
      // gunakan endpoint (nama API) supaya tidak bergantung pada title
      if (rc.endpoint == "pasien") {
        // coba ambil id_pasien dari response, kalau ga ada fallback ke payload (jika user memasukkan)
        final idPasien = data is Map ? (data["id_pasien"] ?? data["id"]) : null;
        _goToTab("penjualan", preset: {"id_pasien": idPasien ?? payload["id_pasien"]});
      } else if (rc.endpoint == "penjualan") {
        final idPenjualan = data is Map ? (data["id_penjualan"] ?? data["id"]) : null;
        _goToTab("detail_penjualan", preset: {"id_penjualan": idPenjualan ?? payload["id_penjualan"]});
      } else if (rc.endpoint == "pembelian") {
        final idPembelian = data is Map ? (data["id_pembelian"] ?? data["id"]) : null;
        _goToTab("detail_pembelian", preset: {"id_pembelian": idPembelian ?? payload["id_pembelian"]});
      }
    } else {
      _showSnack("Gagal tambah ${rc.title} (${res.statusCode})", isErr: true);
    }
  }

  Future<void> _updateItem(
    ResourceConfig rc,
    dynamic id,
    Map<String, dynamic> payload,
  ) async {
    final url = Uri.parse("${widget.baseUrl}/api/${rc.endpoint}/$id");
    setState(() => _loading = true);
    final res = await http.put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
    setState(() => _loading = false);

    if (res.statusCode == 200) {
      _showSnack("${rc.title} berhasil diperbarui");
      await _fetchList(rc);
      setState(() {});
    } else {
      _showSnack("Gagal update ${rc.title} (${res.statusCode})", isErr: true);
    }
  }

  Future<void> _deleteItem(ResourceConfig rc, dynamic id) async {
    final url = Uri.parse("${widget.baseUrl}/api/${rc.endpoint}/$id");
    setState(() => _loading = true);
    final res = await http.delete(url);
    setState(() => _loading = false);

    if (res.statusCode == 200) {
      _showSnack("${rc.title} berhasil dihapus");
      await _fetchList(rc);
      setState(() {});
    } else {
      _showSnack("Gagal hapus ${rc.title} (${res.statusCode})", isErr: true);
    }
  }

  void _showSnack(String msg, {bool isErr = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: isErr ? Colors.redAccent : Colors.teal),
    );
    FocusScope.of(context).unfocus();
  }

  /// Dialog form dinamis untuk Create/Update
  void _showFormDialog(ResourceConfig rc, {Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final ctrls = <String, TextEditingController>{};

    for (final f in rc.fields) {
      final v = isEdit ? (existing![f.key]?.toString() ?? "") : "";
      ctrls[f.key] = TextEditingController(text: v);
    }

    Future<void> pickDate(String key) async {
      final now = DateTime.now();
      final picked = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: DateTime(2000),
        lastDate: DateTime(now.year + 5),
      );
      if (picked != null) {
        final str = "${picked.year.toString().padLeft(4, '0')}-"
            "${picked.month.toString().padLeft(2, '0')}-"
            "${picked.day.toString().padLeft(2, '0')}";
        ctrls[key]!.text = str;
        setState(() {});
      }
    }

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: Text(
              "${isEdit ? 'Edit' : 'Tambah'} ${rc.title}",
              style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: rc.fields.map((f) {
                  final keyboard = f.type == FieldType.number
                      ? TextInputType.number
                      : TextInputType.text;

                  final readOnly = f.readOnly || f.type == FieldType.datetime;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: ctrls[f.key],
                      readOnly: readOnly,
                      keyboardType: keyboard,
                      decoration: InputDecoration(
                        labelText: f.label,
                        prefixIcon: Icon(_iconForField(f)),
                      ),
                      onTap: f.type == FieldType.datetime
                          ? () async {
                              await pickDate(f.key);
                              setStateDialog(() {});
                            }
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
              if (rc.creatable || rc.updatable)
                ElevatedButton(
                  onPressed: () {
                    final payload = <String, dynamic>{};
                    for (final f in rc.fields) {
                      final raw = ctrls[f.key]!.text.trim();
                      if (f.type == FieldType.number) {
                        payload[f.key] = int.tryParse(raw) ?? 0;
                      } else {
                        payload[f.key] = raw;
                      }
                    }

                    if (isEdit) {
                      final id = existing![rc.idKey];
                      _updateItem(rc, id, payload);
                    } else {
                      _createItem(rc, payload);
                    }
                    Navigator.pop(context);
                  },
                  child: const Text("Simpan"),
                ),
            ],
          );
        },
      ),
    );
  }

  IconData _iconForField(FieldConfig f) {
    switch (f.key) {
      case "nama":
      case "nama_obat":
        return Icons.label;
      case "alamat":
        return Icons.location_on;
      case "no_hp":
        return Icons.phone;
      case "username":
        return Icons.person_outline;
      case "password":
        return Icons.lock_outline;
      case "satuan":
        return Icons.straighten;
      case "harga":
      case "harga_beli":
      case "harga_jual":
      case "total":
        return Icons.attach_money;
      case "stok":
      case "jumlah":
      case "stok_before":
      case "stok_after":
        return Icons.numbers;
      case "tanggal_beli":
      case "tanggal_jual":
      case "waktu":
        return Icons.event;
      case "id_obat":
      case "id_pasien":
      case "id_kasir":
      case "id_distributor":
      case "id_pembelian":
      case "id_penjualan":
        return Icons.tag;
      default:
        return Icons.input;
    }
  }

  // === ADDED: fungsi tunjukkan struk sederhana dari cache detail_penjualan ===
  void _showStruk(Map<String, dynamic> penjualan, List<Map<String, dynamic>> details) {
    final total = details.fold<int>(
      0,
      (sum, d) =>
          sum +
          (int.tryParse("${d["jumlah"]}") ?? 0) *
              (int.tryParse("${d["harga_jual"]}") ?? 0),
    );

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Struk Penjualan"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Penjualan #${penjualan["id_penjualan"] ?? penjualan[resources.firstWhere((r) => r.endpoint == 'penjualan').idKey]}"),
            Text("Pasien: ${penjualan["id_pasien"] ?? '-'}"),
            const Divider(),
            for (var d in details)
              Text("${d["jumlah"]} x Obat#${d["id_obat"]} @${d["harga_jual"]}"),
            const Divider(),
            Text("Total: Rp$total", style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Tutup")),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _cache[current.title] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(current.title, style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            for (final r in resources)
              Tab(icon: Icon(r.icon), text: r.title),
          ],
        ),
      ),
      floatingActionButton: current.creatable
          ? FloatingActionButton.extended(
              onPressed: () => _showFormDialog(current),
              label: const Text("Tambah"),
              icon: const Icon(Icons.add),
            )
          : null,
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _fetchCurrent,
            child: list.isEmpty && !_loading
                ? ListView(
                    children: const [
                      SizedBox(height: 120),
                      Center(child: Text("Data kosong")),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 6, bottom: 90),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final item = list[i] as Map<String, dynamic>;
                      final id = item[current.idKey];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.cyan.shade100,
                            child: Icon(current.icon, color: Colors.cyan.shade800),
                          ),
                          title: Text(
                            _primaryText(current, item),
                            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            _secondaryText(current, item),
                            style: GoogleFonts.nunito(color: Colors.black54),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // === ADDED: tombol Lihat Struk khusus untuk penjualan ===
                              if (current.endpoint == "penjualan")
                                IconButton(
                                  icon: const Icon(Icons.receipt_long, color: Colors.indigo),
                                  tooltip: "Lihat Struk",
                                  onPressed: () {
                                    final idPenjualan = item[current.idKey];
                                    final details = (_cache["Detail Penjualan"] ?? [])
                                        .where((d) => d["id_penjualan"] == idPenjualan)
                                        .cast<Map<String, dynamic>>()
                                        .toList();
                                    _showStruk(item, details);
                                  },
                                ),
                              if (current.updatable)
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.teal),
                                  onPressed: () => _showFormDialog(current, existing: item),
                                  tooltip: "Edit",
                                ),
                              if (current.deletable)
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                                  onPressed: () => _confirmDelete(current, id),
                                  tooltip: "Hapus",
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_loading)
            const Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.all(12.0),
                child: LinearProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  void _confirmDelete(ResourceConfig rc, dynamic id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Hapus ${rc.title}", style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
        content: Text("Yakin ingin menghapus item dengan ${rc.idKey} = $id ?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteItem(rc, id);
            },
            child: const Text("Hapus"),
          )
        ],
      ),
    );
  }

  /// Teks utama per kartu (dibikin enak dibaca per resource)
  String _primaryText(ResourceConfig rc, Map<String, dynamic> item) {
    switch (rc.endpoint) {
      case "pasien":
        return "${item["nama"] ?? "-"}";
      case "kasir":
        return "${item["nama"] ?? "-"} (@${item["username"] ?? "-"})";
      case "distributor":
        return "${item["nama"] ?? "-"}";
      case "obat":
        return "${item["nama_obat"] ?? "-"}";
      case "pembelian":
        return "Pembelian #${item[rc.idKey]}";
      case "detail_pembelian":
        return "Detail Pembelian #${item[rc.idKey]}";
      case "penjualan":
        return "Penjualan #${item[rc.idKey]}";
      case "detail_penjualan":
        return "Detail Penjualan #${item[rc.idKey]}";
      case "log_stok":
        return "Log #${item[rc.idKey]}";
      default:
        return "${rc.title} #${item[rc.idKey]}";
    }
  }

  /// Teks sekunder per kartu (ringkas tapi informatif)
  String _secondaryText(ResourceConfig rc, Map<String, dynamic> item) {
    switch (rc.endpoint) {
      case "pasien":
        return "HP: ${item["no_hp"] ?? "-"}  ·  ${item["alamat"] ?? "-"}";
      case "kasir":
        return "Username: ${item["username"] ?? "-"}";
      case "distributor":
        return "HP: ${item["no_hp"] ?? "-"}  ·  ${item["alamat"] ?? "-"}";
      case "obat":
        return "Satuan: ${item["satuan"] ?? "-"} · Harga: ${item["harga"] ?? "-"} · Stok: ${item["stok"] ?? "-"}";
      case "pembelian":
        return "Distributor: ${item["id_distributor"] ?? "-"} · Tgl: ${item["tanggal_beli"] ?? "-"}";
      case "detail_pembelian":
        return "Pembelian: ${item["id_pembelian"] ?? "-"} · Obat: ${item["id_obat"] ?? "-"} · Qty: ${item["jumlah"] ?? "-"} · Harga: ${item["harga_beli"] ?? "-"}";
      case "penjualan":
        return "Pasien: ${item["id_pasien"] ?? "-"} · Kasir: ${item["id_kasir"] ?? "-"} · Tgl: ${item["tanggal_jual"] ?? "-"} · Total: ${item["total"] ?? "-"}";
      case "detail_penjualan":
        return "Penjualan: ${item["id_penjualan"] ?? "-"} · Obat: ${item["id_obat"] ?? "-"} · Qty: ${item["jumlah"] ?? "-"} · Harga: ${item["harga_jual"] ?? "-"}";
      case "log_stok":
        return "Obat: ${item["id_obat"] ?? "-"} · ${item["stok_before"] ?? "-"} → ${item["stok_after"] ?? "-"} · ${item["waktu"] ?? "-"}";
      default:
        return "";
    }
  }
}
