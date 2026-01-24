<?php
header('Content-Type: application/json');

$koneksi = mysqli_connect("localhost", "root", "", "db_flutter");
if (!$koneksi) {
    echo json_encode([]);
    exit;
}

/* default aksi */
$aksi = "tampil";
if (isset($_POST['aksi'])) {
    $aksi = $_POST['aksi'];
}

/* inisialisasi variabel */
$kdbrg = "";
$nmbrg = "";
$satuan = "";
$harga = "";
$foto = "";

if ($aksi != "tampil") {
    if (isset($_POST['kdbrg'])) {
        $kdbrg = $_POST['kdbrg'];
    }

    if ($aksi != "hapus") {
        if (isset($_POST['nmbrg']))  $nmbrg  = $_POST['nmbrg'];
        if (isset($_POST['satuan'])) $satuan = $_POST['satuan'];
        if (isset($_POST['harga']))  $harga  = $_POST['harga'];
        if (isset($_POST['foto']))   $foto   = $_POST['foto'];
    }
}

switch ($aksi) {

    case "tampil":
        $sql = "SELECT * FROM barang ORDER BY nmbrg";
        $result = mysqli_query($koneksi, $sql);

        $data = [];
        while ($row = mysqli_fetch_assoc($result)) {
            $data[] = $row;
        }
        echo json_encode($data);
        break;

    case "simpan":
        mysqli_query(
            $koneksi,
            "INSERT INTO barang (kdbrg,nmbrg,satuan,harga)
             VALUES ('$kdbrg','$nmbrg','$satuan','$harga')"
        );
        echo json_encode(["status"=>"ok"]);
        break;

    case "ubah":
        mysqli_query(
            $koneksi,
            "UPDATE barang SET
                nmbrg='$nmbrg',
                satuan='$satuan',
                harga='$harga'
             WHERE kdbrg='$kdbrg'"
        );
        echo json_encode(["status"=>"ok"]);
        break;

    case "hapus":
        mysqli_query(
            $koneksi,
            "DELETE FROM barang WHERE kdbrg='$kdbrg'"
        );
        echo json_encode(["status"=>"ok"]);
        break;

    default:
        echo json_encode([]);
        break;
}
