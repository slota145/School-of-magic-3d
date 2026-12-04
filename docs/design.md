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
- [?] Lista przedmiotów (zaklęcia, eliksiry, pojedynki, …)
- [?] Oceny/punkty i ich wpływ na grę
- [?] Czy zajęcia można opuścić

## 6. Mikstury
Zbieranie składników w zamku/okolicy → warzenie w kociołku → efekty (leczenie, buffy).
- [?] Mechanika warzenia: kolejność składników, timing, mieszanie gestami myszy?
- [?] Skąd składniki: sklep, zbieranie, nagrody
- [?] Jakość mikstury zależna od wykonania

## 7. Styl graficzny
- Cel shading: shader toon (2–3 progi światła) + obrys (inverted hull lub post-process).
- Nasycone kolory, proste formy, low/mid-poly.
- Efekty zaklęć: wyraziste, kolor zależny od szkoły magii; ślad kreski widoczny na ekranie.
- [?] Paleta i referencje stylu
- [?] Obrys: per-mesh czy post-process
