import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/produk.dart';
import '../models/karyawan.dart';
import '../models/pelanggan.dart';
import '../models/transaksi.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();

  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  // ==========================================
  // AKSES DATABASE
  // ==========================================

  Future<Database> get database async {
    if (_database != null) return _database!;

    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
    } else if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    _database = await _initDatabase();
    return _database!;
  }

  // ==========================================
  // INISIALISASI DATABASE
  // ==========================================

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
      version: 5,

      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },

      onCreate: (db, version) async {
        await _buatTabelProduk(db);
        await _buatTabelKaryawan(db);
        await _buatTabelPelanggan(db);
        await _buatTabelTransaksi(db);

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

        if (oldVersion < 5) {
          await _buatTabelTransaksi(db);
        }

        await _isiDataAwal(db);
        await _isiDataAwalKaryawan(db);
      },
    );
  }

  // ==========================================
  // MEMBUAT TABEL PRODUK
  // ==========================================

  Future<void> _buatTabelProduk(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS produk (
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

  // ==========================================
  // MEMBUAT TABEL KARYAWAN
  // ==========================================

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

  // ==========================================
  // MEMBUAT TABEL PELANGGAN
  // ==========================================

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

  // ==========================================
  // MEMBUAT TABEL TRANSAKSI
  // ==========================================

  Future<void> _buatTabelTransaksi(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nomor_faktur TEXT UNIQUE NOT NULL,
        tanggal_transaksi TEXT NOT NULL,
        id_karyawan INTEGER NOT NULL,
        id_pelanggan INTEGER,
        total_item INTEGER NOT NULL,
        total_belanja REAL NOT NULL,
        nominal_bayar REAL NOT NULL,
        nominal_kembali REAL NOT NULL,
        metode_pembayaran TEXT NOT NULL,
        status_transaksi TEXT DEFAULT 'SELESAI'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS detail_transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL,
        id_produk INTEGER NOT NULL,
        nama_produk TEXT NOT NULL,
        harga_satuan REAL NOT NULL,
        jumlah_qty INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (id_transaksi)
          REFERENCES transaksi (id)
          ON DELETE CASCADE
      )
    ''');

    debugPrint('Tabel transaksi berhasil dibuat!');
    debugPrint('Tabel detail transaksi berhasil dibuat!');
  }

  // ==========================================
  // DATA AWAL PRODUK
  // ==========================================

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

  // ==========================================
  // DATA AWAL KARYAWAN
  // ==========================================

  Future<void> _isiDataAwalKaryawan(Database db) async {
    final jumlah =
        Sqflite.firstIntValue(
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

  Future<List<Produk>> ambilSemuaProduk() async {
    final db = await database;

    final hasil = await db.query('produk', orderBy: 'id DESC');

    return hasil.map((data) => Produk.fromMap(data)).toList();
  }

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

  Future<int> hapusProduk(int id) async {
    final db = await database;

    return await db.delete('produk', where: 'id = ?', whereArgs: [id]);
  }

  // ==========================================
  // CRUD KARYAWAN
  // ==========================================

  Future<int> insertKaryawan(Karyawan karyawan) async {
    final db = await database;
    return await db.insert('karyawan', karyawan.toMap());
  }

  Future<List<Karyawan>> getAllKaryawan() async {
    final db = await database;

    final hasil = await db.query('karyawan', orderBy: 'id ASC');

    return hasil.map((data) => Karyawan.fromMap(data)).toList();
  }

  Future<int> updateKaryawan(Karyawan karyawan) async {
    final db = await database;

    return await db.update(
      'karyawan',
      karyawan.toMap(),
      where: 'id = ?',
      whereArgs: [karyawan.id],
    );
  }

  Future<int> deleteKaryawan(int id) async {
    final db = await database;

    return await db.delete('karyawan', where: 'id = ?', whereArgs: [id]);
  }

  // ==========================================
  // CRUD PELANGGAN
  // ==========================================

  Future<int> insertPelanggan(Pelanggan pelanggan) async {
    final db = await database;

    return await db.insert(
      'pelanggan',
      pelanggan.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Pelanggan>> getAllPelanggan() async {
    final db = await database;

    final hasil = await db.query('pelanggan', orderBy: 'id DESC');

    return hasil.map((data) => Pelanggan.fromMap(data)).toList();
  }

  Future<List<Pelanggan>> searchPelanggan(String kataKunci) async {
    final db = await database;

    final hasil = await db.query(
      'pelanggan',
      where: '''
        nama_pelanggan LIKE ?
        OR nomor_wa LIKE ?
        OR kode_pelanggan LIKE ?
      ''',
      whereArgs: ['%$kataKunci%', '%$kataKunci%', '%$kataKunci%'],
      orderBy: 'id DESC',
    );

    return hasil.map((data) => Pelanggan.fromMap(data)).toList();
  }

  Future<int> updatePelanggan(Pelanggan pelanggan) async {
    final db = await database;

    return await db.update(
      'pelanggan',
      pelanggan.toMap(),
      where: 'id = ?',
      whereArgs: [pelanggan.id],
    );
  }

  Future<int> deletePelanggan(int id) async {
    final db = await database;

    return await db.delete('pelanggan', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countPelanggan() async {
    final db = await database;

    return Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM pelanggan'),
        ) ??
        0;
  }

  // ==========================================
  // SIMPAN TRANSAKSI POS
  // ==========================================

  Future<int> simpanTransaksi(
    Transaksi transaksi,
    List<DetailTransaksi> details,
  ) async {
    if (details.isEmpty) {
      throw ArgumentError('Keranjang belanja masih kosong!');
    }

    if (transaksi.nominalBayar < transaksi.totalBelanja) {
      throw ArgumentError('Nominal pembayaran tidak mencukupi!');
    }

    final db = await database;

    return await db.transaction<int>((txn) async {
      // Periksa stok seluruh barang sebelum transaksi disimpan.
      for (final item in details) {
        if (item.jumlahQty <= 0) {
          throw StateError('Jumlah barang harus lebih dari nol!');
        }

        final produk = await txn.query(
          'produk',
          columns: ['stok'],
          where: 'id = ?',
          whereArgs: [item.idProduk],
          limit: 1,
        );

        if (produk.isEmpty) {
          throw StateError('Produk ${item.namaProduk} tidak ditemukan!');
        }

        final stok = (produk.first['stok'] as num).toInt();

        if (stok < item.jumlahQty) {
          throw StateError(
            'Stok ${item.namaProduk} tidak mencukupi. '
            'Stok tersedia: $stok',
          );
        }
      }

      // 1. Simpan transaksi induk.
      final idTransaksi = await txn.insert('transaksi', transaksi.toMap());

      // 2. Simpan detail dan potong stok.
      for (final item in details) {
        final detail = DetailTransaksi(
          idTransaksi: idTransaksi,
          idProduk: item.idProduk,
          namaProduk: item.namaProduk,
          hargaSatuan: item.hargaSatuan,
          jumlahQty: item.jumlahQty,
          subtotal: item.subtotal,
        );

        await txn.insert('detail_transaksi', detail.toMap());

        // Potong stok hanya jika stok masih mencukupi.
        final jumlahBerubah = await txn.rawUpdate(
          '''
          UPDATE produk
          SET stok = stok - ?
          WHERE id = ? AND stok >= ?
          ''',
          [item.jumlahQty, item.idProduk, item.jumlahQty],
        );

        if (jumlahBerubah != 1) {
          throw StateError('Gagal memperbarui stok ${item.namaProduk}!');
        }
      }

      return idTransaksi;
    });
  }

  // ==========================================
  // MENGAMBIL SEMUA TRANSAKSI
  // ==========================================

  Future<List<Transaksi>> getAllTransaksi() async {
    final db = await database;

    final hasil = await db.rawQuery('''
      SELECT
        t.*,
        k.nama_karyawan AS nama_karyawan,
        p.nama_pelanggan AS nama_pelanggan
      FROM transaksi t
      LEFT JOIN karyawan k
        ON t.id_karyawan = k.id
      LEFT JOIN pelanggan p
        ON t.id_pelanggan = p.id
      ORDER BY t.id DESC
    ''');

    return hasil.map((data) => Transaksi.fromMap(data)).toList();
  }

  // ==========================================
  // MENGAMBIL DETAIL TRANSAKSI
  // ==========================================

  Future<List<DetailTransaksi>> getDetailTransaksi(int idTransaksi) async {
    final db = await database;

    final hasil = await db.query(
      'detail_transaksi',
      where: 'id_transaksi = ?',
      whereArgs: [idTransaksi],
      orderBy: 'id ASC',
    );

    return hasil.map((data) => DetailTransaksi.fromMap(data)).toList();
  }

  // ==========================================
  // RINGKASAN OMZET HARI INI
  // ==========================================

  Future<Map<String, dynamic>> getRingkasanOmzetHariIni() async {
    final db = await database;

    final now = DateTime.now();

    final todayPrefix =
        '${now.year}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';

    final hasil = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(total_belanja), 0) AS total_omzet,
        COUNT(*) AS total_transaksi,
        COALESCE(SUM(total_item), 0) AS total_item_terjual
      FROM transaksi
      WHERE tanggal_transaksi LIKE ?
      AND status_transaksi = 'SELESAI'
      ''',
      ['$todayPrefix%'],
    );

    return {
      'total_omzet': (hasil.first['total_omzet'] as num).toDouble(),
      'total_transaksi': (hasil.first['total_transaksi'] as num).toInt(),
      'total_item_terjual': (hasil.first['total_item_terjual'] as num).toInt(),
    };
  }

  // ==========================================
  // ANALITIK TOP PRODUK TERLARIS
  // ==========================================

  Future<List<Map<String, dynamic>>> getTopProdukTerlaris({
    int limit = 5,
  }) async {
    final db = await database;

    return await db.rawQuery(
      '''
      SELECT
        d.id_produk,
        d.nama_produk,
        SUM(d.jumlah_qty) AS total_terjual,
        SUM(d.subtotal) AS total_pendapatan
      FROM detail_transaksi d
      INNER JOIN transaksi t
        ON d.id_transaksi = t.id
      WHERE t.status_transaksi = 'SELESAI'
      GROUP BY d.id_produk, d.nama_produk
      ORDER BY total_terjual DESC
      LIMIT ?
      ''',
      [limit],
    );
  }

  // ==========================================
  // GENERATE NOMOR FAKTUR
  // ==========================================

  Future<String> generateNomorFaktur() async {
    final db = await database;

    final now = DateTime.now();

    final dateCode =
        '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';

    final hasil = await db.rawQuery(
      '''
      SELECT COUNT(*) AS count_today
      FROM transaksi
      WHERE nomor_faktur LIKE ?
      ''',
      ['INV-$dateCode-%'],
    );

    final count = ((hasil.first['count_today'] as num?)?.toInt() ?? 0) + 1;

    final counter = count.toString().padLeft(3, '0');

    return 'INV-$dateCode-$counter';
  }

  // ==========================================
  // MENUTUP DATABASE
  // ==========================================

  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
