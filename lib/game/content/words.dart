// Contenuti delle modalità di deduzione, parole e sociali.

/// Chi sono?: (soluzione, alias accettati, 5 indizi dal più difficile al più facile).
const whoAmIBank = <(String, List<String>, List<String>)>[
  ('Leonardo da Vinci', ['Leonardo', 'Da Vinci'], [
    'Scrivevo al contrario, da destra a sinistra.',
    'Ho progettato macchine volanti secoli prima degli aerei.',
    'Sono nato in Toscana nel 1452 e morto in Francia.',
    "Ho dipinto L'Ultima Cena a Milano.",
    'Il mio ritratto più famoso è al Louvre e sorride appena.',
  ]),
  ('Marie Curie', ['Curie', 'Maria Skłodowska', 'Maria Curie'], [
    'Sono nata a Varsavia, ma ho lavorato a Parigi.',
    'I miei appunti sono ancora radioattivi.',
    'Ho scoperto due elementi chimici, uno con il nome della mia patria.',
    'Sono stata la prima persona a vincere due premi Nobel.',
    'Ho studiato la radioattività con mio marito Pierre.',
  ]),
  ('Venezia', [], [
    'Sono stata una repubblica per più di mille anni.',
    'Ospito il più antico festival del cinema del mondo.',
    'Ho un ponte famoso per i sospiri.',
    'Ogni anno, a febbraio, mi riempio di maschere.',
    'Al posto delle strade ho i canali e le gondole.',
  ]),
  ('Albert Einstein', ['Einstein'], [
    'Ho lavorato in un ufficio brevetti a Berna.',
    'Mi hanno offerto la presidenza di Israele, ma ho rifiutato.',
    'Ho vinto il Nobel per l\'effetto fotoelettrico.',
    'Una mia foto con la lingua di fuori è famosissima.',
    'La mia equazione più nota è E = mc².',
  ]),
  ('Cristoforo Colombo', ['Colombo'], [
    'Sono nato a Genova, ma ho navigato per la Spagna.',
    'Le mie navi erano tre e una si chiamava Santa María.',
    'Sono morto convinto di aver raggiunto l\'Asia.',
    'Sono partito da Palos nell\'agosto del 1492.',
    'Ho "scoperto" l\'America.',
  ]),
  ('Torre Eiffel', ['Tour Eiffel'], [
    'Sono stata costruita per un\'esposizione universale.',
    'Molti artisti dell\'epoca mi consideravano orribile.',
    'Ogni sette anni mi riverniciano.',
    'Sono alta circa 330 metri.',
    'Sono il simbolo di Parigi.',
  ]),
  ('Giuseppe Verdi', ['Verdi'], [
    'Sono nato vicino a Busseto, in Emilia.',
    'Il mio cognome è stato usato come acronimo patriottico.',
    'Un coro di una mia opera è considerato un inno non ufficiale.',
    'Ho scritto Rigoletto e La traviata.',
    'Ho composto l\'Aida e il Nabucco.',
  ]),
  ('Frida Kahlo', ['Kahlo', 'Frida'], [
    'Un incidente in autobus mi ha cambiato la vita.',
    'Ho sposato due volte lo stesso pittore muralista.',
    'Vivevo nella "Casa Azul" a Coyoacán.',
    'Ho dipinto moltissimi autoritratti.',
    'Sono una pittrice messicana famosa per le mie sopracciglia.',
  ]),
];

/// Connessioni: 4 gruppi (nome, 4 parole).
const connectionsBank = <List<(String, List<String>)>>[
  [
    ('Pianeti', ['MARTE', 'VENERE', 'GIOVE', 'SATURNO']),
    ('Giorni della settimana', ['LUNEDÌ', 'MERCOLEDÌ', 'SABATO', 'DOMENICA']),
    ('Dei romani', ['NETTUNO', 'PLUTONE', 'VULCANO', 'MINERVA']),
    ('Formati di pasta', ['PENNE', 'FUSILLI', 'RIGATONI', 'FARFALLE']),
  ],
  [
    ('Strumenti a fiato', ['FLAUTO', 'TROMBA', 'CLARINETTO', 'OBOE']),
    ('Pesci', ['TROTA', 'SOGLIOLA', 'ORATA', 'BRANZINO']),
    ('Carte da gioco italiane', ['DENARI', 'COPPE', 'SPADE', 'BASTONI']),
    ('___ di mare', ['RICCIO', 'CAVALLUCCIO', 'STELLA', 'FRUTTI']),
  ],
];

/// Bluff: (frase con ____ al posto della risposta, risposta vera, alias).
const bluffBank = <(String, String, List<String>)>[
  ('Nel 1386 in Francia un ____ fu processato e giustiziato per omicidio.', 'maiale', []),
  ('Il primo oggetto venduto su eBay fu un ____ rotto.', 'puntatore laser', ['laser']),
  ('In Svizzera è vietato possedere un solo ____, perché si sentirebbe solo.', 'porcellino d\'India', ['cavia', 'porcellino']),
  ('Il nome originale di Google era ____.', 'BackRub', ['Back Rub']),
  ('Gli astronauti dell\'Apollo 11 non potevano permettersi un\'assicurazione, così firmarono migliaia di ____.', 'autografi', ['autografo']),
  ('Nell\'antica Roma un colore molto costoso si otteneva da un tipo di ____.', 'lumaca di mare', ['murice', 'lumaca', 'mollusco']),
];

/// Impostore: (parola della maggioranza, parola dell'impostore).
const impostorBank = <(String, String)>[
  ('Pizza', 'Focaccia'),
  ('Spiaggia', 'Piscina'),
  ('Treno', 'Metropolitana'),
  ('Chitarra', 'Violino'),
  ('Gatto', 'Tigre'),
  ('Caffè', 'Tè'),
  ('Natale', 'Capodanno'),
  ('Ospedale', 'Farmacia'),
];

/// Nomi, cose, città: categorie tra cui pescarne 5.
const categoryBank = <String>[
  'Nome', 'Città', 'Animale', 'Cosa', 'Frutta o verdura', 'Mestiere', 'Paese', 'Marca',
];

/// Lettere usate in Nomi, cose, città (quelle con abbastanza parole).
const categoryLetters = ['A', 'B', 'C', 'D', 'F', 'G', 'L', 'M', 'N', 'P', 'R', 'S', 'T', 'V'];

/// Parola segreta: parole da indovinare (5 lettere, senza accenti).
const wordleTargets = <String>[
  'CARTA', 'MONTE', 'PIANO', 'LIBRO', 'SEDIA', 'PORTA', 'TRENO', 'FIUME', 'NOTTE', 'CUORE',
];
