/// Domanda a risposta multipla della banca del Quiz.
class Question {
  const Question({
    required this.id,
    required this.text,
    required this.options,
    required this.correct,
    this.flagId,
  });

  final String id;
  final String text;
  final List<String> options;
  final int correct;

  /// Se presente, la domanda mostra questa bandiera da scoprire.
  final String? flagId;
}

const questionBank = <Question>[
  Question(id: 'cap_au', text: "Qual è la capitale dell'Australia?", options: ['Sydney', 'Canberra', 'Melbourne', 'Perth'], correct: 1),
  Question(id: 'cap_ca', text: 'Qual è la capitale del Canada?', options: ['Toronto', 'Vancouver', 'Ottawa', 'Montréal'], correct: 2),
  Question(id: 'cap_br', text: 'Qual è la capitale del Brasile?', options: ['Brasília', 'Rio de Janeiro', 'São Paulo', 'Salvador'], correct: 0),
  Question(id: 'cap_tr', text: 'Qual è la capitale della Turchia?', options: ['Istanbul', 'Smirne', 'Antalya', 'Ankara'], correct: 3),
  Question(id: 'cap_ma', text: 'Qual è la capitale del Marocco?', options: ['Casablanca', 'Rabat', 'Marrakech', 'Fès'], correct: 1),
  Question(id: 'cap_ch', text: 'Qual è la capitale della Svizzera?', options: ['Zurigo', 'Ginevra', 'Berna', 'Basilea'], correct: 2),
  Question(id: 'cap_nz', text: 'Qual è la capitale della Nuova Zelanda?', options: ['Wellington', 'Auckland', 'Christchurch', 'Queenstown'], correct: 0),
  Question(id: 'cap_vn', text: 'Qual è la capitale del Vietnam?', options: ['Ho Chi Minh', 'Da Nang', 'Huế', 'Hanoi'], correct: 3),
  Question(id: 'geo_river', text: "Qual è il fiume più lungo d'Europa?", options: ['Danubio', 'Volga', 'Reno', 'Dnepr'], correct: 1),
  Question(id: 'geo_lake', text: "Qual è il lago più grande d'Italia?", options: ['Lago di Como', 'Lago Maggiore', 'Lago di Garda', 'Trasimeno'], correct: 2),
  Question(id: 'geo_peak', text: 'Su quale continente si trova il monte Aconcagua?', options: ['Sud America', 'Asia', 'Africa', 'Nord America'], correct: 0),
  Question(id: 'geo_border', text: 'Quale stato confina sia con la Francia sia con la Spagna?', options: ['Monaco', 'Belgio', 'Portogallo', 'Andorra'], correct: 3),
  Question(id: 'cap_ke', text: 'Qual è la capitale del Kenya?', options: ['Mombasa', 'Nairobi', 'Kisumu', 'Nakuru'], correct: 1),
  Question(id: 'cap_pk', text: 'Qual è la capitale del Pakistan?', options: ['Karachi', 'Lahore', 'Islamabad', 'Peshawar'], correct: 2),
  Question(id: 'cap_ng', text: 'Qual è la capitale della Nigeria?', options: ['Abuja', 'Lagos', 'Kano', 'Ibadan'], correct: 0),
  Question(id: 'cap_kz', text: 'Qual è la capitale del Kazakistan?', options: ['Almaty', 'Shymkent', 'Karaganda', 'Astana'], correct: 3),
  Question(id: 'cap_mm', text: 'Qual è la capitale del Myanmar?', options: ['Yangon', 'Naypyidaw', 'Mandalay', 'Bago'], correct: 1),
  Question(id: 'cap_si', text: 'Qual è la capitale della Slovenia?', options: ['Maribor', 'Capodistria', 'Lubiana', 'Kranj'], correct: 2),
  Question(id: 'cap_hr', text: 'Qual è la capitale della Croazia?', options: ['Zagabria', 'Spalato', 'Fiume', 'Zara'], correct: 0),
  Question(id: 'cap_pt', text: 'Qual è la capitale del Portogallo?', options: ['Porto', 'Coimbra', 'Faro', 'Lisbona'], correct: 3),
  Question(id: 'cap_no', text: 'Qual è la capitale della Norvegia?', options: ['Bergen', 'Oslo', 'Trondheim', 'Stavanger'], correct: 1),
  Question(id: 'cap_eg', text: "Qual è la capitale dell'Egitto?", options: ['Alessandria', 'Luxor', 'Il Cairo', 'Giza'], correct: 2),
  Question(id: 'cap_ar', text: "Qual è la capitale dell'Argentina?", options: ['Buenos Aires', 'Córdoba', 'Rosario', 'Mendoza'], correct: 0),
  Question(id: 'cap_kr', text: 'Qual è la capitale della Corea del Sud?', options: ['Busan', 'Incheon', 'Daegu', 'Seul'], correct: 3),
  Question(id: 'cap_ph', text: 'Qual è la capitale delle Filippine?', options: ['Cebu', 'Manila', 'Davao', 'Quezon City'], correct: 1),
  Question(id: 'geo_ocean', text: "Qual è l'oceano più grande?", options: ['Atlantico', 'Indiano', 'Pacifico', 'Artico'], correct: 2),
  Question(id: 'geo_desert', text: 'Qual è il deserto caldo più grande del mondo?', options: ['Sahara', 'Gobi', 'Kalahari', 'Deserto arabico'], correct: 0),
  Question(id: 'geo_alps', text: 'Qual è la montagna più alta delle Alpi?', options: ['Monte Rosa', 'Cervino', 'Gran Paradiso', 'Monte Bianco'], correct: 3),
  Question(id: 'geo_biggest', text: 'Qual è lo stato più esteso del mondo?', options: ['Canada', 'Russia', 'Cina', 'Stati Uniti'], correct: 1),
  Question(id: 'geo_smallest', text: 'Qual è lo stato più piccolo del mondo?', options: ['Monaco', 'San Marino', 'Città del Vaticano', 'Nauru'], correct: 2),
  Question(id: 'geo_paris', text: 'Quale fiume attraversa Parigi?', options: ['Senna', 'Loira', 'Rodano', 'Garonna'], correct: 0),
  Question(id: 'geo_rome', text: 'Quale fiume attraversa Roma?', options: ['Arno', 'Po', 'Adige', 'Tevere'], correct: 3),
  Question(id: 'geo_island', text: 'Qual è l\'isola più grande del Mediterraneo?', options: ['Sardegna', 'Sicilia', 'Cipro', 'Corsica'], correct: 1),
  Question(id: 'geo_regions', text: "Quante regioni ha l'Italia?", options: ['18', '19', '20', '21'], correct: 2),
  Question(id: 'geo_suez', text: 'Quale canale collega il Mediterraneo al Mar Rosso?', options: ['Suez', 'Panama', 'Corinto', 'Kiel'], correct: 0),
  Question(id: 'geo_strait', text: "Quale stretto separa l'Europa dall'Africa?", options: ['Bosforo', 'Messina', 'Dardanelli', 'Gibilterra'], correct: 3),
  Question(id: 'geo_pop', text: 'Qual è il paese più popoloso del mondo?', options: ['Cina', 'India', 'Stati Uniti', 'Indonesia'], correct: 1),
  Question(id: 'geo_states', text: 'Quale continente ha più stati?', options: ['Asia', 'Europa', 'Africa', 'Sud America'], correct: 2),
  Question(id: 'sci_planet', text: 'Qual è il pianeta più grande del sistema solare?', options: ['Saturno', 'Giove', 'Nettuno', 'Urano'], correct: 1),
  Question(id: 'sci_red', text: 'Quale pianeta è chiamato "pianeta rosso"?', options: ['Venere', 'Mercurio', 'Marte', 'Giove'], correct: 2),
  Question(id: 'sci_gas', text: 'Quale gas assorbono le piante dall\'aria?', options: ['Anidride carbonica', 'Ossigeno', 'Azoto', 'Elio'], correct: 0),
  Question(id: 'sci_au', text: 'Qual è il simbolo chimico dell\'oro?', options: ['Ag', 'Or', 'Go', 'Au'], correct: 3),
  Question(id: 'sci_bones', text: 'Quante ossa ha il corpo umano adulto?', options: ['106', '206', '306', '156'], correct: 1),
  Question(id: 'sci_light', text: 'Cosa viaggia più veloce?', options: ['Il suono', 'Un jet supersonico', 'La luce', 'Un fulmine globulare'], correct: 2),
  Question(id: 'sci_water', text: 'A quanti gradi Celsius bolle l\'acqua al livello del mare?', options: ['100', '90', '120', '80'], correct: 0),
  Question(id: 'sci_mammal', text: 'Qual è il mammifero più grande?', options: ['Elefante africano', 'Squalo balena', 'Giraffa', 'Balenottera azzurra'], correct: 3),
  Question(id: 'his_moon', text: 'Chi è stato il primo uomo a camminare sulla Luna?', options: ['Buzz Aldrin', 'Neil Armstrong', 'Jurij Gagarin', 'Michael Collins'], correct: 1),
  Question(id: 'his_america', text: 'In che anno Colombo arrivò in America?', options: ['1492', '1500', '1453', '1517'], correct: 0),
  Question(id: 'his_unity', text: 'In che anno è stato proclamato il Regno d\'Italia?', options: ['1848', '1870', '1861', '1918'], correct: 2),
  Question(id: 'his_wall', text: 'In che anno è caduto il muro di Berlino?', options: ['1991', '1985', '1979', '1989'], correct: 3),
  Question(id: 'art_gioconda', text: 'Chi ha dipinto la Gioconda?', options: ['Michelangelo', 'Leonardo da Vinci', 'Raffaello', 'Caravaggio'], correct: 1),
  Question(id: 'art_dante', text: 'Chi ha scritto la Divina Commedia?', options: ['Dante Alighieri', 'Francesco Petrarca', 'Giovanni Boccaccio', 'Alessandro Manzoni'], correct: 0),
  Question(id: 'art_sistina', text: 'Chi ha affrescato la volta della Cappella Sistina?', options: ['Giotto', 'Botticelli', 'Michelangelo', 'Tiziano'], correct: 2),
  Question(id: 'mus_verdi', text: 'Chi ha composto l\'Aida?', options: ['Giacomo Puccini', 'Gioachino Rossini', 'Vincenzo Bellini', 'Giuseppe Verdi'], correct: 3),
  Question(id: 'misc_olymp', text: 'Ogni quanti anni si svolgono le Olimpiadi estive?', options: ['2', '4', '5', '3'], correct: 1),
  Question(id: 'misc_chess', text: 'Quante caselle ha una scacchiera?', options: ['64', '81', '49', '100'], correct: 0),
  Question(id: 'misc_rainbow', text: 'Quanti colori si contano tradizionalmente nell\'arcobaleno?', options: ['5', '6', '7', '8'], correct: 2),
  Question(id: 'misc_hexagon', text: 'Quanti lati ha un esagono?', options: ['5', '8', '7', '6'], correct: 3),
];

