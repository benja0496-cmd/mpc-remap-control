#include "mpc_plugin.h"
#include <cstdio>
#include <cstdlib>
#include <dlfcn.h>
#include <unistd.h>
static VstIntPtr m(AEffect*,VstInt32 o,VstInt32,VstIntPtr,void*,float){return o==audioMasterVersion?2400:0;}
int main(int c,char**v){ void*h=dlopen(v[1],RTLD_NOW); if(!h){puts(dlerror());return 1;} auto f=(AEffect*(*)(audioMasterCallback))dlsym(h,"VSTPluginMain"); AEffect*E=f(m); E->dispatcher(E,effOpen,0,0,0,0); usleep(1600000); char b[256]={0}; E->dispatcher(E,effGetParamDisplay,0,0,b,0); printf("statut : %s\n",b); E->dispatcher(E,effClose,0,0,0,0); fflush(stdout); _exit(0);}
