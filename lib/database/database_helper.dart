import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/produk.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();

  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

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
      version: 2,
      onCreate: (db, version) async {
        await _buatTabelProduk(db);
        await _isiDataAwal(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            ALTER TABLE produk
            ADD COLUMN diskon_persen INTEGER NOT NULL DEFAULT 0
          ''');
        }

        await _isiDataAwal(db);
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

  // Memasukkan data awal
  Future<void> _isiDataAwal(Database db) async {
    final jumlah =
        Sqflite.firstIntValue(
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

  // Menghapus produk
  Future<int> hapusProduk(int id) async {
    final db = await database;

    return await db.delete('produk', where: 'id = ?', whereArgs: [id]);
  }

  // Menutup database
  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
