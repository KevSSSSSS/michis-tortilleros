"""Genera las mallas del michi (modelos/*.obj) a partir de formas suaves (SDF).

Uso: python herramientas/modelar_michi.py      (requiere numpy)
El color o la máscara va por vértice y la coordenada U guarda el largo del pelo (0 a 1).
El michi mira hacia +Z y la unidad es la misma que en Godot.
"""
from pathlib import Path
import numpy as np

SALIDA = Path(__file__).resolve().parent.parent / "modelos"
# En las mallas con pelo el color es una máscara: R rayas, G crema, B rosa, negro = base.
# El shader pone los colores de cada raza.
NARANJA, RAYA = np.zeros(3), np.array([1., 0, 0])
OJO = (.205, .01)
CREMA, ROSA = np.array([0, 1., 0]), np.array([0, 0, 1.])


# --- Formas -----------------------------------------------------------------
def v(*a): return np.array(a, float)
def largo(p): return np.sqrt((p * p).sum(-1))
def elipse(p, c, r):
    q = p - v(*c); r = v(*r)
    k0, k1 = largo(q / r), largo(q / (r * r))
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
def hueso(p, a, b, ra, rb):
    a, b = v(*a), v(*b); ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return largo(p - a - t[..., None] * ab) - (ra + (rb - ra) * t)
def une(a, b, k):
    h = np.maximum(k - abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k / 4
def quita(a, b, k): return -une(-a, b, k)
def espejo(p):
    q = p.copy(); q[..., 0] = abs(q[..., 0]); return q
def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def cuerpo(p):
    q = espejo(p)
    d = elipse(p, (0, .46, -.02), (.47, .47, .43))
    d = une(d, elipse(p, (0, .80, .05), (.31, .27, .28)), .22)
    d = une(d, elipse(q, (.34, .25, .06), (.21, .25, .33)), .07)
    d = une(d, elipse(q, (.36, .09, .36), (.125, .09, .19)), .05)
    for dx in (-.055, 0, .055):
        d = une(d, elipse(q, (.36 + dx, .085, .52), (.04, .06, .05)), .015)
    return d

def oreja(q):
    r = q - v(.31, .24, -.02)
    r = r * v(1, 1, 1.7)
    return hueso(r, (0, 0, 0), (.09, .25, 0), .165, .04) / 1.35
def hueco_oreja(q): return elipse(q, (.345, .345, .105), (.085, .15, .085))

def cabeza(p):
    q = espejo(p)
    d = elipse(p, (0, 0, 0), (.52, .385, .40))
    d = une(d, elipse(q, (.27, -.12, .11), (.25, .20, .24)), .14)
    d = une(d, oreja(q), .07)
    d = quita(d, hueco_oreja(q), .04)
    d = une(d, elipse(p, (0, -.05, .34), (.10, .09, .09)), .12)
    d = une(d, elipse(q, (.07, -.125, .375), (.092, .072, .075)), .035)
    return une(d, elipse(p, (0, -.205, .33), (.065, .045, .06)), .04)

def brazo(p):
    q = espejo(p)
    d = hueso(p, (0, 0, 0), (0, 0, .56), .125, .092)
    d = une(d, elipse(p, (0, 0, .63), (.125, .098, .135)), .06)
    d = une(d, elipse(p, (0, -.008, .745), (.043, .062, .055)), .016)
    return une(d, elipse(q, (.076, -.008, .722), (.04, .058, .055)), .016)

def cola(p): return hueso(p, (0, 0, 0), (0, .95, 0), .085, .105)

def nariz(p):
    q = espejo(p)
    d = hueso(q, (0, .012, 0), (.026, .012, -.004), .017, .015)
    return une(d, hueso(p, (0, .01, 0), (0, -.014, -.002), .018, .011), .02)

def paliacate(p):
    q = p - v(0, .93, .04)
    c, s = np.cos(.18), np.sin(.18)
    y, z = q[..., 1] * c + q[..., 2] * s, q[..., 2] * c - q[..., 1] * s
    rad = np.hypot(q[..., 0], z * 1.04) - .295
    aro = np.hypot(rad / 1.1, y / 1.5) * 1.1 - .05
    # Pico triangular que cae sobre el pecho, siguiendo su curva.
    ancho = np.clip((.02 - q[..., 1]) / .36, 0, 1)
    tri = abs(q[..., 0]) - .25 * (1 - ancho)
    pecho = np.minimum(cuerpo(p), 1) - .035
    pico = np.maximum.reduce([abs(pecho) - .014, tri * .8, q[..., 1] - .02, -q[..., 1] - .36, -q[..., 2]])
    nudo = np.minimum(elipse(q, (0, .0, -.35), (.07, .055, .05)),
                      elipse(espejo(q), (.09, -.07, -.37), (.05, .10, .025)))
    return une(une(aro, pico, .04), nudo, .03)


# --- Pelaje -----------------------------------------------------------------
def mezcla(a, b, t): return a + (b - a) * t[:, None]

def color_cuerpo(p):
    x, y, z = p.T
    franja = suave(.35, .75, np.sin(y * 21 + abs(x) * 5 + np.sin(z * 9) * .5)) * suave(.15, -.12, z)
    c = mezcla(np.tile(NARANJA, (len(p), 1)), RAYA, franja * .9)
    panza = suave(.04, -.04, np.hypot(x / .27, (y - .5) / .40) * .3 - .3) * suave(.08, .2, z)
    c = mezcla(c, CREMA, panza)
    c = mezcla(c, CREMA, suave(.36, .42, z) * suave(.2, .15, y))
    return c, np.full(len(p), 1.)

def color_cabeza(p):
    x, y, z = p.T; ax = abs(x)
    c = np.tile(NARANJA, (len(p), 1))
    frente = suave(.13, .20, y) * suave(.43, .36, y)
    m = suave(.026, .012, abs(x)) + suave(.026, .012, abs(ax - .085 - (y - .2) * .25))
    cachete = suave(.39, .44, ax) * suave(.4, .7, np.sin((y + .03) * 42)) * suave(.04, -.02, y) * suave(-.22, -.16, y)
    nuca = suave(.4, .7, np.sin(y * 26)) * suave(-.02, -.15, z) * suave(.33, .28, y)
    c = mezcla(c, RAYA, np.clip(m * frente * suave(-.1, .05, z) + cachete + nuca, 0, 1) * .9)
    boca = np.hypot(x / .22, (y + .17) / .135)
    c = mezcla(c, CREMA, suave(1.1, .85, boca) * suave(.1, .2, z))
    linea = np.hypot(x / .055, (y + .02) / .17)
    c = mezcla(c, CREMA, suave(1.15, .8, linea) * suave(.2, .3, z))
    dentro = suave(.016, .004, hueco_oreja(espejo(p))) * suave(.23, .28, y)
    c = mezcla(c, ROSA, dentro)
    pelo = (1 - dentro * .85) * (1 - .6 * suave(1.2, .7, boca) * suave(.25, .33, z))
    ojo = np.hypot((ax - OJO[0]) / .165, (y - OJO[1]) / .175)
    pelo *= np.where(z > .1, suave(.85, 1.35, ojo), 1)
    return c, pelo

def color_brazo(p):
    z = p[:, 2]
    c = mezcla(np.tile(NARANJA, (len(p), 1)), RAYA, suave(.5, .8, np.sin(z * 34)) * suave(.0, -.04, -p[:, 1]) * suave(.5, .42, z) * .85)
    return mezcla(c, CREMA, suave(.50, .56, z + np.sin(p[:, 0] * 60) * .008)), 1 - .55 * suave(.6, .72, z)

def color_cola(p):
    y = p[:, 1]
    c = mezcla(np.tile(NARANJA, (len(p), 1)), RAYA, suave(.2, .6, np.sin(y * 30)) * .9)
    return mezcla(c, CREMA, suave(.82, .87, y)), np.full(len(p), 1.25)

def liso(color): return lambda p: (np.tile(v(*color), (len(p), 1)), np.zeros(len(p)))


# --- Malla (surface nets) -----------------------------------------------------
def gradiente(f, p, e=1e-3):
    g = np.stack([f(p + e * np.eye(3)[i]) - f(p - e * np.eye(3)[i]) for i in range(3)], -1)
    return g / np.maximum(largo(g)[:, None], 1e-9)

def malla(f, lo, hi, h):
    ejes = [np.arange(a, b + h, h) for a, b in zip(lo, hi)]
    G = np.stack(np.meshgrid(*ejes, indexing="ij"), -1); D = f(G)
    n = np.array(D.shape); suma = np.zeros((*(n - 1), 3)); cuenta = np.zeros(n - 1)
    esquinas = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    def toma(c): return tuple(slice(c[i], n[i] - 1 + c[i]) for i in range(3))
    for a in esquinas:
        for e in range(3):
            if a[e]: continue
            b = list(a); b[e] = 1
            da, db = D[toma(a)], D[toma(b)]; cruza = (da < 0) != (db < 0)
            t = np.where(cruza, da / np.where(cruza, da - db, 1), 0)
            suma += np.where(cruza[..., None], G[toma(a)] + t[..., None] * (G[toma(b)] - G[toma(a)]), 0)
            cuenta += cruza
    activa = cuenta > 0
    ids = np.full(activa.shape, -1); ids[activa] = np.arange(activa.sum())
    P = suma[activa] / cuenta[activa][:, None]
    caras = []
    for e in range(3):
        u, w = (e + 1) % 3, (e + 2) % 3
        s = [slice(1, -1)] * 3; s[e] = slice(0, -1)
        s2 = list(s); s2[e] = slice(1, None)
        da, db = D[tuple(s)], D[tuple(s2)]
        base = np.argwhere((da < 0) != (db < 0)) + np.array([0 if i == e else 1 for i in range(3)])
        dentro = D[tuple(base.T)] < 0
        def celda(du, dw):
            c = base.copy(); c[:, u] -= du; c[:, w] -= dw; return ids[tuple(c.T)]
        q = np.stack([celda(1, 1), celda(0, 1), celda(0, 0), celda(1, 0)], 1)
        q[~dentro] = q[~dentro][:, ::-1]
        caras += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
    F = np.concatenate(caras)
    for _ in range(3): P = P - np.clip(f(P), -h / 2, h / 2)[:, None] * gradiente(f, P)
    return P, gradiente(f, P), F

def guarda(nombre, P, N, F, color, pelo):
    with open(SALIDA / f"{nombre}.obj", "w", newline="\n") as s:
        for p, c in zip(P, color): s.write("v %.4f %.4f %.4f %.3f %.3f %.3f\n" % (*p, *c))
        for u in pelo: s.write("vt %.3f 0\n" % u)
        for n in N: s.write("vn %.3f %.3f %.3f\n" % tuple(n))
        for a, b, c in F + 1: s.write(f"f {a}/{a}/{a} {b}/{b}/{b} {c}/{c}/{c}\n")
    print(f"{nombre}: {len(P)} vértices, {len(F)} triángulos")

def exporta(nombre, f, lo, hi, h, pinta):
    P, N, F = malla(f, lo, hi, h); guarda(nombre, P, N, F, *pinta(P))


# --- Boca y bigotes -----------------------------------------------------------
def tubo(camino, radios, lados=6):
    C = np.array(camino); T = np.gradient(C, axis=0); T /= largo(T)[:, None]
    A = np.cross(T, v(0, 1, .3)); A /= largo(A)[:, None]; B = np.cross(T, A)
    ang = np.arange(lados) * 2 * np.pi / lados
    N = (np.cos(ang)[None, :, None] * A[:, None] + np.sin(ang)[None, :, None] * B[:, None])
    P = C[:, None] + N * np.array(radios)[:, None, None]
    F = []
    for i in range(len(C) - 1):
        for j in range(lados):
            a, b = i * lados + j, i * lados + (j + 1) % lados
            F += [[a, a + lados, b], [b, a + lados, b + lados]]
    return P.reshape(-1, 3), N.reshape(-1, 3), np.array(F)

def sobre_cara(x, y):
    z = 1.0
    for _ in range(80): z -= float(cabeza(v(x, y, z)[None])[0]) * .8
    return z

def detalles_cara():
    piezas = []
    for s in (-1, 1):
        t = np.linspace(0, 1, 12)
        xs, ys = s * .075 * t, -.128 - .035 * np.sin(t * np.pi * .85)
        piezas.append((*tubo([(x, y, sobre_cara(x, y) + .012) for x, y in zip(xs, ys)], .0085 * (1 - .4 * t)), (.36, .16, .12)))
        for i, (y0, sube) in enumerate(((-.085, .07), (-.115, .0), (-.145, -.07))):
            t = np.linspace(0, 1, 10); x0 = s * .115
            z0 = sobre_cara(x0, y0)
            camino = [(x0 + s * .40 * u, y0 + sube * u - .05 * u * u, z0 - .16 * u * u) for u in t]
            piezas.append((*tubo(camino, .0065 * (1 - .75 * t), 5), (1, .98, .94)))
    t = np.linspace(0, 1, 6)
    piezas.append((*tubo([(0.0005 * u, -.09 - .04 * u, sobre_cara(0, -.09 - .04 * u) + .010) for u in t], np.full(6, .0075)), (.36, .16, .12)))
    P, N, F, C, n = [], [], [], [], 0
    for p, nn, f, c in piezas:
        P.append(p); N.append(nn); F.append(f + n); C.append(np.tile(v(*c), (len(p), 1))); n += len(p)
    P = np.concatenate(P)
    guarda("cara", P, np.concatenate(N), np.concatenate(F), np.concatenate(C), np.zeros(len(P)))


def tortilla(radio=.34, alto=.034, lados=40, anillos=8):
    """Disco con anillos para que el shader lo pueda doblar."""
    perfil = [(radio * i / anillos, alto / 2, (0, 1)) for i in range(1, anillos + 1)]
    perfil += [(radio * 1.015, 0, (1, 0))]
    perfil += [(radio * i / anillos, -alto / 2, (0, -1)) for i in range(anillos, 0, -1)]
    P, N, F = [(0, alto / 2, 0)], [(0, 1, 0)], []
    for r, y, (nr, ny) in perfil:
        for j in range(lados):
            a = 2 * np.pi * j / lados
            P.append((r * np.cos(a), y, r * np.sin(a))); N.append((nr * np.cos(a), ny, nr * np.sin(a)))
    P.append((0, -alto / 2, 0)); N.append((0, -1, 0)); fin = len(P) - 1
    for j in range(lados):
        k = (j + 1) % lados
        F.append((0, 1 + k, 1 + j)); u = 1 + (len(perfil) - 1) * lados; F.append((fin, u + j, u + k))
        for i in range(len(perfil) - 1):
            a, b = 1 + i * lados, 1 + (i + 1) * lados
            F += [(a + j, a + k, b + j), (a + k, b + k, b + j)]
    P = np.array(P); guarda("tortilla", P, np.array(N, float), np.array(F), np.ones((len(P), 3)), np.zeros(len(P)))


# --- Moneda -------------------------------------------------------------------
def cara_moneda(p):
    """Silueta plana de un michi: negativa adentro (solo mira x, y)."""
    q = espejo(p) * v(1, 1, 0)
    d = elipse(q, (0, -.008, 0), (.056, .044, 1))
    return une(d, hueso(q, (.034, .022, 0), (.043, .052, 0), .015, .003), .012)

def rasgos_moneda(p):
    q = espejo(p) * v(1, 1, 0)
    d = elipse(q, (.022, -.002, 0), (.0065, .0095, 1))
    d = np.minimum(d, elipse(q, (0, -.017, 0), (.005, .0035, 1)))
    d = np.minimum(d, hueso(q, (0, -.021, 0), (.010, -.027, 0), .0018, .0018))
    for y in (-.012, -.021): d = np.minimum(d, hueso(q, (.034, y, 0), (.050, y - (y + .015) * -.5, 0), .0016, .0012))
    return d

def moneda(p):
    r = np.hypot(p[..., 0], p[..., 1]); z = abs(p[..., 2])
    def disco(radio, medio, canto):
        a, b = r - radio + canto, z - medio + canto
        return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - canto
    d = disco(.1, .0125, .004)
    d = quita(d, np.maximum(r - .083, .0085 - z), .003)          # fondo hundido; queda la orilla
    relieve = np.maximum(np.maximum(cara_moneda(p), z - .0125), -rasgos_moneda(p))
    return une(d, relieve, .003)

def color_moneda(p):
    alto = suave(.0088, .0118, abs(p[:, 2]))
    return mezcla(np.tile(v(.88, .48, .08), (len(p), 1)), v(1., .74, .20), alto), np.zeros(len(p))


# --- Michis callejeros: una sola malla ligera para dibujar cientos --------------
# La coordenada U guarda la parte, para animarla en shaders/callejero.gdshader.
CUERPO, CABEZA, BRAZO_IZQ, BRAZO_DER, MASA = range(5)

def dormido(p):
    """Hecho bolita: lomo redondo con la cola enroscada."""
    d = elipse(p, (0, .25, -.05), (.47, .30, .56))
    d = une(d, elipse(espejo(p), (.30, .16, -.25), (.22, .18, .28)), .1)
    for (a, b) in (((.30, .09, -.50), (.52, .08, -.15)), ((.52, .08, -.15), (.50, .08, .28)), ((.50, .08, .28), (.25, .08, .52))):
        d = une(d, hueso(p, a, b, .085, .085), .05)
    return d

def color_dormido(p):
    x, y, z = p.T
    c = mezcla(np.tile(NARANJA, (len(p), 1)), RAYA, suave(.2, .6, np.sin(z * 15 + abs(x) * 2)) * suave(.2, .32, y) * .9)
    return mezcla(c, CREMA, suave(.30, .42, z) * suave(.2, .15, y)), None

def cola_parada(p):
    return une(hueso(p, (.12, .16, -.36), (.42, .20, -.62), .09, .09), hueso(p, (.42, .20, -.62), (.52, .62, -.60), .09, .105), .08)

def masa(p):
    return np.maximum(elipse(p, (0, 0, 0), (.46, .30, .38)), -p[..., 1])

def color_masa(p): return np.zeros((len(p), 3)), None

def junta(nombre, piezas):
    """piezas: (forma, lo, hi, paso, color, parte, base 3x3, posición)"""
    P, N, F, C, U, n = [], [], [], [], [], 0
    for f, lo, hi, h, pinta, parte, base, pos in piezas:
        p, nn, ff = malla(f, lo, hi, h)
        C.append(pinta(p)[0]); P.append(p @ base + v(*pos)); N.append(nn @ base); F.append(ff + n)
        U.append(np.full(len(p), parte / 8)); n += len(p)
    guarda(nombre, np.concatenate(P), np.concatenate(N), np.concatenate(F), np.concatenate(C), np.concatenate(U))

def callejeros():
    I = np.eye(3); cab = ((-.7, -.5, -.55), (.7, .72, .6), .046, color_cabeza, CABEZA)
    def hacia(a, b):
        z = v(*b) - v(*a); z /= largo(z); x = np.cross(v(0, 1, 0), z); x /= largo(x)
        return np.stack([x, np.cross(z, x), z])
    c, s = np.cos(.22), np.sin(.22)
    junta("callejero_dormido", [
        (dormido, (-.75, -.1, -.8), (.75, .7, .75), .052, color_dormido, CUERPO, I, (0, 0, 0)),
        (cabeza, *cab, np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]]), (-.04, .36, .46))])
    izq, der = ((-.23, .70, .16), (-.17, .36, .62)), ((.23, .70, .16), (.17, .36, .62))
    junta("callejero", [
        (cuerpo, (-.75, -.1, -.65), (.75, 1.2, .75), .052, color_cuerpo, CUERPO, I, (0, 0, 0)),
        (cola_parada, (-.1, 0, -.85), (.75, .85, -.2), .05, lambda p: (mezcla(np.tile(NARANJA, (len(p), 1)), CREMA, suave(.56, .62, p[:, 1])), None), CUERPO, I, (0, 0, 0)),
        (cabeza, *cab, I, (0, 1.22, .14)),
        (brazo, (-.25, -.25, -.25), (.25, .25, .9), .045, color_brazo, BRAZO_IZQ, hacia(*izq), izq[0]),
        (brazo, (-.25, -.25, -.25), (.25, .25, .9), .045, color_brazo, BRAZO_DER, hacia(*der), der[0]),
        (masa, (-.55, -.1, -.5), (.55, .4, .5), .06, color_masa, MASA, I, (0, 0, .80))])

def tortilla_simple(radio=.16, alto=.02, lados=14):
    """Para montañas de miles: solo tapas y canto."""
    P, N, F = [(0, alto, 0)], [(0, 1, 0)], []
    for y, ny in ((alto, 1), (alto, 0), (0, 0)):
        for j in range(lados):
            a = 2 * np.pi * j / lados
            P.append((radio * np.cos(a), y, radio * np.sin(a))); N.append((0, 1, 0) if ny else (np.cos(a), 0, np.sin(a)))
    for j in range(lados):
        k = (j + 1) % lados; a, b = 1 + lados, 1 + 2 * lados
        F += [(0, 1 + k, 1 + j), (a + j, a + k, b + j), (a + k, b + k, b + j)]
    P = np.array(P, float); guarda("tortilla_simple", P, np.array(N, float), np.array(F), np.ones((len(P), 3)), np.zeros(len(P)))


if __name__ == "__main__":
    SALIDA.mkdir(exist_ok=True)
    exporta("cuerpo", cuerpo, (-.75, -.1, -.65), (.75, 1.2, .75), .026, color_cuerpo)
    exporta("cabeza", cabeza, (-.7, -.5, -.55), (.7, .72, .6), .022, color_cabeza)
    exporta("brazo", brazo, (-.25, -.25, -.25), (.25, .25, .9), .019, color_brazo)
    exporta("cola", cola, (-.2, -.2, -.2), (.2, 1.15, .2), .026, color_cola)
    exporta("nariz", nariz, (-.07, -.05, -.05), (.07, .06, .05), .006, liso((.93, .47, .47)))
    exporta("paliacate", paliacate, (-.5, .45, -.55), (.5, 1.15, .6), .0125, liso((.80, .10, .12)))
    detalles_cara()
    tortilla()
    tortilla_simple()
    callejeros()
    exporta("moneda", moneda, (-.106, -.106, -.02), (.106, .106, .02), .0036, color_moneda)
    print("ojo z =", round(sobre_cara(*OJO), 3), " nariz z =", round(sobre_cara(0, -.062), 3))
