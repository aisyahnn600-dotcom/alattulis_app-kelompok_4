
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/produk.dart';
import '../models/karyawan.dart';
import '../models/pelanggan.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();

  static final DatabaseHelper instance =
      DatabaseHelper._privateConstructor();

  static Database? _database;

  // Mengakses database
  Future<Database> get database async {
    if (_database != null) return _database!;

    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
    }

    _database = await _initDatabase();
    return _database!;
  }

  // Membuka database
  Future<Database> _initDatabase() async {
    final String dbPath;

    if (kIsWeb) {
      dbPath = 'atk_mart.db';
    } else {
      final databasePath = await getDatabasesPath();
      dbPath = p.join(databasePath, 'atk_mart.db');
    }

    return await openDatabase(
      dbPath,
      version: 4,
      onCreate: (db, version) async {
        await _buatTabelProduk(db);
        await _buatTabelKaryawan(db);
        await _buatTabelPelanggan(db);

        await _isiDataAwal(db);
        await _isiDataAwalKaryawan(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            ALTER TABLE produk
            ADD COLUMN diskon_persen INTEGER NOT NULL DEFAULT 0
          ''');
        }

        if (oldVersion < 3) {
          await _buatTabelKaryawan(db);
        }

        if (oldVersion < 4) {
          await _buatTabelPelanggan(db);
        }

        await _isiDataAwal(db);
        await _isiDataAwalKaryawan(db);
      },
    );
  }

  // Membuat tabel produk
  Future<void> _buatTabelProduk(Database db) async {
    await db.execute('''
      CREATE TABLE produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga REAL NOT NULL,
        stok INTEGER NOT NULL DEFAULT 0,
        gambar_url TEXT,
        diskon_persen INTEGER NOT NULL DEFAULT 0
      )
    ''');

    debugPrint('Tabel produk berhasil dibuat!');
  }

  // Membuat tabel karyawan
  Future<void> _buatTabelKaryawan(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS karyawan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_karyawan TEXT NOT NULL,
        pin TEXT NOT NULL,
        peran TEXT NOT NULL
      )
    ''');

    debugPrint('Tabel karyawan berhasil dibuat!');
  }

  // Membuat tabel pelanggan
  Future<void> _buatTabelPelanggan(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pelanggan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_pelanggan TEXT NOT NULL UNIQUE,
        nama_pelanggan TEXT NOT NULL,
        nomor_wa TEXT NOT NULL,
        alamat TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        created_at TEXT NOT NULL
      )
    ''');

    debugPrint('Tabel pelanggan berhasil dibuat!');
  }

  // Memasukkan data awal produk
  Future<void> _isiDataAwal(Database db) async {
    final jumlah = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM produk'),
        ) ??
        0;

    if (jumlah > 0) return;

    for (final produk in daftarProdukDummy) {
      await db.insert(
        'produk',
        produk.toMap(sertakanId: true),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    debugPrint('Data awal produk berhasil dimasukkan!');
  }

  // Memasukkan data awal karyawan
  Future<void> _isiDataAwalKaryawan(Database db) async {
    final jumlah = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM karyawan'),
        ) ??
        0;

    if (jumlah > 0) return;

    await db.insert('karyawan', {
      'nama_karyawan': 'Ahmad Kasir',
      'pin': '1234',
      'peran': 'Kasir',
    });

    await db.insert('karyawan', {
      'nama_karyawan': 'Siti Supervisor',
      'pin': '8888',
      'peran': 'Manajer',
    });

    debugPrint('Data awal karyawan berhasil dimasukkan!');
  }

  // ==========================================
  // CRUD PRODUK
  // ==========================================

  // Menambahkan produk
  Future<int> tambahProduk({
    required String nama,
    required String kategori,
    required double harga,
    required int stok,
    String? gambarUrl,
    int diskonPersen = 0,
  }) async {
    final db = await database;

    return await db.insert('produk', {
      'nama': nama,
      'kategori': kategori,
      'harga': harga,
      'stok': stok,
      'gambar_url': gambarUrl,
      'diskon_persen': diskonPersen,
    });
  }

  // Mengubah produk
  Future<int> ubahProduk({
    required int id,
    required String nama,
    required String kategori,
    required double harga,
    required int stok,
    String? gambarUrl,
    int diskonPersen = 0,
  }) async {
    final db = await database;

    return await db.update(
      'produk',
      {
        'nama': nama,
        'kategori': kategori,
        'harga': harga,
        'stok': stok,
        'gambar_url': gambarUrl,
        'diskon_persen': diskonPersen,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Mengambil semua produk
  Future<List<Produk>> ambilSemuaProduk() async {
    final db = await database;
    final hasil = await db.query('produk', orderBy: 'id DESC');

    return hasil.map((data) => Produk.fromMap(data)).toList();
  }

  // Mencari produk
  Future<List<Produk>> cariProduk(String kataKunci) async {
    final db = await database;

    final hasil = await db.query(
      'produk',
      where: 'nama LIKE ?',
      whereArgs: ['%$kataKunci%'],
      orderBy: 'id DESC',
    );

    return hasil.map((data) => Produk.fromMap(data)).toList();
  }

  // Menghapus produk
  Future<int> hapusProduk(int id) async {
    final db = await database;

    return await db.delete(
      'produk',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // CRUD KARYAWAN
  // ==========================================

  // CREATE: Menambahkan karyawan
  Future<int> insertKaryawan(Karyawan karyawan) async {
    final db = await database;
    return await db.insert('karyawan', karyawan.toMap());
  }

  // READ: Mengambil semua karyawan
  Future<List<Karyawan>> getAllKaryawan() async {
    final db = await database;

    final hasil = await db.query(
      'karyawan',
      orderBy: 'id ASC',
    );

    return hasil.map((data) => Karyawan.fromMap(data)).toList();
  }

  // UPDATE: Mengubah data karyawan
  Future<int> updateKaryawan(Karyawan karyawan) async {
    final db = await database;

    return await db.update(
      'karyawan',
      karyawan.toMap(),
      where: 'id = ?',
      whereArgs: [karyawan.id],
    );
  }

  // DELETE: Menghapus karyawan
  Future<int> deleteKaryawan(int id) async {
    final db = await database;

    return await db.delete(
      'karyawan',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // CRUD PELANGGAN
  // ==========================================

  // CREATE: Menambahkan pelanggan
  Future<int> insertPelanggan(Pelanggan pelanggan) async {
    final db = await database;

    return await db.insert(
      'pelanggan',
      pelanggan.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // READ: Mengambil semua pelanggan
  Future<List<Pelanggan>> getAllPelanggan() async {
    final db = await database;

    final hasil = await db.query(
      'pelanggan',
      orderBy: 'id DESC',
    );

    return hasil.map((data) => Pelanggan.fromMap(data)).toList();
  }

  // SEARCH: Mencari pelanggan
  Future<List<Pelanggan>> searchPelanggan(String kataKunci) async {
    final db = await database;

    final hasil = await db.query(
      'pelanggan',
      where: '''
        nama_pelanggan LIKE ?
        OR nomor_wa LIKE ?
        OR kode_pelanggan LIKE ?
      ''',
      whereArgs: [
        '%$kataKunci%',
        '%$kataKunci%',
        '%$kataKunci%',
      ],
      orderBy: 'id DESC',
    );

    return hasil.map((data) => Pelanggan.fromMap(data)).toList();
  }

  // UPDATE: Mengubah data pelanggan
  Future<int> updatePelanggan(Pelanggan pelanggan) async {
    final db = await database;

    return await db.update(
      'pelanggan',
      pelanggan.toMap(),
      where: 'id = ?',
      whereArgs: [pelanggan.id],
    );
  }

  // DELETE: Menghapus pelanggan
  Future<int> deletePelanggan(int id) async {
    final db = await database;

    return await db.delete(
      'pelanggan',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Menghitung jumlah pelanggan
  Future<int> countPelanggan() async {
    final db = await database;

    return Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM pelanggan'),
        ) ??
        0;
  }

  // Menutup database
  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
