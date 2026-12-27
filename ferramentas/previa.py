"""Foto rápida da malha detalhada, sem gravar texturas. Serve para conferir a forma antes de exportar.
uso: python previa.py nome saida.png [rosto|corpo|costas|perfil]"""
import bpy,sys,math,numpy as np
from mathutils import Vector
from exportar_personagens import carregar,malha,PX
from materiais import MAT,material
w,saida,vista=sys.argv[1],sys.argv[2],(sys.argv[3] if len(sys.argv)>3 else 'rosto')
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=12;sc.cycles.use_denoising=True;L,P,_=carregar(w);mats={}
def por(o,j,k):o.scale=(PX,)*3;o.location=P[j]*PX;o.data.materials.append(k);sc.collection.objects.link(o)
def olho():
    m=bpy.data.materials.new('olho');m.use_nodes=True;m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.06;return m
for i,(j,mt,v,f,c) in enumerate(L):
    if mt=='olho':
        for r,cr,dy in((f,(.75,.7,.66,1),0),(f*.62,(*np.array(c)**2.2*1.4,1),f*.42),(f*.33,(.003,.003,.003,1),f*.72)):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=32,radius=r);o=bpy.context.object;sc.collection.objects.unlink(o) if o.name in sc.collection.objects else 0;bpy.ops.object.shade_smooth();k=olho();k.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=cr;por(o,j,k);o.location.y-=dy*PX
        continue
    if mt not in mats:mats[mt]=material(mt,'tudo')
    por(bpy.data.objects.new(str(i),malha(v,f,c)),j,mats[mt])
R=P['olhoE'];z=R.z*PX;alvo,dist,ang,larg,alt={'rosto':(z,1.9,0,900,900),'perfil':(z,1.9,-42,900,900),'corpo':(z*.62,6,-22,700,1300),'costas':(z*.62,6,157,700,1300)}[vista]
if w[:3]=='cor':dist*=1.7
a=math.radians(ang);c=bpy.data.objects.new('c',bpy.data.cameras.new('c'));sc.collection.objects.link(c);sc.camera=c;c.data.lens=62;c.location=(math.sin(a)*dist,-math.cos(a)*dist,alvo+.05*dist);c.rotation_euler=(Vector((0,0,alvo))-c.location).to_track_quat('-Z','Y').to_euler()
for p,e,cr in(((-1.6,-2.4,1.1),75,(1,.92,.82)),((2.2,-1.6,.3),30,(.65,.75,1)),((1.2,2.2,1.4),90,(1,.7,.5))):
    x,y=p[0]*math.cos(a)-p[1]*math.sin(a),p[0]*math.sin(a)+p[1]*math.cos(a);l=bpy.data.lights.new('l','AREA');l.energy=e;l.color=cr;l.size=1.;o=bpy.data.objects.new('l',l);sc.collection.objects.link(o);o.location=(x,y,alvo+p[2]);o.rotation_euler=(Vector((0,0,alvo))-o.location).to_track_quat('-Z','Y').to_euler()
sc.world=bpy.data.worlds.new('w');sc.world.use_nodes=True;sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.012,.012,.018,1);sc.view_settings.view_transform='AgX';sc.render.resolution_x,sc.render.resolution_y=larg,alt;sc.render.filepath=saida;bpy.ops.render.render(write_still=True)
