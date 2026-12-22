"""Nucleo volumetrico per effetti e nuvole: piccolo solutore di fluidi 3D + resa dall'alto.

Il codice C sta qui dentro e si compila da solo in una cartella temporanea (serve solo gcc).
Convenzioni: volumi [z][y][x], z verso la camera, y verso il basso dell'immagine, sole in alto a sinistra.
"""
import ctypes, hashlib, os, subprocess, tempfile
import numpy as np
os.environ.setdefault("OMP_WAIT_POLICY", "passive")

FILI = int(os.environ.get("FILI", "1"))

C = r"""
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <omp.h>
#define IX(x,y,z) ((size_t)(x)+(size_t)nx*((size_t)(y)+(size_t)ny*(size_t)(z)))
static inline float clampf(float v,float a,float b){return v<a?a:(v>b?b:v);}
static inline int clampi(int v,int a,int b){return v<a?a:(v>b?b:v);}

/* ---------- rumore ---------- */
static inline uint32_t hash3(int x,int y,int z,uint32_t s){
  uint32_t h=s*0x9E3779B1u; h^=(uint32_t)x*0x85EBCA77u; h=(h<<13)|(h>>19); h*=0xC2B2AE3Du;
  h^=(uint32_t)y*0x27D4EB2Fu; h=(h<<13)|(h>>19); h*=0x165667B1u;
  h^=(uint32_t)z*0x9E3779B1u; h=(h<<13)|(h>>19); h*=0x85EBCA77u; h^=h>>15; h*=0x2C1B3C6Du; h^=h>>12; return h;}
static inline int wrap(int a,int p){ if(p<=0) return a; a%=p; return a<0?a+p:a; }
static inline float gradd(uint32_t h,float x,float y,float z){
  static const float g[12][3]={{1,1,0},{-1,1,0},{1,-1,0},{-1,-1,0},{1,0,1},{-1,0,1},{1,0,-1},{-1,0,-1},{0,1,1},{0,-1,1},{0,1,-1},{0,-1,-1}};
  const float*q=g[h%12]; return q[0]*x+q[1]*y+q[2]*z;}
static inline float fade(float t){return t*t*t*(t*(t*6-15)+10);}
static float perlin(float x,float y,float z,int px,int py,int pz,uint32_t s){
  int X=(int)floorf(x),Y=(int)floorf(y),Z=(int)floorf(z); float fx=x-X,fy=y-Y,fz=z-Z;
  float u=fade(fx),v=fade(fy),w=fade(fz); float r[8];
  for(int i=0;i<8;i++){int a=i&1,b=(i>>1)&1,c=i>>2;
    r[i]=gradd(hash3(wrap(X+a,px),wrap(Y+b,py),wrap(Z+c,pz),s),fx-a,fy-b,fz-c);}
  float a0=r[0]+(r[1]-r[0])*u,a1=r[2]+(r[3]-r[2])*u,a2=r[4]+(r[5]-r[4])*u,a3=r[6]+(r[7]-r[6])*u;
  float b0=a0+(a1-a0)*v,b1=a2+(a3-a2)*v; return b0+(b1-b0)*w;}
/* restituisce F1 e F2 e identita' della cella */
static void worley(float x,float y,float z,int px,int py,int pz,uint32_t s,float*f1,float*f2,float*id){
  int X=(int)floorf(x),Y=(int)floorf(y),Z=(int)floorf(z); float d1=9,d2=9; uint32_t hb=0;
  for(int c=-1;c<=1;c++)for(int b=-1;b<=1;b++)for(int a=-1;a<=1;a++){
    uint32_t h=hash3(wrap(X+a,px),wrap(Y+b,py),wrap(Z+c,pz),s);
    float ox=X+a+(h&1023)/1023.f, oy=Y+b+((h>>10)&1023)/1023.f, oz=Z+c+((h>>20)&1023)/1023.f;
    float d=(ox-x)*(ox-x)+(oy-y)*(oy-y)+(oz-z)*(oz-z);
    if(d<d1){d2=d1;d1=d;hb=h;} else if(d<d2)d2=d;}
  *f1=sqrtf(d1);*f2=sqrtf(d2);*id=(hash3(hb,1,2,3)&65535)/65535.f;}
/* tipo: 0 perlin fbm, 1 worley invertito fbm (pannocchie), 2 |perlin| billow, 3 ridged */
void rumore(long n,const float*x,const float*y,const float*z,float freq,int per,int ott,float lac,float gain,int tipo,uint32_t seme,float*out){
  #pragma omp parallel for schedule(static)
  for(long i=0;i<n;i++){ float a=1,s=0,t=0,f=freq; int p=per;
    for(int o=0;o<ott;o++){ float v,f1,f2,id; float X=x[i]*f,Y=y[i]*f,Z=z[i]*f; uint32_t se=seme+o*131;
      if(tipo==1){worley(X,Y,Z,p,p,p,se,&f1,&f2,&id); v=1-clampf(f1,0,1);}
      else if(tipo==2){v=fabsf(perlin(X,Y,Z,p,p,p,se));}
      else if(tipo==3){v=1-2*fabsf(perlin(X,Y,Z,p,p,p,se));v*=fabsf(v);}
      else v=perlin(X,Y,Z,p,p,p,se);
      s+=a*v;t+=a;a*=gain;f*=lac;p=(int)lroundf(p*lac);}
    out[i]=s/t;}}
void celle(long n,const float*x,const float*y,const float*z,float freq,int per,uint32_t seme,float*f1,float*f2,float*id){
  #pragma omp parallel for schedule(static)
  for(long i=0;i<n;i++) worley(x[i]*freq,y[i]*freq,z[i]*freq,per,per,per,seme,f1+i,f2+i,id+i);}

/* ---------- fluido ---------- */
static inline float tri(const float*a,int nx,int ny,int nz,float x,float y,float z){
  x=clampf(x,0,nx-1.001f);y=clampf(y,0,ny-1.001f);z=clampf(z,0,nz-1.001f);
  int X=(int)x,Y=(int)y,Z=(int)z; float fx=x-X,fy=y-Y,fz=z-Z; size_t i=IX(X,Y,Z),dy=nx,dz=(size_t)nx*ny;
  float a00=a[i]+(a[i+1]-a[i])*fx, a10=a[i+dy]+(a[i+dy+1]-a[i+dy])*fx;
  float a01=a[i+dz]+(a[i+dz+1]-a[i+dz])*fx, a11=a[i+dz+dy]+(a[i+dz+dy+1]-a[i+dz+dy])*fx;
  float b0=a00+(a10-a00)*fy,b1=a01+(a11-a01)*fy; return b0+(b1-b0)*fz;}
static inline void trimm(const float*a,int nx,int ny,int nz,float x,float y,float z,float*lo,float*hi){
  x=clampf(x,0,nx-1.001f);y=clampf(y,0,ny-1.001f);z=clampf(z,0,nz-1.001f);
  size_t i=IX((int)x,(int)y,(int)z),dy=nx,dz=(size_t)nx*ny; size_t k[8]={i,i+1,i+dy,i+dy+1,i+dz,i+dz+1,i+dz+dy,i+dz+dy+1};
  float l=a[k[0]],h=l; for(int j=1;j<8;j++){float v=a[k[j]]; if(v<l)l=v; if(v>h)h=v;} *lo=l;*hi=h;}
/* avvezione MacCormack con limitatore; t1,t2 appoggi */
void avvetta(int nx,int ny,int nz,const float*src,float*dst,float*t1,const float*u,const float*v,const float*w,float dt,int mc){
  #pragma omp parallel for schedule(static)
  for(int z=0;z<nz;z++)for(int y=0;y<ny;y++)for(int x=0;x<nx;x++){size_t i=IX(x,y,z);
    t1[i]=tri(src,nx,ny,nz,x-dt*u[i],y-dt*v[i],z-dt*w[i]);}
  if(!mc){memcpy(dst,t1,sizeof(float)*(size_t)nx*ny*nz);return;}
  #pragma omp parallel for schedule(static)
  for(int z=0;z<nz;z++)for(int y=0;y<ny;y++)for(int x=0;x<nx;x++){size_t i=IX(x,y,z);
    float bx=x-dt*u[i],by=y-dt*v[i],bz=z-dt*w[i];
    float back=tri(t1,nx,ny,nz,x+dt*u[i],y+dt*v[i],z+dt*w[i]);
    float r=t1[i]+0.5f*(src[i]-back),lo,hi; trimm(src,nx,ny,nz,bx,by,bz,&lo,&hi); dst[i]=clampf(r,lo,hi);}}
void vorticita(int nx,int ny,int nz,float*u,float*v,float*w,float*cx,float*cy,float*cz,float*cm,float eps,float dt){
  size_t dy=nx,dz=(size_t)nx*ny;
  #pragma omp parallel for schedule(static)
  for(int z=0;z<nz;z++)for(int y=0;y<ny;y++)for(int x=0;x<nx;x++){size_t i=IX(x,y,z);
    if(x<1||y<1||z<1||x>nx-2||y>ny-2||z>nz-2){cx[i]=cy[i]=cz[i]=cm[i]=0;continue;}
    cx[i]=.5f*((w[i+dy]-w[i-dy])-(v[i+dz]-v[i-dz])); cy[i]=.5f*((u[i+dz]-u[i-dz])-(w[i+1]-w[i-1]));
    cz[i]=.5f*((v[i+1]-v[i-1])-(u[i+dy]-u[i-dy])); cm[i]=sqrtf(cx[i]*cx[i]+cy[i]*cy[i]+cz[i]*cz[i]+1e-14f);}
  #pragma omp parallel for schedule(static)
  for(int z=2;z<nz-2;z++)for(int y=2;y<ny-2;y++)for(int x=2;x<nx-2;x++){size_t i=IX(x,y,z);
    float gx=cm[i+1]-cm[i-1],gy=cm[i+dy]-cm[i-dy],gz=cm[i+dz]-cm[i-dz]; float l=sqrtf(gx*gx+gy*gy+gz*gz+1e-12f); gx/=l;gy/=l;gz/=l;
    u[i]+=dt*eps*(gy*cz[i]-gz*cy[i]); v[i]+=dt*eps*(gz*cx[i]-gx*cz[i]); w[i]+=dt*eps*(gx*cy[i]-gy*cx[i]);}}
/* proietta a divergenza S (sorgente di espansione) con SOR rosso-nero, bordo aperto p=0 */
void proietta(int nx,int ny,int nz,float*u,float*v,float*w,const float*S,float*p,float*b,int iter,float om){
  size_t dy=nx,dz=(size_t)nx*ny;
  #pragma omp parallel for schedule(static)
  for(int z=0;z<nz;z++)for(int y=0;y<ny;y++)for(int x=0;x<nx;x++){size_t i=IX(x,y,z);
    if(x<1||y<1||z<1||x>nx-2||y>ny-2||z>nz-2){b[i]=0;p[i]=0;continue;}
    b[i]=.5f*(u[i+1]-u[i-1]+v[i+dy]-v[i-dy]+w[i+dz]-w[i-dz])-(S?S[i]:0);}
  for(int k=0;k<iter;k++)for(int c=0;c<2;c++){
    #pragma omp parallel for schedule(static)
    for(int z=1;z<nz-1;z++)for(int y=1;y<ny-1;y++)for(int x=1+((y+z+c)&1);x<nx-1;x+=2){size_t i=IX(x,y,z);
      float r=(p[i-1]+p[i+1]+p[i-dy]+p[i+dy]+p[i-dz]+p[i+dz]-b[i])*(1.f/6); p[i]+=om*(r-p[i]);}}
  #pragma omp parallel for schedule(static)
  for(int z=1;z<nz-1;z++)for(int y=1;y<ny-1;y++)for(int x=1;x<nx-1;x++){size_t i=IX(x,y,z);
    u[i]-=.5f*(p[i+1]-p[i-1]);v[i]-=.5f*(p[i+dy]-p[i-dy]);w[i]-=.5f*(p[i+dz]-p[i-dz]);}}

/* ---------- luce ---------- */
/* trasmittanza lungo una direzione verso la luce (lx,ly,lz>0) spazzando gli strati dall'alto */
void spazza(int nx,int ny,int nz,const float*d,float sig,float lx,float ly,float lz,float*T){
  float ox=lx/lz,oy=ly/lz,ds=sqrtf(ox*ox+oy*oy+1)*sig;
  #pragma omp parallel for schedule(static)
  for(int i=0;i<nx*ny;i++)T[(size_t)(nz-1)*nx*ny+i]=1;
  for(int z=nz-2;z>=0;z--){ const float*Tu=T+(size_t)(z+1)*nx*ny,*du=d+(size_t)(z+1)*nx*ny; float*To=T+(size_t)z*nx*ny; const float*dq=d+(size_t)z*nx*ny;
    for(int y=0;y<ny;y++)for(int x=0;x<nx;x++){ float X=x+ox,Y=y+oy; float t=1,dd=0;
      if(X>=0&&Y>=0&&X<nx-1&&Y<ny-1){int a=(int)X,b=(int)Y;float fx=X-a,fy=Y-b;int i=a+nx*b;
        #define BI(A) ((A[i]*(1-fx)+A[i+1]*fx)*(1-fy)+(A[i+nx]*(1-fx)+A[i+nx+1]*fx)*fy)
        t=BI(Tu);dd=BI(du);}
      To[x+nx*y]=t*expf(-ds*.5f*(dd+dq[x+nx*y]));}}}
/* resa ortografica dall'alto. dens: assorbimento; em: rgb emissione per unita' di densita' (puo' essere NULL);
   L: rgb luce diffusa gia' calcolata * albedo; out premoltiplicato lineare */
void rendi(int nx,int ny,int nz,const float*dens,const float*Lr,const float*Lg,const float*Lb,const float*Er,const float*Eg,const float*Eb,
           float sig,float x0,float y0,float x1,float y1,int W,int H,int sub,float*out){
  #pragma omp parallel for schedule(dynamic,4)
  for(int py=0;py<H;py++)for(int px=0;px<W;px++){ float X=x0+(px+.5f)/W*(x1-x0)-.5f,Y=y0+(py+.5f)/H*(y1-y0)-.5f;
    float*o=out+4*((size_t)py*W+px); float r=0,g=0,b=0,T=1;
    if(X>=0&&Y>=0&&X<nx-1.001f&&Y<ny-1.001f){int a=(int)X,c=(int)Y;float fx=X-a,fy=Y-c; float w00=(1-fx)*(1-fy),w10=fx*(1-fy),w01=(1-fx)*fy,w11=fx*fy;
      size_t base=a+(size_t)nx*c,dz=(size_t)nx*ny; float st=1.f/sub;
      #define S2(A,q) (A[q]*w00+A[q+1]*w10+A[q+nx]*w01+A[q+nx+1]*w11)
      for(int z=nz-2;z>=0&&T>.003f;z--){ size_t q=base+dz*z; float d0=S2(dens,q),d1=S2(dens,(q+dz)); if(d0<=0&&d1<=0&&!Er)continue;
        float l0r=S2(Lr,q),l1r=S2(Lr,(q+dz)),l0g=S2(Lg,q),l1g=S2(Lg,(q+dz)),l0b=S2(Lb,q),l1b=S2(Lb,(q+dz));
        float e0r=0,e1r=0,e0g=0,e1g=0,e0b=0,e1b=0; if(Er){e0r=S2(Er,q);e1r=S2(Er,(q+dz));e0g=S2(Eg,q);e1g=S2(Eg,(q+dz));e0b=S2(Eb,q);e1b=S2(Eb,(q+dz));}
        for(int s=0;s<sub;s++){float f=1-(s+.5f)*st; float d=d0+(d1-d0)*f; float a1=1-expf(-d*sig*st);
          r+=T*(a1*(l0r+(l1r-l0r)*f)+st*(e0r+(e1r-e0r)*f)); g+=T*(a1*(l0g+(l1g-l0g)*f)+st*(e0g+(e1g-e0g)*f)); b+=T*(a1*(l0b+(l1b-l0b)*f)+st*(e0b+(e1b-e0b)*f)); T*=1-a1;}}}
    o[0]=r;o[1]=g;o[2]=b;o[3]=1-T;}}
/* deposita particelle sferiche morbide in un volume */
void deposita(int nx,int ny,int nz,float*d,long n,const float*x,const float*y,const float*z,const float*r,const float*m){
  for(long i=0;i<n;i++){ float R=r[i]; int a0=clampi((int)floorf(x[i]-R),0,nx-1),a1=clampi((int)ceilf(x[i]+R),0,nx-1),b0=clampi((int)floorf(y[i]-R),0,ny-1),b1=clampi((int)ceilf(y[i]+R),0,ny-1),c0=clampi((int)floorf(z[i]-R),0,nz-1),c1=clampi((int)ceilf(z[i]+R),0,nz-1);
    for(int c=c0;c<=c1;c++)for(int b=b0;b<=b1;b++)for(int a=a0;a<=a1;a++){float q=((a-x[i])*(a-x[i])+(b-y[i])*(b-y[i])+(c-z[i])*(c-z[i]))/(R*R); if(q<1){q=1-q;d[IX(a,b,c)]+=m[i]*q*q;}}}}
/* sfocatura gaussiana separabile, bordo ripetuto */
void sfuma(int nx,int ny,int nz,const float*src,float*dst,float sig,float tr){
  int R=(int)ceilf(sig*tr); float*k=(float*)malloc(sizeof(float)*(R+1)); float s=0; for(int i=0;i<=R;i++){k[i]=expf(-.5f*i*i/(sig*sig)); s+=i?2*k[i]:k[i];} for(int i=0;i<=R;i++)k[i]/=s;
  size_t pl=(size_t)nx*ny; float*tmp=(float*)malloc(sizeof(float)*pl*nz);
  #pragma omp parallel
  { float*buf=(float*)malloc(sizeof(float)*(nx+2*R));
    #pragma omp for schedule(static)
    for(int z=0;z<nz;z++){ for(int y=0;y<ny;y++){const float*a=src+pl*z+(size_t)nx*y; float*o=tmp+pl*z+(size_t)nx*y; memcpy(buf+R,a,sizeof(float)*nx); for(int i=0;i<R;i++){buf[i]=a[0];buf[nx+R+i]=a[nx-1];}
        const float*b=buf+R; for(int x=0;x<nx;x++)o[x]=k[0]*b[x]; for(int i=1;i<=R;i++){float q=k[i]; for(int x=0;x<nx;x++)o[x]+=q*(b[x-i]+b[x+i]);}}
      float*d=dst+pl*z,*t=tmp+pl*z; for(int y=0;y<ny;y++){float*o=d+(size_t)nx*y; const float*c=t+(size_t)nx*y; for(int x=0;x<nx;x++)o[x]=k[0]*c[x];
        for(int i=1;i<=R;i++){const float*a=t+(size_t)nx*clampi(y-i,0,ny-1),*b=t+(size_t)nx*clampi(y+i,0,ny-1); float q=k[i]; for(int x=0;x<nx;x++)o[x]+=q*(a[x]+b[x]);}}}
    #pragma omp for schedule(static)
    for(int z=0;z<nz;z++){float*o=tmp+pl*z; const float*c=dst+pl*z; for(size_t j=0;j<pl;j++)o[j]=k[0]*c[j];
      for(int i=1;i<=R;i++){const float*a=dst+pl*clampi(z-i,0,nz-1),*b=dst+pl*clampi(z+i,0,nz-1); float q=k[i]; for(size_t j=0;j<pl;j++)o[j]+=q*(a[j]+b[j]);}}
    free(buf);}
  memcpy(dst,tmp,sizeof(float)*pl*nz); free(tmp); free(k);}
void fili(int n){omp_set_num_threads(n);}
"""

def _carica():
    h = hashlib.md5(C.encode()).hexdigest()[:10]
    d = os.path.join(tempfile.gettempdir(), "aurora_volumi")
    os.makedirs(d, exist_ok=True)
    so = os.path.join(d, f"vol_{h}.so")
    if not os.path.exists(so):
        src = os.path.join(d, f"vol_{h}.c")
        open(src, "w").write(C)
        subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", "-shared", "-fPIC", src, "-o", so + ".tmp", "-lm"])
        os.replace(so + ".tmp", so)
    l = ctypes.CDLL(so)
    l.fili(FILI)
    return l

lib = _carica()
_f = ctypes.c_float
def P(a):
    return None if a is None else a.ctypes.data_as(ctypes.c_void_p)
def F(a):
    return np.ascontiguousarray(a, dtype=np.float32)

SOLE = np.array([-0.4545, -0.4545, 0.766], np.float32)  # verso il sole, y immagine in giu'

def rumore(x, y, z, freq, ott=4, tipo=0, seme=1, per=0, lac=2.0, gain=0.5):
    """tipo: 0 perlin, 1 worley 'pannocchia' (1-F1), 2 billow, 3 creste. per>0 = piastrellabile ogni `per` celle."""
    x, y, z = np.broadcast_arrays(x, y, z)
    x, y, z = F(x), F(y), F(z)
    o = np.empty(x.shape, np.float32)
    lib.rumore(ctypes.c_long(x.size), P(x), P(y), P(z), _f(freq), int(per), int(ott), _f(lac), _f(gain), int(tipo), ctypes.c_uint32(seme), P(o))
    return o

def celle(x, y, z, freq, seme=1, per=0):
    x, y, z = np.broadcast_arrays(x, y, z)
    x, y, z = F(x), F(y), F(z)
    a, b, c = (np.empty(x.shape, np.float32) for _ in range(3))
    lib.celle(ctypes.c_long(x.size), P(x), P(y), P(z), _f(freq), int(per), ctypes.c_uint32(seme), P(a), P(b), P(c))
    return a, b, c

def sfuma(a, sigma, truncate=3.0):
    """gaussiana 3D veloce su float32"""
    a = F(a); o = np.empty_like(a); nz, ny, nx = a.shape
    lib.sfuma(nx, ny, nz, P(a), P(o), _f(sigma), _f(truncate)); return o

def spazza(d, sig, L):
    nz, ny, nx = d.shape
    T = np.empty_like(d)
    lib.spazza(nx, ny, nz, P(d), _f(sig), _f(L[0]), _f(L[1]), _f(L[2]), P(T))
    return T

def cielo(d, sig, ampiezza=1.0):
    """occlusione del cielo: media di piu' direzioni"""
    T = spazza(d, sig, (0, 0, 1)) * 1.0
    dirs = [(np.cos(a) * ampiezza, np.sin(a) * ampiezza, 0.8) for a in np.arange(6) * np.pi / 3 + .3]
    for q in dirs:
        T += spazza(d, sig, q) * .75
    return T / (1 + .75 * 6)

def rendi(dens, L, E, sig, W, H, riq=None, sub=2):
    nz, ny, nx = dens.shape
    x0, y0, x1, y1 = riq or (0, 0, nx, ny)
    out = np.empty((H, W, 4), np.float32)
    e = E or (None, None, None)
    lib.rendi(nx, ny, nz, P(dens), P(L[0]), P(L[1]), P(L[2]), P(e[0]), P(e[1]), P(e[2]), _f(sig), _f(x0), _f(y0), _f(x1), _f(y1), W, H, sub, P(out))
    return out

def deposita(d, x, y, z, r, m):
    nz, ny, nx = d.shape
    x, y, z, r, m = (F(q) for q in np.broadcast_arrays(x, y, z, r, m))
    lib.deposita(nx, ny, nz, P(d), ctypes.c_long(x.size), P(x), P(y), P(z), P(r), P(m))

class Fluido:
    """Griglia collocata, avvezione MacCormack, confinamento di vorticita', espansione tramite divergenza."""
    def __init__(s, nx, ny, nz):
        s.n = (nx, ny, nz)
        z = lambda: np.zeros((nz, ny, nx), np.float32)
        s.u, s.v, s.w, s.d, s.t, s.f = (z() for _ in range(6))
        s.p = z(); s._a = z(); s._b = z(); s._c = [z() for _ in range(4)]
    def _adv(s, q, dt, mc=1):
        lib.avvetta(*s.n, P(q), P(s._a), P(s._b), P(s.u), P(s.v), P(s.w), _f(dt), mc)
        r = s._a.copy()
        return r
    def passo(s, dt, S=None, eps=0.0, iter=30, attrito=0.0, forza=None):
        if forza is not None:
            for q, f in zip((s.u, s.v, s.w), forza):
                if f is not None: q += dt * f
        if eps > 0:
            lib.vorticita(*s.n, P(s.u), P(s.v), P(s.w), *[P(c) for c in s._c], _f(eps), _f(dt))
        if S is not None: S = F(S)
        lib.proietta(*s.n, P(s.u), P(s.v), P(s.w), P(S), P(s.p), P(s._b), iter, _f(1.75))
        d, t, f = s._adv(s.d, dt), s._adv(s.t, dt), s._adv(s.f, dt)
        u, v, w = s._adv(s.u, dt), s._adv(s.v, dt), s._adv(s.w, dt)
        k = float(np.exp(-attrito * dt))
        s.d, s.t, s.f = d, t, f
        s.u, s.v, s.w = u * k, v * k, w * k
