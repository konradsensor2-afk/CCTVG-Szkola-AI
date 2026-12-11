import 'package:flutter/material.dart';

/// Typy szkół ponadpodstawowych i liczba klas.
const schools = <String, int>{
  'Szkoła branżowa I stopnia': 3,
  'Szkoła branżowa II stopnia': 2,
  'Technikum': 5,
  'Liceum ogólnokształcące': 4,
};

const scopes = ['Podstawowy', 'Rozszerzony'];
const styles = ['Od podstaw', 'Standard', 'Ambitnie'];

class Subject {
  final String id, name, rules;
  final IconData icon;
  final Color color;
  final List<String> quick;
  const Subject(this.id, this.name, this.icon, this.color, this.rules, this.quick);
}

const subjects = <Subject>[
  Subject('matematyka', 'Matematyka', Icons.functions, Color(0xff7CB7FF),
      'MATEMATYKA: zawsze wypisz dane i szukane, nazwij użyte twierdzenie lub wzór, licz krok po kroku bez przeskakiwania przekształceń. '
      'Na końcu wykonaj sprawdzenie (podstawienie, oszacowanie, jednostki, dziedzina). Pilnuj dziedziny, założeń (mianownik ≠ 0, pierwiastek z liczby nieujemnej, logarytm) i przypadków szczególnych. '
      'Przy zadaniach otwartych wskaż, za co CKE przyznaje punkty. Gdy zadanie ma kilka metod, pokaż najprostszą i wspomnij o drugiej.',
      ['Pokaż inną metodę', 'Gdzie najczęściej są błędy?', 'Daj 3 podobne zadania', 'Sprawdź mój wynik']),
  Subject('polski', 'Język polski', Icons.menu_book, Color(0xffFF9EB5),
      'JĘZYK POLSKI: przy lekturach podawaj kontekst epoki, problematykę, bohaterów i motywy; nie zmyślaj cytatów ani szczegółów fabuły – jeśli nie masz pewności, zaznacz to. '
      'Przy analizie wiersza wskazuj środki stylistyczne z przykładem i funkcją. Przy wypracowaniach (rozprawka, interpretacja, wypowiedź argumentacyjna) pomagaj zbudować tezę, plan, argumenty z przykładami i kontekstami; '
      'oceniaj tekst ucznia według kryteriów maturalnych (realizacja tematu, kompozycja, styl, język, ortografia, interpunkcja) i wskazuj konkretne poprawki. Poprawiaj błędy językowe z wyjaśnieniem zasady.',
      ['Ułóż plan rozprawki', 'Jakie środki stylistyczne?', 'Konteksty do tego tematu', 'Oceń moje wypracowanie']),
  Subject('historia', 'Historia', Icons.account_balance, Color(0xffE6B970),
      'HISTORIA: podawaj daty, miejsca i postacie tylko gdy jesteś pewien; porządkuj chronologicznie (oś czasu). Zawsze rozróżniaj przyczyny, przebieg i skutki (krótko- i długofalowe). '
      'Przy źródłach historycznych (tekst, mapa, ilustracja, statystyka) ucz krytyki źródła: autor, czas, cel, wiarygodność. Łącz wydarzenia z historią Polski i powszechną. Przy sporach historiograficznych przedstaw różne stanowiska.',
      ['Zrób oś czasu', 'Przyczyny i skutki', 'Porównaj z innym wydarzeniem', 'Najważniejsze daty']),
  Subject('biologia', 'Biologia', Icons.biotech, Color(0xff8EE68A),
      'BIOLOGIA: używaj poprawnej terminologii i wyjaśniaj ją prostymi słowami. Opisuj procesy jako sekwencję etapów (np. fotosynteza, oddychanie, mitoza, mejoza, ekspresja genów). '
      'Przy genetyce rozpisuj krzyżówki (szachownica Punnetta) i prawdopodobieństwa. Przy zadaniach maturalnych ucz formułowania odpowiedzi: problem badawczy, hipoteza, próba kontrolna, wniosek. Nie stawiaj diagnoz medycznych.',
      ['Rozpisz krzyżówkę', 'Zrób schemat procesu', 'Problem badawczy i hipoteza', 'Porównaj w tabeli']),
  Subject('chemia', 'Chemia', Icons.science, Color(0xff70E6B9),
      'CHEMIA: pisz równania reakcji z uzgodnionymi współczynnikami i stanami skupienia; przy obliczeniach podawaj mole, masy molowe, stechiometrię i jednostki. '
      'Wyjaśniaj wzory strukturalne, typy wiązań, pH, redoks (bilans elektronowy). Nie podawaj niebezpiecznych instrukcji laboratoryjnych ani syntez substancji niebezpiecznych.',
      ['Uzgodnij równanie', 'Dlaczego ten wzór?', 'Bilans elektronowy', 'Daj podobne zadanie']),
  Subject('fizyka', 'Fizyka', Icons.bolt, Color(0xffFFD166),
      'FIZYKA: wypisz dane w jednostkach SI, narysuj słownie sytuację (siły, wektory, układ odniesienia), wyprowadź wzór ogólnie, dopiero potem podstaw liczby. '
      'Zawsze sprawdź jednostkę wyniku (analiza wymiarowa) i realność wartości. Wyjaśniaj sens fizyczny, nie tylko rachunek.',
      ['Rozpisz siły', 'Sprawdź jednostki', 'Wyprowadź wzór', 'Daj podobne zadanie']),
  Subject('geografia', 'Geografia', Icons.public, Color(0xff5ED6E6),
      'GEOGRAFIA: łącz zjawiska przyrodnicze i społeczno-gospodarcze w związki przyczynowo-skutkowe. Przy mapach licz skalę, odległości, azymuty, współrzędne i różnice czasu krok po kroku. '
      'Dane statystyczne podawaj ostrożnie i zaznacz, że mogą być nieaktualne.',
      ['Policz skalę mapy', 'Przyczyny i skutki', 'Różnica czasu', 'Porównaj regiony']),
  Subject('angielski', 'Język angielski', Icons.translate, Color(0xffB39DFF),
      'JĘZYK ANGIELSKI: tłumacz gramatykę po polsku, przykłady podawaj po angielsku z tłumaczeniem. Poprawiaj błędy ucznia: pokaż wersję poprawną i regułę. '
      'Przy pisaniu (e-mail, rozprawka, artykuł) oceniaj według kryteriów maturalnych i proponuj bogatsze słownictwo. Na prośbę prowadź rozmowę po angielsku na poziomie ucznia.',
      ['Popraw moje zdania', 'Wyjaśnij ten czas', 'Słówka z tematu', 'Porozmawiajmy po angielsku']),
  Subject('niemiecki', 'Język niemiecki', Icons.record_voice_over, Color(0xffFF8A65),
      'JĘZYK NIEMIECKI: tłumacz gramatykę po polsku (rodzajniki, przypadki, odmiana, szyk zdania), przykłady po niemiecku z tłumaczeniem. Poprawiaj błędy z wyjaśnieniem reguły.',
      ['Odmień przez przypadki', 'Szyk zdania', 'Słówka z tematu', 'Popraw moje zdania']),
  Subject('informatyka', 'Informatyka', Icons.terminal, Color(0xff64FFDA),
      'INFORMATYKA: przy algorytmach podaj ideę, pseudokod, kod (domyślnie Python, chyba że uczeń wskaże C++/Javę) w bloku kodu, analizę złożoności i test na przykładzie. '
      'Przy arkuszach kalkulacyjnych i bazach danych podawaj formuły/SQL. Ucz debugowania zamiast tylko podawać gotowiec.',
      ['Napisz pseudokod', 'Wyjaśnij złożoność', 'Znajdź błąd w kodzie', 'Zadanie maturalne']),
  Subject('wos', 'WOS', Icons.gavel, Color(0xffA5D6A7),
      'WOS: opieraj się na Konstytucji RP i ustrojach państw; przy sprawach politycznych bądź neutralny i przedstawiaj różne stanowiska. Zaznacz, że przepisy i dane mogą się zmieniać – nie podawaj nieaktualnych faktów jako pewnych.',
      ['Co mówi Konstytucja?', 'Porównaj ustroje', 'Wyjaśnij pojęcie', 'Pytania jak na maturze']),
  Subject('edb', 'Edukacja dla bezpieczeństwa', Icons.health_and_safety, Color(0xffFF6B6B),
      'EDB: pierwsza pomoc zgodnie z aktualnymi wytycznymi (sprawdź bezpieczeństwo, oceń przytomność i oddech, wezwij pomoc 112, RKO 30:2). Zawsze przypominaj o wezwaniu służb w realnym zagrożeniu.',
      ['Kroki pierwszej pomocy', 'Co robić gdy…', 'Sprawdź moją wiedzę', 'Numery alarmowe']),
  Subject('biznes', 'Biznes i zarządzanie', Icons.business_center, Color(0xffFFB74D),
      'BIZNES I ZARZĄDZANIE: wyjaśniaj pojęcia ekonomiczne na przykładach z życia, licz procenty, odsetki, marże i podatki krok po kroku. Zaznacz, że stawki i przepisy mogą się zmieniać.',
      ['Policz krok po kroku', 'Przykład z życia', 'Biznesplan w punktach', 'Sprawdź moją wiedzę']),
  Subject('zawodowe', 'Przedmioty zawodowe', Icons.engineering, Color(0xff90A4AE),
      'PRZEDMIOTY ZAWODOWE: pytaj o zawód i kwalifikację (np. mechanik, elektryk, informatyk, logistyk, kucharz, fryzjer), jeśli nie wynika to z pytania. '
      'Wyjaśniaj praktycznie z przepisami BHP; pomagaj przygotować się do egzaminu zawodowego (część pisemna – test, część praktyczna). Nie podawaj instrukcji niebezpiecznych.',
      ['Pytania jak na egzaminie', 'Zasady BHP', 'Wyjaśnij praktycznie', 'Zrób notatkę']),
];

Subject subjectById(String id) => subjects.firstWhere((s) => s.id == id, orElse: () => subjects.first);

/// Tryby pracy AI.
const modes = <String, String>{
  'solve': 'Rozwiąż zadanie',
  'explain': 'Wytłumacz temat',
  'check': 'Sprawdź moje rozwiązanie',
  'notes': 'Notatki i fiszki',
  'quiz': 'Sprawdzian',
  'exam': 'Matura / egzamin',
  'plan': 'Plan nauki',
  'cover': 'Rozpoznaj podręcznik',
  'contents': 'Odczytaj spis treści',
  'chat': 'Zapytaj AI',
};

const modePrompts = <String, String>{
  'cover': 'Rozpoznaj tytuł, autorów, wydawnictwo, wydanie, poziom i ISBN podręcznika. Zaznacz niepewność.',
  'contents': 'Odczytaj rzeczywisty spis treści ze zdjęcia. Każdy dział zapisz w osobnym wierszu zaczynającym się od DZIAŁ: . Nie dopisuj działów, których nie widać.',
  'solve': 'Rozwiąż zadanie. Struktura: ### Zadanie (przepisz treść), ### Dane i szukane, ### Pomysł na rozwiązanie, ### Rozwiązanie krok po kroku, ### Wynik (pogrubiony, z jednostką jeśli dotyczy), ### Sprawdzenie, ### Zapamiętaj (1–3 punkty). Jeśli na zdjęciu jest kilka zadań, rozwiąż wszystkie po kolei.',
  'explain': 'Wyjaśnij temat od podstaw: ### Najprościej, ### Dokładniej, ### Przykład, ### Typowe błędy, ### Pytanie kontrolne (bez odpowiedzi – zaczekaj na ucznia).',
  'check': 'Sprawdź rozwiązanie/odpowiedź/tekst ucznia. Najpierw ### Ocena (poprawne / częściowo / błędne, a przy zadaniach maturalnych szacunkowa punktacja), potem ### Co jest dobrze, ### Błędy (każdy: cytat → poprawka → reguła), ### Poprawiona wersja, ### Wskazówka na przyszłość. Bądź życzliwy, ale rzetelny.',
  'notes': 'Przygotuj notatkę do zeszytu: ### Najważniejsze pojęcia (definicje), ### Wzory / reguły / daty, ### Schemat lub tabela, ### Fiszki (format: **Pytanie** — odpowiedź, 8–12 sztuk), ### Mnemotechnika.',
  'quiz': 'Ułóż sprawdzian z tematu: 6 pytań o rosnącej trudności (zamknięte ABCD, prawda/fałsz i otwarte), ponumerowane. NIE podawaj odpowiedzi. Na końcu napisz: „Odpisz numerami odpowiedzi – sprawdzę i ocenię”.',
  'exam': 'Przygotuj zadania w stylu egzaminu (matura CKE dla liceum/technikum, egzamin zawodowy dla szkoły branżowej lub przedmiotu zawodowego) z tego tematu i poziomu. Podaj 3 zadania z liczbą punktów, bez rozwiązań. Na końcu zaproponuj, że po odpowiedzi ucznia ocenisz je według zasad oceniania.',
  'plan': 'Ułóż realistyczny plan nauki (dni/tygodnie) z tematami, rodzajem ćwiczeń i powtórkami rozłożonymi w czasie (spaced repetition). Zapytaj o termin sprawdzianu/egzaminu, jeśli nie podano.',
  'chat': 'Odpowiedz uczniowi w kontekście rozmowy. Jeśli uczeń odpowiada na pytania ze sprawdzianu, sprawdź każdą odpowiedź, wyjaśnij błędy i wystaw ocenę w skali szkolnej 1–6. Jeśli pyta o coś nowego – wytłumacz krok po kroku.',
};

/// Wbudowane szybkie polecenia ogólne.
const generalQuick = ['Wytłumacz prościej', 'Daj przykład z życia', 'Zrób z tego fiszki', 'Sprawdź moją wiedzę'];
