# Paleta materiałów kitu (nazwy materiałów są stabilne – Godot może je rozpoznawać).
from kit_common import material


def stone():
	return material("Stone", tex="stone_wall.png", tile=2.0)


def stone_trim():
	return material("StoneTrim", color=(0.92, 0.88, 0.8), tex="stone_plain.png", tile=1.0)  # pojedyncze ciosy, bez spoin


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
	return material("Glass", color=(1, 1, 1), tex="glass_lattice.png", tile=1.1, emission=0.3, alpha=True)


def stained_glass():
	return material("StainedGlass", tex="stained_glass.png", tile=1.0, emission=1.1, alpha=True)


def book_pages():
	return material("BookPages", tex="book_pages.png", tile=1.0)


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


def vault():
	return material("Vault", tex="vault_brick.png", tile=2.0)


STONE_BLOCK_TINTS = ((0.92, 0.9, 0.86), (0.8, 0.78, 0.76), (0.98, 0.93, 0.85))


def stone_block(i: int):
	"""Gładki kamień (pojedyncze bloki) – kilka odcieni."""
	return material(f"StoneBlock{i}", color=STONE_BLOCK_TINTS[i % 3], tex="stone_plain.png", tile=1.0)


def material_tex(name: str, tex: str):
	"""Materiał z pełną teksturą (UV ustawiane przez fit_uv)."""
	return material(name, tex=tex, tile=1.0)
