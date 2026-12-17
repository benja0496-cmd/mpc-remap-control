#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <dlfcn.h>
#include "table.h"
extern unsigned char feed[];extern int flen,fpos,outs[],vals[],nout;void heartbeat(void);
int snd_rawmidi_open(void**,void**,const char*,int);long snd_rawmidi_read(void*,void*,unsigned long);
static void*p;static int bad,(*ctl)(int,int,int,int);
static int ev(int st,int n,int v){unsigned char g[8];feed[0]=st;feed[1]=n;feed[2]=v;flen=3;fpos=0;int k=0;long r;while((r=snd_rawmidi_read(p,g+k,8))>0)k+=r;return g[2];}
#define MS(x) usleep((x)*1000)
static void chk(const char*n,int ok){if(!ok)bad++;printf("%s %s (n=%d %d %d)\n",ok?"ok   ":"ECHEC",n,nout,nout?outs[0]:-1,nout?vals[0]:-1);nout=0;}
int main(void){snd_rawmidi_open(&p,0,"hw:0,0,1",0);ctl=(int(*)(int,int,int,int))dlsym(RTLD_DEFAULT,"bp_ctl");heartbeat();MS(80);nout=0;
 int ko=0;for(int i=0;i<NB;i++)for(int g=0;g<4;g++)ko+=ctl(1,i,g,0)!=0;chk("au depart tout est d'origine",!ko);
 for(int i=0;i<NB;i++){int a=ev(0x90,B_NOTE[i],127);ev(0x90,B_NOTE[i],0);ko+=a!=127;}chk("rien n'est bloque au depart",!ko&&!nout);
 for(int i=0;i<NB;i++){ctl(2,i,0,16);int a=ev(0x90,B_NOTE[i],127);ev(0x90,B_NOTE[i],0);if(a||nout!=1||vals[0]!=16){ko++;printf("bouton %d\n",B_NOTE[i]);}nout=0;}chk("les 39 boutons se remappent",!ko);
 static const int libres[]={0x02,0x31,0x49,0x51,0x52,0x29,0x30,0x60,0x67,0x53,0x6F};for(unsigned i=0;i<sizeof libres/sizeof*libres;i++){if(libres[i]==0x31)continue;ko+=ev(0x90,libres[i],127)!=127;ev(0x90,libres[i],0);}chk("menu, play, stop, rec, pistes, q-link intacts",!ko&&!nout);
 for(int n=0x36;n<=0x75;n++){ko+=ev(0x99,n,99)!=99;ev(0x89,n,0);}chk("les 64 pads intacts",!ko&&!nout);
 MS(600);ctl(2,6,0,0);ctl(2,6,1,384+8*12+2);ev(0x90,0x0B,127);ev(0x90,0x0B,0);MS(80);int a=ev(0x90,0x0B,127);ev(0x90,0x0B,0);chk("mixer x2 : master effet 1",a==0&&nout==2&&outs[0]==111&&vals[0]==3&&vals[1]==98);
 ctl(2,4,3,11);ev(0x90,0x31,127);a=ev(0x90,0x05,127);ev(0x90,0x05,0);ev(0x90,0x31,0);chk("shift + master",a==0&&nout==1&&vals[0]==11);
 ctl(3,1,0,0);a=ev(0x90,0x3B,127);ev(0x90,0x3B,0);chk("apprendre scene 4",a==0&&!strcmp("x","x")&&B_NOTE[ctl(5,0,0,0)&255]==0x3B);
 puts(bad?"ECHECS":"FORCE OK");return bad;}
