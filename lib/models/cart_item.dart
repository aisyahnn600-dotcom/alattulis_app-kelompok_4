import 'produk.dart';

class CartItem {
  // Produk yang dipilih pembeli
  final Produk produk;

  // Jumlah barang yang dibeli
  int kuantiti;

  CartItem({required this.produk, this.kuantiti = 1});

  // Menghitung subtotal harga barang
  double get subtotal => produk.harga * kuantiti;

  // Menambah jumlah barang dengan batas stok
  bool tambahKuantiti() {
    if (kuantiti < produk.stok) {
      kuantiti++;
      return true;
    }

    return false;
  }

  // Mengurangi jumlah barang minimal 1
  bool kurangiKuantiti() {
    if (kuantiti > 1) {
      kuantiti--;
      return true;
    }

    return false;
  }
}
