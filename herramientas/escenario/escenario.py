# Genera escenas/principal.tscn, mesa.tscn, dorada.tscn y las escenas sueltas. Correr desde la raíz: python herramientas/escenario/escenario.py
import os; d=os.path.dirname(os.path.abspath(__file__))
import math
def v(*a): return f"Vector3({', '.join(f'{x:g}' if not isinstance(x,str) else x for x in a)})"
def col(*a): return f"Color({', '.join(map(str,a))}{', 1' if len(a)==3 else ''})"
def ext(t,p,i): return f'[ext_resource type="{t}" path="res://{p}" id="{i}"]\n'
def kv(k): return ''.join(f'{a.replace("__","/")} = {b}\n' for a,b in k.items())
def node(n,t,p=None,**k): return f'[node name="{n}" type="{t}"'+(f' parent="{p}"' if p else '')+']\n'+kv(k)
E=lambda i:f'ExtResource("{i}")'; S=lambda i:f'SubResource("{i}")'
subs,nodos,vistos=[],[],set()
_tipos={}
def sub(t,i,**k):
    x=(t,kv(k)); assert not k or not (i in vistos) or _tipos.get(i,x)==x,('id repetido',i); _tipos[i]=x if k else _tipos.get(i,x)
    if i not in vistos: vistos.add(i); subs.append(f'[sub_resource type="{t}" id="{i}"]\n'+kv(k))
    return S(i)
def mat(i,c,r=.9,**k): return sub('StandardMaterial3D',i,albedo_color=col(*c),roughness=r,**k)
def az(i,**k): return sub('ShaderMaterial',i,shader=E('azulejo'),**{'shader_parameter__'+a:b for a,b in k.items()})
def caja(n,pos,size,m,padre='Cocina',solido=True,**k):
    i='b_'+'_'.join(f'{s:g}'.replace('.','p') for s in size)
    nodos.append(node(n,'MeshInstance3D',padre,position=v(*pos),**k,mesh=sub('BoxMesh',i,size=v(*size)),material_override=m))
    if solido: choque(n,pos,sub('BoxShape3D','f'+i,size=v(*size)))
def choque(n,pos,forma): colis.append(node(n,'CollisionShape3D','Solidos',position=v(*pos),shape=forma))
def cil(n,pos,r1,r2,h,m,solido=False,padre='Cocina',**k):
    i='c_'+'_'.join(f'{s:g}'.replace('.','p') for s in (r1,r2,h))
    nodos.append(node(n,'MeshInstance3D',padre,position=v(*pos),**k,mesh=sub('CylinderMesh',i,top_radius=r1,bottom_radius=r2,height=h,radial_segments=32),material_override=m))
    if solido: choque(n,pos,sub('CylinderShape3D','f'+i,radius=max(r1,r2),height=h))
colis=[]
exec(open(d+'/taller.py',encoding='utf-8').read())
# contenedor: cajon abierto por arriba
def cont(n,pos,size,m): caja(n,pos,size,m,padre='Contenedor',solido=False)
vc=mat('carrito',(.72,.52,.33),.7); vo=mat('carrito_orilla',(.36,.23,.14),.7)
cont('Fondo',(0,.12,0),(.95,.08,1.5),vc); cont('LadoA',(-.45,.5,0),(.06,.84,1.5),vc); cont('LadoB',(.45,.5,0),(.06,.84,1.5),vc); cont('LadoC',(0,.5,-.72),(.95,.84,.06),vc); cont('LadoD',(0,.5,.72),(.95,.84,.06),vc)
cont('OrillaA',(-.46,.93,0),(.1,.05,1.56),vo); cont('OrillaB',(.46,.93,0),(.1,.05,1.56),vo); cont('OrillaC',(0,.93,-.74),(1.,.05,.1),vo); cont('OrillaD',(0,.93,.74),(1.,.05,.1),vo)
cont('Masa',(0,.6,0),(.86,.04,1.4),mat('tortillas_fondo',(.90,.70,.36)))
cil('RuedaA',(-.53,.3,.2),.3,.3,.06,madera3,padre='Contenedor',rotation=v(0,0,1.5708)); cil('RuedaB',(.53,.3,.2),.3,.3,.06,madera3,padre='Contenedor',rotation=v(0,0,1.5708))
cont('Poste',(-.42,1.35,0),(.06,.9,.06),madera); cont('Letrero',(-.40,1.75,0),(.05,.5,1.5),madera2)
# plato
cil('Barro',(0,.015,0),.23,.16,.03,barro,padre='Plato')
px,pz=.6,0.
#choque('Plato',(px,.865,pz),sub('CylinderShape3D','f_plato',radius=.22,height=.03))

cielo=sub('Sky','cielo',sky_material=sub('ProceduralSkyMaterial','cielo_mat',sky_top_color=col(.36,.60,.88),sky_horizon_color=col(.80,.88,.95),ground_horizon_color=col(.72,.82,.72),ground_bottom_color=col(.42,.54,.38),sun_angle_max=20.0))
amb=sub('Environment','ambiente',background_mode=2,sky=cielo,ambient_light_source=2,ambient_light_color=col(1,.88,.76),ambient_light_energy=.55,tonemap_mode=2,ssao_enabled='true',ssao_radius=.5,ssao_intensity=1.6,glow_enabled='true',glow_intensity=.35,glow_hdr_threshold=1.1,fog_enabled='true',fog_light_color=col(.80,.88,.95),fog_density=.005,fog_sky_affect=.2)
def estilo(i,c,r=12,**k): return sub('StyleBoxFlat',i,bg_color=col(*c),**{f'corner_radius_{a}':r for a in ('top_left','top_right','bottom_right','bottom_left')},**k)
guia=sub('StandardMaterial3D','guia',transparency=1,shading_mode=0,albedo_color=col(.45,.9,.4,.55),resource_local_to_scene='true')
dx,dy,dz=-.22,-.62,.75
tinta=dict(theme_override_colors__font_color=col(1,.97,.9),theme_override_colors__font_outline_color=col(.30,.14,.07))
arbol=[node('Principal','Node3D',script=E('1'),escena_michi=E('2'),escena_mesa=E('mesa'),escena_dorada=E('dorada')),node('Ambiente','WorldEnvironment','.',environment=amb),
 node('Sol','DirectionalLight3D','.',rotation=v(math.asin(dy/math.sqrt(dx*dx+dy*dy+dz*dz)),round(math.atan2(-dx,-dz),4),0),light_color=col(1,.92,.76),light_energy=1.7,shadow_enabled='true',shadow_blur=1.4,directional_shadow_mode=0,directional_shadow_max_distance=32.0),
 node('Lampara','OmniLight3D','.',position=v(0,2.15,.55),light_color=col(1,.84,.62),light_energy=1.0,light_size=.08,shadow_enabled='true',omni_range=6.0),
 node('Cocina','Node3D','.'),node('Patio','Node3D','.')]+[n for n in nodos if 'parent="Contenedor"' not in n and 'parent="Zonas"' not in n]
arbol+=[node('Foco','MeshInstance3D','Cocina',position=v(0,2.22,.55),cast_shadow=0,mesh=sub('SphereMesh','foco',radius=.06,height=.12),material_override=sub('StandardMaterial3D','luz',shading_mode=0,albedo_color=col(1,.9,.7))),
 node('Cable','MeshInstance3D','Cocina',position=v(0,2.5,.55),cast_shadow=0,mesh=sub('CylinderMesh','cable',top_radius=.006,bottom_radius=.006,height=.5),material_override=negro)]
plato=[n for n in arbol if 'parent="Plato"' in n]; arbol=[n for n in arbol if 'parent="Plato"' not in n]
def audio(n,p,a,t='AudioStreamPlayer3D',**k): return node(n,t,p,stream=E('a_'+a),bus='&"ASMR"',**k)
tela1=mat('mantel1',(.95,.92,.84),.95); tela2=mat('mantel2',(.58,.68,.54),.95); tela3=mat('mantel3',(.80,.50,.38),.95)
def mantel(p,y,z,w,f,alto=None):
    # Tela con dos franjas; cuelga un poco por las orillas.
    o=[f'[node name="Mantel" type="Node3D" parent="{p}" groups=["manteles"]]\nvisible = false\nposition = {v(0,y,z)}\n']; q=('' if p=='.' else p+'/')+'Mantel'
    for n,x,a,m,e in (('Tela',0,w+.03,tela1,0),('FranjaA',-.36*w,.12,tela2,.003),('FranjaB',.36*w,.12,tela2,.003),('FranjaC',-.26*w,.05,tela3,.003),('FranjaD',.26*w,.05,tela3,.003)):
        i=f'mantel_{n[:6]}_{a:.2f}'.replace('.','_'); o.append(node(n,'MeshInstance3D',q,position=v(round(x,3),0,0),mesh=sub('BoxMesh',i,size=v(round(a,3),.105+e,f+.03+e)),material_override=m))
    return o
def inst(n,e,grupo,**k): return f'[node name="{n}" parent="." groups=["{grupo}"] instance=ExtResource("{e}")]\n'+kv(k)
PI=3.14159265
contenedores=[inst('Contenedor','contenedor','contenedores',position=v(-4.35,0,3.35)),inst('ContenedorMercado','contenedor','contenedores',position=v(CX-2.5,0,M1-1.4),rotation=v(0,-.5,0)),inst('ContenedorFabrica','contenedor','contenedores',position=v(CX+2.5,0,F0+1.4),rotation=v(0,PI-.5,0))]
zonas=[inst('Callejon','zona','zonas',position=v(CX,0,A1),rotation=v(0,PI,0)),
 inst('Mercado','zona','zonas',position=v(CX,0,M1),rotation=v(0,PI,0),indice=1,ancho=16.,largo=14.6,entre_columnas=.98,lugar_contenedor=v(2.5,0,1.4)),
 inst('Fabrica','zona','zonas',position=v(CX,0,F0),indice=2,ancho=20.,largo=16.2,entre_columnas=.98,lugar_contenedor=v(2.5,0,1.4))]
rejas=[inst('RejaMercado','reja','rejas',position=v(CX,0,A0-.1),zona=1),inst('RejaFabrica','reja','rejas',position=v(CX,0,PZ1+.1),rotation=v(0,PI,0),zona=2)]
arbol+=mantel('.',.80,mz,1.9,1.1)
arbol+=[node('Michis','Node3D','.'),node('Mesas','Node3D','.'),
 '[node name="MesaCuerpo" type="StaticBody3D" parent="." groups=["mesas"]]\n',node('Forma','CollisionShape3D','MesaCuerpo',position=v(0,.82,mz),shape=sub('BoxShape3D','f_mesa',size=v(1.9,.06,1.1))),
 node('Plato','Node3D','.',position=v(px,.85,pz),script=E('s_plato'),escena_tortilla=E('3'))]+plato+[node('Pila','Node3D','Plato',position=v(0,.041,0)),
 node('Cuerpo','StaticBody3D','Plato'),node('Forma','CollisionShape3D','Plato/Cuerpo',position=v(0,.015,0),shape=sub('CylinderShape3D','f_plato',radius=.22,height=.03)),
 node('Area','Area3D','Plato',collision_layer=4,collision_mask=0,monitoring='false'),node('Forma','CollisionShape3D','Plato/Area',position=v(0,.25,0),shape=sub('CylinderShape3D','f_area_plato',radius=.24,height=.5)),
 node('Puerta','Node3D','.',position=v(-X-.1,0,p0),script=E('s_puerta')),
 node('Hoja','Node3D','Puerta'),
 node('Tabla','MeshInstance3D','Puerta/Hoja',position=v(0,ph/2,.48),mesh=sub('BoxMesh','hoja_puerta',size=v(.06,ph-.02,.95)),material_override=azul),
 node('Tablero1','MeshInstance3D','Puerta/Hoja',position=v(0,1.5,.48),mesh=sub('BoxMesh','tablero',size=v(.085,.7,.65)),material_override=turquesa),
 node('Tablero2','MeshInstance3D','Puerta/Hoja',position=v(0,.55,.48),mesh=S('tablero'),material_override=turquesa),
 node('Perilla1','MeshInstance3D','Puerta/Hoja',position=v(.07,1,.86),mesh=sub('SphereMesh','perilla',radius=.035,height=.07),material_override=laton),
 node('Perilla2','MeshInstance3D','Puerta/Hoja',position=v(-.07,1,.86),mesh=S('perilla'),material_override=laton),
 node('Cuerpo','StaticBody3D','Puerta/Hoja'),node('Forma','CollisionShape3D','Puerta/Hoja/Cuerpo',position=v(0,ph/2,.48),shape=sub('BoxShape3D','f_hoja',size=v(.08,ph,.95))),
 audio('Sonido','Puerta','puerta',position=v(0,1,.5),unit_size=3.0),
 node('Zonas','Node3D','.')]+[n for n in nodos if 'parent="Zonas"' in n]+contenedores+zonas+rejas+['[node name="Artesa" parent="." instance=ExtResource("artesa")]\nposition = Vector3(1.3, 0.89, -2.28)\n',node('Inundacion','MultiMeshInstance3D','.',script=E('s_inundacion')),
 node('Monedas','Node3D','.',script=E('s_monedas'),jugador='NodePath("../Jugador")').replace('type="Node3D" parent="."]','type="Node3D" parent="." node_paths=PackedStringArray("jugador")]'),
 audio('Rebote','Monedas','rebote',max_polyphony=10,unit_size=3.0,volume_db=-7.0),audio('Cobro','Monedas','cobro','AudioStreamPlayer',max_polyphony=10,volume_db=-9.0),
 node('BrasaComal','OmniLight3D','.',visible='false',position=v(-2.1,1.15,-2.1),light_color=col(1,.5,.15),light_energy=1.1,omni_range=1.5),
 audio('SonidoCompra','.','compra','AudioStreamPlayer',volume_db=-6.0),audio('SonidoDorada','.','dorada','AudioStreamPlayer',volume_db=-5.0),
 node('Solidos','StaticBody3D','.')]+colis+[
 node('Jugador','CharacterBody3D','.',position=v(.35,0,1.9),collision_layer=2,collision_mask=1,script=E('jug')),
 node('Forma','CollisionShape3D','Jugador',position=v(0,.85,0),shape=sub('CapsuleShape3D','f_jug',radius=.24,height=1.7)),
 node('Camara','Camera3D','Jugador',position=v(0,1.6,0),rotation=v(-.3,0,0),current='true',fov=68.0,near=.03,far=220.0),
 node('Manos','Node3D','Jugador/Camara',position=v(.16,-.40,-.62),rotation=v(.12,0,0)),audio('Sonido','Jugador','tortilla','AudioStreamPlayer',volume_db=-6.0),
 node('Guia','Node3D','Jugador',visible='false'),
 node('Michi','MeshInstance3D','Jugador/Guia',position=v(0,.03,0),cast_shadow=0,mesh=sub('CylinderMesh','g_michi',top_radius=.5,bottom_radius=.5,height=.03),material_override=guia),
 node('Masa','MeshInstance3D','Jugador/Guia',position=v(0,.03,1),cast_shadow=0,mesh=sub('CylinderMesh','g_masa',top_radius=.42,bottom_radius=.42,height=.03),material_override=guia),
]
def etq(n,p,txt,tam,o=8,**k): return node(n,'Label',p,text='"'+txt+'"',**tinta,theme_override_constants__outline_size=o,theme_override_font_sizes__font_size=tam,**k)
U=dict(unique_name_in_owner='true')
ancho=dict(anchors_preset=15,anchor_right=1.0,anchor_bottom=1.0)
cafe=col(.30,.15,.08); cafe2=col(.48,.30,.19)
bot=lambda i,c: estilo(i,c,10,content_margin_left=16.0,content_margin_right=16.0,content_margin_top=9.0,content_margin_bottom=9.0)
boton=dict(theme_override_colors__font_color=col(1,.98,.93),theme_override_colors__font_hover_color=col(1,1,1),theme_override_colors__font_pressed_color=col(1,.95,.85),theme_override_colors__font_focus_color=col(1,.98,.93),theme_override_colors__font_disabled_color=col(.55,.45,.37),theme_override_font_sizes__font_size=19,focus_mode=0,
 theme_override_styles__normal=bot('b_n',(.80,.36,.16)),theme_override_styles__hover=bot('b_h',(.90,.44,.20)),theme_override_styles__pressed=bot('b_p',(.66,.28,.12)),theme_override_styles__disabled=bot('b_d',(.86,.79,.68)))
def ico(n,p,i,lado,**k): return node(n,'TextureRect',p,custom_minimum_size=f'Vector2({lado}, {lado})',mouse_filter=2,texture=E('i_'+i),expand_mode=1,stretch_mode=5,**k)
def oscuro(n,p,txt,tam,c=cafe,**k): return node(n,'Label',p,text='"'+txt+'"',theme_override_colors__font_color=c,theme_override_font_sizes__font_size=tam,**k)
TP='Tienda/Centro/Panel'; TT=TP+'/Todo'
def tar(i,c,borde=None,w=0): return estilo(i,c,14,content_margin_left=8.0,content_margin_right=8.0,**(dict(border_color=col(*borde),**{f'border_width_{a}':w for a in ('left','top','right','bottom')}) if borde else {}))
arbol+=[node('Interfaz','CanvasLayer','.',script=E('s_interfaz')),
 node('Caja','VBoxContainer','Interfaz',offset_left=26.0,offset_top=18.0,offset_right=500.0,offset_bottom=190.0,mouse_filter=2,theme_override_constants__separation=4),
 node('Plata','HBoxContainer','Interfaz/Caja',theme_override_constants__separation=8,mouse_filter=2),
 '[node name="MonedaDinero" parent="Interfaz/Caja/Plata" instance=ExtResource("moneda_ui")]\nunique_name_in_owner = true\n',
 etq('Dinero','Interfaz/Caja/Plata','$0',46,14,**U),
 node('Cuentas','HBoxContainer','Interfaz/Caja',theme_override_constants__separation=8,mouse_filter=2),
 ico('IconoPlato','Interfaz/Caja/Cuentas','tortillas',34),etq('EnPlato','Interfaz/Caja/Cuentas','0',24,10,**U),node('Aire','Control','Interfaz/Caja/Cuentas',custom_minimum_size='Vector2(10, 0)',mouse_filter=2),
 ico('IconoManos','Interfaz/Caja/Cuentas','manos',34),etq('EnManos','Interfaz/Caja/Cuentas','0',24,10,**U),
 node('Progreso','ProgressBar','Interfaz/Caja',**U,custom_minimum_size='Vector2(240, 12)',size_flags_horizontal=0,mouse_filter=2,max_value=1.0,step=.01,show_percentage='false',theme_override_styles__background=estilo('barra_fondo',(.25,.12,.07,.55),6),theme_override_styles__fill=estilo('barra_llena',(.96,.55,.18),6)),
 node('FilaBigotes','HBoxContainer','Interfaz/Caja',**U,visible='false',mouse_filter=2),ico('IconoBigote','Interfaz/Caja/FilaBigotes','bigote',34),etq('Bigotes','Interfaz/Caja/FilaBigotes','',20,**U),
 etq('AyudaTienda','Interfaz','[Tab] Tienda',20,anchors_preset=1,anchor_left=1.0,anchor_right=1.0,offset_left=-220.0,offset_top=24.0,offset_right=-26.0,offset_bottom=54.0,horizontal_alignment=2),
 etq('Guia','Interfaz','',22,**U,anchors_preset=10,anchor_right=1.0,offset_top=24.0,offset_bottom=56.0,horizontal_alignment=1),
 node('Noticias','VBoxContainer','Interfaz',**U,anchors_preset=10,anchor_right=1.0,offset_top=96.0,mouse_filter=2),
 etq('NoticiaBase','Interfaz','',24,10,**U,visible='false',horizontal_alignment=1),
 node('Mira','Panel','Interfaz',**U,anchors_preset=8,anchor_left=.5,anchor_top=.5,anchor_right=.5,anchor_bottom=.5,offset_left=-4.0,offset_top=-4.0,offset_right=4.0,offset_bottom=4.0,mouse_filter=2,theme_override_styles__panel=estilo('mira',(1,.97,.9),4,border_width_left=1,border_width_top=1,border_width_right=1,border_width_bottom=1,border_color=col(.3,.14,.07,.8))),
 etq('Aviso','Interfaz','',26,10,**U,anchors_preset=12,anchor_top=1.0,anchor_right=1.0,anchor_bottom=1.0,offset_top=-96.0,offset_bottom=-56.0,horizontal_alignment=1),
 node('Pausa','ColorRect','Interfaz',**U,**ancho,mouse_filter=2,color=col(.16,.07,.03,.6)),
 etq('Texto','Interfaz/Pausa','Haz clic para jugar\n\nWASD  caminar   ·   Shift  correr   ·   Tab  tienda   ·   Esc  soltar el cursor\nClic  amasar   ·   E  tomar, colocar y abrir   ·   Espacio  saltar   ·   F  ficha del michi',26,0,**ancho,horizontal_alignment=1,vertical_alignment=1),
 node('Tienda','CanvasLayer','.',layer=2,visible='false',script=E('s_tienda')),
 node('Sombra','ColorRect','Tienda',**ancho,color=col(.16,.07,.03,.55)),
 node('Centro','CenterContainer','Tienda',**ancho,mouse_filter=2),
 node('Panel','PanelContainer','Tienda/Centro',custom_minimum_size='Vector2(920, 0)',theme_override_styles__panel=estilo('fondo_tienda',(.99,.95,.86),22,content_margin_left=26.0,content_margin_right=26.0,content_margin_top=14.0,content_margin_bottom=18.0,border_width_top=10,border_color=col(.80,.36,.16))),
 node('Todo','VBoxContainer',TP,theme_override_constants__separation=12),
 node('Cabeza','HBoxContainer',TT,theme_override_constants__separation=10),
 oscuro('Titulo',TT+'/Cabeza','La tiendita',34,size_flags_horizontal=3),
 '[node name="MonedaTienda" parent="Tienda/Centro/Panel/Todo/Cabeza" instance=ExtResource("moneda_ui")]\n',
 oscuro('DineroTienda',TT+'/Cabeza','$0',32,col(.16,.45,.30),**U),
 node('Cerrar','Button',TT+'/Cabeza',**U,text='"Cerrar"',size_flags_vertical=4,**boton),
 node('Pestanas','HBoxContainer',TT,**U,theme_override_constants__separation=10)]
for n,t,i in (('Michis','Michis','pestana_michis'),('Mesas','Mesas','pestana_mesas'),('Jugador','Tus habilidades','pestana_jugador'),('Habilidades','Habilidades michi','pestana_habilidades')):
    arbol.append(node(n,'Button',TT+'/Pestanas',custom_minimum_size='Vector2(0, 58)',size_flags_horizontal=3,toggle_mode='true',focus_mode=0,text=f'"{t}"',icon=E('i_'+i),expand_icon='true',theme_override_constants__icon_max_width=42,theme_override_font_sizes__font_size=16,
      **{f'theme_override_colors__font_{a}color':cafe for a in ('','hover_','pressed_','hover_pressed_','focus_')},theme_override_styles__normal=tar('p_n',(.93,.85,.70)),theme_override_styles__hover=tar('p_h',(.97,.89,.73)),theme_override_styles__pressed=tar('p_p',(1,.80,.42),(.80,.36,.16),3)))
TR=TT+'/Rollo/Rejilla'; TB=TR+'/TarjetaBase'; TD=TT+'/Detalle/Fila'
arbol+=[node('Rollo','ScrollContainer',TT,custom_minimum_size='Vector2(0, 186)',horizontal_scroll_mode=0),
 node('Rejilla','GridContainer',TT+'/Rollo',**U,size_flags_horizontal=3,columns=6,theme_override_constants__h_separation=10,theme_override_constants__v_separation=10),
 node('TarjetaBase','Button',TR,**U,custom_minimum_size='Vector2(136, 180)',focus_mode=0,theme_override_styles__normal=tar('t_n',(.96,.89,.76)),theme_override_styles__hover=tar('t_h',(1,.95,.83),(.94,.54,.20),3),theme_override_styles__pressed=tar('t_p',(.92,.82,.65),(.80,.36,.16),3)),
 node('Todo','VBoxContainer',TB,**ancho,offset_left=4.0,offset_top=10.0,offset_right=-4.0,offset_bottom=-8.0,mouse_filter=2,theme_override_constants__separation=2),
 ico('Icono',TB+'/Todo','tortillas',96),
 oscuro('Nombre',TB+'/Todo','',14,mouse_filter=2,horizontal_alignment=1,vertical_alignment=1,size_flags_vertical=3,autowrap_mode=3),
 node('Precio','HBoxContainer',TB+'/Todo',mouse_filter=2,alignment=1,theme_override_constants__separation=5),
 ico('Moneda',TB+'/Todo/Precio','moneda',24),oscuro('Cantidad',TB+'/Todo/Precio','',19),
 node('Nivel','Panel',TB,anchors_preset=1,anchor_left=1.0,anchor_right=1.0,offset_left=-36.0,offset_top=6.0,offset_right=-6.0,offset_bottom=32.0,mouse_filter=2,theme_override_styles__panel=estilo('insignia',(.80,.36,.16),13)),
 node('Numero','Label',TB+'/Nivel',**ancho,horizontal_alignment=1,vertical_alignment=1,theme_override_colors__font_color=col(1,.98,.93),theme_override_font_sizes__font_size=15),
 ico('Candado',TB,'candado',36,offset_left=6.0,offset_top=6.0,offset_right=42.0,offset_bottom=42.0),
 node('Detalle','PanelContainer',TT,custom_minimum_size='Vector2(0, 112)',theme_override_styles__panel=estilo('detalle',(.95,.87,.72),14,content_margin_left=14.0,content_margin_right=14.0,content_margin_top=8.0,content_margin_bottom=8.0)),
 node('Fila','HBoxContainer',TT+'/Detalle',theme_override_constants__separation=16),
 ico('DetalleIcono',TD,'tortillas',88,**U),
 node('Textos','VBoxContainer',TD,size_flags_horizontal=3,size_flags_vertical=4,theme_override_constants__separation=1),
 oscuro('DetalleNombre',TD+'/Textos','',22,**U),oscuro('DetalleTexto',TD+'/Textos','',16,cafe2,**U,autowrap_mode=3),oscuro('DetalleEfecto',TD+'/Textos','',16,col(.16,.45,.30),**U),
 oscuro('Lugares',TD,'',15,cafe2,**U,size_flags_vertical=0),
 node('Pie','HBoxContainer',TT,theme_override_constants__separation=14),
 ico('IconoSiesta',TT+'/Pie','siesta',48),
 oscuro('TextoSiesta',TT+'/Pie','',15,cafe2,**U,size_flags_horizontal=3,autowrap_mode=3,vertical_alignment=1),
 node('Siesta','Button',TT+'/Pie',**U,custom_minimum_size='Vector2(210, 0)',size_flags_vertical=4,text='"La Siesta"',**boton)]
cab=['[gd_scene format=3]\n',ext('Script','scripts/principal.gd','1'),ext('PackedScene','escenas/michi.tscn','2'),ext('PackedScene','escenas/tortilla.tscn','3'),ext('PackedScene','escenas/mesa.tscn','mesa'),ext('PackedScene','escenas/dorada.tscn','dorada'),*[ext('PackedScene',f'escenas/{n}.tscn',n) for n in ('contenedor','zona','reja')],ext('Script','scripts/inundacion.gd','s_inundacion'),ext('PackedScene','escenas/moneda_interfaz.tscn','moneda_ui'),ext('Texture2D','iconos/moneda.png','i_moneda'),*[ext('Texture2D',f'iconos/{n}.svg','i_'+n) for n in ('tortillas','manos','bigote','siesta','candado','pestana_michis','pestana_mesas','pestana_jugador','pestana_habilidades')],*[ext('Script',f'scripts/{n}.gd','s_'+n) for n in ('monedas','plato','puerta','interfaz','tienda')],*[ext('AudioStream',f'audio/{f}.wav','a_'+n) for n,f in (('rebote','rebote'),('cobro','cobro'),('puerta','puerta'),('compra','compra'),('dorada','dorada'),('tortilla','tortilla_1'))],ext('Script','scripts/jugador.gd','jug'),ext('Shader','shaders/azulejo.gdshader','azulejo'),ext('Shader','shaders/tablas.gdshader','tablas'),ext('PackedScene','escenas/artesa.tscn','artesa')]
open('escenas/principal.tscn','w',encoding='utf-8',newline='\n').write('\n'.join(cab+subs+arbol))

exec(open(d+'/sueltas.py',encoding='utf-8').read())
# mesa extra
subs,nodos,colis=[],[],[]; vistos=set(); _tipos.clear()
md=mat('madera',(.50,.29,.16))
caja('Tabla',(0,.82,0),(1.3,.06,1.),md,padre='.')
for i,(x,z) in enumerate(((-.57,-.42),(.57,-.42),(-.57,.42),(.57,.42)),1): caja(f'Pata{i}',(x,.395,z),(.08,.79,.08),md,padre='.')
tela1=mat('mantel1',(.95,.92,.84),.95); tela2=mat('mantel2',(.58,.68,.54),.95); tela3=mat('mantel3',(.80,.50,.38),.95)
nodos+=mantel('.',.80,0,1.3,1.)
open('escenas/mesa.tscn','w',encoding='utf-8',newline='\n').write('\n'.join(['[gd_scene format=3]\n']+subs+['[node name="Mesa" type="StaticBody3D" groups=["mesas"]]\n']+nodos+[c.replace('name="','name="Forma').replace('parent="Solidos"','parent="."') for c in colis]))
subs=[]; vistos=set(); _tipos.clear()
oro=mat('oro',(1,.74,.15),.25,metallic=.75,emission_enabled='true',emission=col(1,.6,.08),emission_energy_multiplier=.55)
open('escenas/dorada.tscn','w',encoding='utf-8',newline='\n').write('\n'.join(['[gd_scene format=3]\n',ext('Script','scripts/dorada.gd','1'),sub('CylinderMesh','d',top_radius=.15,bottom_radius=.15,height=.014,radial_segments=40) and '']+subs+[node('Dorada','Area3D',collision_layer=4,collision_mask=0,monitoring='false',script=E('1')),node('Disco','Node3D','.'),node('Malla','MeshInstance3D','Disco',rotation=v(1.35,0,0),mesh=S('d'),material_override=oro),node('Luz','OmniLight3D','Disco',light_color=col(1,.75,.3),light_energy=.6,omni_range=1.5),node('Forma','CollisionShape3D','.',shape="SubResource(\"f\")")]).replace('[node name="Dorada"','[sub_resource type="SphereShape3D" id="f"]\nradius = 0.28\n\n[node name="Dorada"',1))
