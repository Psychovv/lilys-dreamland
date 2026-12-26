"""Remove o ruído do lightmap com o Open Image Denoise que já vem no pacote bpy."""
import ctypes as C,glob,os,sys,numpy as np
def denoise(img):
    import bpy
    d=next(p for p in (os.path.join(q,'bpy','lib') for q in sys.path) if os.path.exists(p+'/libOpenImageDenoise.so.2'))
    for p in sorted(glob.glob(d+'/libtbb.so*'))+sorted(glob.glob(d+'/libOpenImageDenoise_core.so*')):
        try:C.CDLL(p,mode=C.RTLD_GLOBAL)
        except OSError:pass
    o=C.CDLL(d+'/libOpenImageDenoise.so.2',mode=C.RTLD_GLOBAL);v=C.c_void_p
    for n,r,a in(('oidnNewDevice',v,[C.c_int]),('oidnCommitDevice',None,[v]),('oidnNewFilter',v,[v,C.c_char_p]),('oidnSetSharedFilterImage',None,[v,C.c_char_p,v,C.c_int]+[C.c_size_t]*5),('oidnSetFilterBool',None,[v,C.c_char_p,C.c_bool]),('oidnCommitFilter',None,[v]),('oidnExecuteFilter',None,[v]),('oidnGetDeviceError',C.c_int,[v,C.POINTER(C.c_char_p)])):
        f=getattr(o,n);f.restype=r;f.argtypes=a
    dev=o.oidnNewDevice(1);o.oidnCommitDevice(dev);h,w=img.shape[:2];a=np.ascontiguousarray(img,np.float32);b=np.zeros_like(a);err=C.c_char_p()
    for tipo in(b'RTLightmap',b'RT'):
        f=o.oidnNewFilter(dev,tipo)
        if not f:o.oidnGetDeviceError(dev,C.byref(err));continue
        o.oidnSetSharedFilterImage(f,b'color',a.ctypes.data,3,w,h,0,0,0);o.oidnSetSharedFilterImage(f,b'output',b.ctypes.data,3,w,h,0,0,0)
        if tipo==b'RT':o.oidnSetFilterBool(f,b'hdr',True)
        o.oidnCommitFilter(f);o.oidnExecuteFilter(f);e=o.oidnGetDeviceError(dev,C.byref(err))
        if e==0:return b
        print('OIDN',tipo,err.value)
    raise RuntimeError('OIDN falhou')
