class Produk {
  final int id;
  final String nama;
  final String kategori;
  final double harga;
  final int stok;
  final String gambarUrl;
  final int diskonPersen;

  const Produk({
    required this.id,
    required this.nama,
    required this.kategori,
    required this.harga,
    required this.stok,
    required this.gambarUrl,
    this.diskonPersen = 0,
  });

  // Mengubah data database menjadi objek Produk
  factory Produk.fromMap(Map<String, dynamic> map) {
    return Produk(
      id: (map['id'] as num).toInt(),
      nama: map['nama'] as String,
      kategori: map['kategori'] as String,
      harga: (map['harga'] as num).toDouble(),
      stok: (map['stok'] as num).toInt(),
      gambarUrl: map['gambar_url']?.toString() ?? '',
      diskonPersen: (map['diskon_persen'] as num?)?.toInt() ?? 0,
    );
  }

  // Mengubah objek Produk menjadi data database
  Map<String, dynamic> toMap({bool sertakanId = false}) {
    final Map<String, dynamic> data = {
      'nama': nama,
      'kategori': kategori,
      'harga': harga,
      'stok': stok,
      'gambar_url': gambarUrl,
      'diskon_persen': diskonPersen,
    };

    if (sertakanId) {
      data['id'] = id;
    }

    return data;
  }
}

// Data contoh produk ATK Mart
final List<Produk> daftarProdukDummy = [
  const Produk(
    id: 1,
    nama: 'Buku Tulis 38 Lembar',
    kategori: 'Buku',
    harga: 5000,
    stok: 50,
    gambarUrl:
        'https://images.unsplash.com/photo-1531346878377-a5be20888e57?w=500',
  ),
  const Produk(
    id: 2,
    nama: 'Buku Gambar A4',
    kategori: 'Buku',
    harga: 8500,
    stok: 3,
    gambarUrl:
        'https://images.unsplash.com/photo-1497633762265-9d179a990aa6?w=500',
  ),
  const Produk(
    id: 3,
    nama: 'Pulpen Standard AE7',
    kategori: 'Alat Tulis',
    harga: 3500,
    stok: 30,
    gambarUrl:
        'https://images.unsplash.com/photo-1455390582262-044cdead277a?w=500',
  ),
  const Produk(
    id: 4,
    nama: 'Pensil 2B',
    kategori: 'Alat Tulis',
    harga: 4000,
    stok: 4,
    gambarUrl:
        'https://images.unsplash.com/photo-1513364776144-60967b0f800f?w=500',
  ),
  const Produk(
    id: 5,
    nama: 'Penghapus Joyko',
    kategori: 'Alat Tulis',
    harga: 2000,
    stok: 0,
    gambarUrl:
        'https://images.unsplash.com/photo-1516979187457-637abb4f9353?w=500',
  ),
  const Produk(
    id: 6,
    nama: 'Penggaris 30 cm',
    kategori: 'Perlengkapan',
    harga: 3000,
    stok: 25,
    gambarUrl:
        'https://images.unsplash.com/photo-1513475382585-d06e58bcb0e0?w=500',
  ),
];
