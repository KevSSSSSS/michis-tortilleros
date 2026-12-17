# Escenas sueltas: contenedor, zona y reja. Se ejecuta dentro de cocina3.py.
def ident(x): return x.split('id="')[1].split('"')[0]
def suelta(ruta, exts, partes):
    texto = '\n'.join(partes); usados = set()
    for _ in range(3):  # los sub-recursos pueden usar otros
        usados |= {ident(x) for x in subs if f'SubResource("{ident(x)}")' in texto}
        texto += '\n'.join(x for x in subs if ident(x) in usados)
    open(ruta, 'w', encoding='utf-8', newline='\n').write('\n'.join(['[gd_scene format=3]\n'] + exts + [x for x in subs if ident(x) in usados] + partes))

letras = dict(font_size=96, outline_size=26, modulate=col(1, .95, .82), outline_modulate=col(.3, .14, .07))

suelta('escenas/contenedor.tscn', [ext('Script', 'scripts/contenedor.gd', 's'), ext('AudioStream', 'audio/moneda.wav', 'a_moneda')],
    [node('Contenedor', 'Node3D', script=E('s'))] + [n.replace('parent="Contenedor"', 'parent="."') for n in nodos if 'parent="Contenedor"' in n] + [
    node('Texto', 'Label3D', '.', position=v(-.36, 1.75, 0), rotation=v(0, 1.5708, 0), text='"TORTILLAS\\nse compran"', font_size=64, pixel_size=.003, modulate=col(1, .96, .86), outline_modulate=col(.3, .14, .07), outline_size=16),
    node('Boca', 'Marker3D', '.', position=v(0, .62, 0)),
    node('Cuerpo', 'StaticBody3D', '.'), node('Forma', 'CollisionShape3D', 'Cuerpo', position=v(0, .48, 0), shape=sub('BoxShape3D', 'f_cont', size=v(.98, .96, 1.56))),
    audio('Sonido', '.', 'moneda', unit_size=4.0)])

suelta('escenas/zona.tscn', [ext('Script', 'scripts/zona.gd', 's'), ext('AudioStream', 'audio/miau.wav', 'a_miau')], [
    node('Zona', 'Node3D', script=E('s')),
    node('Dormidos', 'MultiMeshInstance3D', '.'), node('Despiertos', 'MultiMeshInstance3D', '.'),
    node('Michis', 'StaticBody3D', '.', collision_layer=5, collision_mask=0),
    node('Letrero', 'Label3D', '.', double_sided='false', position=v(0, 3.3, -.35), rotation=v(0, 3.14159265, 0), pixel_size=.0036, text='"Zona"', **letras),
    audio('Miau', '.', 'miau', unit_size=5.0, max_polyphony=4)])

hierro = mat('reja', (.14, .16, .22), .5, metallic=.5)
suelta('escenas/reja.tscn', [ext('Script', 'scripts/reja.gd', 's'), ext('AudioStream', 'audio/puerta.wav', 'a_puerta')],
    [node('Reja', 'Node3D', script=E('s')), node('Hojas', 'Node3D', '.')] +
    [node(f'Barra{i}', 'MeshInstance3D', 'Hojas', position=v(round(-1.08 + i * .18, 3), 1.2, 0), mesh=sub('CylinderMesh', 'barra', top_radius=.022, bottom_radius=.022, height=2.4, radial_segments=8), material_override=hierro) for i in range(13)] +
    [node(f'Travesano{i}', 'MeshInstance3D', 'Hojas', position=v(0, y, 0), mesh=sub('BoxMesh', 'travesano', size=v(2.36, .07, .06)), material_override=hierro) for i, y in enumerate((.15, 1.2, 2.3))] + [
    node('Placa', 'MeshInstance3D', 'Hojas', position=v(0, 1.65, .05), mesh=sub('BoxMesh', 'placa', size=v(1.5, .62, .05)), material_override=mat('placa_mat', (.80, .36, .16))),
    node('Cuerpo', 'StaticBody3D', 'Hojas'), node('Forma', 'CollisionShape3D', 'Hojas/Cuerpo', position=v(0, 1.2, 0), shape=sub('BoxShape3D', 'f_reja', size=v(2.4, 2.4, .14))),
    node('Letrero', 'Label3D', '.', position=v(0, 1.65, .09), pixel_size=.0026, text='"Zona"', **letras),
    audio('Sonido', '.', 'puerta', unit_size=4.0)])
