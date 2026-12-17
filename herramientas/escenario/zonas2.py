# Callejón, mercado y fábrica alrededor de la plaza. Se ejecuta dentro de taller.py.

def muro_hueco(n, z, x0, x1, m, h=2.4, g=1.2, padre='Patio'):
    """Muro a lo largo de x con un hueco centrado en CX."""
    for lado, a, b in (('1', x0, CX - g), ('2', CX + g, x1)):
        caja(n + lado, ((a + b)/2, h/2, z), (round(b - a, 3), h, .2), m, padre=padre)

def arco(n, z, m, padre='Patio', g=1.2, h=2.75):
    for lado, x in (('A', CX - g - .02), ('B', CX + g + .02)):
        caja(n + lado, (x, h/2, z), (.3, h, .36), m, padre=padre)
    caja(n + 'C', (CX, h + .1, z), (2*g + .6, .26, .4), m, padre=padre, solido=False)

def fachadas(pref, x, z0, z1, lado, cs, hs, paso, techos=(terracota, pizarra)):
    """Casitas en una orilla, con techo, jardinera y puerta; lado=1 mira a +x."""
    k, z = 0, z0
    while z < z1 - .5:
        b = min(z + paso, z1); zc = (z + b)/2; c = cs[k % len(cs)]; h = hs[k % len(hs)]; k += 1; largo = round(b - z, 3)
        def adorno(n, dx, y, dz, t, m): caja(f'{pref}{n}{k}', (x + lado*dx, y, zc + dz), t, m, padre='Zonas', solido=False)
        caja(f'{pref}{k}', (x - lado*.3, h/2, zc), (.6, h, largo), c, padre='Zonas')
        prisma(f'{pref}Techo{k}', (x - lado*.3, h + .45, zc), (1.2, .9, largo + .1), techos[k % 2], padre='Zonas')
        adorno('Ventana', .02, 1.75, -.5, (.06, .95, .8), madera3); adorno('Vidrio', .035, 1.75, -.5, (.06, .78, .62), vidrio)
        adorno('Jardinera', .1, 1.22, -.5, (.2, .14, .86), madera2)
        for m in range(3): bola(f'{pref}Flor{k}_{m}', (x + lado*.12, 1.34, zc - .78 + m*.28), .07, flores[(k + m) % 4], padre='Zonas', sombra=False)
        adorno('Puerta', .02, 1., .65, (.06, 2., .85), madera)
        z = b

def piso_zona(n, x0, x1, z0, z1, m):
    caja(n, ((x0 + x1)/2, -.1, (z0 + z1)/2), (round(x1 - x0, 3), .2, round(z1 - z0, 3)), m, padre='Zonas')

def foquitos(pref, x0, x1, z, y, n):
    """Una guirnalda de focos de lado a lado de la calle."""
    for i in range(n):
        x = x0 + (x1 - x0)*(i + .5)/n; yy = y - .25*(1 - ((x - (x0 + x1)/2)/((x1 - x0)/2))**2)
        bola(f'{pref}_{i+1}', (round(x, 2), round(yy, 3), round(z, 2)), .045, foco_mat, padre='Zonas', sombra=False)

muro_hueco('BardaA', PZ0 - .1, PX0, PX1, salvia); muro_hueco('BardaB', PZ1 + .1, PX0, PX1, salvia)
arco('ArcoCallejon', PZ0 - .1, cal); arco('ArcoFabrica', PZ1 + .1, cal)

# --- callejón: calle angosta con casitas y flores ---
tierra = az('tierra', lado=.45, fondo=col(.70, .64, .56), junta=col(.52, .47, .41), flor=0.0, brillo=.95)
A1 = PZ0 - .2; A0 = A1 - 11.8
piso_zona('PisoCallejon', CX - 3.2, CX + 3.2, A0, PZ0, tierra)
fachadas('CalA', CX - 3.2, A0, A1, 1, (lila, crema, salvia, durazno), (3.4, 4.1, 3.0), 2.95)
fachadas('CalB', CX + 3.2, A0, A1, -1, (durazno, azul_polvo, crema, arena), (3.8, 3.1, 4.3), 2.95)
for i, z in enumerate((PZ0 - 3.0, PZ0 - 6.0, PZ0 - 9.0)): foquitos(f'FocoCal{i}', CX - 3.1, CX + 3.1, z, 3.0, 12)

# --- mercado: un patio techado con puestos ---
loseta = az('loseta', lado=.7, fondo=col(.80, .72, .62), junta=col(.60, .52, .44), flor=0.0, brillo=.9)
M1 = A0 - .2; M0 = M1 - 15.5; MX = 8.
muro_hueco('BardaMercado', A0 - .1, CX - MX, CX + MX, arena, h=2.6, padre='Zonas'); arco('ArcoMercado', A0 - .1, cal, padre='Zonas')
piso_zona('PisoMercado', CX - MX, CX + MX, M0, A0, loseta)
fachadas('MerA', CX - MX, M0, M1, 1, (crema, salvia, arena), (4.2, 3.5, 3.9), 3.1)
fachadas('MerB', CX + MX, M0, M1, -1, (azul_polvo, durazno, crema), (3.6, 4.4, 3.3), 3.1)
caja('MercadoFondo', (CX, 1.9, M0 - .15), (2*MX, 3.8, .3), arena, padre='Zonas')
caja('MercadoCornisa', (CX, 3.7, M0 + .04), (2*MX, .2, .14), cal, padre='Zonas', solido=False)
for i, z in enumerate((M1 - 3., M1 - 7., M1 - 11.)): foquitos(f'FocoMer{i}', CX - 7.4, CX + 7.4, z, 3.6, 24)
lona = [mat('lona1', (.84, .44, .36)), mat('lona2', (.97, .94, .86))]
fruta = [mat('fruta1', (.96, .62, .22)), mat('fruta2', (.82, .26, .22)), mat('fruta3', (.52, .70, .30))]
for k, sx in enumerate((-1, 1)):
    for q in range(3):
        xc = CX + sx*(2.3 + q*2.2); z = M0 + .75
        caja(f'Puesto{k}{q}', (xc, .45, z), (1.7, .9, .8), madera2, padre='Zonas')
        for w in range(6):
            nodos.append(node(f'Lona{k}{q}{w}', 'MeshInstance3D', 'Zonas', position=v(round(xc - .8 + w*.32, 3), 2.05, z + .12), rotation=v(.28, 0, 0), mesh=sub('BoxMesh', 'lona_tira', size=v(.32, .05, 1.5)), material_override=lona[w % 2]))
        for w, (mx, my) in enumerate(((-.5, 0), (-.2, .05), (.12, 0), (.45, .04))):
            bola(f'Fruta{k}{q}{w}', (round(xc + mx, 3), 1.0 + my, z + .1), .15, fruta[(w + q) % 3], padre='Zonas')

# --- fábrica de ladrillo ---
ladrillo = az('ladrillo', lado=.5, fondo=col(.66, .38, .30), junta=col(.48, .30, .25), flor=0.0, brillo=.95)
cemento = az('cemento', lado=1.1, fondo=col(.62, .62, .64), junta=col(.48, .48, .52), flor=0.0, brillo=.8)
acero = mat('acero', (.60, .64, .70), .35, metallic=.5)
F0 = PZ1 + .2; F1 = F0 + 17.; FX = 10.
piso_zona('PisoFabrica', CX - FX, CX + FX, PZ1, F1, cemento)
muro_hueco('FabricaFrente', F0 - .02, CX - FX, CX + FX, ladrillo, h=3.4, padre='Zonas')
for n, sx in (('A', -1), ('B', 1)): caja('Fabrica' + n, (CX + sx*(FX + .15), 2.2, (F0 + F1)/2), (.3, 4.4, F1 - F0), ladrillo, padre='Zonas')
caja('FabricaC', (CX, 2.2, F1 + .15), (2*FX, 4.4, .3), ladrillo, padre='Zonas')
for k, x in enumerate((-7.5, -4.5, 4.5, 7.5)):
    cil(f'Chimenea{k}', (CX + x, 4.2, F1 + 1.2), .55, .75, 8.4, ladrillo, False, padre='Zonas')
    cil(f'Anillo{k}', (CX + x, 7.7, F1 + 1.2), .68, .68, .4, cal, False, padre='Zonas')
    cil(f'Tanque{k}', (CX + x, 1.3, F1 - .95), .8, .8, 2.6, acero, True, padre='Zonas')
for k, x in enumerate((-9.96, 9.96)):
    for q in range(4):
        caja(f'Ventanal{k}{q}', (CX + x, 2.7, F0 + 2.2 + q*4.1), (.12, 1.5, 2.6), brilla('ventanal', (.70, .84, .90), (.35, .5, .6), .4), padre='Zonas', solido=False)

# --- lo que falta por conquistar: el volcán y la luna ---
cil('Volcan', (-30, 13, -95), 5, 42, 30, mat('volcan', (.46, .42, .52)), False, padre='Zonas')
cil('Lava', (-30, 27.6, -95), 5.2, 7.2, 2.6, brilla('lava', (1, .35, .08), (1, .3, .05), 1.2), False, padre='Zonas')
for i, (x, y, e) in enumerate(((-29, 32, 4.5), (-26, 36, 6.), (-21, 40, 7.5))):
    bola(f'Humo{i}', (x, y, -95), e, brilla('humo', (.93, .90, .92), (.5, .48, .5)), padre='Zonas', escala=(1, .75, 1), sombra=False)
bola('Luna', (45, 52, -80), 9., brilla('luna_mat', (.98, .95, .82), (.6, .57, .45)), padre='Zonas', sombra=False)
