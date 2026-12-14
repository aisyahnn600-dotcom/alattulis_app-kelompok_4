import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/karyawan.dart';

class KelolaKaryawanPage extends StatefulWidget {
  const KelolaKaryawanPage({super.key});

  @override
  State<KelolaKaryawanPage> createState() => _KelolaKaryawanPageState();
}

class _KelolaKaryawanPageState extends State<KelolaKaryawanPage> {
  List<Karyawan> daftarKaryawan = [];
  bool sedangMemuat = true;

  final namaController = TextEditingController();
  final pinController = TextEditingController();

  String peranDipilih = 'Kasir';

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

  Future<void> muatKaryawan() async {
    try {
      final data = await DatabaseHelper.instance.getAllKaryawan();

      if (!mounted) return;

      setState(() {
        daftarKaryawan = data;
        sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => sedangMemuat = false);
      tampilPesan('Gagal memuat karyawan: $e');
    }
  }

  void tampilPesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> tampilForm({Karyawan? karyawan}) async {
    namaController.text = karyawan?.namaKaryawan ?? '';
    pinController.text = karyawan?.pin ?? '';
    peranDipilih = karyawan?.peran ?? 'Kasir';

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                karyawan == null ? 'Tambah Karyawan' : 'Edit Karyawan',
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
                          if (value == null || value.trim().isEmpty) {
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
                          if (value == null || value.trim().isEmpty) {
                            return 'PIN wajib diisi';
                          }
                          return null;
                        },
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: peranDipilih,
                        decoration: const InputDecoration(labelText: 'Peran'),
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

                    try {
                      final dataBaru = Karyawan(
                        id: karyawan?.id,
                        namaKaryawan: namaController.text.trim(),
                        pin: pinController.text.trim(),
                        peran: peranDipilih,
                      );

                      if (karyawan == null) {
                        await DatabaseHelper.instance.insertKaryawan(dataBaru);
                      } else {
                        await DatabaseHelper.instance.updateKaryawan(dataBaru);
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
                      if (!mounted) return;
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

  Future<void> hapusKaryawan(Karyawan karyawan) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Karyawan'),
        content: Text('Yakin ingin menghapus ${karyawan.namaKaryawan}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || karyawan.id == null) return;

    try {
      await DatabaseHelper.instance.deleteKaryawan(karyawan.id!);

      await muatKaryawan();

      if (!mounted) return;

      tampilPesan('Karyawan berhasil dihapus');
    } catch (e) {
      if (!mounted) return;
      tampilPesan('Gagal menghapus karyawan: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Kelola Karyawan',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => tampilForm(),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah Karyawan'),
      ),
      body: sedangMemuat
          ? const Center(child: CircularProgressIndicator())
          : daftarKaryawan.isEmpty
          ? const Center(child: Text('Belum ada data karyawan'))
          : RefreshIndicator(
              onRefresh: muatKaryawan,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: daftarKaryawan.length,
                itemBuilder: (context, index) {
                  final karyawan = daftarKaryawan[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFFDBEAFE),
                        child: Icon(
                          karyawan.peran == 'Manajer'
                              ? Icons.admin_panel_settings
                              : Icons.person,
                          color: const Color(0xFF1E3A8A),
                        ),
                      ),
                      title: Text(
                        karyawan.namaKaryawan,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(karyawan.peran),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') {
                            tampilForm(karyawan: karyawan);
                          } else if (value == 'hapus') {
                            hapusKaryawan(karyawan);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'hapus', child: Text('Hapus')),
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
