/// Domande incluse nell'app: in rete viaggia solo l'id.
class Question {
  const Question({
    required this.id,
    required this.text,
    required this.options,
    required this.correct,
  });

  final String id;
  final String text;
  final List<String> options;
  final int correct;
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
];

Question? questionById(String id) {
  for (final q in questionBank) {
    if (q.id == id) return q;
  }
  return null;
}
