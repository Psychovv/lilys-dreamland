"""Fotos das câmeras, renderizadas no Cycles com os bonecos dentro, como no FNaF 1. O jogo mostra a foto no lugar do 3D.
1. godot --headless --path ../jogo --fixed-fps 60 --scene res://testes/foto.tscn -- poses <esta pasta>/saida/poses
2. python fotos.py palco [amostras] [pontos por grau] [quem,quem...]
Quem: combinações separadas por vírgula, com + no meio (vazio,lily,lola,lily+lola). Sem isso faz todas.
Saída: jogo/salas/fotos/<sala>_<quem>.webp. A foto cobre um pedaço da esfera em volta da câmera (LON e LAT), para poder virar."""
import bpy,sys,os,json,math,time,itertools
from mathutils import Matrix,Vector
import salas
AQUI=os.path.dirname(os.path.abspath(__file__));POSES=os.path.join(AQUI,'saida','poses','');OUT=os.path.join(AQUI,'..','jogo','salas','fotos','');MOD=os.path.join(AQUI,'..','jogo','personagens','modelos','')
SUJEIRA=os.path.join(AQUI,'..','jogo','efeitos','sujeira.png')
LON=50;LAT=(-70,20)   # graus: para cada lado, e para baixo e para cima. Iguais aos de jogo/efeitos/foto.gdshader
ORDEM=['lily','lola','kiki','cao','ed','coruja'];ARQ={'coruja':'coruja_a'}
C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))   # Godot (Y para cima) -> Blender (Z para cima)
# luz de cada sala: fator das luzes do cenário, brilho do mundo, exposição e luzes a mais (tipo, lugar, força, cor, tamanho, alvo, abertura)
LUZ={'palco':dict(cena=.09,mundo=.10,exposicao=1.0,mais=[
    # um refletor no alto para cada um, quase a prumo: a testa acende e o olho cai na sombra
    ('SPOT',(-1.95,.30,3.36),125,(255,214,170),.05,(-1.22,1.20,1.1),46),
    ('SPOT',(-.25,.35,3.36),125,(255,206,180),.05,(.28,1.42,1.1),46),
    # a cortina, de cima para baixo, atrás deles e por baixo da placa
    ('SPOT',(-1.3,1.95,2.7),75,(255,150,120),.12,(-1.0,2.75,1.3),100),
    ('SPOT',(1.4,1.95,2.7),75,(255,150,120),.12,(1.1,2.75,1.3),100),
    # e um fio de luz fria no salão, para a sala não sumir
    ('POINT',(-3.6,-.5,2.9),70,(150,170,255),.3,None,0),('POINT',(3.8,-.5,2.9),70,(150,170,255),.3,None,0)])}

mat0=salas.mat
def mat(c=(128,128,128),r=.6,m=0,g=.6,e=0,tex=None,alpha=False):
    """o do lightmap é todo fosco; aqui volta o reflexo, e a sujeira entra como no jogo"""
    x=mat0(c,r,m,g,e,tex,alpha)
    if x.get('foto'):return x
    x['foto']=1;t=x.node_tree;b=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED');b.inputs['Roughness'].default_value=max(.32,r);b.inputs['Metallic'].default_value=m*.6;b.inputs['Specular IOR Level'].default_value=.35
    if e:return x
    f=sujo(t,.55,'geo');mr=t.nodes.new('ShaderNodeMapRange');mr.interpolation_type='SMOOTHSTEP';mr.inputs[1].default_value=.25;mr.inputs[2].default_value=.75;mr.inputs[3].default_value=.42;mr.inputs[4].default_value=1.12;t.links.new(f,mr.inputs[0])
    if not tex:
        mx=t.nodes.new('ShaderNodeVectorMath');mx.operation='SCALE';mx.inputs[0].default_value=b.inputs['Base Color'].default_value[:3];t.links.new(mr.outputs[0],mx.inputs['Scale']);t.links.new(mx.outputs[0],b.inputs['Base Color'])
    mr2=t.nodes.new('ShaderNodeMapRange');mr2.inputs[1].default_value=.25;mr2.inputs[2].default_value=.75;mr2.inputs[3].default_value=min(1,b.inputs['Roughness'].default_value+.35);mr2.inputs[4].default_value=b.inputs['Roughness'].default_value
    t.links.new(f,mr2.inputs[0]);t.links.new(mr2.outputs[0],b.inputs['Roughness']);return x
salas.mat=mat
def sujo(t,esc,onde):
    if onde=='geo':p=t.nodes.new('ShaderNodeNewGeometry').outputs['Position']
    else:p=t.nodes.new('ShaderNodeTexCoord').outputs['Object']
    s=t.nodes.new('ShaderNodeVectorMath');s.operation='SCALE';s.inputs['Scale'].default_value=esc;t.links.new(p,s.inputs[0])
    i=t.nodes.new('ShaderNodeTexImage');i.image=bpy.data.images.load(SUJEIRA,check_existing=True);i.image.colorspace_settings.name='Non-Color';i.projection='BOX';i.projection_blend=.3;t.links.new(s.outputs[0],i.inputs[0]);return i.outputs[0]

def pele(m):
    """a sujeira do boneco.gdshader e menos brilho. A sombra das dobras o Cycles calcula sozinho"""
    t=m.node_tree;b=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED');k=b.inputs['Base Color'];o=k.links[0].from_socket
    mr=t.nodes.new('ShaderNodeMapRange');mr.interpolation_type='SMOOTHSTEP';mr.inputs[1].default_value=.25;mr.inputs[2].default_value=.75;mr.inputs[3].default_value=.42;mr.inputs[4].default_value=.80;t.links.new(sujo(t,1.7,'obj'),mr.inputs[0])
    s=t.nodes.new('ShaderNodeVectorMath');s.operation='SCALE';t.links.new(o,s.inputs[0]);t.links.new(mr.outputs[0],s.inputs['Scale']);t.links.new(s.outputs[0],k);b.inputs['Specular IOR Level'].default_value=.35
def olho(d,morto):
    """globo de vidro escuro: a íris mal aparece e o ponto de luz é o reflexo das lâmpadas"""
    m=bpy.data.materials.new('olho');m.use_nodes=True;t=m.node_tree;b=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED');N=t.nodes.new;L=t.links.new
    v=N('ShaderNodeVectorMath');v.operation='NORMALIZE';L(N('ShaderNodeTexCoord').outputs['Object'],v.inputs[0]);p=N('ShaderNodeVectorMath');p.operation='DOT_PRODUCT';p.inputs[1].default_value=(0,-1,0);L(v.outputs[0],p.inputs[0])
    a=N('ShaderNodeMath');a.operation='ARCCOSINE';L(p.outputs['Value'],a.inputs[0]);q=N('ShaderNodeMath');q.operation='DIVIDE';q.inputs[1].default_value=d['tamanho_iris']*1.6;L(a.outputs[0],q.inputs[0])
    r=N('ShaderNodeValToRGB');e=r.color_ramp.elements;ir=[.2,.17,.13] if morto else d['iris'];ve=d['olho_velho'];br=[.42-.1*ve,.39-.14*ve,.35-.2*ve]
    e[0].position=0;e[0].color=(0,0,0,1);e[1].position=1;e[1].color=(*[x*.4 for x in br],1)
    for ps,c in((.155,(0,0,0)),(.175,[x**2.2*.7 for x in ir]),(.36,[x**2.2*.3 for x in ir]),(.40,[x*.4 for x in br])):x=e.new(ps);x.color=(*c,1)
    L(q.outputs[0],r.inputs[0]);L(r.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=.07;b.inputs['Specular IOR Level'].default_value=.6;return m
def boneco(d):
    antes=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=MOD+ARQ.get(d['id'],d['id'])+'.glb');novos=[o for o in bpy.data.objects if o not in antes];feitos=set();fora=[];pecas=[]
    for o in novos:
        n=o.name.split('.')[0]
        if o.type!='MESH' or n not in d['pecas']:fora.append(o);continue
        p=d['pecas'][n];M=Matrix.Identity(4)
        for i,k in enumerate('xyzo'):
            for j in range(3):M[j][i]=p[k][j]
        o.parent=None;o.matrix_world=C@M@C.inverted();pecas.append(o)
        if o.data.shape_keys:
            for f,q in p['formas'].items():
                if f in o.data.shape_keys.key_blocks:
                    kb=o.data.shape_keys.key_blocks[f];kb.slider_min=-1;kb.value=q
        if n.startswith('m_olho'):o.data.materials.clear();o.data.materials.append(olho(d,d['olho_morto'] and n=='m_olhoD'))
        else:
            for m in o.data.materials:
                if m.name not in feitos:feitos.add(m.name);pele(m)
    falta=set(d['pecas'])-{o.name.split('.')[0] for o in pecas}
    if falta:print('AVISO sem peça no glb:',d['id'],falta)
    for o in fora:bpy.data.objects.remove(o)
    return pecas

def main():
    a=sys.argv[1:];sala=a[0];spp=int(a[1]) if len(a)>1 else 160;ppg=float(a[2]) if len(a)>2 else 16
    P=[json.load(open(POSES+f)) for f in sorted(os.listdir(POSES)) if f.endswith('.json')];P={d['id']:d for d in P if d['sala']==sala}
    ids=[i for i in ORDEM if i in P]
    quais=[[] if q=='vazio' else q.split('+') for q in a[3].split(',')] if len(a)>3 else [list(c) for k in range(len(ids)+1) for c in itertools.combinations(ids,k)]
    salas.reset();salas.ROOMS[sala]();S=salas.S;z=LUZ.get(sala,dict(cena=1,mundo=.25,exposicao=0,mais=[]));CAM=salas.CAM
    for o in S.objects:
        if o.type=='LIGHT':o.data.energy*=z['cena']
    for t,p,e,c,s,to,an in z['mais']:salas.light(t,p,e,c,s,to,an)
    S.world.node_tree.nodes['Background'].inputs[1].default_value=z['mundo'];B={i:boneco(P[i]) for i in {i for q in quais for i in q}}
    c=bpy.data.cameras.new('c');o=bpy.data.objects.new('c',c);S.collection.objects.link(o);S.camera=o;v=Vector(CAM['alvo'])-Vector(CAM['pos']);o.location=CAM['pos'];o.rotation_euler=(math.pi/2,0,math.atan2(-v.x,v.y))
    c.type='PANO';k=c if hasattr(c,'panorama_type') else c.cycles;k.panorama_type='EQUIRECTANGULAR';k.longitude_min=-math.radians(LON);k.longitude_max=math.radians(LON);k.latitude_min=math.radians(LAT[0]);k.latitude_max=math.radians(LAT[1]);c.clip_start=.03
    R=S.render;R.resolution_x=int(2*LON*ppg);R.resolution_y=int((LAT[1]-LAT[0])*ppg);R.resolution_percentage=100;R.image_settings.file_format='WEBP';R.image_settings.quality=95;R.image_settings.color_mode='RGB'
    y=S.cycles;y.samples=spp;y.use_adaptive_sampling=True;y.adaptive_threshold=.03;y.use_denoising=True;y.denoiser='OPENIMAGEDENOISE';y.max_bounces=6;y.glossy_bounces=3
    S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.view_settings.exposure=z['exposicao'];os.makedirs(OUT,exist_ok=True)
    for q in quais:
        t0=time.time()
        for i,L in B.items():
            for x in L:x.hide_render=i not in q
        R.filepath=OUT+sala+'_'+('_'.join(i for i in ORDEM if i in q) or 'vazio')+'.webp';bpy.ops.render.render(write_still=True);print('OK',R.filepath,round(time.time()-t0),'s',flush=True)
main()
