/// قرّاء متاحون للاستماع (تلاوة آية بآية من everyayah.com).
class Reciter {
  final String name;
  final String folder;
  const Reciter(this.name, this.folder);

  String urlFor(int surah, int ayah) {
    String p(int n) => n.toString().padLeft(3, '0');
    return 'https://everyayah.com/data/$folder/${p(surah)}${p(ayah)}.mp3';
  }
}

const List<Reciter> reciters = [
  Reciter('مشاري راشد العفاسي', 'Alafasy_128kbps'),
  Reciter('عبد الباسط عبد الصمد (مرتّل)', 'Abdul_Basit_Murattal_192kbps'),
  Reciter('عبد الباسط عبد الصمد (مجوّد)', 'Abdul_Basit_Mujawwad_128kbps'),
  Reciter('عبد الرحمن السديس', 'Abdurrahmaan_As-Sudais_192kbps'),
  Reciter('سعود الشريم', 'Saood_ash-Shuraym_128kbps'),
  Reciter('ماهر المعيقلي', 'MaherAlMuaiqly128kbps'),
  Reciter('محمود خليل الحصري', 'Husary_128kbps'),
  Reciter('محمد صديق المنشاوي (مرتّل)', 'Minshawy_Murattal_128kbps'),
  Reciter('محمد صديق المنشاوي (مجوّد)', 'Minshawy_Mujawwad_192kbps'),
  Reciter('أبو بكر الشاطري', 'Abu_Bakr_Ash-Shaatree_128kbps'),
  Reciter('علي بن عبد الرحمن الحذيفي', 'Hudhaify_128kbps'),
  Reciter('هاني الرفاعي', 'Hani_Rifai_192kbps'),
  Reciter('أحمد بن علي العجمي', 'Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net'),
  Reciter('سعد الغامدي', 'Ghamadi_40kbps'),
  Reciter('ناصر القطامي', 'Nasser_Alqatami_128kbps'),
  Reciter('ياسر الدوسري', 'Yasser_Ad-Dussary_128kbps'),
  Reciter('عبد الله بصفر', 'Abdullah_Basfar_192kbps'),
  Reciter('محمد أيوب', 'Muhammad_Ayyoub_128kbps'),
  Reciter('صلاح البدير', 'Salah_Al_Budair_128kbps'),
  Reciter('محمد جبريل', 'Muhammad_Jibreel_128kbps'),
];
