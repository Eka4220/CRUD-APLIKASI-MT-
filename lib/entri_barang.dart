import "package:flutter/material.dart";
import "package:image_picker/image_picker.dart";
import "package:file_picker/file_picker.dart";
import "package:flutter/foundation.dart";
import "dart:io";
import "dart:convert";
import "package:http/http.dart" as http;
import "globals.dart";

class EntriBarang extends StatefulWidget {
  final String? kodeBarang;

  const EntriBarang({super.key, this.kodeBarang});

  @override
  State<EntriBarang> createState() => _EntriBarangState();
}

class _EntriBarangState extends State<EntriBarang> {
  final ImagePicker picker = ImagePicker();

  final kdCtrl = TextEditingController();
  final namaCtrl = TextEditingController();
  final satuanCtrl = TextEditingController();
  final hargaCtrl = TextEditingController();

  Uint8List? gambarFoto;
  String strFoto = "";

  bool loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.kodeBarang != null) {
      kdCtrl.text = widget.kodeBarang!;
    }
  }

  @override
  void dispose() {
    kdCtrl.dispose();
    namaCtrl.dispose();
    satuanCtrl.dispose();
    hargaCtrl.dispose();
    super.dispose();
  }

  Future<void> pilihFoto() async {
    if (!kIsWeb) {
      final XFile? image =
          await picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final imgFile = File(image.path);
        final imgBytes = await imgFile.readAsBytes();
        setState(() {
          gambarFoto = imgBytes;
          strFoto = base64Encode(imgBytes);
        });
      }
    } else {
      final result =
          await FilePicker.platform.pickFiles(type: FileType.image);
      if (result != null) {
        final imgBytes = result.files.first.bytes;
        if (imgBytes != null) {
          setState(() {
            gambarFoto = imgBytes;
            strFoto = base64Encode(imgBytes);
          });
        }
      }
    }
  }

  Future<void> simpan() async {
    if (kdCtrl.text.isEmpty ||
        namaCtrl.text.isEmpty ||
        satuanCtrl.text.isEmpty ||
        hargaCtrl.text.isEmpty ||
        strFoto.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Data belum lengkap")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final response = await http.post(
        Uri.parse("http://localhost/barang/barang.php"),
        body: {
          "aksi": "simpan",
          "kdbrg": kdCtrl.text.trim(),
          "nmbrg": namaCtrl.text.trim(),
          "satuan": satuanCtrl.text.trim(),
          "harga": hargaCtrl.text.trim(),
          "foto": strFoto,
        },
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        Navigator.pop(context, "ok");
      } else {
        throw Exception("Gagal simpan");
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.kodeBarang == null ? "Tambah Barang" : "Ubah Barang",
        ),
        backgroundColor: Colors.blueGrey[900],
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: kdCtrl,
              decoration: const InputDecoration(labelText: "Kode Barang"),
            ),
            TextField(
              controller: namaCtrl,
              decoration: const InputDecoration(labelText: "Nama Barang"),
            ),
            TextField(
              controller: satuanCtrl,
              decoration: const InputDecoration(labelText: "Satuan"),
            ),
            TextField(
              controller: hargaCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Harga"),
            ),
            const SizedBox(height: 12),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
              onPressed: pilihFoto,
              child: const Text("Cari Foto..."),
            ),

            const SizedBox(height: 10),

            switch (null) {
              _ when gambarFoto != null =>
                Image.memory(gambarFoto!, width: 200, height: 160),
              _ =>
                const SizedBox(
                  width: 200,
                  height: 160,
                  child: Placeholder(
                    child: Center(child: Text("Tidak ada foto")),
                  ),
                ),
            },

            const SizedBox(height: 20),

            SizedBox(
              height: 48,
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: loading ? null : simpan,
                icon: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(loading ? "Menyimpan..." : "Simpan"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey[900],
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}