class Karyawan {
  final int? id;
  final String namaKaryawan;
  final String pin;
  final String peran;

  const Karyawan({
    this.id,
    required this.namaKaryawan,
    required this.pin,
    required this.peran,
  });

  // Mengubah data database menjadi objek Karyawan
  factory Karyawan.fromMap(Map<String, dynamic> map) {
    return Karyawan(
      id: (map['id'] as num?)?.toInt(),
      namaKaryawan: map['nama_karyawan'] as String,
      pin: map['pin'] as String,
      peran: map['peran'] as String,
    );
  }

  // Mengubah objek Karyawan menjadi Map database
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama_karyawan': namaKaryawan,
      'pin': pin,
      'peran': peran,
    };
  }
}
