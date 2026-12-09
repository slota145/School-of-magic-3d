# Plan zamku (szkic)

> **Umowny.** Skala i dokładne rozłożenie pomieszczeń są orientacyjne – to szkic układu,
> nie wymiarowany rzut. Przy budowie poziomów trzymamy się relacji (co z czym sąsiaduje,
> gdzie są przejścia), a wymiary dobieramy do rozgrywki.

![Piętro 2](img/castle_plan_floor2.png)

## Piętro 2

Północ = góra rysunku.

- **Dziedziniec** – środek zamku, otwarty (bez dachu), poziom niżej (parter, y = −7). Wejście: schody kręcone
  w wieżyczce przy korytarzu północnym (x −13.3). `scenes/castle/courtyard/courtyard.tscn`.
- **Pierścień korytarzy** wokół dziedzińca: północny, wschodni (szeroki), południowy i zachodni.
  - **Korytarz zachodni** (po przeciwnej stronie niż sala zaklęć) jest oddzielony od reszty
    pierścienia drzwiami/przejściami na obu końcach – przechodzi w **antresolę Wielkiej sali**.
- **Sala zaklęć** – wąska, długa sala po wschodniej stronie dziedzińca, między dziedzińcem
  a korytarzem wschodnim. Wejścia od północy i południa (z korytarzy), w połowie długości
  mały przedsionek/schowki. To obecna `scenes/castle/rooms/spell_classroom.tscn`.
- **Wielka sala** (zachód) – wysoka, przez dwa piętra; na tym poziomie widać ją z antresoli.
- **Główny hol** (południe) – wysoki, z reprezentacyjnymi schodami (dwa biegi z bocznymi
  podestami) prowadzącymi na to piętro.
- Pomieszczenie w **południowo-zachodnim narożniku** – też wysokie (jak Wielka sala i hol,
  szary obrys = przestrzeń z niższej kondygnacji).
- **Klatka schodowa** po wschodniej stronie korytarza wschodniego (dwa biegi i podest).
- **Dormitorium** – środkowa sala północna, za korytarzem północnym (drzwi w x -27.3..-23.3):
  dwa piętra – parter: pokój wspólny ze schodami, czytelnia i pokój gier; piętro: korytarz, trzy zamknięte
  sypialnie i sypialnia gracza (płn.-zach.), okna na północ. `scenes/castle/rooms/dormitory.tscn`.
- Pozostałe sale na tym piętrze (beżowe, jeszcze bez przeznaczenia): dwie na północy,
  wysunięta na północny wschód, dwie po wschodniej stronie za klatką schodową i duża
  w narożniku południowo-wschodnim. **Niepodpisane pomieszczenia to tylko wypełniacze** –
  mogą mieć zupełnie inny kształt, wielkość i liczbę; ustalone są tylko podpisane.

Parter (y = −7): **Klub pojedynków** na zachód od końca krużganka południowego (wysoka sala przez dwa piętra
ze sceną i trybunami) i **sala treningowa** na południe od niego. `scenes/castle/rooms/duel_club.tscn`.

Legenda szkicu: beżowe wypełnienie = pomieszczenia na tym piętrze; szary obrys bez
wypełnienia = wysokie przestrzenie z niższego piętra; kreskowanie = schody.

## Referencje wyglądu (`docs/concept/`, obrazki AI)

Klimat i detale, nie wymiary – układ wg planu powyżej.

- `entrance_hall.jpg` – **Główny hol**: sklepienie krzyżowo-żebrowe, galerie na piętrze, schody
  „cesarskie” (środkowy bieg na podest, z niego dwa boczne biegi na galerie). Ten układ schodów
  zastępuje opis „dwa biegi z bocznymi podestami”.
- `dining_hall.jpg` – **Wielka sala**: długie stoły z ławami, kominek z gobelinem między wysokimi oknami,
  wiszące świece i latarnie, sztandary domów, kręte schody na **antresolę** z balustradą.
- `courtyard.jpg` – **Dziedziniec**: trawnik, kamienne ścieżki na krzyż, świecąca magiczna fontanna
  w środku, drzewa (jedno jesienne), ławki, latarnie; wokół gotyckie arkady i blanki.
- `cloister.jpg` – **Krużganki** (pierścień korytarzy od strony dziedzińca): arkady z maswerkiem,
  latarnie na łańcuchach, ławki pod ścianą, widok na fontannę.
- `library.jpg` – **Biblioteka**: dwa piętra regałów, galeria z balustradą, dwoje krętych schodów, drewniany dach
  z belkami, wysokie witraże, stoły z ławami i pulpit na środku.
- `fountain_top.jpg`, `fountain_side.jpg` – **Fontanna** dziedzińca: z góry ośmiopłatkowa niecka z runami,
  z boku dwie czasze i iglica. Widoki się różnią – model łączy obrys z góry z sylwetką z boku.
- `potion_classroom.png` – sala eliksirów; `student_character_sheet.png` – postać ucznia.
