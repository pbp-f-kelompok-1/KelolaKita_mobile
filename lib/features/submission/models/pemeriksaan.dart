import 'package:json_annotation/json_annotation.dart';

part 'pemeriksaan.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Pemeriksaan {
  const Pemeriksaan({
    this.id,
    this.pengguna,
    required this.namaBarang,
    required this.kategoriBarang,
    required this.kondisiBarang,
    this.catatanTambahan,
    this.kategoriPenanganan = 'Menunggu',
    this.rekomendasiPenanganan,
    this.mitraRekomendasi,
    this.fotoBarang = const [],
    this.createdAt,
    this.updatedAt,
  });

  @JsonKey(includeToJson: false)
  final String? id;

  @JsonKey(includeToJson: false)
  final int? pengguna;

  final String namaBarang;
  final String kategoriBarang;
  final String kondisiBarang;
  final String? catatanTambahan;

  @JsonKey(defaultValue: 'Menunggu')
  final String kategoriPenanganan;

  final String? rekomendasiPenanganan;
  final String? mitraRekomendasi;

  @JsonKey(includeToJson: false, defaultValue: <FotoBarang>[])
  final List<FotoBarang> fotoBarang;

  @JsonKey(includeToJson: false)
  final DateTime? createdAt;

  @JsonKey(includeToJson: false)
  final DateTime? updatedAt;

  factory Pemeriksaan.fromJson(Map<String, dynamic> json) =>
      _$PemeriksaanFromJson(json);

  Map<String, dynamic> toJson() => _$PemeriksaanToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class FotoBarang {
  const FotoBarang({required this.id, required this.gambar});
  final int id;
  final String gambar; // URL lengkap

  factory FotoBarang.fromJson(Map<String, dynamic> json) =>
      _$FotoBarangFromJson(json);
  Map<String, dynamic> toJson() => _$FotoBarangToJson(this);
}
