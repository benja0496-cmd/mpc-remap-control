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
static void chk(const char*n,int ok){if(!ok)bad++;printf("%s %s\n",ok?"ok   ":"ECHEC",n);nout=0;}
int main(void){snd_rawmidi_open(&p,0,"hw:0,0,1",0);ctl=(int(*)(int,int,int,int))dlsym(RTLD_DEFAULT,"bp_ctl");heartbeat();MS(80);nout=0;int ko=0;
 for(int i=0;i<NB;i++)for(int j=0;j<i;j++)ko+=B_NOTE[i]==B_NOTE[j];chk("aucun numero en double",!ko);
 for(int i=0;i<NB;i++)for(int g=0;g<4;g++)ko+=ctl(1,i,g,0)!=0;chk("au depart tout est d'origine",!ko);
 for(int i=0;i<NB;i++){ko+=ev(0x90,B_NOTE[i],127)!=127;ev(0x90,B_NOTE[i],0);}chk("rien n'est bloque au depart",!ko&&!nout);
 for(int i=0;i<NB;i++){ctl(2,i,0,16);int a=ev(0x90,B_NOTE[i],127);ev(0x90,B_NOTE[i],0);if(a||nout!=1||vals[0]!=16){ko++;printf("bouton %d\n",B_NOTE[i]);}nout=0;}chk("chaque bouton se remappe",!ko);
 static const int libres[]={0x31,0x30,0x49,0x50,0x51,0x52,0x53,0x7B,0x54,0x5C,0x6B,0x6E,0x73,0x0E,0x42,0x04,0x41,0x4C,0x23};
 for(unsigned i=0;i<sizeof libres/sizeof*libres;i++){ko+=ev(0x90,libres[i],127)!=127;ev(0x90,libres[i],0);}chk("menu, transport, q-link, touches F, clavier intacts",!ko&&!nout);
 for(int n=0x24;n<=0x54;n++){ko+=ev(0x99,n,99)!=99;ev(0x89,n,0);}chk("les pads intacts",!ko&&!nout);
 ctl(2,0,3,11);ev(0x90,0x31,127);int a=ev(0x90,0x34,127);ev(0x90,0x34,0);ev(0x90,0x31,0);chk("shift + main",a==0&&nout==1&&vals[0]==11);
 puts(bad?"ECHECS":"XL OK");return bad;}
