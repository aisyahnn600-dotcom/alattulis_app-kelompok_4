import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_helper.dart';
import '../models/karyawan.dart';

class KelolaKaryawanPage extends StatefulWidget {
  const KelolaKaryawanPage({super.key});

  @override
  State<KelolaKaryawanPage> createState() =>
      _KelolaKaryawanPageState();
}

class _KelolaKaryawanPageState extends State<KelolaKaryawanPage> {
  List<Karyawan> daftarKaryawan = [];

  bool sedangMemuat = true;

  int? idKasirAktif;

  final namaController = TextEditingController();
  final pinController = TextEditingController();

  String peranDipilih = 'Kasir';

  final Color warnaUtama = const Color(0xFF1E3A8A);

  @override
  void initState() {
    super.initState();
    muatKaryawan();
  }

  @override
  void dispose() {
    namaController.dispose();
    pinController.dispose();
    super.dispose();
  }

  // ==========================================
  // MEMUAT DATA KARYAWAN DAN KASIR AKTIF
  // ==========================================

  Future<void> muatKaryawan() async {
    try {
      final data =
          await DatabaseHelper.instance.getAllKaryawan();

      final prefs = await SharedPreferences.getInstance();

      final idAktif = prefs.getInt('id_kasir_aktif');

      if (!mounted) return;

      setState(() {
        daftarKaryawan = data;
        idKasirAktif = idAktif;
        sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuat = false;
      });

      tampilPesan('Gagal memuat karyawan: $e');
    }
  }

  void tampilPesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  // ==========================================
  // MEMILIH KASIR AKTIF DENGAN VALIDASI PIN
  // ==========================================

  Future<void> pilihKasirAktif(Karyawan karyawan) async {
    final id = karyawan.id;

    if (id == null) return;

    if (karyawan.peran != 'Kasir') {
      tampilPesan('Hanya karyawan dengan peran Kasir yang dapat dipilih.');
      return;
    }

    String pinMasuk = '';
    String? pesanError;

    final berhasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text('Aktifkan Kasir'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.person_pin_circle,
                    size: 55,
                    color: warnaUtama,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    karyawan.namaKaryawan,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Masukkan PIN karyawan untuk mengaktifkan kasir.',
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 6,
                    autofocus: true,
                    onChanged: (value) {
                      setDialogState(() {
                        pinMasuk = value;
                        pesanError = null;
                      });
                    },
                    decoration: InputDecoration(
                      labelText: 'PIN Karyawan',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      errorText: pesanError,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Batal'),
                ),

                ElevatedButton.icon(
                  onPressed: () {
                    if (pinMasuk.trim() != karyawan.pin) {
                      setDialogState(() {
                        pesanError = 'PIN tidak sesuai';
                      });
                      return;
                    }

                    Navigator.pop(dialogContext, true);
                  },
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Aktifkan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: warnaUtama,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (berhasil != true || !mounted) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      final idTersimpan = await prefs.setInt(
        'id_kasir_aktif',
        id,
      );

      final namaTersimpan = await prefs.setString(
        'nama_kasir_aktif',
        karyawan.namaKaryawan,
      );

      if (!idTersimpan || !namaTersimpan) {
        throw StateError('Identitas kasir gagal disimpan');
      }

      if (!mounted) return;

      setState(() {
        idKasirAktif = id;
      });

      tampilPesan(
        '${karyawan.namaKaryawan} berhasil menjadi kasir aktif',
      );
    } catch (e) {
      tampilPesan('Gagal mengaktifkan kasir: $e');
    }
  }

  // ==========================================
  // TAMBAH DAN EDIT KARYAWAN
  // ==========================================

  Future<void> tampilForm({Karyawan? karyawan}) async {
    namaController.text = karyawan?.namaKaryawan ?? '';
    pinController.text = karyawan?.pin ?? '';
    peranDipilih = karyawan?.peran ?? 'Kasir';

    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                karyawan == null
                    ? 'Tambah Karyawan'
                    : 'Edit Karyawan',
              ),

              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: namaController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Karyawan',
                          prefixIcon: Icon(Icons.person),
                        ),
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Nama wajib diisi';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 12),

                      TextFormField(
                        controller: pinController,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        maxLength: 6,
                        decoration: const InputDecoration(
                          labelText: 'PIN',
                          prefixIcon: Icon(Icons.lock),
                        ),
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'PIN wajib diisi';
                          }

                          if (!RegExp(r'^[0-9]{1,6}$')
                              .hasMatch(value.trim())) {
                            return 'PIN harus berupa angka';
                          }

                          return null;
                        },
                      ),

                      DropdownButtonFormField<String>(
                        initialValue: peranDipilih,
                        decoration: const InputDecoration(
                          labelText: 'Peran',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Kasir',
                            child: Text('Kasir'),
                          ),
                          DropdownMenuItem(
                            value: 'Manajer',
                            child: Text('Manajer'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() {
                              peranDipilih = value;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Batal'),
                ),

                ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) {
                      return;
                    }

                    if (karyawan != null &&
                        karyawan.id == idKasirAktif &&
                        peranDipilih != 'Kasir') {
                      tampilPesan(
                        'Pilih kasir aktif lain sebelum mengubah peran.',
                      );
                      return;
                    }

                    try {
                      final dataBaru = Karyawan(
                        id: karyawan?.id,
                        namaKaryawan: namaController.text.trim(),
                        pin: pinController.text.trim(),
                        peran: peranDipilih,
                      );

                      if (karyawan == null) {
                        await DatabaseHelper.instance
                            .insertKaryawan(dataBaru);
                      } else {
                        await DatabaseHelper.instance
                            .updateKaryawan(dataBaru);

                        // Memperbarui nama jika kasir aktif diedit
                        if (karyawan.id == idKasirAktif) {
                          final prefs =
                              await SharedPreferences.getInstance();

                          await prefs.setString(
                            'nama_kasir_aktif',
                            dataBaru.namaKaryawan,
                          );
                        }
                      }

                      if (!mounted || !dialogContext.mounted) {
                        return;
                      }

                      Navigator.pop(dialogContext);

                      await muatKaryawan();

                      if (!mounted) return;

                      tampilPesan(
                        karyawan == null
                            ? 'Karyawan berhasil ditambahkan'
                            : 'Karyawan berhasil diperbarui',
                      );
                    } catch (e) {
                      tampilPesan('Gagal menyimpan: $e');
                    }
                  },

                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==========================================
  // MENGHAPUS KARYAWAN
  // ==========================================

  Future<void> hapusKaryawan(Karyawan karyawan) async {
    if (karyawan.id != null &&
        karyawan.id == idKasirAktif) {
      tampilPesan(
        'Kasir aktif tidak dapat dihapus. Pilih kasir lain terlebih dahulu.',
      );
      return;
    }

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Karyawan'),

          content: Text(
            'Yakin ingin menghapus ${karyawan.namaKaryawan}?',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (konfirmasi != true ||
        karyawan.id == null ||
        !mounted) {
      return;
    }

    try {
      await DatabaseHelper.instance.deleteKaryawan(
        karyawan.id!,
      );

      await muatKaryawan();

      if (!mounted) return;

      tampilPesan('Karyawan berhasil dihapus');
    } catch (e) {
      tampilPesan('Gagal menghapus karyawan: $e');
    }
  }

  // ==========================================
  // TAMPILAN HALAMAN KELOLA KARYAWAN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),

      appBar: AppBar(
        title: const Text(
          'Kelola Karyawan',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: warnaUtama,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => tampilForm(),
        backgroundColor: warnaUtama,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah Karyawan'),
      ),

      body: sedangMemuat
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : daftarKaryawan.isEmpty
              ? const Center(
                  child: Text('Belum ada data karyawan'),
                )
              : RefreshIndicator(
                  onRefresh: muatKaryawan,

                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: daftarKaryawan.length,

                    itemBuilder: (context, index) {
                      final karyawan =
                          daftarKaryawan[index];

                      final bool aktif =
                          karyawan.id != null &&
                          karyawan.id == idKasirAktif &&
                          karyawan.peran == 'Kasir';

                      return Card(
                        margin: const EdgeInsets.only(
                          bottom: 12,
                        ),

                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(12),

                          side: BorderSide(
                            color: aktif
                                ? Colors.green
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),

                        child: ListTile(
                          onTap: karyawan.peran == 'Kasir'
                              ? () {
                                  pilihKasirAktif(karyawan);
                                }
                              : null,

                          leading: CircleAvatar(
                            backgroundColor: aktif
                                ? Colors.green.shade100
                                : const Color(0xFFDBEAFE),

                            child: Icon(
                              aktif
                                  ? Icons.verified_user
                                  : karyawan.peran == 'Manajer'
                                      ? Icons.admin_panel_settings
                                      : Icons.person,

                              color: aktif
                                  ? Colors.green.shade700
                                  : warnaUtama,
                            ),
                          ),

                          title: Text(
                            karyawan.namaKaryawan,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          subtitle: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,

                            children: [
                              Text(karyawan.peran),

                              if (aktif)
                                Padding(
                                  padding:
                                      const EdgeInsets.only(
                                    top: 5,
                                  ),

                                  child: Text(
                                    'Kasir Aktif',
                                    style: TextStyle(
                                      color: Colors.green.shade700,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),

                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'aktifkan') {
                                pilihKasirAktif(karyawan);
                              } else if (value == 'edit') {
                                tampilForm(karyawan: karyawan);
                              } else if (value == 'hapus') {
                                hapusKaryawan(karyawan);
                              }
                            },

                            itemBuilder: (context) => [
                              if (karyawan.peran == 'Kasir' &&
                                  !aktif)
                                const PopupMenuItem(
                                  value: 'aktifkan',
                                  child: Text(
                                    'Jadikan Kasir Aktif',
                                  ),
                                ),

                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit'),
                              ),

                              PopupMenuItem(
                                value: 'hapus',
                                enabled: !aktif,
                                child: const Text('Hapus'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}