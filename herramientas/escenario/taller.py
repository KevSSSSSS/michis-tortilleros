# Taller, plaza y alrededores. Se ejecuta dentro de escenario.py.
# Estilo: pueblito acogedor de madera, piedra y cal; colores suaves, nada de papel picado ni talavera.

def prisma(n, pos, size, m, padre='Cocina', **k):
    i = 'p_' + '_'.join(f'{s:g}'.replace('.', 'p') for s in size)
    nodos.append(node(n, 'MeshInstance3D', padre, position=v(*pos), **k, mesh=sub('PrismMesh', i, size=v(*size)), material_override=m))

def bola(n, pos, r, m, padre='Cocina', escala=(1, 1, 1), sombra=True, alto=None):
    i = f'e_{r:g}_{alto or 2*r:g}'.replace('.', 'p')
    extra = {} if sombra else {'cast_shadow': 0}
    nodos.append(node(n, 'MeshInstance3D', padre, position=v(*pos), scale=v(*escala), **extra, mesh=sub('SphereMesh', i, radius=r, height=alto or 2 * r, radial_segments=24, rings=12), material_override=m))

def brilla(i, c, e, fuerza=1.0, **k):
    return mat(i, c, k.pop('roughness', .9), emission_enabled='true', emission=col(*e), emission_energy_multiplier=fuerza, **k)

# --- materiales ---
madera = mat('madera', (.46, .29, .17)); madera2 = mat('madera_clara', (.72, .54, .36)); madera3 = mat('madera_oscura', (.30, .19, .12))
pared = mat('pared', (.96, .91, .82)); cal = mat('cal', (.98, .96, .91)); piedra = mat('piedra', (.72, .70, .66), .95)
barro = mat('barro', (.70, .40, .27), .6); negro = mat('hierro', (.12, .12, .13), .45)
azul = mat('puerta_salvia', (.38, .52, .50), .6); turquesa = mat('puerta_salvia_clara', (.50, .64, .60), .6)
laton = mat('laton', (.85, .62, .25), .3, metallic=.7)
crema = mat('crema', (.95, .89, .76)); arena = mat('arena', (.86, .76, .60)); salvia = mat('salvia', (.58, .68, .54))
azul_polvo = mat('azul_polvo', (.52, .63, .74)); terracota = mat('terracota', (.80, .50, .38)); pizarra = mat('pizarra', (.34, .38, .45), .8)
lila = mat('lila', (.70, .64, .78)); durazno = mat('durazno', (.94, .74, .60))
hoja1 = mat('follaje1', (.38, .58, .30)); hoja2 = mat('follaje2', (.30, .50, .27)); hoja3 = mat('follaje3', (.48, .66, .34))
tronco = mat('tronco', (.42, .30, .22)); vidrio = mat('vidrio', (.55, .72, .80), .1, metallic=.2)
flores = [mat('flor1', (.95, .55, .60)), mat('flor2', (.98, .86, .45)), mat('flor3', (.70, .58, .90)), mat('flor4', (.98, .98, .95))]
foco_mat = brilla('foco_calido', (1, .86, .6), (1, .72, .4), 2.2)
tablas = sub('ShaderMaterial', 'tablas', shader=E('tablas'))
subway = az('subway', lado=.13, fondo=col(.95, .94, .90), junta=col(.80, .79, .76), flor=0.0, brillo=.55)
empedrado = az('empedrado', lado=.5, fondo=col(.74, .70, .64), junta=col(.52, .49, .45), flor=0.0, brillo=.9)

# --- taller (por dentro mide 6 x 5.2) ---
X, Z, H = 3., 2.6, 2.8
caja('Piso', (0, -.1, 0), (2*X + .4, .2, 2*Z + .4), tablas)
caja('Techo', (0, H + .1, 0), (2*X + .4, .2, 2*Z + .4), madera2)
wx, ww, y0, y1 = .7, 1.7, 1.28, 2.28; zf = -Z - .1
caja('FondoAbajo', (0, y0/2, zf), (2*X + .4, y0, .2), pared); caja('FondoArriba', (0, (y1 + H)/2, zf), (2*X + .4, H - y1, .2), pared)
a = wx - ww/2 + X + .2; caja('FondoIzq', (-X - .2 + a/2, (y0 + y1)/2, zf), (a, y1 - y0, .2), pared)
b = X + .2 - wx - ww/2; caja('FondoDer', (X + .2 - b/2, (y0 + y1)/2, zf), (b, y1 - y0, .2), pared)
for n, p, s in (('MarcoArriba', (wx, y1, zf + .08), (ww + .12, .08, .14)), ('MarcoAbajo', (wx, y0, zf + .1), (ww + .2, .06, .2)), ('MarcoIzq', (wx - ww/2, 1.78, zf + .08), (.08, 1.0, .14)), ('MarcoDer', (wx + ww/2, 1.78, zf + .08), (.08, 1.0, .14)), ('Cruz', (wx, 1.78, zf), (.045, 1.0, .05)), ('CruzH', (wx, 1.78, zf), (ww, .045, .05))):
    caja(n, p, s, madera3, solido=False)
choque('Ventana', (wx, 1.78, zf), sub('BoxShape3D', 'f_ventana', size=v(ww, 1, .2)))
# cortinas y una maceta con flores en la ventana
caja('CortinaA', (wx - ww/2 - .12, 1.85, zf + .16), (.28, 1.1, .03), mat('cortina', (.96, .93, .84)), solido=False)
caja('CortinaB', (wx + ww/2 + .12, 1.85, zf + .16), (.28, 1.1, .03), mat('cortina', (.96, .93, .84)), solido=False)
caja('Barral', (wx, 2.42, zf + .16), (ww + .7, .03, .03), madera3, solido=False)
caja('Frente', (0, H/2, Z + .1), (2*X + .4, H, .2), pared)
p0, p1, ph = .42, 1.38, 2.04
for n, a, b in (('IzquierdaA', -Z, p0), ('IzquierdaB', p1, Z)): caja(n, (-X - .1, H/2, (a + b)/2), (.2, H, round(b - a, 3)), pared)
caja('Dintel', (-X - .1, (ph + H)/2, (p0 + p1)/2), (.2, H - ph, p1 - p0), pared)
caja('Derecha', (X + .1, H/2, 0), (.2, H, 2*Z), pared)
# lambrín de madera abajo
caja('Zoclo1', (0, .45, Z - .01), (2*X, .9, .03), madera2, solido=False)
for n, a, b in (('Zoclo2A', -Z, p0 - .05), ('Zoclo2B', p1 + .05, Z)): caja(n, (-X + .01, .45, (a + b)/2), (.03, .9, round(b - a, 3)), madera2, solido=False)
caja('Zoclo3', (X - .01, .45, 0), (.03, .9, 2*Z), madera2, solido=False)
for n, p, s in (('Moldura1', (0, .91, Z - .02), (2*X, .04, .05)), ('Moldura3', (X - .02, .91, 0), (.05, .04, 2*Z))): caja(n, p, s, madera3, solido=False)
# barra de cocina: alacenas de madera, cubierta de piedra y azulejo blanco
caja('Barra', (0, .42, -Z + .31), (2*X, .84, .6), madera2)
for i in range(7): caja(f'Alacena{i}', (round(-X + .43 + i*.857, 3), .44, -Z + .615), (.78, .66, .02), madera, solido=False)
for i in range(7): caja(f'Jaladera{i}', (round(-X + .43 + i*.857, 3), .68, -Z + .635), (.12, .025, .02), laton, solido=False)
caja('BarraCubierta', (0, .865, -Z + .32), (2*X, .05, .66), piedra)
caja('Salpicadero', (0, 1.08, -Z + .01), (2*X, .38, .02), subway, solido=False)
# horno de piedra (la mejora "comal" lo enciende)
cil('Hornilla', (-2.25, .93, -Z + .34), .36, .38, .08, piedra, True)
bola('Horno', (-2.25, .97, -Z + .34), .34, arena, alto=.68, escala=(1, 1.0, 1))
caja('BocaHorno', (-2.25, 1.07, -Z + .62), (.26, .2, .06), negro, solido=False)
cil('Chimenea', (-2.25, 1.75, -Z + .25), .07, .08, 1.0, barro)
choque('HornoSolido', (-2.25, 1.15, -Z + .34), sub('BoxShape3D', 'f_horno', size=v(.7, .5, .6)))
# frascos y una plantita en la barra
for i, (x, r, h, c) in enumerate(((-1.5, .07, .2, (.95, .93, .86)), (-1.3, .06, .15, (.86, .72, .48)), (-1.12, .065, .24, (.95, .93, .86)))):
    cil(f'Frasco{i}', (x, .89 + h/2, -Z + .2), r, r, h, mat(f'frasco{i}', c, .3))
    cil(f'Tapa{i}', (x, .9 + h, -Z + .2), r*.9, r*.9, .03, madera3)
cil('MacetaBarra', (2.6, .97, -Z + .24), .09, .07, .16, terracota)
bola('Hierbas', (2.6, 1.12, -Z + .24), .13, hoja3, escala=(1, .8, 1))
# mesa grande de trabajo
mz = .1
caja('Mesa', (0, .82, mz), (1.9, .06, 1.1), madera, solido=False)
for i, (x, z) in enumerate(((-.85, -.45), (.85, -.45), (-.85, .45), (.85, .45)), 1): caja(f'PataMesa{i}', (x, .395, mz + z), (.08, .79, .08), madera)
# vigas y focos colgados
for i, z in enumerate((-1.8, -.6, .6, 1.8), 1): caja(f'Viga{i}', (0, H - .07, z), (2*X, .14, .14), madera3, solido=False)
for f, z in enumerate((-.6, 1.2)):
    for i in range(12):
        x = -2.75 + i*.5; y = 2.5 - .18*(1 - (x/2.9)**2)
        bola(f'Foquito{f}_{i}', (round(x, 2), round(y, 3), z), .03, foco_mat, sombra=False)
    for i in range(11):
        x = -2.5 + i*.5; y = 2.53 - .18*(1 - (x/2.9)**2)
        caja(f'Cable{f}_{i}', (round(x, 2), round(y, 3), z), (.5, .006, .006), negro, solido=False, cast_shadow=0)
# repisa con frascos
caja('Repisa', (X - .16, 1.5, .2), (.32, .04, 1.9), madera2)
for i, (z, r, h, m) in enumerate(((-.5, .09, .22, vidrio), (-.15, .11, .16, barro), (.2, .08, .26, vidrio), (.55, .1, .14, crema), (.9, .07, .2, salvia)), 1):
    cil(f'Cazuela{i}', (X - .17, 1.52 + h/2, z), r, r*.85, h, m)
cil('MacetaColgante', (X - .4, 2.25, -1.6), .14, .1, .18, terracota)
for i, (dx, dy, dz) in enumerate(((0, -.12, 0), (.08, -.25, .05), (-.07, -.32, -.04))): bola(f'Enredadera{i}', (X - .4 + dx, 2.25 + dy, -1.6 + dz), .1, hoja1, sombra=False)
# puerta
caja('PuertaMarcoA', (-X - .1, 1.05, .38), (.26, 2.1, .1), madera3, solido=False); caja('PuertaMarcoB', (-X - .1, 1.05, 1.42), (.26, 2.1, .1), madera3, solido=False); caja('PuertaMarcoC', (-X - .1, 2.1, .9), (.26, .1, 1.14), madera3, solido=False)
# saco de harina y huacal con manzanas
cil('Costal', (2.7, .3, 1.2), .2, .26, .6, mat('yute', (.84, .76, .60))); cil('Maiz', (2.7, .61, 1.2), .17, .19, .04, mat('harina', (.98, .97, .93)))
choque('Costal', (2.7, .3, 1.2), sub('CylinderShape3D', 'f_costal', radius=.26, height=.6))
caja('Huacal', (-2.4, .2, 2.1), (.9, .4, .75), madera2)
for i in range(5): bola(f'Manzana{i}', (-2.65 + (i % 3)*.25, .45, 1.95 + (i // 3)*.3), .08, mat('manzana', (.82, .28, .22), .4))
# tapete redondo
cil('Tapete', (0, .004, 1.45), .95, .95, .008, mat('tapete', (.62, .70, .58)), padre='Cocina', scale=v(1, 1, .62))
cil('TapeteFranja', (0, .006, 1.45), .78, .78, .009, mat('tapete2', (.95, .90, .78)), scale=v(1, 1, .62))
cil('TapeteCentro', (0, .008, 1.45), .55, .55, .01, mat('tapete3', (.80, .55, .44)), scale=v(1, 1, .62))
# techo de dos aguas por fuera, con letrero sobre la puerta
prisma('Tejado', (0, H + .95, 0), (7.2, 1.7, 6.0), pizarra, padre='Patio', cast_shadow=1)
caja('Alero', (0, H + .2, 0), (6.9, .14, 5.9), madera3, padre='Patio', solido=False)
nodos.append(node('Letrero', 'Label3D', 'Patio', position=v(-X - .36, 2.45, .9), rotation=v(0, -1.5708, 0), pixel_size=.0035, text='"Taller de Tortillas"', font_size=64, outline_size=18, modulate=col(1, .97, .9), outline_modulate=col(.3, .18, .1)))
caja('TablaLetrero', (-X - .25, 2.45, .9), (.04, .34, 1.9), madera3, padre='Patio', solido=False)
for i, z in enumerate((-2.55, -.3, 2.1, 2.55)): caja(f'Entramado{i}', (-X - .22, H/2, z), (.04, H, .14), madera3, padre='Patio', solido=False)
caja('EntramadoH', (-X - .22, H - .05, 0), (.04, .12, 2*Z + .3), madera3, padre='Patio', solido=False)

# --- plaza ---
PX0, PX1, PZ0, PZ1 = -13.0, -X - .2, -4.2, 5.4
CX = round((PX0 + PX1) / 2, 2)
caja('Plaza', ((PX0 + PX1)/2, -.1, (PZ0 + PZ1)/2), (PX1 - PX0, .2, PZ1 - PZ0), empedrado, padre='Patio')
# fuente al centro
fz = .6
cil('FuenteBase', (CX, .25, fz), 1.35, 1.45, .5, piedra, True, padre='Patio')
cil('FuenteAgua', (CX, .46, fz), 1.2, 1.2, .04, brilla('agua', (.45, .70, .82), (.15, .3, .4), .5, metallic=.3, roughness=.05), padre='Patio')
cil('FuentePilar', (CX, .9, fz), .16, .22, 1.0, piedra, padre='Patio')
cil('FuenteTaza', (CX, 1.42, fz), .55, .3, .18, piedra, padre='Patio')
cil('FuenteAguaArriba', (CX, 1.5, fz), .5, .5, .02, mat('agua2', (.55, .78, .88), .05), padre='Patio')
# casitas al poniente, con techos de dos aguas
zs = [PZ0, -1.0, 2.2, PZ1]
for k, (c, h, t) in enumerate(((crema, 3.4, terracota), (azul_polvo, 3.0, pizarra), (durazno, 3.8, terracota))):
    a, b = zs[k], zs[k + 1]; zc = (a + b)/2; largo = round(b - a, 2)
    caja(f'Casa{k+1}', (PX0 - .5, h/2, zc), (1., h, largo), c, padre='Patio')
    prisma(f'TechoCasa{k+1}', (PX0 - .5, h + .55, zc), (1.6, 1.1, largo + .2), t, padre='Patio')
    caja(f'CasaPuerta{k+1}', (PX0 + .02, 1., zc - .7), (.06, 2., .85), madera, padre='Patio', solido=False)
    caja(f'CasaVentana{k+1}', (PX0 + .02, 1.6, zc + .65), (.06, .9, .8), madera3, padre='Patio', solido=False)
    caja(f'CasaVidrio{k+1}', (PX0 + .04, 1.6, zc + .65), (.06, .74, .64), vidrio, padre='Patio', solido=False)
    caja(f'Jardinera{k+1}', (PX0 + .12, 1.08, zc + .65), (.22, .14, .9), madera2, padre='Patio', solido=False)
    for m in range(4): bola(f'Flor{k+1}_{m}', (PX0 + .14, 1.2, zc + .35 + m*.2), .07, flores[(k + m) % 4], padre='Patio', sombra=False)
# fachada del taller hacia la plaza
caja('FachadaA', (PX1, 1.4, (PZ0 - Z - .2)/2), (.2, 2.8, -Z - .2 - PZ0), crema, padre='Patio')
caja('FachadaB', (PX1, 1.4, (PZ1 + Z + .2)/2), (.2, 2.8, PZ1 - Z - .2), crema, padre='Patio')
# árboles en jardineras, bancas y faroles
def arbol(n, x, z, alto=2.2, padre='Patio', jardinera=True):
    if jardinera: cil(n + 'Jardinera', (x, .22, z), .62, .58, .44, piedra, True, padre=padre)
    cil(n + 'Tronco', (x, alto/2, z), .09, .13, alto, tronco, not jardinera, padre=padre)
    for m, (dx, dy, dz, r, h) in enumerate(((0, 0, 0, .95, hoja1), (.35, -.3, .2, .65, hoja2), (-.3, -.25, -.25, .7, hoja3))):
        bola(f'{n}Copa{m}', (x + dx, alto + .4 + dy, z + dz), r, h, padre=padre)
arbol('Arbol1', PX0 + 1.3, PZ0 + 1.2); arbol('Arbol2', PX0 + 1.3, PZ1 - 1.2); arbol('Arbol3', PX1 - 1.1, PZ0 + 1.0, 2.0)
for k, (x, z, giro) in enumerate(((CX - 2.4, fz, 1.5708), (CX + 2.4, fz, 1.5708))):
    caja(f'Banca{k}', (x, .45, z), (.44, .07, 1.4), madera2, padre='Patio', solido=False)
    caja(f'Respaldo{k}', (x + (.2 if x > CX else -.2), .72, z), (.05, .4, 1.4), madera2, padre='Patio', solido=False)
    for m, dz in enumerate((-.6, .6)): caja(f'PataBanca{k}_{m}', (x, .21, z + dz), (.4, .42, .05), negro, padre='Patio', solido=False)
    choque(f'Banca{k}', (x, .4, z), sub('BoxShape3D', 'f_banca', size=v(.46, .8, 1.4)))
for k, (x, z) in enumerate(((PX0 + 1.3, fz), (PX1 - 1.2, PZ1 - 1.0))):
    cil(f'Farol{k}', (x, 1.4, z), .045, .06, 2.8, negro, True, padre='Patio')
    bola(f'FarolLuz{k}', (x, 2.9, z), .16, foco_mat, padre='Patio', sombra=False)
    cil(f'FarolTapa{k}', (x, 3.08, z), .02, .2, .14, negro, padre='Patio')

exec(open(d + '/zonas2.py', encoding='utf-8').read())

# --- alrededores: pasto, colinas y bosque ---
caja('Pasto', (0, -.13, -10), (260, .2, 260), mat('pasto', (.46, .62, .34), .95), padre='Zonas', solido=False)
colinas = [mat('colina1', (.42, .58, .34)), mat('colina2', (.36, .52, .32)), mat('colina3', (.50, .64, .40))]
import random
azar = random.Random(4)
for k in range(14):
    ang = k / 14 * 6.2832 + azar.uniform(-.15, .15); dist = azar.uniform(70, 95)
    x = round(math.cos(ang)*dist - 6, 1); z = round(math.sin(ang)*dist - 10, 1)
    if -60 < z < -45 and x < -20: continue  # deja ver el volcán
    r = round(azar.uniform(18, 30), 1)
    bola(f'Colina{k}', (x, -r*.55, z), r, colinas[k % 3], padre='Zonas', sombra=False)
pino = sub('CylinderMesh', 'pino', top_radius=0., bottom_radius=1.1, height=3.2, radial_segments=10)
pino_tronco = sub('CylinderMesh', 'pino_tronco', top_radius=.12, bottom_radius=.16, height=1.0, radial_segments=8)
k = 0
for (x0, x1, z0, z1, n) in ((-30, 22, -48, -38, 18), (-30, 22, 26, 34, 14), (-30, -21, -38, 26, 14), (12, 22, -38, 26, 12)):
    for _ in range(n):
        x = round(azar.uniform(x0, x1), 1); z = round(azar.uniform(z0, z1), 1); e = round(azar.uniform(.8, 1.5), 2)
        nodos.append(node(f'Pino{k}', 'MeshInstance3D', 'Zonas', position=v(x, 2.1*e, z), scale=v(e, e, e), cast_shadow=0, mesh=pino, material_override=[hoja2, hoja1][k % 2]))
        nodos.append(node(f'PinoTronco{k}', 'MeshInstance3D', 'Zonas', position=v(x, .5*e, z), scale=v(e, e, e), cast_shadow=0, mesh=pino_tronco, material_override=tronco))
        k += 1
