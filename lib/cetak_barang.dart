import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:http/http.dart' as http;
import 'globals.dart';
import 'barang.dart';

enum CetakMode { list, table }

class CetakBarang extends StatefulWidget {
  const CetakBarang({super.key});

  @override
  State<CetakBarang> createState() => _CetakBarangState();
}

class _CetakBarangState extends State<CetakBarang> {
  final barangClass = Barang();
  CetakMode mode = CetakMode.table;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Laporan Data Barang"),
        backgroundColor: Colors.blueGrey[900],
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: "Cetak PDF",
            onPressed: () => cetakPdf(),
          ),
          PopupMenuButton<CetakMode>(
            onSelected: (value) {
              setState(() {
                mode = value;
              });
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: CetakMode.list,
                child: Text("Mode List"),
              ),
              const PopupMenuItem(
                value: CetakMode.table,
                child: Text("Mode Tabel"),
              ),
            ],
            icon: const Icon(Icons.view_list),
            tooltip: "Pilih mode cetak",
          ),
        ],
      ),
      body: FutureBuilder<List>(
        future: barangClass.tampil(),
        builder: (_, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Belum ada data barang"));
          }

          final data = snapshot.data!;

          if (mode == CetakMode.list) {
            return ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: data.length,
              itemBuilder: (_, i) => Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  leading: SizedBox(
                    width: 60,
                    height: 75,
                    child: Image.network(
                      (data[i]['foto'] ?? '').toString().isNotEmpty
                          ? "http://$ip/barang/foto/${data[i]['foto']}"
                          : "",
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.image, size: 40),
                    ),
                  ),
                  title: Text(
                    data[i]['nmbrg'].toString(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                      "Kode: ${data[i]['kdbrg']}\nSatuan: ${data[i]['satuan']}"),
                  trailing: Text("Rp${data[i]['harga']}"),
                ),
              ),
            );
          }

          // Mode Table
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor:
                  MaterialStateProperty.all(Colors.blueGrey[100]),
              columns: const [
                DataColumn(label: Center(child: Text("Foto"))),
                DataColumn(label: Center(child: Text("Kode"))),
                DataColumn(label: Center(child: Text("Nama"))),
                DataColumn(label: Center(child: Text("Satuan"))),
                DataColumn(label: Center(child: Text("Harga"))),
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
                    DataCell(Center(child: Text("Rp${b['harga']}"))),
                  ],
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }

  Future<void> cetakPdf() async {
    final data = await barangClass.tampil() as List;
    final pdf = pw.Document();

    // Ambil gambar dari server
    final List<Uint8List?> imagesBytes = await Future.wait(
      data.map((b) async {
        final foto = (b['foto'] ?? '').toString().trim();
        if (foto.isEmpty) return null;
        try {
          final response =
              await http.get(Uri.parse("http://$ip/barang/foto/$foto"));
          if (response.statusCode == 200) return response.bodyBytes;
        } catch (_) {}
        return null;
      }),
    );

    // Bagi data per halaman (10 item per halaman)
    final chunkSize = 10;
    final chunkedData = <List<int>>[];
    for (var i = 0; i < data.length; i += chunkSize) {
      chunkedData.add(
        List.generate(
          (i + chunkSize > data.length) ? data.length - i : chunkSize,
          (j) => i + j,
        ),
      );
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(16),
        build: (_) => List.generate(chunkedData.length, (pageIndex) {
          final indices = chunkedData[pageIndex];
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (pageIndex == 0)
                pw.Align(
                  alignment: pw.Alignment.center,
                  child: pw.Text("Laporan Data Barang",
                      style: const pw.TextStyle(fontSize: 20)),
                ),
              pw.SizedBox(height: 12),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey),
                defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
                children: [
                  // Header
                  pw.TableRow(
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.blue100),
                    children: [
                      pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text("Foto")),
                      pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text("Kode")),
                      pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text("Nama")),
                      pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text("Satuan")),
                      pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text("Harga")),
                    ],
                  ),
                  // Data
                  ...indices.map((i) {
                    final b = data[i];
                    return pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: imagesBytes[i] != null
                              ? pw.Image(pw.MemoryImage(imagesBytes[i]!),
                                  width: 50, height: 50, fit: pw.BoxFit.cover)
                              : pw.Container(
                                  width: 50,
                                  height: 50,
                                  color: PdfColors.grey300,
                                  child: pw.Center(
                                      child: pw.Text("No Image")),
                                ),
                        ),
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(4),
                            child: pw.Text(b['kdbrg'].toString())),
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(4),
                            child: pw.Text(b['nmbrg'].toString())),
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(4),
                            child: pw.Text(b['satuan'].toString())),
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(4),
                            child: pw.Text("Rp${b['harga']}")),
                      ],
                    );
                  }).toList(),
                ],
              ),
              pw.SizedBox(height: 12),
            ],
          );
        }),
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }
}
