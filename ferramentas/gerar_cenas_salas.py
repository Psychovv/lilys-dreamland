"""Gera jogo/salas/<sala>.tscn a partir de saida/salas.json (câmera, luzes e portas). Rode de novo só se mudar salas.py:
ele sobrescreve ajustes feitos nas cenas pelo editor.
uso: python gerar_cenas_salas.py [sala,sala]"""
import json,os,math,numpy as np
A=os.path.dirname(os.path.abspath(__file__));J=json.load(open(A+'/saida/salas.json'));D=A+'/../jogo/salas/'
g=lambda p:np.array([p[0],p[2],-p[1]],float)
def olhar(p,a,roll=0):
    z=g(p)-g(a);z/=np.linalg.norm(z);x=np.cross([0,1,0],z);x/=np.linalg.norm(x);y=np.cross(z,x);r=math.radians(roll);x,y=x*math.cos(r)+y*math.sin(r),-x*math.sin(r)+y*math.cos(r);return x,y,z
def tr(b,o):
    m=np.array(b).T;return 'Transform3D('+', '.join(f'{v:.5g}' for v in [*m[0],*m[1],*m[2],*o])+')'
I=np.eye(3);K=.05
import sys
# graus que o jogador vira a câmera para a esquerda e para a direita, sem mostrar o lado que não tem parede
VIRA={'palco':(14,14),'salao':(8,19),'sala_jogos':(32,8),'playground':(36,30),'estoque':(26,18),'oficina':(26,28),'festas':(16,22),'cozinha':(32,4),'corredor_e':(5,14),'corredor_d':(14,5),'corredor_f':(30,14),'duto':(8,8)}
ACAB={'corredor_e':(.012,.5,1.2,.8,2.5,1.0),'corredor_d':(.012,.5,1.2,.8,2.5,1.0),'salao':(.012,.45,1.2,.6,2.3,1.0),'escritorio':(.012,.5,0,0,2.45),'escritorio_tras':(.012,.5,0,0,2.45)} # relevo, brilho, reflexo, poças, exposição e contraste
MAU={'corredor_f':.9,'escritorio_tras':0} # lâmpada falhando. A de trás do escritório segue a da frente
for n,d in J.items():
    if len(sys.argv)>1 and n not in sys.argv[1].split(','):continue
    es=n=='escritorio';c=d['cam'];fv=2*math.degrees(math.atan(math.tan(math.radians(c['fov']/2))/c['asp']))
    ext=[('Script','res://salas/escritorio.gd' if es else 'res://salas/sala.gd','1'),('PackedScene',f'res://salas/modelos/{n}.glb','2'),('Texture2D',f'res://salas/modelos/{n}_luz.png','3')]
    if es:ext+=[('Texture2D',f'res://salas/modelos/{n}_luzE.png','4'),('Texture2D',f'res://salas/modelos/{n}_luzD.png','5')]
    tras=n=='escritorio_tras'
    if tras:ext+=[('Texture2D',f'res://salas/modelos/{n}_luzV.png','4'),('Shader','res://efeitos/vidro.gdshader','5'),('Texture2D','res://efeitos/trincas.png','6'),('Texture2D','res://efeitos/lascas.png','7'),('Texture2D','res://efeitos/sujeira.png','8')]
    t='[gd_scene format=3]\n\n'+''.join(f'[ext_resource type="{a}" path="{b}" id="{i}"]\n' for a,b,i in ext)
    if tras:t+='\n[sub_resource type="ShaderMaterial" id="vidro"]\nshader = ExtResource("5")\nshader_parameter/linhas = ExtResource("6")\nshader_parameter/lascas = ExtResource("7")\nshader_parameter/sujeira = ExtResource("8")\n\n[sub_resource type="QuadMesh" id="pano"]\nsize = Vector2(2.6, 1.6)\n'
    t+=f'\n[node name="{n.title().replace("_","")}" type="Node3D"]\nscript = ExtResource("1")\nluz_base = ExtResource("3")\n'+('vira = Vector2(%d, %d)\n'%VIRA[n] if n in VIRA else '')+(f'mau_contato = {MAU[n]:.1f}\n' if n in MAU else '')+(''.join(f'{k} = {v}\n' for k,v in zip(('relevo','brilho','reflexo','pocas','exposicao','contraste'),ACAB[n]) if v) if n in ACAB else '')+('luz_e = ExtResource("4")\n' if es or tras else '')+('luz_d = ExtResource("5")\n' if es else '')
    t+='\n[node name="Modelo" parent="." instance=ExtResource("2")]\n'
    t+=f'\n[node name="Camera" type="Camera3D" parent="."]\ntransform = {tr(olhar(c["pos"],c["alvo"],c["roll"]),g(c["pos"]))}\nfov = {fv:.1f}\nnear = 0.03\nfar = 60.0\n'
    t+='\n[node name="Luzes" type="Node3D" parent="."]\n'
    for i,l in enumerate(d['luzes']):
        cor='Color(%.3f, %.3f, %.3f, 1)'%tuple(l['c'])
        if l['tipo']=='SPOT':t+=f'\n[node name="Luz{i}" type="SpotLight3D" parent="Luzes"]\ntransform = {tr(olhar(l["p"],l["para"]),g(l["p"]))}\nlight_color = {cor}\nlight_energy = {l["e"]*K*(.11 if n=="palco" else .55):.3g}\nlight_specular = 0.6\nshadow_enabled = true\nspot_range = 9.0\nspot_angle = {l["ang"]/2+6:.0f}.0\n'
        else:t+=f'\n[node name="Luz{i}" type="OmniLight3D" parent="Luzes"]\ntransform = {tr(I,g(l["p"]))}\nlight_color = {cor}\nlight_energy = {l["e"]*K*(.5 if l["tipo"]=="AREA" else 1):.3g}\nlight_specular = 0.6\nomni_range = 9.0\n'
    if es:
        for q,p in d['portas'].items():
            cc=g([*p['c'],0]);nn=g([*p['n'],0]);t+=f'\n[node name="Porta{q}" type="Marker3D" parent="."]\ntransform = {tr(I,cc)}\n'
            t+=f'\n[node name="LuzCorredor{q}" type="OmniLight3D" parent="."]\ntransform = {tr(I,cc-nn*.42+np.array([0,1.72,0]))}\nvisible = false\nlight_color = Color(1, 0.886, 0.667, 1)\nlight_energy = 2.2\nomni_range = 6.0\n'
        t+=f'\n[node name="LuzGrade" type="SpotLight3D" parent="."]\ntransform = {tr(olhar([0,.9,2.0],[0,2.7,2.42]),g([0,.9,2.0]))}\nvisible = false\nlight_color = Color(1, 0.82, 0.63, 1)\nlight_energy = 1.6\nspot_range = 4.0\nspot_angle = 26.0\n'
    if tras:
        t+='\n[node name="Vidro" type="MeshInstance3D" parent="."]\ntransform = Transform3D(-1, 0, 0, 0, 1, 0, 0, 0, -1, 0, 1.55, 4.28)\nmaterial_override = SubResource("vidro")\ncast_shadow = 0\nmesh = SubResource("pano")\n'
        t+=f'\n[node name="LuzVidro" type="OmniLight3D" parent="."]\ntransform = {tr(I,g([.1,-6.05,1.5]))}\nvisible = false\nlight_color = Color(0.769, 0.839, 0.745, 1)\nlight_energy = 2.4\nlight_specular = 0.6\nshadow_enabled = true\nomni_range = 5.0\n'
    open(D+n+'.tscn','w').write(t);print(n)
