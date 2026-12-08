/// Katalog jalur aset gambar, ikon 3D, dan indeks tab navigasi Beranda.
abstract final class HomeAssets {
  static const String heroArtwork = 'assets/images/home/forest-hero.webp';

  static const String brandLeafIcon =
      'assets/images/home/icons/home_brand_leaf.png';
  static const String submitIcon = 'assets/images/home/icons/home_submit.png';
  static const String locationIcon =
      'assets/images/home/icons/home_location.png';
  static const String scheduleIcon =
      'assets/images/home/icons/home_schedule.png';
  static const String reuseIcon = 'assets/images/home/icons/home_reuse.png';
  static const String sparkIcon = 'assets/images/home/icons/home_spark.png';

  // Reuse ikon 3D modul Edukasi agar seluruh aplikasi tampil seragam.
  static const String eduArticleIcon =
      'assets/images/education/icons/nav_artikel.png';
  static const String agendaIcon =
      'assets/images/education/icons/nav_agenda.png';
  static const String partnerIcon =
      'assets/images/education/icons/nav_mitra.png';
  static const String distributionIcon =
      'assets/images/education/icons/dist_paket.png';
  static const String recycleIcon =
      'assets/images/education/icons/partner_bank_sampah.png';
  static const String reduceIcon =
      'assets/images/education/icons/partner_hijau.png';
}

abstract final class HomeTabIndex {
  static const int beranda = 0;
  static const int lokasi = 1;
  static const int ajukan = 2;
  static const int jadwal = 3;
  static const int edukasi = 4;
  static const int profil = 5;
}
