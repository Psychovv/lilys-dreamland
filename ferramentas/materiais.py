"""Superfícies dos personagens em nós do Blender: vinil rachado, feltro velho, metal, tecido...
exportar_personagens.py grava o resultado em texturas; previa.py mostra direto."""
import bpy
#            rugosidade, metal, sujeira, rachado, desgaste nas quinas, relevo fino, fibra
MAT=dict(
 plastico=(.43,0,.55,.85,.40,.30,0), feltro=(.80,0,.85,.70,.55,.35,.85), fosco=(.74,0,.25,0,.1,.2,.2), sobr=(.62,0,.2,.2,.15,.2,.5),
 palpebra=(.42,0,.05,.12,.04,.2,0),    brilho=(.17,0,.16,.12,.12,.05,0),   lente=(.07,0,.05,0,0,0,0),     metal=(.36,.75,.75,.15,.5,.25,0),
 preto=(.85,0,0,0,0,0,0),            dente=(.24,0,.35,.35,.1,.1,0),      lingua=(.30,0,.3,0,0,.35,0),   cetim=(.46,0,.35,0,.25,.1,.45),
 pano=(.72,0,.4,0,.3,.35,.35),       pelo=(.90,0,.35,0,.2,.2,1.))
def superficie(t,k,imgs=None):
    """monta os nós e devolve as saídas (cor, rugosidade, metal, altura). As coordenadas são em unidades de modelagem"""
    rug,met,suj,rach,desg,fino,fibra=MAT[k];N=t.nodes.new;L=t.links.new
    def liga(v,s): (L(v,s) if hasattr(v,'node') else setattr(s,'default_value',v))
    def mt(op,a,b=0.,c=None):
        n=N('ShaderNodeMath');n.operation=op;liga(a,n.inputs[0]);liga(b,n.inputs[1])
        if c is not None:liga(c,n.inputs[2])
        return n.outputs[0]
    def faixa(v,a,b,c=0.,d=1.):
        n=N('ShaderNodeMapRange');n.interpolation_type='SMOOTHSTEP';L(v,n.inputs[0])
        for i,q in enumerate((a,b,c,d)):n.inputs[i+1].default_value=q
        return n.outputs[0]
    def mist(f,a,b,modo='MIX'):
        n=N('ShaderNodeMix');n.data_type='RGBA';n.blend_type=modo;liga(f,n.inputs[0]);liga(a,n.inputs[6]);liga(b,n.inputs[7]);return n.outputs[2]
    g=N('ShaderNodeTexCoord').outputs['Object']
    def ruido(e,det=4,ru=.55,esc=(1,1,1),dist=0.,desl=0.):
        m=N('ShaderNodeMapping');m.inputs['Scale'].default_value=esc;m.inputs['Location'].default_value=(desl,)*3;L(g,m.inputs[0]);n=N('ShaderNodeTexNoise');n.inputs['Scale'].default_value=e;n.inputs['Detail'].default_value=det;n.inputs['Roughness'].default_value=ru;n.inputs['Distortion'].default_value=dist;L(m.outputs[0],n.inputs['Vector']);return n
    if imgs: # cor e curvatura já passadas para a textura
        a,b=N('ShaderNodeTexImage'),N('ShaderNodeTexImage');a.image,b.image=imgs['base'],imgs['curv'];C=a.outputs[0];s=N('ShaderNodeSeparateColor');L(b.outputs[0],s.inputs[0]);K=s.outputs[0]
    else:a=N('ShaderNodeAttribute');a.attribute_name='Col';C=a.outputs['Color'];K=a.outputs['Alpha']
    quina=faixa(K,.60,.80);fresta=faixa(K,.44,.22)
    grande=ruido(.020,6,.62).outputs[0];medio=ruido(.085,5,.6,desl=40).outputs[0];escorre=ruido(.075,4,.6,(1,1,.13),.4,80).outputs[0]
    mancha=mt('MAXIMUM',faixa(grande,.50,.72),mt('MULTIPLY',faixa(escorre,.56,.74),.7));cor=C
    alt=mt('MULTIPLY',ruido(.55,3,.5).outputs[0],fino*.55)
    alt=mt('ADD',alt,mt('MULTIPLY',medio,fino*1.6))
    escuro=lambda f:mist(1.,C,f,'MULTIPLY')
    cor=mist(mt('MULTIPLY',mancha,suj),cor,escuro((.47,.36,.30,1)))
    cor=mist(mt('MULTIPLY',faixa(ruido(.32,4,.7,desl=11).outputs[0],.60,.76),suj*.55*(1-fibra*.85)),cor,escuro((.42,.32,.27,1)))
    r=mt('ADD',rug,mt('MULTIPLY',mancha,.16*suj));r=mt('ADD',r,mt('MULTIPLY',mt('SUBTRACT',medio,.5),.35*(1-met*.4)*min(1,rug*2)))
    if rach: # duas redes de rachaduras finas, só em algumas regiões
        d=ruido(.06,3,.6,desl=7);v=N('ShaderNodeVectorMath');v.operation='SCALE';v.inputs['Scale'].default_value=16;L(d.outputs['Color'],v.inputs[0]);s=N('ShaderNodeVectorMath');L(g,s.inputs[0]);L(v.outputs[0],s.inputs[1]);tot=None
        for e,w,lo in((.036,.030,.50),(.10,.060,.55)):
            o=N('ShaderNodeTexVoronoi');o.feature='DISTANCE_TO_EDGE';o.inputs['Scale'].default_value=e;L(s.outputs[0],o.inputs['Vector']);x=mt('MULTIPLY',faixa(o.outputs['Distance'],w,0),faixa(ruido(.030,3,.6,desl=e*900).outputs[0],lo,lo+.10));tot=x if tot is None else mt('MAXIMUM',tot,x)
        cor=mist(mt('MULTIPLY',tot,rach*.42),cor,escuro((.24,.16,.14,1)));alt=mt('SUBTRACT',alt,mt('MULTIPLY',tot,rach*.8));r=mt('ADD',r,mt('MULTIPLY',tot,.2))
    if fibra:
        f=mt('ADD',ruido(1.1,2,.7,(1,1,.35),1.2).outputs[0],ruido(.8,2,.7,(.35,1,1),1.2,30).outputs[0]);alt=mt('ADD',alt,mt('MULTIPLY',f,fibra*.55));cor=mist(mt('MULTIPLY',faixa(f,1.05,.75),fibra*.45),cor,escuro((.52,.46,.42,1)))
    cor=mist(mt('MULTIPLY',fresta,.72 if k!='preto' else 0.),cor,escuro((.26,.19,.17,1)))
    claro=mist(.42,C,(.80,.72,.62,1)) if not met else mist(.5,C,(.55,.50,.46,1))
    cor=mist(mt('MULTIPLY',mt('MULTIPLY',quina,faixa(medio,.44,.60)),desg),cor,claro)
    if met: # ferrugem
        fe=mt('MULTIPLY',faixa(ruido(.06,6,.7,desl=60).outputs[0],.54,.68),.6);cor=mist(fe,cor,(.10,.040,.018,1));r=mt('ADD',r,mt('MULTIPLY',fe,.5));m=mt('SUBTRACT',met,mt('MULTIPLY',fe,.8))
    else:m=0.
    n=N('ShaderNodeClamp');L(r,n.inputs[0]);n.inputs[1].default_value=.05;return cor,n.outputs[0],m,alt
def material(k,modo,imgs=None):
    """modo: cor, orm (rugosidade e metal), nm (relevo) ou tudo (para olhar)"""
    m=bpy.data.materials.new(modo.ljust(4,'_')+k);m.use_nodes=True;t=m.node_tree;t.nodes.clear();N=t.nodes.new;L=t.links.new;o=N('ShaderNodeOutputMaterial');cor,r,me,alt=superficie(t,k,imgs)
    if modo in('cor','orm'):
        e=N('ShaderNodeEmission');L(e.outputs[0],o.inputs[0])
        if modo=='cor':L(cor,e.inputs[0])
        else:
            c=N('ShaderNodeCombineColor');c.inputs[0].default_value=1;L(r,c.inputs[1]);L(c.outputs[0],e.inputs[0])
            if hasattr(me,'node'):L(me,c.inputs[2])
            else:c.inputs[2].default_value=me
        return m
    b=N('ShaderNodeBsdfPrincipled');L(b.outputs[0],o.inputs[0]);bp=N('ShaderNodeBump');bp.inputs['Strength'].default_value=.75;bp.inputs['Distance'].default_value=.0028;L(alt,bp.inputs['Height']);L(bp.outputs[0],b.inputs['Normal'])
    if imgs:a=N('ShaderNodeTexImage');a.image=imgs['dir'];nm=N('ShaderNodeNormalMap');nm.space='OBJECT';L(a.outputs[0],nm.inputs['Color']);L(nm.outputs[0],bp.inputs['Normal'])
    if modo=='tudo':
        L(cor,b.inputs['Base Color']);L(r,b.inputs['Roughness'])
        if hasattr(me,'node'):L(me,b.inputs['Metallic'])
    return m
