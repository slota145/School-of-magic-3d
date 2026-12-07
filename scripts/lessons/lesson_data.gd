class_name LessonData
extends Resource
## Lekcja zaklęcia: czego uczy, ile poprawnych powtórzeń i co mówi nauczyciel.

@export var spell: SpellData
@export var repetitions: int = 3
## Wstęp przed pokazem (kolejne dymki).
@export var intro_lines: Array[String] = []
## Mówione tuż przed pokazem zaklęcia.
@export var demo_line: String = "Patrzcie uważnie."
## Po pokazie: zaproszenie do ćwiczeń.
@export var practice_line: String = "Teraz wy. Narysujcie gest z tablicy."
@export var praise_lines: Array[String] = []
## Po pomyłce; %s = poprawna sekwencja słownie.
@export var hint_lines: Array[String] = []
## Na koniec; {grade} = nazwa oceny.
@export var done_line: String = "Koniec ćwiczeń. Ocena: {grade}."
## Gdy gracz już zna zaklęcie – lekcja jest powtórką (od razu ćwiczenia).
@export var known_line: String = "Powtórka! Pokaż, że pamiętasz gest."
## Czas wyświetlania dymka nauczyciela na znak (s) + stała część.
@export var line_time_base: float = 1.6
@export var line_time_per_char: float = 0.045


func line_time(line: String) -> float:
	return line_time_base + line.length() * line_time_per_char
