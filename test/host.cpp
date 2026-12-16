// Faux MPC : charge le plugin arm64 a cote du module v3 et joue un utilisateur.
#include "mpc_vst2_abi.h"
#include <dlfcn.h>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>
#include <functional>
#include <unistd.h>
extern "C" { extern unsigned char feed[]; extern int flen,fpos,nout,vals[],outs[]; void heartbeat(void);
int snd_rawmidi_open(void**,void**,const char*,int); long snd_rawmidi_read(void*,void*,unsigned long); }
static AEffect*E; static int echo=0; static int bad; static void*p;
static int&majr(); static VstIntPtr host(AEffect*e,VstInt32 op,VstInt32 i,VstIntPtr,void*,float v){ if(op==audioMasterVersion)return 2400; if(op==audioMasterUpdateDisplay)majr()++; if(op==audioMasterAutomate&&echo&&e)e->setParameter(e,i,v); return 0;}
static int aff_(int n,int d){return 128+(n-1)*8+d;}
static int maj=0; static int&majr(){return maj;}
static std::string txt(int i){char b[256]={0};E->dispatcher(E,effGetParamDisplay,i,0,b,0);return b;}
static void setv(int i,int k,int n){E->setParameter(E,i,(float)k/(n-1));}
static int key(int n,int v){unsigned char g[8];feed[0]=0x90;feed[1]=n;feed[2]=v;flen=3;fpos=0;long k=0,r;while((r=snd_rawmidi_read(p,g+k,8))>0)k+=r;return g[2];}
static void ck(const char*n,bool ok){if(!ok)bad++;printf("%s %s [%s|%s|%s|%s|%s|%s]\n",ok?"ok   ":"ECHEC",n,txt(0).c_str(),txt(2).c_str(),txt(3).c_str(),txt(4).c_str(),txt(5).c_str(),txt(6).c_str());}
#define MS(x) usleep((x)*1000)
#include "table.h"
int main(int c,char**v){ void*h=dlopen(v[1],RTLD_NOW|RTLD_LOCAL); if(!h){puts(dlerror());return 1;} echo=c>2;
 auto ctl=(int(*)(int,int,int,int))dlsym(RTLD_DEFAULT,"bp_ctl"); auto m=(AEffect*(*)(audioMasterCallback))dlsym(h,"VSTPluginMain");
 snd_rawmidi_open(&p,0,"hw:0,0,1",0); heartbeat();
 E=m(host); E->dispatcher(E,effOpen,0,0,0,0);E->dispatcher(E,effMainsChanged,0,1,0,0); MS(1300); heartbeat(); MS(100);
 ck("affiche Locate",txt(0)=="Actif"&&txt(2)=="Locate"&&txt(3)=="Vue Track Edit"&&txt(4)=="Vue MIDI Learn"&&txt(6)=="Vue Clip Editor");
 void*ch=0; long n=E->dispatcher(E,effGetChunk,0,0,&ch,0); std::string old((char*)ch,n);
 setv(3,1,NA); MS(200); ck("change l'appui : Rien",ctl(1,0,0,0)==1&&ctl(1,0,1,0)==21);
 E->setParameter(E,1,1.f); MS(150); int a=key(0x70,127); key(0x70,0); MS(200);
 ck("apprendre : touche Arrange",a==0&&txt(2)=="Arrange"&&txt(3)=="Vue Clip Editor"&&txt(4)=="Vue Clip Matrix"&&txt(1)=="On");
 int lng=0; for(int i=0;i<NA;i++) if(A_ID[i]==81) lng=i; setv(5,lng,NA); MS(200); ck("appui long : piste 17",ctl(1,5,2,0)==81&&ctl(1,0,0,0)==1);
 E->setParameter(E,1,0.f); MS(150); heartbeat(); MS(40); nout=0; key(0x70,127); MS(600); key(0x70,0); ck("effet immediat",nout==1&&vals[0]==81);
 setv(2,0,NB); MS(200); ck("liste : retour Locate",txt(2)=="Locate"&&txt(3)=="Rien"&&ctl(1,5,2,0)==81);
 E->dispatcher(E,effSetChunk,0,(VstIntPtr)old.size(),(void*)old.data(),0); for(int i=0;i<3;i++){E->setParameter(E,0,1);E->setParameter(E,0,0);} MS(700);
 ck("vieux projet : rien n'est ecrase",ctl(1,0,0,0)==1&&ctl(1,5,2,0)==81&&txt(3)=="Rien");
 E->dispatcher(E,effSetProgram,0,0,0,0); MS(300); ck("programme 0",ctl(1,0,0,0)==1&&ctl(1,5,2,0)==81);
 E->setParameter(E,8,1.f); MS(700); ck("remettre Locate",ctl(1,0,0,0)==11&&ctl(1,5,2,0)==81&&txt(8)=="Off"&&txt(3)=="Vue Track Edit");
 E->setParameter(E,7,0.f); MS(200); ck("coupe",txt(0)=="Désactivé"&&ctl(8,0,0,0)==3); E->setParameter(E,7,1.f); MS(200);
 E->setParameter(E,9,1.f); MS(700); ck("tout remettre",ctl(1,5,2,0)==0);
 auto on=[&](int i,int k,int n){setv(i,k,n);}; auto idx=[&](int id){for(int i=0;i<NA;i++)if(A_ID[i]==id)return i; return -1;}; auto cas=[&](int id){for(auto&o:CASE)for(int i=0;i<NC;i++)if(o[i]==id)return i;return -1;}; const int NL=2+4+NE,NR=NQ+2;
 on(10,1,NL); MS(250); ck("ouvre la liste des boutons",txt(10)=="Boutons"); on(13,5,NB+1); MS(400); ck("choix : Arrange, liste fermee",txt(13)=="-"&&txt(2)=="Arrange"&&txt(10)=="Fermée"&&txt(3)=="Vue Clip Editor");
 on(11,0,NO); ctl(2,5,2,81); MS(150); on(10,4,NL); MS(250); ck("ouvre appui long sur l'onglet Pistes",txt(10)=="Appui long"&&txt(11)=="Pistes");
 on(11,1,NO); MS(250); ck("change d'onglet, reste ouverte",txt(10)=="Appui long"&&txt(11)=="Déplacement"&&ctl(1,5,2,0)==81);
 on(12,cas(43),NC+3); MS(400); ck("choix : Preset suivant",txt(12)=="-"&&ctl(1,5,2,0)==43&&txt(10)=="Fermée"&&txt(5)=="Preset suivant");
 on(10,2,NL); MS(250); on(10,0,NL); MS(250); ck("Fermer ne change rien",txt(10)=="Fermée"&&ctl(1,5,0,0)==16);
 on(10,4,NL); MS(250); on(12,cas(43),NC+3); MS(400); ck("meme choix : se ferme aussi",txt(10)=="Fermée"&&ctl(1,5,2,0)==43);
 on(10,4,NL); MS(250); on(12,NC,NC+3); MS(400); ck("Origine",ctl(1,5,2,0)==0&&txt(5)=="Origine"&&txt(10)=="Fermée");
 on(12,cas(81),NC+3); MS(300); ck("liste fermee : ignore",ctl(1,5,0,0)==16&&ctl(1,5,2,0)==0&&txt(12)=="-");
 { int ko=0,nb=0; auto lu=[&](int l){return l<6?ctl(1,5,l-2,0):ctl(10,0,l-6,0);};
   auto ouvre=[&](int l,int o,int i,std::vector<int> rep){ on(10,l,NL); MS(130); on(11,o,NO); MS(40); on(12,i,NC+3); MS(150); for(int r:rep){ if(txt(14)=="Aucune"){ko++;printf("pas de question %d/%d\n",o,i);} on(15,r,NR); MS(150);} MS(200); };
   auto fin=[&](int l,int o,int i,int want){ nb++; if(lu(l)!=want||txt(10)!="Fermée"||txt(12)!="-"||txt(14)!="Aucune"||txt(15)!="-"){ko++;printf("case %d/%d -> %d au lieu de %d (%s)\n",o,i,lu(l),want,txt(10).c_str());} };
   std::function<void(int,int,int,std::vector<int>,int,int)> suit=[&](int l,int o,int i,std::vector<int> ch,int q,int cible){ for(int v=0;v<NQ;v++){ int k=QUESTION[q][v]; if(k<0) continue; auto c2=ch; c2.push_back(v);
       if(k>=2000) suit(l,o,i,c2,Q_BUS,k-2000); else if(k>=1000) suit(l,o,i,c2,k-1000,0); else { int id=q==Q_PISTE?(k>=10?512+cible*8+k-10:k?128+cible*8+k:65+cible):q==Q_BUS?(k>=10?512+(32+cible)*8+k-10:384+cible*8+k):k; ouvre(l,o,i,c2); fin(l,o,i,id);} } };
   for(int o=0;o<NO;o++)for(int i=0;i<NC;i++){ int id=CASE[o][i]; if(!id) continue; if(id>=1000) suit(2,o,i,{},id-1000,0); else if(id>=65&&id<=96){ if(i%9==0||i==31) suit(2,o,i,{},Q_PISTE,id-65); } else { ouvre(2,o,i,{}); fin(2,o,i,id);} }
   ouvre(6,1,cas(43),{}); fin(6,1,0,43); ouvre(9,2,4,{10}); fin(9,2,4,162); ck("toutes les cases et reponses",ko==0); printf("      %d verifiees\n",nb); }
 ck("etapes affichees",txt(18)=="Preset suivant"&&txt(21)=="Piste 5 > Effet 1"&&txt(19)=="Vide");
 on(10,7,NL); MS(250); on(11,3,NO); MS(60); on(12,0,NC+3); MS(400); ck("macro dans une macro : refuse",txt(10)=="Étape 2"&&ctl(10,0,1,0)==0&&txt(12)=="-"); on(10,0,NL); MS(200);
 on(10,9,NL); MS(250); on(12,NC,NC+3); MS(400); ck("laisser vide",ctl(10,0,3,0)==0&&txt(21)=="Vide"&&txt(10)=="Fermée");
 on(17,3,NM); MS(250); ck("macro 4 : vide",txt(17)=="Macro 4"&&txt(18)=="Vide"); on(10,6,NL); MS(250); on(11,1,NO); MS(60); on(12,cas(50),NC+3); MS(400); ck("etape macro 4",ctl(10,3,0,0)==50&&ctl(10,0,0,0)==43); on(17,0,NM); MS(250); ck("retour macro 1",txt(18)=="Preset suivant");
 E->setParameter(E,22,1.f); MS(700); ck("vider",ctl(10,0,0,0)==0&&ctl(10,3,0,0)==50&&txt(22)=="Off"&&txt(18)=="Vide");
 on(10,2,NL); MS(250); on(11,2,NO); MS(60); on(12,4,NC+3); MS(250); ck("question piste 5",txt(14)=="Afficher piste"&&txt(16)=="Piste 5"&&txt(10)=="Appui"); on(15,NQ,NR); MS(250); ck("retour a la liste",txt(14)=="Aucune"&&txt(10)=="Appui"&&txt(15)=="-"); on(10,0,NL); MS(250);
 on(15,1,NR); MS(250); ck("reponse sans question : ignoree",txt(15)=="-"&&ctl(1,5,0,0)==100+4||ctl(1,5,0,0)==104);
 on(10,2,NL); MS(250); on(11,1,NO); MS(60); on(12,0,NC+3); MS(250); on(15,5,NR); MS(250); ck("reponse absente : ignoree",txt(14)=="Piste"&&txt(10)=="Appui"); on(15,1,NR); MS(250); ck("sens choisi",txt(14)=="Piste suiv."); on(15,NQ,NR); MS(250); ck("retour au sens",txt(14)=="Piste"); on(15,NQ,NR); MS(250); ck("retour a la liste 2",txt(14)=="Aucune"&&txt(10)=="Appui");
 on(11,2,NO); MS(60); on(12,32,NC+3); MS(250); on(15,2,NR); MS(250); ck("Submix 3",txt(14)=="Afficher sortie"&&txt(49)=="Submix 3"); on(15,NQ,NR); MS(250); ck("retour aux Submix",txt(14)=="Submix"); on(10,0,NL); MS(250); ck("fermer remet tout",txt(14)=="Aucune");
 on(10,2,NL); MS(250); on(12,NC+1,NC+3); MS(400); ck("Rien",ctl(1,5,0,0)==1&&txt(3)=="Rien");
 on(10,1,NL); MS(250); E->setParameter(E,1,1.f); MS(150); key(0x21,127); key(0x21,0); MS(300); ck("apprendre, liste ouverte",txt(2)=="Mixer"&&txt(10)=="Fermée"); E->setParameter(E,1,0.f); MS(200);
 on(10,3,NL); MS(250); n=E->dispatcher(E,effGetChunk,0,0,&ch,0); std::string op((char*)ch,n); E->dispatcher(E,effSetChunk,0,(VstIntPtr)op.size(),(void*)op.data(),0); MS(700); ck("projet rouvert : liste fermee",txt(10)=="Fermée");
 { const int T=23; auto lit=[&](int rang){return txt(T+2*rang)+"|"+txt(T+2*rang+1);}; int ko=0; auto v=[&](const char*n,std::string got,std::string want){ if(got!=want){ko++;printf("%s : [%s] au lieu de [%s]\n",n,got.c_str(),want.c_str());} };
  for(int m=0;m<8;m++) ctl(12,m,0,0); heartbeat(); MS(300); v("vide",lit(4+6),"vide| ");
  setv(2,0,NB); MS(250); ctl(2,0,0,98); ctl(11,1,0,162); ctl(11,1,2,43); MS(300);
  v("page boutons",txt(3)+":"+lit(0),"Macro 2:Piste 5 > Effet 1 + Preset suivant| "); v("liste",lit(4+1),"Piste 5 > Effet 1 + Preset suivant| "); v("geste sans macro",lit(1)," | ");
  setv(17,1,NM); MS(300); v("page macros",lit(12),"Piste 5 > Effet 1 + Preset suivant| ");
  int big=aff_(32,5); for(int e=0;e<NE;e++) ctl(11,1,e,big); MS(300); printf("      %s\n      %s\n      %s\n",lit(0).c_str(),lit(5).c_str(),lit(12).c_str());
  v("compte",lit(0),"Piste 32 > Effet 4 + Piste 32 > Effet 4|+ Piste 32 > Effet 4 + Piste 32 > Effet 4");
  ctl(11,1,1,52); MS(300); v("change en direct",lit(5).substr(0,31),"Piste 32 > Effet 4 + Métronome"); 
  setv(2,1,NB); MS(300); v("autre bouton",lit(0)," | "); setv(2,0,NB); MS(300); v("retour",lit(0).substr(0,18),"Piste 32 > Effet 4");
  int a0=maj; MS(600); v("au repos : aucun redessin",std::to_string(maj-a0),"0");
  ctl(11,1,0,0);ctl(2,0,0,11); MS(300); v("plus de macro",lit(0)," | ");
  /* coupe des longues lignes */ for(int m=0;m<8;m++)for(int e=0;e<NE;e++){int id=0; do id=A_ID[rand()%NA]; while(id>=97&&id<105); ctl(11,m,e,id);} MS(500); for(int i=T;i<T+26;i++){std::string s=txt(i); if(s.size()>98||s.empty()){ko++;printf("ligne %d trop longue %zu\n",i,s.size());}}
  n=E->dispatcher(E,effGetChunk,0,0,&ch,0); std::string p2((char*)ch,n); E->dispatcher(E,effSetChunk,0,(VstIntPtr)p2.size(),(void*)p2.data(),0); MS(800); v("apres chargement",lit(4).empty()?"":"ok","ok");
  ck("chaines des macros",ko==0); }
  { int ko=0; auto v=[&](const char*n,std::string got,std::string want){ if(got!=want){ko++;printf("%s : [%s] au lieu de [%s]\n",n,got.c_str(),want.c_str());} };
   enum { L=50, BE=51, GE=52, EE=56, PE=60 }; for(int m=0;m<8;m++) ctl(12,m,0,0);
   heartbeat(); ctl(2,0,0,130); ctl(2,0,1,98); ctl(11,1,0,162); ctl(11,1,3,43); setv(2,0,NB); MS(400);
   v("langue",txt(L),"Français"); v("fr",txt(3)+"/"+txt(25),"Piste 1 > Effet 1/Piste 5 > Effet 1 + Preset suivant"); v("en prete",txt(GE),"Track 1 > Effect 1");
   nout=0; setv(L,1,2); MS(500); v("anglais",txt(L)+std::to_string(ctl(13,0,0,0)),"English1"); v("chaine en",txt(25),"Track 5 > Effect 1 + Next preset"); v("boutons en",txt(BE),"Locate"); v("dit au script",std::to_string(outs[0])+"="+std::to_string(vals[0]),"113=1");
   setv(17,1,NM); MS(250); v("etapes en",txt(EE)+"/"+txt(EE+1)+"/"+txt(EE+3),"Track 5 > Effect 1/Empty/Next preset"); v("macro vide",txt(31),"empty");
   on(10,2,NL); MS(250); on(11,2,NO); MS(60); on(12,4,NC+3); MS(250); v("question en",txt(PE),"Track 5"); on(10,0,NL); MS(250);
   n=E->dispatcher(E,effGetChunk,0,0,&ch,0); std::string p3((char*)ch,n); setv(L,0,2); MS(400); E->dispatcher(E,effSetChunk,0,(VstIntPtr)p3.size(),(void*)p3.data(),0); MS(900); v("projet anglais, reglage francais garde",txt(L)+std::to_string(ctl(13,0,0,0)),"Français0");
   ck("langues",ko==0); }
 E->dispatcher(E,effClose,0,0,0,0); puts(bad?"ECHECS":"PLUGIN OK"); return bad; }
