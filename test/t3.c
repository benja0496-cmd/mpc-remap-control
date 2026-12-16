#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <stdlib.h>
#include <pthread.h>
#include <dlfcn.h>
extern unsigned char feed[];extern int flen,fpos,chunk,outs[],vals[],nout;void heartbeat(void);
int snd_rawmidi_open(void**,void**,const char*,int);long snd_rawmidi_read(void*,void*,unsigned long);
static void*p;static int bad;static int(*ctl)(int,int,int,int);
static int send(const char*b,int n,unsigned char*g){memcpy(feed,b,n);flen=n;fpos=0;int k=0;long r;while((r=snd_rawmidi_read(p,g+k,64))>0)k+=r;return k;}
static int key(int n,int v){unsigned char g[8];char b[3]={(char)0x90,(char)n,(char)v};send(b,3,g);return g[2];}
#define MS(x) usleep((x)*1000)
static void chk(const char*nm,int ok){if(!ok)bad++;printf("%s %s (n=%d %d %d)\n",ok?"ok   ":"ECHEC",nm,nout,nout>0?vals[0]:-1,nout>1?vals[1]:-1);nout=0;}
int main(int c,char**v){snd_rawmidi_open(&p,0,"hw:0,0,1",0);ctl=(int(*)(int,int,int,int))dlsym(RTLD_DEFAULT,"bp_ctl");
 if(c>3){ chk("macros a 8 etapes",ctl(10,0,0,0)==457&&ctl(10,0,3,0)==28&&ctl(10,0,1,0)==0&&ctl(10,1,0,0)==3&&ctl(10,1,1,0)==5&&ctl(10,1,2,0)==43&&ctl(10,1,3,0)==0&&ctl(10,2,0,0)==2&&ctl(10,2,3,0)==5&&ctl(1,0,0,0)==98);return bad;}
 if(c>2){ /* fichier v3 */ chk("migration v3",ctl(1,34,0,0)==54&&ctl(1,33,0,0)==55&&ctl(1,0,0,0)==81&&ctl(1,6,1,0)==0&&ctl(13,0,0,0)==0);return bad;}
 if(c>1){ /* relecture des reglages */ chk("relu",ctl(1,0,0,0)==81&&ctl(1,6,1,0)==1&&ctl(1,10,0,0)==50&&ctl(8,0,0,0)==2&&ctl(13,0,0,0)==0&&ctl(10,1,0,0)==69&&ctl(10,1,2,0)==43&&ctl(10,1,3,0)==162&&ctl(10,0,0,0)==0&&ctl(1,7,0,0)==98&&ctl(1,8,0,0)==162);return bad;}
 int a;
 chk("version",ctl(0,0,0,0)==6); chk("etat sans script",ctl(8,0,0,0)==2);
 a=key(0x45,127);key(0x45,0);chk("sans script natif",a==127&&!nout); a=key(0x46,127);key(0x46,0);chk("locate bloque",a==0&&!nout);
 heartbeat();MS(60);chk("etat actif",ctl(8,0,0,0)==1);
 a=key(0x45,127);chk("fleche",a==0&&nout==1&&vals[0]==3);key(0x45,0);
 a=key(0x46,127);MS(40);key(0x46,0);MS(100);int e=nout;MS(350);chk("locate simple",a==0&&e==0&&nout==1&&vals[0]==11);
 key(0x46,127);MS(40);key(0x46,0);MS(80);key(0x46,127);MS(700);key(0x46,0);MS(400);chk("locate double",nout==1&&vals[0]==21);
 key(0x46,127);MS(600);e=nout;key(0x46,0);MS(400);chk("locate long",e==1&&nout==1&&vals[0]==20);
 key(0x31,127);a=key(0x46,127);key(0x46,0);key(0x31,0);MS(400);chk("locate shift",a==0&&nout==1&&vals[0]==16);
 key(0x70,127);e=nout;key(0x70,0);MS(80);key(0x70,127);key(0x70,0);MS(500);chk("arrange simple+double",e==1&&nout==2&&vals[0]==16&&vals[1]==15);
 heartbeat();MS(30);
 a=key(0x21,127);key(0x21,0);MS(80);e=key(0x21,127);key(0x21,0);MS(500);chk("mixer",a==127&&e==0&&nout==1&&vals[0]==18);
 a=key(0x21,127);key(0x21,0);MS(450);e=key(0x21,127);key(0x21,0);MS(400);chk("mixer lent",a==127&&e==127&&!nout);
 key(0x31,127);a=key(0x70,127);key(0x70,0);key(0x31,0);chk("shift arrange natif",a==127&&!nout);
 a=key(0x52,127);key(0x52,0);chk("play intact",a==127&&!nout);
 ctl(3,1,0,0);a=key(0x43,127);key(0x43,0);e=ctl(5,0,0,0);chk("apprendre undo",a==0&&!nout&&(e>>8)==1&&(e&255)==19);
 a=key(0x52,127);chk("apprendre : play intact",a==127&&(ctl(5,0,0,0)>>8)==1);
 a=key(0x20,127);key(0x20,0);chk("apprendre rec to arrange",a==0&&(ctl(5,0,0,0)&255)==35);
 ctl(3,0,0,0);a=key(0x20,127);key(0x20,0);chk("rec to arrange natif",a==127&&!nout);ctl(2,35,0,16);a=key(0x20,127);key(0x20,0);chk("rec to arrange remappe",a==0&&nout==1&&vals[0]==16);ctl(2,35,0,0);
 a=key(0x43,127);key(0x43,0);chk("undo natif",a==127&&!nout);
 a=key(0x6c,127);key(0x6c,0);chk("step next auto",a==0&&nout==1&&vals[0]==54);a=key(0x6d,127);key(0x6d,0);chk("step prev auto",a==0&&nout==1&&vals[0]==55);
 chk("refus",ctl(2,0,0,200)==-1&&ctl(2,99,0,2)==-1&&ctl(2,0,0,57)==-1);
 ctl(2,10,2,12);a=key(0x2b,127);MS(600);key(0x2b,0);chk("origine + long",a==127&&nout==1&&vals[0]==12);
 ctl(2,10,2,0);ctl(2,10,0,50);ctl(2,6,1,1);a=key(0x2b,127);key(0x2b,0);chk("change en direct",a==0&&nout==1&&vals[0]==50);
 ctl(9,0,0,0);a=key(0x45,127);key(0x45,0);chk("desactive",a==127&&!nout&&ctl(8,0,0,0)==3);ctl(9,1,0,0);
 ctl(2,0,0,81);MS(700);
 heartbeat();MS(60);
 #define SEQ(i,c,v) (outs[i]==c&&vals[i]==v)
 ctl(2,8,0,162);nout=0;a=key(0x79,127);key(0x79,0);chk("piste 5 > effet 1",a==0&&nout==2&&SEQ(0,111,1)&&SEQ(1,110,34));
 chk("etapes refusees",ctl(11,0,0,97)==-1&&ctl(11,0,0,9999)==-1&&ctl(11,8,0,2)==-1&&ctl(11,0,4,2)==-1&&ctl(11,0,0,1)==0&&ctl(10,0,0,0)==0);
 ctl(2,7,0,97);a=key(0x34,127);key(0x34,0);MS(80);chk("macro vide",a==0&&!nout);
 ctl(11,1,0,69);ctl(11,1,2,43);ctl(11,1,3,162);ctl(2,7,0,98);MS(400);a=key(0x34,127);key(0x34,0);MS(120);
 chk("macro 3 etapes",a==0&&SEQ(0,112,3)&&SEQ(1,110,69)&&SEQ(2,110,43)&&SEQ(3,111,1)&&SEQ(4,110,34)&&nout==5);
 ctl(11,2,0,3);ctl(11,2,1,3);ctl(11,2,2,3);ctl(11,2,3,3);ctl(2,9,0,99);MS(400);key(0x0c,127);key(0x0c,0);MS(30);key(0x45,127);key(0x45,0);e=nout;MS(150);
 chk("appui pendant la macro",e<8&&nout==e&&SEQ(0,112,4)&&SEQ(nout-2,112,0)&&SEQ(nout-1,110,3));
 ctl(12,2,0,0);chk("macro videe",ctl(10,2,0,0)==0&&ctl(10,2,3,0)==0);ctl(7,0,0,0);chk("tout remettre garde les macros",ctl(10,1,0,0)==69&&ctl(1,7,0,0)==0);
 { extern int battement; heartbeat();MS(60);nout=0;
   chk("langue de depart : anglais",ctl(13,0,0,0)==1); ctl(14,0,0,0); chk("francais, dit au script",ctl(13,0,0,0)==0&&nout==1&&SEQ(0,113,0)); ctl(14,0,0,0); chk("deja francais",!nout);
   battement=1;heartbeat();MS(60);chk("script qui demande la langue",nout==1&&SEQ(0,113,0));battement=127;heartbeat();MS(60);chk("script qui la connait",!nout); }
 { heartbeat();MS(60); ctl(2,9,0,921); nout=0; key(0x0c,127); MS(100); chk("track select B, tenu",nout==2&&SEQ(0,111,7)&&SEQ(1,110,25)); key(0x0c,0); MS(20); chk("relache",nout==1&&SEQ(0,114,0));
   key(0x0c,127);key(0x0c,0);MS(20); chk("appui court",nout==3&&SEQ(2,114,0)); ctl(2,9,0,0); ctl(2,9,2,923); key(0x0c,127); MS(600); chk("appui long D",nout==2&&SEQ(1,110,27)); key(0x0c,0); chk("appui long relache",nout==1&&SEQ(0,114,0));
   ctl(2,9,2,0); ctl(2,9,0,3); key(0x0c,127);key(0x0c,0);MS(20); chk("autre fonction : pas de relache",nout==1); ctl(2,9,0,0); MS(700); heartbeat(); MS(60); nout=0; }
 ctl(2,10,0,50);ctl(2,6,1,1);ctl(2,7,0,98);ctl(2,8,0,162);
 ctl(6,0,0,0);chk("defaut bouton",ctl(1,0,0,0)==11);ctl(2,0,0,81);MS(700);
 puts(bad?"ECHECS":"MODULE OK");return bad;}
