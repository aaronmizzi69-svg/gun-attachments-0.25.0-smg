// Marks the triangles of a mesh that can be seen from outside: an orthographic depth buffer from N
// directions round a sphere; a triangle is seen if its centre or any corner (pulled 10% inwards) is
// within EPS of the nearest depth there in some direction.
// in: vis <in.bin> <out.bin> [res] [dirs] [eps]   in.bin: int32 nv, int32 nf, float32 v[nv*3], int32 f[nf*3]
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
static float minf(float a,float b){return a<b?a:b;} static float maxf(float a,float b){return a>b?a:b;}
int main(int argc,char**argv){
	FILE*fi=fopen(argv[1],"rb"); int nv,nf; fread(&nv,4,1,fi); fread(&nf,4,1,fi);
	float*v=malloc(sizeof(float)*nv*3); int*f=malloc(sizeof(int)*nf*3);
	fread(v,4,nv*3,fi); fread(f,4,nf*3,fi); fclose(fi);
	int R=argc>3?atoi(argv[3]):1400, ND=argc>4?atoi(argv[4]):64; float EPS=argc>5?atof(argv[5]):0.0003f;
	float lo[3]={1e9,1e9,1e9},hi[3]={-1e9,-1e9,-1e9};
	for(int i=0;i<nv;i++)for(int k=0;k<3;k++){lo[k]=minf(lo[k],v[i*3+k]);hi[k]=maxf(hi[k],v[i*3+k]);}
	float c[3],rad=0; for(int k=0;k<3;k++)c[k]=(lo[k]+hi[k])/2;
	for(int i=0;i<nv;i++){float d=0;for(int k=0;k<3;k++){float e=v[i*3+k]-c[k];d+=e*e;} rad=maxf(rad,sqrtf(d));}
	float*z=malloc(sizeof(float)*R*R); unsigned char*seen=calloc(nf,1);
	float*px=malloc(sizeof(float)*nv*3);
	for(int di=0;di<ND;di++){
		float t=(di+0.5f)/ND, incl=acosf(1-2*t), az=3.14159265f*(1+sqrtf(5.f))*di;
		float d[3]={sinf(incl)*cosf(az),cosf(incl),sinf(incl)*sinf(az)};
		float up[3]={0,1,0}; if(fabsf(d[1])>0.9f){up[0]=1;up[1]=0;}
		float r[3]={up[1]*d[2]-up[2]*d[1],up[2]*d[0]-up[0]*d[2],up[0]*d[1]-up[1]*d[0]};
		float rl=sqrtf(r[0]*r[0]+r[1]*r[1]+r[2]*r[2]); for(int k=0;k<3;k++)r[k]/=rl;
		float u[3]={d[1]*r[2]-d[2]*r[1],d[2]*r[0]-d[0]*r[2],d[0]*r[1]-d[1]*r[0]};
		float s=(R-4)/(2*rad);
		for(int i=0;i<nv;i++){float p[3]={v[i*3]-c[0],v[i*3+1]-c[1],v[i*3+2]-c[2]};
			px[i*3]=(p[0]*r[0]+p[1]*r[1]+p[2]*r[2])*s+R/2.f; px[i*3+1]=(p[0]*u[0]+p[1]*u[1]+p[2]*u[2])*s+R/2.f;
			px[i*3+2]=-(p[0]*d[0]+p[1]*d[1]+p[2]*d[2]);}      // smaller = nearer the viewer (viewer at +d)
		for(int i=0;i<R*R;i++)z[i]=1e9f;
		for(int t2=0;t2<nf;t2++){
			float*A=px+f[t2*3]*3,*B=px+f[t2*3+1]*3,*C=px+f[t2*3+2]*3;
			int x0=(int)floorf(minf(A[0],minf(B[0],C[0]))),x1=(int)ceilf(maxf(A[0],maxf(B[0],C[0])));
			int y0=(int)floorf(minf(A[1],minf(B[1],C[1]))),y1=(int)ceilf(maxf(A[1],maxf(B[1],C[1])));
			if(x0<0)x0=0;if(y0<0)y0=0;if(x1>R-1)x1=R-1;if(y1>R-1)y1=R-1;
			float den=(B[1]-C[1])*(A[0]-C[0])+(C[0]-B[0])*(A[1]-C[1]); if(fabsf(den)<1e-12f)continue;
			for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float X=x+0.5f,Y=y+0.5f;
				float w0=((B[1]-C[1])*(X-C[0])+(C[0]-B[0])*(Y-C[1]))/den, w1=((C[1]-A[1])*(X-C[0])+(A[0]-C[0])*(Y-C[1]))/den, w2=1-w0-w1;
				if(w0<0||w1<0||w2<0)continue; float zz=w0*A[2]+w1*B[2]+w2*C[2]; if(zz<z[y*R+x])z[y*R+x]=zz;}
		}
		float eps=EPS*s*0+EPS; // depth is in model units
		for(int t2=0;t2<nf;t2++){ if(seen[t2])continue;
			float*A=px+f[t2*3]*3,*B=px+f[t2*3+1]*3,*C=px+f[t2*3+2]*3;
			float cx=(A[0]+B[0]+C[0])/3,cy=(A[1]+B[1]+C[1])/3,cz=(A[2]+B[2]+C[2])/3;
			float pts[4][3]={{cx,cy,cz},{A[0]*.9f+cx*.1f,A[1]*.9f+cy*.1f,A[2]*.9f+cz*.1f},{B[0]*.9f+cx*.1f,B[1]*.9f+cy*.1f,B[2]*.9f+cz*.1f},{C[0]*.9f+cx*.1f,C[1]*.9f+cy*.1f,C[2]*.9f+cz*.1f}};
			for(int q=0;q<4;q++){int x=(int)pts[q][0],y=(int)pts[q][1]; if(x<0||y<0||x>=R||y>=R)continue;
				if(pts[q][2]<=z[y*R+x]+eps){seen[t2]=1;break;}}
		}
	}
	FILE*fo=fopen(argv[2],"wb"); fwrite(seen,1,nf,fo); fclose(fo);
	int n=0; for(int i=0;i<nf;i++)n+=seen[i]; fprintf(stderr,"seen %d of %d\n",n,nf); return 0;}
