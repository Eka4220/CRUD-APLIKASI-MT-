<?php
$host = gethostname();
$ip = gethostbyname($host);
?>
<html>
<head>
  <title>Generator IP Server</title>
  <style>
    body {
      height: 100vh;
      margin: 0;
      display: grid;
      justify-content: center;
      align-items: center;
      text-align: center;
      font-family: Arial, sans-serif;
    }
  </style>
</head>
<body>

<?php
$path = "E:\\flutter\\barang\\assets\\ip.txt";

if (file_put_contents($path, $ip)) {
  echo "<h1>Sukses!</h1>";
  echo "<p>IP Server: <b>$ip</b></p>";
  echo "<p>Anda boleh menutup halaman ini sekarang</p>";
} else {
  echo "<h1>Gagal!</h1>";
  echo "<p>Periksa path folder Flutter</p>";
}
?>

</body>
</html>
