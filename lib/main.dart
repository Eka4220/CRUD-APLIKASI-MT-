import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'entri_barang.dart';
import 'cetak_barang.dart';
import 'globals.dart';

void main() => runApp(const MainApp());

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.mouse,
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
          PointerDeviceKind.unknown,
        },
      ),
      home: const Home(),
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late String baseUrl;
  late Future<void> futureLoad;

  List dataAsli = [];
  List dataTampil = [];

  int? sortColumnIndex;
  bool sortAscending = true;

  final searchCtrl = TextEditingController();

  Future<void> loadData() async {
    ip = await getIp();
    baseUrl = "http://$ip/barang/barang.php"; // sesuaikan kalau port beda

    final response = await http.post(
      Uri.parse(baseUrl),
      body: {'aksi': 'tampil'},
    );

    if (response.statusCode != 200) {
      throw Exception("Gagal koneksi: HTTP ${response.statusCode}");
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw Exception("Format data salah (bukan list)");
    }

    setState(() {
      dataAsli = List.from(decoded);
      dataTampil = List.from(decoded);
      filterData(searchCtrl.text);
    });
  }

  @override
  void initState() {
    super.initState();
    futureLoad = loadData();
    searchCtrl.addListener(() {
      filterData(searchCtrl.text);
    });
  }

  void filterData(String query) {
    final q = query.toLowerCase().trim();
    setState(() {
      if (q.isEmpty) {
        dataTampil = List.from(dataAsli);
      } else {
        dataTampil = dataAsli.where((b) {
          final kd = (b['kdbrg'] ?? '').toString().toLowerCase();
          final nm = (b['nmbrg'] ?? '').toString().toLowerCase();
          return kd.contains(q) || nm.contains(q);
        }).toList();
      }
    });
  }

  void sortData(String field, int columnIndex) {
    setState(() {
      if (sortColumnIndex == columnIndex) {
        sortAscending = !sortAscending;
      } else {
        sortAscending = true;
        sortColumnIndex = columnIndex;
      }

      dataTampil.sort((a, b) {
        final v1 = (a[field] ?? '').toString();
        final v2 = (b[field] ?? '').toString();
        final cmp = v1.compareTo(v2);
        return sortAscending ? cmp : -cmp;
      });
    });
  }

  Future<void> hapusBarang(String kdbrg, String nama) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Konfirmasi Hapus"),
        content: Text("Yakin hapus \"$nama\"?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Hapus", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final response = await http.post(
          Uri.parse(baseUrl),
          body: {'aksi': 'hapus', 'kdbrg': kdbrg},
        );

        if (response.statusCode == 200) {
          final res = jsonDecode(response.body);
          if (res['status'] == 'ok') {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Berhasil hapus $nama")),
            );
            setState(() {
              futureLoad = loadData();
            });
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Gagal: ${res['message'] ?? 'Unknown error'}")),
            );
          }
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Data Barang"),
        backgroundColor: Colors.blueGrey[900],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EntriBarang()),
              );
              if (result == true) {
                setState(() => futureLoad = loadData());
              }
            },
            tooltip: 'Tambah',
          ),
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CetakBarang()),
              );
            },
            tooltip: 'Cetak',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => futureLoad = loadData());
            },
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: searchCtrl,
              decoration: InputDecoration(
                hintText: "Cari kode atau nama barang...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<void>(
                future: futureLoad,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("Error: ${snapshot.error}"),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => setState(() => futureLoad = loadData()),
                            child: const Text("Coba Lagi"),
                          ),
                        ],
                      ),
                    );
                  }

                  if (dataTampil.isEmpty) {
                    return const Center(child: Text("Tidak ada data barang"));
                  }

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: constraints.maxWidth,
                          ),
                          child: DataTable(
                            sortColumnIndex: sortColumnIndex,
                            sortAscending: sortAscending,
                            headingRowColor: WidgetStatePropertyAll(Colors.grey[200]),
                            dataRowHeight: 90,
                            columnSpacing: 20,
                            columns: [
                              const DataColumn(label: Text("Foto")),
                              DataColumn(
                                label: const Text("Kode"),
                                onSort: (_, __) => sortData('kdbrg', 1),
                              ),
                              DataColumn(
                                label: const Text("Nama"),
                                onSort: (_, __) => sortData('nmbrg', 2),
                              ),
                              const DataColumn(label: Text("Satuan")),
                              DataColumn(
                                label: const Text("Harga"),
                                numeric: true,
                                onSort: (_, __) => sortData('harga', 4),
                              ),
                              const DataColumn(label: Text("Aksi")),
                            ],
                            rows: dataTampil.map((b) {
                              final foto = (b['foto'] ?? '').toString().trim();
                              final fotoUrl = foto.isNotEmpty
                                  ? "http://$ip/barang/foto/$foto"
                                  : null;

                              return DataRow(cells: [
                                DataCell(
                                  SizedBox(
                                    width: 80,
                                    height: 80,
                                    child: fotoUrl != null
                                        ? Image.network(
                                            fotoUrl,
                                            fit: BoxFit.cover,
                                            loadingBuilder: (context, child, progress) {
                                              if (progress == null) return child;
                                              return const Center(
                                                child: CircularProgressIndicator(strokeWidth: 2),
                                              );
                                            },
                                            errorBuilder: (_, __, ___) => const Icon(
                                              Icons.broken_image_outlined,
                                              size: 50,
                                              color: Colors.grey,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.image_not_supported,
                                            size: 50,
                                            color: Colors.grey,
                                          ),
                                  ),
                                ),
                                DataCell(Text(b['kdbrg'] ?? '-')),
                                DataCell(Text(b['nmbrg'] ?? '-')),
                                DataCell(Text(b['satuan'] ?? '-')),
                                DataCell(Text(
                                  b['harga'] != null ? "Rp ${b['harga']}" : "-",
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                )),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit, color: Colors.blue),
                                        onPressed: () async {
                                          final result = await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => EntriBarang(kodeBarang: b['kdbrg']),
                                            ),
                                          );
                                          if (result == true) {
                                            setState(() => futureLoad = loadData());
                                          }
                                        },
                                        tooltip: 'Edit',
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () => hapusBarang(
                                          b['kdbrg'],
                                          b['nmbrg'] ?? 'barang ini',
                                        ),
                                        tooltip: 'Hapus',
                                      ),
                                    ],
                                  ),
                                ),
                              ]);
                            }).toList(),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    super.dispose();
  }
}