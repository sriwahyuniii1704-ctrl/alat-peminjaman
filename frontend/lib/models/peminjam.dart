class Peminjam {
  int? id;
  String nama;
  String domisili;
  DateTime tanggalBooking;
  DateTime tanggalCheckout;
  String? fotoKtpPath;
  int? alatRuanganId;
  String? status;
  String? alatRuanganNama;
  DateTime? createdAt;

  Peminjam({
    this.id,
    required this.nama,
    required this.domisili,
    required this.tanggalBooking,
    required this.tanggalCheckout,
    this.fotoKtpPath,
    this.alatRuanganId,
    this.status,
    this.alatRuanganNama,
    this.createdAt,
  });

  factory Peminjam.fromJson(Map<String, dynamic> json) {
    return Peminjam(
      id: json['id'],
      nama: json['nama'],
      domisili: json['domisili'],
      tanggalBooking: DateTime.parse(json['tanggal_booking']),
      tanggalCheckout: DateTime.parse(json['tanggal_checkout']),
      fotoKtpPath: json['foto_ktp_path'],
      alatRuanganId: json['alat_ruangan_id'],
      status: json['status'],
      alatRuanganNama: json['alat_ruangan_nama'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama': nama,
      'domisili': domisili,
      'tanggal_booking': tanggalBooking.toIso8601String().split('T')[0],
      'tanggal_checkout': tanggalCheckout.toIso8601String().split('T')[0],
      'foto_ktp_path': fotoKtpPath,
      'alat_ruangan_id': alatRuanganId,
      'status': status,
    };
  }
}
