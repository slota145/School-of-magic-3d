# Dokument projektowy

Oznaczenie **[?]** = otwarte pytanie do decyzji.

## 1. Wizja
Przygodowa gra 3D w stylu cel shaded. Gracz jest uczniem szkoły magii w zamku.
Rdzeń: zręcznościowe rzucanie zaklęć gestami myszy + rozwój przez praktykę.
Świat i nazwy całkowicie własne.
- [?] Nazwa szkoły/świata, ton (baśniowy / poważniejszy)
- [?] Kamera: TPP czy FPP

## 2. Główna pętla gry
Dzień w szkole: eksploracja zamku → zajęcia (nauka zaklęć/receptur) →
praktyka (pojedynki, mikstury, zadania) → wzrost mocy → nowe zajęcia/obszary.
- [?] Czy jest kalendarz/plan lekcji i upływ czasu
- [?] Czy jest fabuła główna, czy pętla sandboxowa

## 3. System zaklęć
### Kreski
- Kreska = prosty ruch myszą od wciśnięcia do zwolnienia przycisku (lub do pauzy).
- Kierunek z kąta wektora start→koniec, kwantyzowany do 8 sektorów po 45°:
  `N, NE, E, SE, S, SW, W, NW`.
- Minimalna długość kreski (filtr przypadkowych ruchów).

### Sekwencje
- Zaklęcie = sekwencja kierunków dowolnej długości, np. `[E]`, `[N, S]`, `[NE, W, SE, N]`.
- Proste zaklęcia: 1–2 kreski, potężne: 3–4.
- Definicje w `data/spells/` (nazwa, sekwencja, efekt, koszt, bazowa moc).
- Rozpoznawanie: dopasowanie do najdłuższej pasującej sekwencji / prefiksu.
- [?] Ostateczna liczba kresek na zaklęcie i maks. długość
- [?] Limit czasu między kreskami? (np. 1 s, potem sekwencja się resetuje)
- [?] Jak kończy się sekwencja: timeout, osobny klawisz, czy automatycznie po dopasowaniu
- [?] Co przy błędzie: fizzle bez kosztu, utrata many, efekt uboczny/losowy?
- [?] Konflikty prefiksów (`[N]` vs `[N, S]`) – czekać na timeout czy blokować takie pary
- [?] Tolerancja kąta: sztywne 45° czy martwe strefy przy granicach sektorów
- [?] Czy celowanie odbywa się osobno (kamera) czy wynika z gestu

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
- [?] Spowolnienie czasu podczas rysowania kresek?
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
