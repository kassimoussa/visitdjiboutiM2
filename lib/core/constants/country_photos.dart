/// Photo hébergée en ligne (Wikimedia Commons) avec ses informations de licence.
///
/// Les miniatures utilisent des largeurs standard de Wikimedia (960 px).
/// Pour remplacer ces images par celles de l'API / d'un CDN, il suffit de
/// modifier les URLs ci-dessous : aucun autre fichier n'est concerné.
class CountryPhoto {
  final String url;
  final String author;
  final String license;
  final String sourceUrl;

  const CountryPhoto({
    required this.url,
    required this.author,
    required this.license,
    required this.sourceUrl,
  });
}

class CountryPhotos {
  CountryPhotos._();

  /// Paysage de reliefs au coucher du soleil (image principale).
  static const hero = CountryPhoto(
    url:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/0/07/Observatoire%2C_Djibouti.jpg/960px-Observatoire%2C_Djibouti.jpg',
    author: 'Clovis conchou',
    license: 'CC BY-SA 4.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Observatoire,_Djibouti.jpg',
  );

  /// Vallée dans les monts Goda (forêt du Day).
  static const relief = CountryPhoto(
    url:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/0/01/Goda_Mountains_-_National_Park_of_For%C3%AAt_du_Day_%28cropped%29.jpg/960px-Goda_Mountains_-_National_Park_of_For%C3%AAt_du_Day_%28cropped%29.jpg',
    author: 'Singlab',
    license: 'CC BY-SA 3.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Goda_Mountains_-_National_Park_of_For%C3%AAt_du_Day_(cropped).jpg',
  );

  /// Lac Assal.
  static const lakeAssal = CountryPhoto(
    url:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/3/3a/Lake_Assal_1-Djibouti.jpg/960px-Lake_Assal_1-Djibouti.jpg',
    author: 'Fishercd',
    license: 'Domaine public',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Lake_Assal_1-Djibouti.jpg',
  );

  /// Lac Abbé et ses cheminées de calcaire.
  static const lakeAbbe = CountryPhoto(
    url:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/f/f3/Lac_Abbe-01.JPG/960px-Lac_Abbe-01.JPG',
    author: 'Rolf Cosar',
    license: 'CC BY 3.0',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Lac_Abbe-01.JPG',
  );

  /// Paysage désertique.
  static const desert = CountryPhoto(
    url:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/6/61/D%C3%A9sert%2C_Djibouti.jpg/960px-D%C3%A9sert%2C_Djibouti.jpg',
    author: 'Clovis conchou',
    license: 'CC BY-SA 4.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:D%C3%A9sert,_Djibouti.jpg',
  );

  /// Île Maskali.
  static const maskali = CountryPhoto(
    url:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/0/00/%C3%8Ele_maskali%2C_Djibouti.jpg/960px-%C3%8Ele_maskali%2C_Djibouti.jpg',
    author: 'Clovis conchou',
    license: 'CC BY-SA 4.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:%C3%8Ele_maskali,_Djibouti.jpg',
  );

  /// Plage de l'île Moucha.
  static const moucha = CountryPhoto(
    url:
        'https://upload.wikimedia.org/wikipedia/commons/thumb/5/51/Superbe_plage_de_l%27%C3%AEle_Moucha%2C_baign%C3%A9e_par_une_mer_%C3%A9meraude%2C_%C3%A0_Djibouti.jpg/960px-Superbe_plage_de_l%27%C3%AEle_Moucha%2C_baign%C3%A9e_par_une_mer_%C3%A9meraude%2C_%C3%A0_Djibouti.jpg',
    author: 'Anai171',
    license: 'CC BY-SA 4.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Superbe_plage_de_l%27%C3%AEle_Moucha,_baign%C3%A9e_par_une_mer_%C3%A9meraude,_%C3%A0_Djibouti.jpg',
  );

  /// Toutes les photos, pour la section « crédits ».
  static const all = <CountryPhoto>[
    hero,
    relief,
    lakeAssal,
    lakeAbbe,
    desert,
    maskali,
    moucha,
  ];
}
