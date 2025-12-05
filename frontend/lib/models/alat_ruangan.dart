class AlatRuangan {
  int? id;
  String nama;
  String jenis;
  String? fotoPath;
  String? status;
  DateTime? createdAt;

  AlatRuangan({
    this.id,
    required this.nama,
    required this.jenis,
    this.fotoPath,
    this.status,
    this.createdAt,
  });

  factory AlatRuangan.fromJson(Map<String, dynamic> json) {
    return AlatRuangan(
      id: json['id'],
      nama: json['nama'],
      jenis: json['jenis'],
      fotoPath: json['foto_path'],
      status: json['status'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama': nama,
      'jenis': jenis,
      'foto_path': fotoPath,
      'status': status,
    };
  }
}
