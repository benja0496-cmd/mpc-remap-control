#include <string.h>
#include <poll.h>
#include <unistd.h>
#include <stdlib.h>
typedef struct{unsigned char b[28];} ev; 
unsigned char feed[8192]; int flen,fpos,chunk=3; int outs[4096],vals[4096],nout; int pp[2];
int snd_rawmidi_open(void**i,void**o,const char*n,int m){(void)o;(void)m;*i=strstr(n,"0,0,1")?(void*)1:(void*)2;return 0;}
int snd_rawmidi_close(void*h){(void)h;return 0;}
long snd_rawmidi_read(void*h,void*b,unsigned long n){(void)h;int k=flen-fpos;if(k>chunk)k=chunk;if((unsigned long)k>n)k=n;memcpy(b,feed+fpos,k);fpos+=k;return k;}
unsigned long snd_rawmidi_info_sizeof(void){return 8;}
int snd_rawmidi_info(void*h,void*i){*(void**)i=h;return 0;}
const char*snd_rawmidi_info_get_subdevice_name(void*i){return *(void**)i==(void*)1?"MPC LIVE III Private":"DIN-A";}
const char*snd_rawmidi_info_get_name(void*i){(void)i;return "x";}
int snd_seq_open(void**s,const char*n,int a,int b){(void)n;(void)a;(void)b;*s=(void*)3;return pipe(pp);}
int snd_seq_set_client_name(void*s,const char*n){(void)s;(void)n;return 0;}
int snd_seq_create_simple_port(void*s,const char*n,unsigned a,unsigned b){(void)s;(void)n;(void)a;(void)b;return 0;}
int snd_seq_event_output_direct(void*s,ev*e){(void)s;vals[nout]=*(int*)(e->b+24);outs[nout++]=*(int*)(e->b+20);return 28;}
int snd_seq_poll_descriptors(void*s,struct pollfd*p,unsigned n,short e){(void)s;(void)n;p->fd=pp[0];p->events=e;return 1;}
static int pending; static ev E; int battement=127;
int snd_seq_event_input(void*s,ev**e){(void)s;struct pollfd p={pp[0],POLLIN,0};(void)pending;if(poll(&p,1,0)<1)return -11;char c;if(read(pp[0],&c,1)<1)return -11;memset(&E,0,28);E.b[0]=10;E.b[16]=15;E.b[20]=119;*(int*)(E.b+24)=battement;*e=&E;return 28;}
void heartbeat(void){if(write(pp[1],"x",1)<0)abort();}
