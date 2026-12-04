# Paleta materiałów kitu (nazwy materiałów są stabilne – Godot może je rozpoznawać).
from kit_common import material


def stone():
	return material("Stone", tex="stone_wall.png", tile=2.0)


def stone_trim():
	return material("StoneTrim", color=(0.92, 0.88, 0.8), tex="stone_wall.png", tile=1.0)


def flagstone():
	return material("Flagstone", tex="flagstone.png", tile=4.0)


def planks():
	return material("Planks", tex="wood_planks.png", tile=4.0)


def wood():
	return material("Wood", tex="wood.png", tile=1.0)


def wood_dark():
	return material("WoodDark", color=(0.62, 0.55, 0.52), tex="wood.png", tile=1.0)


def iron():
	return material("Iron", color=(0.16, 0.15, 0.17))


def gold():
	return material("Gold", color=(0.85, 0.65, 0.28))


def glass():
	return material("Glass", tex="glass_lattice.png", tile=0.7, emission=1.4)


def soot():
	return material("Soot", color=(0.08, 0.06, 0.05))


def chalkboard():
	return material("Chalkboard", tex="chalkboard.png", tile=1.0)


def banner(color: str):
	return material("Banner_" + color, tex=f"banner_{color}.png", tile=1.0)


def flat(name: str, rgb: tuple):
	return material(name, color=rgb)


def glow(name: str, rgb: tuple, strength: float = 3.0):
	return material(name, color=rgb, emission=strength)
