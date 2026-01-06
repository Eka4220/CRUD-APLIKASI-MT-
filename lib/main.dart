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
      scrollBehavior: MaterialScrollBehavior().copyWith(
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
  late Future<List> futureBarang;

  Future<List> inisialisasiDanLoad() async {
    ip = await getIp();
    baseUrl = "http://$ip/barang/barang.php";
    return tampilBarang();
  }

  Future<List> tampilBarang() async {
    final response = await http.post(
      Uri.parse(baseUrl),
      body: {'aksi': 'tampil'},
    );

    if (response.statusCode != 200) {
      throw Exception("HTTP ${response.statusCode}");
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw Exception("Format JSON salah");
    }

    return decoded;
  }

  @override
  void initState() {
    super.initState();
    futureBarang = inisialisasiDanLoad();
  }

  Future<void> hapusBarang(String kdbrg, String nama) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Konfirmasi Hapus"),
        content: Text("Yakin ingin menghapus $nama?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Hapus"),
          ),
        ],
      ),
    );

    if (konfirmasi == true) {
      final response = await http.post(
        Uri.parse(baseUrl),
        body: {'aksi': 'hapus', 'kdbrg': kdbrg},
      );

      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        if (res['status'] == 'ok') {
          setState(() {
            futureBarang = inisialisasiDanLoad();
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Berhasil hapus $nama")),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Gagal hapus barang")),
          );
        }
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
            tooltip: "Tambah Barang",
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EntriBarang()),
              );

              if (result != null) {
                setState(() {
                  futureBarang = inisialisasiDanLoad();
                });
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: "Cetak",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CetakBarang()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: "Refresh",
            onPressed: () {
              setState(() {
                futureBarang = inisialisasiDanLoad();
              });
            },
          ),
        ],
      ),
      body: Center(
        child: FutureBuilder<List>(
          future: futureBarang,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const CircularProgressIndicator();
            }

            if (snapshot.hasError) {
              return Text("Error: ${snapshot.error}");
            }

            final data = snapshot.data!;
            if (data.isEmpty) {
              return const Text("Belum ada data barang");
            }

            return InteractiveViewer(
              constrained: false,
              scaleEnabled: false,
              child: SizedBox(
                width: MediaQuery.of(context).size.width,
                child: DataTable(
                  dataRowMaxHeight: 90,
                  headingTextStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                  columns: const [
                    DataColumn(label: Center(child: Text("Foto"))),
                    DataColumn(label: Center(child: Text("Kode"))),
                    DataColumn(label: Center(child: Text("Nama"))),
                    DataColumn(label: Center(child: Text("Satuan"))),
                    DataColumn(label: Center(child: Text("Harga"))),
                    DataColumn(label: Center(child: Text("Aksi"))),
                  ],
                  rows: data.map((b) {
                    final foto = (b['foto'] ?? '').toString().trim();
                    return DataRow(
                      cells: [
                        DataCell(
                          Center(
                            child: SizedBox(
                              width: 60,
                              height: 75,
                              child: Image.network(
                                foto.isNotEmpty
                                    ? "http://$ip/barang/foto/$foto"
                                    : "",
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.image, size: 40),
                              ),
                            ),
                          ),
                        ),
                        DataCell(Center(child: Text(b['kdbrg'].toString()))),
                        DataCell(Center(child: Text(b['nmbrg'].toString()))),
                        DataCell(Center(child: Text(b['satuan'].toString()))),
                        DataCell(
                          Center(child: Text("Rp${b['harga']}")),
                        ),
                        DataCell(
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                tooltip: "Edit",
                                onPressed: () async {
                                  final result = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => EntriBarang(
                                        kodeBarang: b['kdbrg'],
                                      ),
                                    ),
                                  );

                                  if (result != null) {
                                    setState(() {
                                      futureBarang = inisialisasiDanLoad();
                                    });
                                  }
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                tooltip: "Hapus",
                                onPressed: () =>
                                    hapusBarang(b['kdbrg'], b['nmbrg']),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
