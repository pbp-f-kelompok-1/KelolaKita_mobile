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

  @JsonKey(includeToJson: false)
  final DateTime? createdAt;

  @JsonKey(includeToJson: false)
  final DateTime? updatedAt;

  factory Pemeriksaan.fromJson(Map<String, dynamic> json) =>
      _$PemeriksaanFromJson(json);

  Map<String, dynamic> toJson() => _$PemeriksaanToJson(this);
}