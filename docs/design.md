# Dokument projektowy

Oznaczenie **[?]** = otwarte pytanie do decyzji.

## 1. Wizja
Przygodowa gra 3D w stylu cel shaded. Gracz jest uczniem szkoły magii w zamku.
Rdzeń: zręcznościowe rzucanie zaklęć gestami myszy + rozwój przez praktykę.
Świat i nazwy całkowicie własne.
- [?] Nazwa szkoły/świata, ton (baśniowy / poważniejszy)
- Kamera: TPP (trzecia osoba)

## 2. Główna pętla gry
Spokojne „życie w szkole” bez presji czasu: na zamek rzucono zaklęcia, przez które czas płynie
tu inaczej – uczniowie mają tyle czasu na naukę, ile potrzebują.

### Dzień
1. **Pobudka w dormitorium** przy własnym łóżku (start dnia).
2. **Rano – czas wolny**: ekran postaci (plan zajęć), biblioteka, ćwiczenia, warzenie.
3. **Lekcja 1** → ocena.
4. **Popołudnie – czas wolny.**
5. **Lekcja 2** → ocena.
6. **Wieczór – czas wolny**: aktywności poboczne, pojedynki, znajomi.
7. **Łóżko**: podsumowanie dnia (oceny, punkty domu, umiejętności, popularność) + zapis gry.

### Upływ czasu
- Pory dnia (rano, lekcja 1, popołudnie, lekcja 2, wieczór, noc) zmieniają się **tylko przez
  zdarzenia**: rozpoczęcie/ukończenie lekcji, pójście spać. Chodzenie i aktywności nie zużywają czasu.
- Lekcje są **obowiązkowe**: nie da się iść spać przed lekcjami z planu; lekcja czeka na gracza
  (zaczyna się, gdy usiądzie w ławce). Pora dnia zmienia światło (rano / popołudnie / wieczór).
- Tydzień ma plan zajęć (dane w `data/`), semestr kończy się egzaminami i rankingiem domów.

### Postęp
Oceny + punkty domu, umiejętności rosnące z praktyki (i z książek), popularność,
odblokowane zaklęcia/receptury → nowe obszary zamku i aktywności.
- [?] Fabuła główna (wątki rozłożone na semestry) czy czysty sandbox – na razie sandbox z wydarzeniami

## 2a. Domy
Na początku gry gracz wybiera dom. Oceny, osiągnięcia i zachowanie dają/odbierają punkty domu;
na koniec semestru ranking. Motyw: niebo i księżyc.
| Dom | Kolor szat | Cecha (wstępnie) |
|---|---|---|
| Zmierzch | fiolet | spokój, refleksja, teoria |
| Pełnia | srebro | odwaga, pojedynki |
| Nów | granat (nocne niebo) | tajemnice, odkrywanie |
| Jutrzenka | róż koralowy (świt) | nowe początki, eliksiry, pomaganie |
- Stroje uczniów: `recolor_hue.py` – fiolet, srebro, granat, koral (obszycia; NPC losują z 4).

## 2b. Ekran postaci
Zakładki: **Plan zajęć** (dziś/tydzień), **Umiejętności** (poziomy zaklęć, warzenia, przedmiotów),
**Oceny**, **Popularność** (jedna liczba z opisem poziomu, np. „Nieznany” → „Gwiazda szkoły”),
dom i jego punkty.

## 2c. Oceny
Skala słowna (nazwy własne, do ustalenia), np. Wybitny / Dobry / Zadowalający / Słaby.
Na ocenę z lekcji zaklęć wpływają: pomyłki, przygotowanie (zaklęcie znane wcześniej z książki /
przeczytany rozdział), płynność gestu (premia, bez presji czasu), odpowiedzi na pytania nauczyciela.
Rodzaje lekcji: **nauka** (nowe zaklęcie), **praktyka** (znane umiejętności), **sprawdzian**,
**teoria** (pytania z lore) – jako kroki lekcji w danych (`data/lessons/`).

## 2d. Popularność
Jedna liczba; rośnie/maleje od czynów (pomoc uczniom, wygrane pojedynki, psoty, oceny).
Musi mieć widoczne skutki: reakcje NPC, zaproszenia (kluby, turnieje), dostęp do aktywności.

## 2e. Książki i lore
Biblioteka i książki rozrzucone po zamku: rozdziały z lore (zaklęcia, eliksiry, historia szkoły)
i ukryte księgi uczące zaklęć/receptur przed lekcją → wyższa ocena. Lore pisane razem z treścią
(lekcja Płomienia → lore Płomienia), w danych, żeby nauczyciel i książki z niego korzystały.

## 2f. Pierwszy kawałek: jeden pełny dzień
1. **Stan gry** (autoload): dzień, pora dnia, plan zajęć, oceny, punkty domu, popularność; zapis.
2. **Dormitorium** z łóżkiem gracza (kit zamku) – start/koniec dnia, podsumowanie przy łóżku.
3. **Plan zajęć** w danych – zrobione: tydzień Pon–Pt (Zaklęcia – Płomień, Eliksiry – Wywar orzeźwiający), znane zaklęcie = powtórka; HUD, panel (Tab), tablica w dormitorium.
4. **Ocena lekcji** – zrobione: poprawność 60%, płynność (prostota kresek) 25%, przygotowanie (znane zaklęcie) 15%; eliksiry = jakość mikstury; ocena daje punkty domu i popularność.
5. **Ekran postaci** – zrobione: karta ucznia (Tab) – podgląd 3D, dom, popularność z opisem, zakładki Plan · Oceny · Zaklęcia · Mikstury.
6. **Wybór domu** – zrobione: ekran na start nowej gry (herby, cechy, podgląd w szacie), obszycia szat w kolorze domu (granat, koral); później ceremonia w wielkiej sali.

## 3. System zaklęć
### Kreski
- Całe zaklęcie = jeden gest: wciśnięcie LPM rozpoczyna, puszczenie kończy sekwencję.
- Kreski w obrębie gestu rozdzielane po zmianie kierunku (narożnik) lub krótkiej pauzie.
- Kierunek z kąta wektora start→koniec, kwantyzowany do 8 sektorów po 45°:
  `N, NE, E, SE, S, SW, W, NW`.
- Minimalna długość kreski (filtr przypadkowych ruchów).

### Sekwencje
- Zaklęcie = sekwencja kierunków dowolnej długości, np. `[E]`, `[N, S]`, `[NE, W, SE, N]`.
- Większość zaklęć: 2–3 kreski, najpotężniejsze: 4–5.
- Definicje w `data/spells/` (nazwa, sekwencja, efekt, koszt, bazowa moc).
- Rozpoznawanie: dokładne dopasowanie całej sekwencji po puszczeniu LPM (`[N]` ≠ `[N, S]`), brak konfliktu prefiksów.
- Błąd (brak dopasowania): iskry z różdżki, krótka blokada kolejnego zaklęcia.
- [?] Limit czasu: „komfortowy” – wartość do testów (maks. czas gestu / pauzy)
- [?] Tolerancja kąta: sztywne 45° czy martwe strefy przy granicach sektorów
- Celowanie: celownik kamery (środek ekranu); podczas rysowania gestu kamera stoi.

### Rozwój mocy
- Każde użycie zaklęcia daje mu doświadczenie; poziomy zwiększają moc/zasięg/czas.
- [?] Krzywa (liniowa / malejące przyrosty), limit poziomów
- [?] Czy precyzja/szybkość rzucenia wpływa na siłę i przyrost XP
- [?] Czy nieużywane zaklęcia słabną

## 4. Pojedynki
Starcia 1v1 z uczniami/nauczycielami (trening, turnieje).
- Zaklęcia ofensywne, obronne (tarcze), kontry.
- [?] Czas rzeczywisty czy z elementami turowymi
- [?] Zasób: mana / stamina / cooldowny
- Podczas rysowania gestu czas lekko zwalnia (ok. 50%, do strojenia).
- [?] Czy przeciwnik widzi/odczytuje gest (możliwość kontry)

## 5. Zajęcia
Lekcje uczą nowych zaklęć i receptur w formie minigier (np. narysuj sekwencję N razy).
- Lekcja zaklęcia: [E] przy miejscu w ławce → postać siada, kamera stała (przybliżona) na nauczyciela
  i tablicę, Esc = wstań (przerywa lekcję). Nauczyciel mówi wstęp (dymek + napis na dole), rysuje gest
  na tablicy, pokazuje zaklęcie (Płomień zapala świecę), potem gracz powtarza gest N razy (licznik 2/3,
  pochwała lub podpowiedź z numerem błędnej kreski). Na koniec zaklęcie jest odblokowane.
- Zaklęcia odblokowuje się na lekcjach; docelowo uczeń przychodzi bez żadnego zaklęcia
  (tymczasowo na start: magiczny pocisk i zasłona). Postęp zapisywany na dysk.
- [?] Lista przedmiotów (zaklęcia, eliksiry, pojedynki, …)
- Oceny: patrz 2c. Zajęcia są obowiązkowe (patrz 2).

## 6. Mikstury
Zbieranie składników w zamku/okolicy → warzenie w kociołku → efekty (leczenie, buffy).

### Ekran warzenia
- Wejście: E przy kociołku → osobny ekran ze stałą kamerą (z góry, pod skosem) na blat; Esc = wyjście.
- Stanowisko: kociołek na ogniu z pokrętłem, moździerz z tłuczkiem, deska z nożem, księga z przepisem,
  półka/taca ze składnikami (słoiki z liczbą sztuk).
- Przenoszenie: LPM podnosi przedmiot, unosi się nad blatem; znacznik na blacie pokazuje, gdzie upadnie.
  Spadanie animowane skryptem (bez fizyki brył).
- Moździerz: chwyt za tłuczek, **tłuczenie ruchem myszy w górę/dół**; składnik przechodzi z kawałków w proszek.
- Deska: cięcie nożem ruchem w dół wzdłuż zaznaczonych linii (liczba i równość kawałków).
- Moździerz/deskę przenosi się nad kociołek i przechyla, żeby wsypać zawartość.
- Ogień: pokrętło ustawia siłę; temperatura kociołka goni ją z bezwładnością (widać po bąblach/parze/kolorze).
- Mieszanie: łyżką gestami (kierunki jak w zaklęciach, np. „3× w prawo”).
- Księga: strona renderowana z UI (SubViewport) – bieżący krok dużą ikoną + krótki tekst, poprzednie odhaczone;
  klik przybliża księgę. Opcjonalna poświata na narzędziu do użycia.

### Zasady
- **Jakość zamiast porażki**: każdy krok ma tolerancję (drobność, kawałki, temperatura, kolejność);
  błędy obniżają jakość. Zepsucie tylko przy grubym błędzie (zły składnik).
- **Bez presji czasu**: spokojne warzenie, temperatura nie „ucieka” sama.
- Przepisy jako dane (`data/potions/`), logika (`BrewingSession`) oddzielona od 3D i testowana osobno.

### Etapy
1. Scena, przenoszenie ze znacznikiem, kociołek, prosty przepis (dodaj składniki w kolejności). ✅
2. Moździerz (StationItem: przenoszenie/narzędzie; tłuczek góra-dół myszą, forma GROUND + `fineness_min`). ✅
3. Deska i nóż (mysz w bok ustawia ostrze, w dół tnie; forma CHOPPED: liczba i równość kawałków). ✅
4. Ogień: pokrętło (LPM + mysz), temperatura z bezwładnością, krok HEAT, przypalanie powyżej 92%. ✅
5. Mieszanie chochlą: StirTracker (obroty CW/CCW, pociągnięcia w 8 kierunkach), krok STIR. ✅
6. Księga: strony z SubViewport (lista kroków + bieżący krok), kliknięcie przybliża kamerę. ✅
7. Ocena (PotionGrade), ekwipunek (autoload Inventory, zapis user://inventory.cfg, lista w menu pauzy), wejście z sali: [E] przy kociołku → nakładka (SubViewport, pauza), Esc wraca. ✅
- [?] Skąd składniki: sklep, zbieranie, nagrody

## 7. Styl graficzny
- Cel shading: shader toon (2–3 progi światła) + obrys (inverted hull lub post-process).
- Nasycone kolory, proste formy, low/mid-poly.
- Efekty zaklęć: wyraziste, kolor zależny od szkoły magii; ślad kreski widoczny na ekranie.
- [?] Paleta i referencje stylu
- [?] Obrys: per-mesh czy post-process
