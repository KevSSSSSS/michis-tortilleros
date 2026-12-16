"""Sintetiza los sonidos ASMR provisionales (audio/*.wav).

Uso: python herramientas/sintetizar_audio.py   (requiere numpy)
"""
from pathlib import Path
import wave
import numpy as np

SALIDA = Path(__file__).resolve().parent.parent / "audio"
FS = 44100
rng = np.random.default_rng(7)


def tiempo(d): return np.arange(int(FS * d)) / FS
def filtra(x, f1, f2, orden=2):
    """Pasa banda suave en frecuencia (sin saltos en los bordes)."""
    X = np.fft.rfft(x, 2 * len(x)); f = np.fft.rfftfreq(2 * len(x), 1 / FS) + 1e-9
    g = 1 / np.sqrt(1 + (f1 / f) ** (2 * orden)) / np.sqrt(1 + (f / f2) ** (2 * orden))
    return np.fft.irfft(X * g)[:len(x)]
def ruido(n): return rng.standard_normal(n)
def norma(x): return x / (np.abs(x).max() + 1e-9)
def sube(t, a): return 1 - np.exp(-t / a)

def guarda(nombre, x, pico, bucle=False):
    x = norma(x) * pico
    if not bucle:
        n = int(FS * .02); x[-n:] *= np.linspace(1, 0, n) ** 2
        x[:32] *= np.linspace(0, 1, 32)
    with wave.open(str(SALIDA / f"{nombre}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(FS)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
    f = np.fft.rfftfreq(len(x), 1 / FS); X = np.abs(np.fft.rfft(x)) ** 2
    print(f"{nombre:12s} {len(x)/FS:5.2f}s  centro {(f*X).sum()/X.sum():6.0f} Hz  >5kHz {X[f>5000].sum()/X.sum()*100:4.1f}%  rms {20*np.log10(np.sqrt((x**2).mean())):5.1f} dB")

def burbujas(d, cuantas, f1, f2, desde, hasta, largo):
    """Lo húmedo del sonido: burbujas pequeñas cuyo tono sube al reventar."""
    x = np.zeros(int(FS * d))
    for _ in range(cuantas):
        i = int(FS * rng.uniform(desde, hasta)); t = tiempo(min(largo * 6, d - i / FS))
        f0 = np.exp(rng.uniform(np.log(f1), np.log(f2))); tau = largo * rng.uniform(.5, 1.3)
        fase = 2 * np.pi * f0 * (t + rng.uniform(1, 5) * t * t)
        x[i:i + len(t)] += np.sin(fase) * np.exp(-t / tau) * sube(t, .0012) * rng.uniform(.2, 1) * (500 / f0) ** .5
    return x

def grano(n, por_segundo, suavizado):
    """Envolvente irregular, como muchos roces pequeños."""
    g = (rng.random(n) < por_segundo / FS) * rng.random(n)
    k = np.exp(-np.arange(int(FS * suavizado * 5)) / (FS * suavizado))
    return norma(np.fft.irfft(np.fft.rfft(g, 2 * n) * np.fft.rfft(k, 2 * n))[:n])

def masa():
    d = .42; t = tiempo(d); n = len(t)
    f = rng.uniform(52, 62) + 55 * np.exp(-t / .03)
    golpe = np.sin(2 * np.pi * np.cumsum(f) / FS) * np.exp(-t / .07) * sube(t, .006)
    env = sube(t, .018) * np.exp(-t / .085)
    grave = norma(filtra(ruido(n), 120, 420)) * env
    mojado = norma(filtra(ruido(n), 450, 1700)) * grano(n, 420, .004) * env
    aire = norma(filtra(ruido(n), 1800, 4200)) * grano(n, 250, .002) * sube(t, .01) * np.exp(-t / .04)
    b = burbujas(d, 16, 260, 1100, .01, .20, .011)
    return golpe * .75 + grave * .55 + norma(mojado) * .40 + norma(aire) * .07 + norma(b) * .34

def despegue():
    d = .34; t = tiempo(d); n = len(t)
    env = np.exp(-((t - .09) / .055) ** 2)
    pegajoso = norma(filtra(ruido(n), 600, 2600)) * grano(n, 260, .0025) * env
    b = burbujas(d, 12, 450, 1700, .03, .18, .007)
    return norma(pegajoso) * .6 + norma(b) * .55

def tortilla():
    d = .30; t = tiempo(d); n = len(t)
    def palma(t0, fuerza):
        s = np.maximum(t - t0, 0)
        piel = norma(filtra(ruido(n), 350, 2100)) * np.exp(-s / .013) * sube(s, .0015)
        cuerpo = np.sin(2 * np.pi * rng.uniform(150, 185) * s) * np.exp(-s / .032) * sube(s, .002)
        return (piel * .6 + cuerpo * .7) * (t >= t0) * fuerza
    return palma(.002, 1) + palma(rng.uniform(.035, .055), .35) + palma(rng.uniform(.085, .11), .13)

def ronroneo():
    """Bucle perfecto: los pulsos que pasan del final se suman al inicio."""
    d = 5.2; n = int(FS * d); x = np.zeros(n)
    def fase(t0, dur, hz, fuerza, brillo):
        t = t0
        while t < t0 + dur:
            u = (t - t0) / dur
            env = np.sin(np.pi * min(max(u, 0), 1)) ** .55 * fuerza * rng.uniform(.85, 1.1)
            s = tiempo(.075); pulso = np.zeros(len(s))
            for f, a, tau in ((62, .55, .014), (118, .9, .012), (215, .8, .010), (360, .5, .007), (590, .22 * brillo, .005)):
                pulso += a * np.sin(2 * np.pi * f * rng.uniform(.96, 1.04) * s + rng.uniform(-.3, .3)) * np.exp(-s / tau)
            pulso += filtra(ruido(len(s)), 180, 900) * .42 * brillo * np.exp(-s / .010)
            pulso *= sube(s, .003)
            np.add.at(x, (int(t * FS) + np.arange(len(s))) % n, pulso * env)
            t += rng.normal(1, .035) / hz
    fase(0, 2.75, 25.5, 1., 1.)
    fase(2.85, 2.2, 28.0, .72, 1.5)
    soplo = np.fft.irfft(np.fft.rfft(ruido(n)) * (lambda f: (f > 250) * np.exp(-f / 700))(np.fft.rfftfreq(n, 1 / FS)), n)
    t = np.arange(n) / FS
    return norma(x) + norma(soplo) * .035 * (1 + np.sin(2 * np.pi * t / d * 2)) / 2


def campana(notas, d, tau):
    """Notas suaves de marimba, una tras otra: (segundo, Hz)."""
    t = tiempo(d); x = np.zeros(len(t))
    for t0, f in notas:
        s = np.maximum(t - t0, 0); on = t >= t0
        x += on * sube(s, .002) * (np.sin(2 * np.pi * f * s) * np.exp(-s / tau) + .25 * np.sin(2 * np.pi * f * 3.93 * s) * np.exp(-s / (tau * .22)))
    return x

def moneda():
    t = tiempo(.5)
    metal = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / k) for f, a, k in ((2210, .5, .09), (3370, .35, .06), (4480, .2, .04)))
    return campana(((0, 784), (.07, 1047)), .5, .12) + metal * .35

def tin(f, d, tau):
    t = tiempo(d)
    return sube(t, .001) * sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t / (tau / k ** .5)) for k, a in ((1, 1), (1.52, .5), (2.31, .28)))

def miau(d=.5):
    # Voz por armónicos: el tono sube y baja, y la boca se abre y se cierra.
    t = tiempo(d); u = t / d
    f0 = 560 + 260 * np.sin(np.pi * u ** .8) - 120 * u
    fase = 2 * np.pi * np.cumsum(f0) / FS; x = np.zeros(len(t))
    f1, f2 = 500 + 650 * np.sin(np.pi * u) ** .8, 2300 - 1100 * u
    for k in range(1, 12):
        f = f0 * k
        x += np.sin(k * fase) * (np.exp(-((f - f1) / 330) ** 2) + .45 * np.exp(-((f - f2) / 420) ** 2) + .02) / k ** .3
    return x * np.sin(np.pi * np.clip(u, 0, 1)) ** .6

def puerta():
    d = .6; t = tiempo(d); n = len(t)
    rechinido = filtra(np.sign(np.sin(2 * np.pi * np.cumsum(95 + 55 * np.sin(t * 7)) / FS)), 500, 1500) * np.exp(-((t - .28) / .13) ** 2)
    golpe = np.sin(2 * np.pi * 85 * t) * np.exp(-t / .05) + norma(filtra(ruido(n), 200, 1200)) * np.exp(-t / .018) * .5
    return golpe + norma(rechinido) * .16


if __name__ == "__main__":
    SALIDA.mkdir(exist_ok=True)
    for i in range(1, 7): guarda(f"masa_{i}", masa(), .8)
    for i in range(1, 5): guarda(f"despegue_{i}", despegue(), .6)
    for i in range(1, 5): guarda(f"tortilla_{i}", tortilla(), .7)
    guarda("ronroneo", ronroneo(), .7, bucle=True)
    guarda("moneda", moneda(), .55)
    guarda("puerta", puerta(), .6)
    guarda("compra", campana(((0, 523), (.08, 659), (.16, 784)), .6, .15), .5)
    guarda("dorada", campana(((0, 784), (.09, 988), (.18, 1175), (.27, 1568)), 1.0, .24), .5)
    guarda("rebote", tin(2350, .16, .03), .35)
    guarda("cobro", tin(1175, .28, .07), .4)
    guarda("miau", miau(), .35)
