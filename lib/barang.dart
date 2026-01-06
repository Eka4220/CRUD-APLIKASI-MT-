import 'dart:convert';
import 'package:http/http.dart' as http;
import 'globals.dart';

class Barang {
  Future<List<dynamic>> tampil() async {
    final response = await http.post(
      Uri.parse("http://$ip/barang/barang.php"),
      body: {'aksi': 'tampil'},
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Gagal memuat data barang");
    }
  }

  Future<void> hapus(String kodeBarang) async {
    await http.post(
      Uri.parse("http://$ip/barang/barang.php"),
      body: {
        'aksi': 'hapus',
        'kdbrg': kodeBarang,
      },
    );
  }
}
