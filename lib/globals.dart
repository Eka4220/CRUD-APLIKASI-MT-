import "package:flutter/services.dart";

Future getIp() async => await rootBundle.loadString("assets/ip.txt");
late String ip = "localhost";
final urlApi = "http://$ip/barang/barang.php";
final urlGambar = "http://$ip/barang/foto/";