import 'flags.dart';

/// Domande incluse nell'app: in rete viaggia solo l'id.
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
];

Question? questionById(String id) {
  for (final q in [...questionBank, ...flagQuestions]) {
    if (q.id == id) return q;
  }
  return null;
}
