"""Dibuja los iconos planos de la interfaz (iconos/*.svg). Uso: python herramientas/dibujar_iconos.py

Los retratos de michis, la moneda y las mesas salen de los modelos: ver renderizar_iconos.gd.
"""
from pathlib import Path

SALIDA = Path(__file__).resolve().parent.parent / "iconos"
CAFE, ROJO, NARANJA, AMARILLO, VERDE, AZUL, ROSA, CREMA, MASA, MORADO = (
    "#4a2413", "#d9423a", "#f08a35", "#ffc93c", "#3f9c6b", "#3b8fc4", "#f28aa5", "#fff3dc", "#f2d58a", "#8a5cc0")
T = f'stroke="{CAFE}" stroke-width="2.6" stroke-linejoin="round" stroke-linecap="round"'

def c(x, y, r, f, t=T): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{f}" {t}/>'
def e(x, y, a, b, f, t=T): return f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}" fill="{f}" {t}/>'
def p(d, f="none", t=T): return f'<path d="{d}" fill="{f}" {t}/>'
def r(x, y, a, b, f, o=3, t=T): return f'<rect x="{x}" y="{y}" width="{a}" height="{b}" rx="{o}" fill="{f}" {t}/>'
def g(tr, *x): return f'<g transform="{tr}">{"".join(x)}</g>'
def linea(d, color=CAFE, w=2.6): return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
NADA = 'stroke="none"'

def michi(piel=NARANJA, ojos=CAFE):
    x = p("M14 30 L13 10 L27 18 Q32 16.5 37 18 L51 10 L50 30 Q55 50 32 52 Q9 50 14 30Z", piel)
    x += p("M17.5 22 L17 15.5 L23 19.5Z", ROSA, NADA) + p("M46.5 22 L47 15.5 L41 19.5Z", ROSA, NADA)
    x += e(32, 42, 9, 6.5, CREMA, NADA)
    x += e(23, 33, 3, 4, ojos, NADA) + e(41, 33, 3, 4, ojos, NADA)
    return x + p("M30 38 L34 38 L32 40.5Z", ROSA, NADA) + linea("M32 41 Q29.5 45 26.5 43 M32 41 Q34.5 45 37.5 43", w=1.8)

def huella(color, x=32, y=34, k=1.0):
    return g(f"translate({x} {y}) scale({k})", e(-15, -6, 5, 6.5, color), e(-5.5, -14, 5, 7, color), e(5.5, -14, 5, 7, color),
             e(15, -6, 5, 6.5, color), p("M0 -4 C9 -4 15 6 13 12 C11 18 5 14 0 14 C-5 14 -11 18 -13 12 C-15 6 -9 -4 0 -4Z", color))

def corazon(x, y, k, color=ROJO):
    return g(f"translate({x} {y}) scale({k})", p("M0 10 C-16 -1 -9 -13 0 -5 C9 -13 16 -1 0 10Z", color))

def brillo(x, y, k, color=AMARILLO):
    return g(f"translate({x} {y}) scale({k})", p("M0 -10 Q1.5 -1.5 10 0 Q1.5 1.5 0 10 Q-1.5 1.5 -10 0 Q-1.5 -1.5 0 -10Z", color))

def tortilla(x, y, a, b, color=MASA):
    return e(x, y, a, b, color) + "".join(e(x + i * a, y + j * b, a * .12, b * .13, "#c98f3f", NADA) for i, j in ((-.4, -.3), (.3, -.45), (.45, .25), (-.1, .4), (-.6, .25)))

def mano(color=MASA):
    return p("M20 56 L20 42 L11 32 Q8 27 13 26 Q16 26 20 31 L20 14 Q20 9 24 9 Q28 9 28 14 L28 10 Q28 5.5 32 5.5 Q36 5.5 36 10 L36 14 Q36 9.5 40 9.5 Q44 9.5 44 14 L44 20 Q44 16.5 47.5 16.5 Q51 16.5 51 21 L51 40 Q51 48 46 56Z", color) \
        + linea("M28 14 L28 29 M36 14 L36 29 M44 20 L44 30", w=2)

ICONOS = {
    "pestana_michis": michi(),
    "pestana_mesas": r(6, 22, 52, 9, "#b5692f") + p("M12 31 L17 31 L17 54 L11 54Z", "#8d4a20") + p("M47 31 L52 31 L53 54 L47 54Z", "#8d4a20") + e(32, 17, 13, 7, MASA),
    "pestana_jugador": mano(),
    "pestana_habilidades": huella(MORADO, 30, 37, 1.15) + brillo(51, 13, .95),
    "manos_fuertes": g("translate(7 12) scale(.82)", mano()) + linea("M12 13 L7 8 M25 9 L23 2 M42 9 L45 2 M54 16 L60 11", ROJO, 3.4),
    "brazos": "".join(tortilla(32, y, 19, 6.5) for y in (38, 32, 26, 20)) + p("M7 34 Q6 54 24 55 L40 55 Q58 54 57 34 Q50 32 49 38 Q48 46 40 46 L24 46 Q16 46 15 38 Q14 32 7 34Z", "#e0a070"),
    "receta": p("M10 12 Q10 7 15 7 L50 7 L50 49 L15 49 Q10 49 10 54Z", ROJO) + p("M10 54 Q10 49 15 49 L50 49 L50 57 L14 57 Q10 57 10 54Z", CREMA) + corazon(31, 28, 1.05, CREMA),
    "tenis": p("M8 24 Q16 28 22 20 Q30 32 42 35 Q57 37 57 46 L57 48 L8 48Z", AZUL) + p("M7 47 L58 47 L57 54 L9 54Z", CREMA) + linea("M25 27 L30 23 M31 31 L36 27", CREMA, 3) + linea("M3 30 L-2 30 M5 38 L0 38") ,
    "caricias": g("translate(0 12) scale(.82)", mano()) + corazon(48, 15, 1.05),
    "ritmo": c(32, 35, 21, CREMA) + r(28, 5, 8, 7, NARANJA, 2) + linea("M32 35 L32 22 M32 35 L41 39", ROJO, 3.4) + c(32, 35, 2.4, CAFE, NADA) + linea("M50 14 L54 18"),
    "carrera": p("M36 4 L14 35 L29 35 L24 60 L50 26 L34 26 L42 4Z", AMARILLO) + linea("M5 20 L14 20 M3 30 L10 30 M6 46 L16 46", NARANJA, 3),
    "compania": g("translate(-5 14) scale(.72)", michi("#8d9099")) + g("translate(26 20) scale(.62)", michi()) + corazon(37, 13, .85),
    "prensa": r(10, 49, 44, 8, "#8d9099") + tortilla(32, 45, 17, 5) + r(13, 30, 38, 9, "#b9bdc6") + r(28, 12, 8, 18, "#8d9099") + p("M17 12 Q17 6 23 6 L52 6 L52 13 L23 13 Q17 13 17 12Z", ROJO),
    "suerte": tortilla(31, 35, 22, 22, AMARILLO) + brillo(50, 13, 1.1, CREMA) + brillo(12, 14, .7, CREMA),
    "encanto": corazon(30, 36, 1.9, ROSA) + brillo(51, 14, 1.05) + brillo(11, 50, .65) + linea("M18 29 Q19 24 23 23", CREMA, 3.4),
    "repartidor": g("translate(0 8)", michi("#6b6873", AMARILLO)) + p("M32 48 Q24 44 14 51 Q22 57 32 51 Q42 57 50 51 Q40 44 32 48Z", AMARILLO) + e(32, 21, 25, 5.5, "#e3b04b") + p("M20 20 Q22 4 32 4 Q42 4 44 20 Q32 25 20 20Z", "#e3b04b") + linea("M20.5 17 Q32 22 43.5 17", ROJO, 3.2),
    "comal": p("M18 45 Q14 56 24 59 Q22 53 28 50 Q27 57 34 60 Q33 53 39 50 Q40 56 44 57 Q50 52 46 44Z", NARANJA) + e(32, 38, 27, 10, "#3d3a44") + tortilla(32, 35, 18, 6) + linea("M23 22 Q19 17 23 12 M33 21 Q29 15 33 9 M43 22 Q39 17 43 12", w=2.4),
    "siesta": p("M40 8 A25 25 0 1 0 57 41 A21 21 0 0 1 40 8Z", AMARILLO) + linea("M41 13 L49 13 L41 22 L49 22 M51 25 L57 25 L51 32 L57 32", AZUL, 3.2),
    "bigote": p("M32 31 Q22 18 12 28 Q7 33 3 27 Q4 44 19 43 Q29 42 32 36 Q35 42 45 43 Q60 44 61 27 Q57 33 52 28 Q42 18 32 31Z", AMARILLO),
    "tortillas": "".join(tortilla(32, y, 22, 8) for y in (45, 37, 29, 21)),
    "manos": tortilla(32, 25, 19, 7) + p("M5 33 Q4 27 10 28 L18 37 L30 37 Q32 44 25 45 L22 45 M30 45 Q26 56 14 55 Q6 50 5 33", "#e0a070") + p("M59 33 Q60 27 54 28 L46 37 L34 37 Q32 44 39 45 L42 45 M34 45 Q38 56 50 55 Q58 50 59 33", "#e0a070"),
    "candado": p("M21 30 L21 20 Q21 8 32 8 Q43 8 43 20 L43 30 L37 30 L37 20 Q37 14 32 14 Q27 14 27 20 L27 30Z", "#b9bdc6") + r(14, 29, 36, 27, AMARILLO, 6) + c(32, 40, 3.6, CAFE, NADA) + linea("M32 41 L32 48", w=3.4),
}

if __name__ == "__main__":
    SALIDA.mkdir(exist_ok=True)
    for nombre, dibujo in ICONOS.items():
        (SALIDA / f"{nombre}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="-2 -1 68 66">{dibujo}</svg>\n', encoding="utf-8", newline="\n")
    print(len(ICONOS), "iconos")
