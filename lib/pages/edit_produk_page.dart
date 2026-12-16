import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/produk.dart';
import '../database/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';

class EditProdukPage extends StatefulWidget {
  final Produk produk;

  const EditProdukPage({super.key, required this.produk});

  @override
  State<EditProdukPage> createState() => _EditProdukPageState();
}

class _EditProdukPageState extends State<EditProdukPage> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  late TextEditingController _namaController;
  late TextEditingController _hargaController;
  late TextEditingController _stokController;
  late TextEditingController _gambarController;
  late TextEditingController _diskonController;

  late String _kategoriTerpilih;

  String? _fotoBase64;

  bool _sedangMenyimpan = false;
  bool _sedangMemilihFoto = false;

  final Color warnaUtama = const Color(0xFF173B73);

  @override
  void initState() {
    super.initState();

    final produk = widget.produk;

    _namaController = TextEditingController(text: produk.nama);

    _hargaController = TextEditingController(
      text: produk.harga.toStringAsFixed(0),
    );

    _stokController = TextEditingController(
      text: produk.stok.toString(),
    );

    final gambarLama = produk.gambarUrl ?? '';

    if (gambarLama.startsWith('data:image')) {
      _fotoBase64 = gambarLama;
      _gambarController = TextEditingController();
    } else {
      _gambarController = TextEditingController(
        text: gambarLama,
      );
    }

    _diskonController = TextEditingController(
      text: produk.diskonPersen.toString(),
    );

    const kategori = ['Buku', 'Alat Tulis', 'Perlengkapan'];

    _kategoriTerpilih = kategori.contains(produk.kategori)
        ? produk.kategori
        : 'Perlengkapan';
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    _stokController.dispose();
    _gambarController.dispose();
    _diskonController.dispose();

    super.dispose();
  }

  // ==========================================
  // MENGAMBIL FOTO KAMERA ATAU GALERI
  // ==========================================

  Future<void> _pilihFoto(ImageSource source) async {
    if (_sedangMemilihFoto || _sedangMenyimpan) return;

    setState(() {
      _sedangMemilihFoto = true;
    });

    try {
      final XFile? foto = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 75,
      );

      if (foto == null) return;

      final bytes = await foto.readAsBytes();
      final base64String = base64Encode(bytes);
      final mimeType = foto.mimeType ?? 'image/jpeg';

      if (!mounted) return;

      setState(() {
        _fotoBase64 = 'data:$mimeType;base64,$base64String';
        _gambarController.clear();
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sedangMemilihFoto = false;
        });
      }
    }
  }

  // Menghapus foto produk
  void _hapusFoto() {
    setState(() {
      _fotoBase64 = null;
      _gambarController.clear();
    });
  }

  // Mengambil gambar yang akan disimpan
  String? get _gambarProduk {
    if (_fotoBase64 != null) {
      return _fotoBase64;
    }

    final url = _gambarController.text.trim();

    return url.isEmpty ? null : url;
  }

  // ==========================================
  // MENYIMPAN PERUBAHAN PRODUK
  // ==========================================

  Future<void> _simpanPerubahan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _sedangMenyimpan = true;
    });

    try {
      final hasil = await DatabaseHelper.instance.ubahProduk(
        id: widget.produk.id,
        nama: _namaController.text.trim(),
        kategori: _kategoriTerpilih,
        harga: double.parse(
          _hargaController.text.trim().replaceAll(',', '.'),
        ),
        stok: int.parse(_stokController.text.trim()),
        gambarUrl: _gambarProduk,
        diskonPersen: int.parse(_diskonController.text.trim()),
      );

      if (!mounted) return;

      if (hasil > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produk berhasil diperbarui!'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context, true);
      } else {
        setState(() {
          _sedangMenyimpan = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produk tidak ditemukan.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _sedangMenyimpan = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui produk: $e'),
        ),
      );
    }
  }

  // ==========================================
  // MENGHAPUS PRODUK
  // ==========================================

  Future<void> _hapusProduk() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Produk?'),
          content: Text(
            'Apakah kamu yakin ingin menghapus '
            '"${widget.produk.nama}" dari katalog ATK Mart?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Ya, Hapus'),
            ),
          ],
        );
      },
    );

    if (konfirmasi != true || !mounted) return;

    setState(() {
      _sedangMenyimpan = true;
    });

    try {
      final hasil = await DatabaseHelper.instance.hapusProduk(
        widget.produk.id,
      );

      if (!mounted) return;

      if (hasil > 0) {
        Navigator.pop(context, true);
      } else {
        setState(() {
          _sedangMenyimpan = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Produk tidak ditemukan atau sudah dihapus.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _sedangMenyimpan = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus produk: $e'),
        ),
      );
    }
  }

  // ==========================================
  // TAMPILAN FOTO PRODUK
  // ==========================================

  Widget _buildFotoProduk() {
    final gambar = _gambarProduk;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Foto Produk',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: warnaUtama,
          ),
        ),

        const SizedBox(height: 12),

        Container(
          height: 180,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.grey.shade300,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ThermalReceiptHelper.buildProductImage(
              gambar,
              height: 180,
              width: double.infinity,
              fit: BoxFit.contain,
            ),
          ),
        ),

        const SizedBox(height: 12),

        if (_sedangMemilihFoto)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(),
            ),
          ),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    _sedangMenyimpan || _sedangMemilihFoto
                    ? null
                    : () => _pilihFoto(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Kamera'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: warnaUtama,
                ),
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    _sedangMenyimpan || _sedangMemilihFoto
                    ? null
                    : () => _pilihFoto(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galeri'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: warnaUtama,
                ),
              ),
            ),
          ],
        ),

        if (gambar != null)
          TextButton.icon(
            onPressed:
                _sedangMenyimpan || _sedangMemilihFoto
                ? null
                : _hapusFoto,
            icon: const Icon(
              Icons.delete_outline,
              color: Colors.red,
            ),
            label: const Text(
              'Hapus Foto',
              style: TextStyle(color: Colors.red),
            ),
          ),

        const SizedBox(height: 12),

        TextFormField(
          controller: _gambarController,
          enabled: !_sedangMenyimpan && !_sedangMemilihFoto,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'URL Gambar (Opsional)',
            prefixIcon: Icon(Icons.image_outlined),
            border: OutlineInputBorder(),
          ),
          onChanged: (value) {
            setState(() {
              _fotoBase64 = null;
            });
          },
        ),
      ],
    );
  }

  // ==========================================
  // TAMPILAN HALAMAN EDIT PRODUK
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),

      appBar: AppBar(
        title: const Text(
          'Edit Produk',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: warnaUtama,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),

          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: Card(
              elevation: 2,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),

              child: Padding(
                padding: const EdgeInsets.all(22),

                child: Form(
                  key: _formKey,

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,

                    children: [
                      Text(
                        'Informasi Barang',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: warnaUtama,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Ubah informasi produk ATK Mart.',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.black54,
                        ),
                      ),

                      const SizedBox(height: 25),

                      // Nama produk
                      TextFormField(
                        controller: _namaController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Barang',
                          prefixIcon: Icon(
                            Icons.inventory_2_outlined,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Nama barang wajib diisi';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Kategori produk
                      DropdownButtonFormField<String>(
                        initialValue: _kategoriTerpilih,
                        decoration: const InputDecoration(
                          labelText: 'Kategori Barang',
                          prefixIcon: Icon(
                            Icons.category_outlined,
                          ),
                          border: OutlineInputBorder(),
                        ),

                        items: const [
                          DropdownMenuItem(
                            value: 'Buku',
                            child: Text('Buku'),
                          ),
                          DropdownMenuItem(
                            value: 'Alat Tulis',
                            child: Text('Alat Tulis'),
                          ),
                          DropdownMenuItem(
                            value: 'Perlengkapan',
                            child: Text('Perlengkapan'),
                          ),
                        ],

                        onChanged: _sedangMenyimpan
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() {
                                    _kategoriTerpilih = value;
                                  });
                                }
                              },
                      ),

                      const SizedBox(height: 16),

                      // Harga produk
                      TextFormField(
                        controller: _hargaController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                              decimal: true,
                            ),

                        decoration: const InputDecoration(
                          labelText: 'Harga Barang (Rp)',
                          prefixIcon: Icon(
                            Icons.payments_outlined,
                          ),
                          border: OutlineInputBorder(),
                        ),

                        validator: (value) {
                          final harga = double.tryParse(
                            (value ?? '')
                                .trim()
                                .replaceAll(',', '.'),
                          );

                          if (harga == null ||
                              !harga.isFinite ||
                              harga < 0) {
                            return 'Masukkan harga yang valid';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Stok produk
                      TextFormField(
                        controller: _stokController,
                        keyboardType: TextInputType.number,

                        decoration: const InputDecoration(
                          labelText: 'Jumlah Stok',
                          prefixIcon: Icon(
                            Icons.warehouse_outlined,
                          ),
                          border: OutlineInputBorder(),
                        ),

                        validator: (value) {
                          final stok = int.tryParse(
                            (value ?? '').trim(),
                          );

                          if (stok == null || stok < 0) {
                            return 'Masukkan jumlah stok yang valid';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Diskon produk
                      TextFormField(
                        controller: _diskonController,
                        keyboardType: TextInputType.number,

                        decoration: const InputDecoration(
                          labelText: 'Diskon (%)',
                          prefixIcon: Icon(
                            Icons.discount_outlined,
                          ),
                          border: OutlineInputBorder(),
                        ),

                        validator: (value) {
                          final diskon = int.tryParse(
                            (value ?? '').trim(),
                          );

                          if (diskon == null ||
                              diskon < 0 ||
                              diskon > 100) {
                            return 'Diskon harus antara 0 sampai 100';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      // Foto kamera, galeri, dan URL
                      _buildFotoProduk(),

                      const SizedBox(height: 25),

                      // Tombol simpan perubahan
                      SizedBox(
                        height: 52,

                        child: ElevatedButton.icon(
                          onPressed:
                              _sedangMenyimpan ||
                                  _sedangMemilihFoto
                              ? null
                              : _simpanPerubahan,

                          icon: _sedangMenyimpan
                              ? const SizedBox(
                                  width: 19,
                                  height: 19,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),

                          label: Text(
                            _sedangMenyimpan
                                ? 'Memproses...'
                                : 'Simpan Perubahan',
                          ),

                          style: ElevatedButton.styleFrom(
                            backgroundColor: warnaUtama,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Tombol hapus produk
                      SizedBox(
                        height: 52,

                        child: ElevatedButton.icon(
                          onPressed:
                              _sedangMenyimpan ||
                                  _sedangMemilihFoto
                              ? null
                              : _hapusProduk,

                          icon: const Icon(Icons.delete_outline),

                          label: const Text('Hapus Produk'),

                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}