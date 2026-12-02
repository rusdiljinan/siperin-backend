class KategoriModel {
  final int id;
  final String nama;
  final String? fotoUrl;

  const KategoriModel({required this.id, required this.nama, this.fotoUrl});

  factory KategoriModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] is int
        ? json['id'] as int
        : int.tryParse(json['id']?.toString() ?? '') ?? 0;
    final nama = json['nama_kategori']?.toString().trim().isNotEmpty == true
        ? json['nama_kategori'].toString().trim()
        : json['nama']?.toString().trim() ??
              json['name']?.toString().trim() ??
              '';
    final fotoUrl =
        json['foto']?.toString() ??
        json['foto_url']?.toString() ??
        json['image_url']?.toString();

    return KategoriModel(id: id, nama: nama, fotoUrl: fotoUrl);
  }
}
