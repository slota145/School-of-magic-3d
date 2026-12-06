# Dokument projektowy

Oznaczenie **[?]** = otwarte pytanie do decyzji.

## 1. Wizja
Przygodowa gra 3D w stylu cel shaded. Gracz jest uczniem szkoły magii w zamku.
Rdzeń: zręcznościowe rzucanie zaklęć gestami myszy + rozwój przez praktykę.
Świat i nazwy całkowicie własne.
- [?] Nazwa szkoły/świata, ton (baśniowy / poważniejszy)
- Kamera: TPP (trzecia osoba)

## 2. Główna pętla gry
Dzień w szkole: eksploracja zamku → zajęcia (nauka zaklęć/receptur) →
praktyka (pojedynki, mikstury, zadania) → wzrost mocy → nowe zajęcia/obszary.
- [?] Czy jest kalendarz/plan lekcji i upływ czasu
- [?] Czy jest fabuła główna, czy pętla sandboxowa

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
- [?] Oceny/punkty i ich wpływ na grę
- [?] Czy zajęcia można opuścić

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
