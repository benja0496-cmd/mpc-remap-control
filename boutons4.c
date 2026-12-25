// boutons_pistes (MPC Remap Control 1.0) : module LD_PRELOAD pour MPC Live III (aarch64).
// Chaque bouton connu a 4 gestes (appui, double, long, Shift), chacun avec une action (table.h). Reglages dans
// boutons.conf, a cote du module ; le plugin "Boutons" les change en direct par bp_ctl().
// Une action part en CC 110 (numero ; CC 111 avant pour les numeros de 128 et plus) vers boutonsPistes.lua ; sans script, les boutons gardent leur fonction.
// Neutraliser = velocite de l'appui a 0 : la taille du flux ne change jamais.
// Principe inspire de mmiroshnikov/akai_standalone_remap (MIT) et sd88me/mpc-addin-remote.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <poll.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <time.h>
#include <unistd.h>
#include <fcntl.h>

#include "table.h"
enum { N_SHIFT = 0x31, N_LOCATE = 0x46, DOUBLE_MS = 380, ATTENTE_MS = 280, LONG_MS = 480, LEARN_MS = 30000 };
#define NAME "Boutons Pistes"
#define EXPORT __attribute__((visibility("default")))
typedef struct _snd_rawmidi snd_rawmidi_t;
typedef struct _snd_seq snd_seq_t;
typedef struct {
    unsigned char type, flags, tag, queue;
    unsigned int t[2];
    unsigned char src_client, src_port, dst_client, dst_port;
    union { struct { unsigned char channel, unused[3]; unsigned int param; int value; } control; unsigned char raw[12]; } data;
} seq_event_t;
_Static_assert(sizeof(seq_event_t) == 28, "snd_seq_event_t");

static struct {
    int (*open)(snd_rawmidi_t **, snd_rawmidi_t **, const char *, int);
    ssize_t (*read)(snd_rawmidi_t *, void *, size_t);
    int (*close)(snd_rawmidi_t *);
} R;
static struct {
    int (*open)(snd_seq_t **, const char *, int, int);
    int (*name)(snd_seq_t *, const char *);
    int (*port)(snd_seq_t *, const char *, unsigned, unsigned);
    int (*out)(snd_seq_t *, seq_event_t *);
    int (*in)(snd_seq_t *, seq_event_t **);
    int (*pfds)(snd_seq_t *, struct pollfd *, unsigned, short);
} S;
static pthread_once_t once = PTHREAD_ONCE_INIT, seq_once = PTHREAD_ONCE_INIT;
static _Atomic(snd_rawmidi_t *) priv;
static snd_seq_t *seq;
static int port = -1;
static atomic_llong alive_ms;            // dernier signe de vie du script (0 : jamais)

static long long now_ms(void)
{
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (long long)t.tv_sec * 1000 + t.tv_nsec / 1000000;
}

static void logf_(const char *f, ...)    // /tmp/boutons_pistes.log, 400 lignes au plus par demarrage
{
    static atomic_int lines;
    if (atomic_fetch_add(&lines, 1) >= 400) return;
    FILE *o = fopen("/tmp/boutons_pistes.log", "ae");
    if (!o) return;
    va_list a;
    va_start(a, f);
    vfprintf(o, f, a);
    va_end(a);
    fputc('\n', o);
    fclose(o);
}

static void load(void)
{
    *(void **)&R.open = dlsym(RTLD_NEXT, "snd_rawmidi_open");
    *(void **)&R.read = dlsym(RTLD_NEXT, "snd_rawmidi_read");
    *(void **)&R.close = dlsym(RTLD_NEXT, "snd_rawmidi_close");
}

static int send_cc(int cc, int value)
{
    seq_event_t e;
    memset(&e, 0, sizeof e);
    e.type = 10;
    e.queue = 253;
    e.src_port = (unsigned char)port;
    e.dst_client = 254;
    e.dst_port = 253;
    e.data.control.channel = 15;
    e.data.control.param = (unsigned)cc;
    e.data.control.value = value;
    return S.out(seq, &e);
}

static int script_alive(void)
{
    long long a = atomic_load(&alive_ms);
    return port >= 0 && a && now_ms() - a < 5000;
}

// ---- reglages ----
enum { APPUI, DOUBLE, LONG, SHIFT };
static pthread_mutex_t mtx;
static pthread_once_t init_once = PTHREAD_ONCE_INIT;
static int etranger;                     // pas la bonne machine, ou MockbaMod : le module n'existe pas pour le plugin
static int inerte;                       // version catalogue : un autre exemplaire du module est deja charge
static uint16_t act[NB][4], macro[NM][NE];
#define NNOTE 128
static int8_t by_note[NNOTE];
static int enabled = 1, dirty, langue = 1;   // langue de l'ecran : 0 francais, 1 anglais
static long long dirty_ms, learn_until;
static int learn_btn, learn_seq;
static int wake[2] = { -1, -1 };
static struct { int down, pending, fired_long; long long press, release; } bt[NB];   // pending : appui simple en attente
static char conf[512];

static void defaut(int i) { for (int g = 0; g < 4; g++) act[i][g] = B_DEF[i][g]; }
static void defaults(void) { for (int i = 0; i < NB; i++) defaut(i); enabled = 1; }
static int is_macro(int a) { return a >= M_ID && a < M_ID + NM; }
static int valid_action(int a) { for (int i = 0; i < NA; i++) if (A_ID[i] == a) return 1; return 0; }

static void load_conf(void)
{
    FILE *f = fopen(conf, "re");
    if (!f) return;
    char line[128];
    int version = 3;
    langue = 0;                            // reglages d'avant la version 1.0 : l'ecran etait en francais
    while (fgets(line, sizeof line, f)) {
        int n, a[4], on;
        if (sscanf(line, "version %d", &on) == 1) { version = on; continue; }
        if (sscanf(line, "langue %d", &on) == 1) { langue = on == 1; continue; }
        if (sscanf(line, "actif %d", &on) == 1) { enabled = on != 0; continue; }
        if (!strncmp(line, "macro ", 6)) {              // anciens reglages : 8 etapes ; on garde les premieres, dans l'ordre
            enum { VIEUX = 8 };
            char *p = line + 6;
            int e[VIEUX] = { 0 }, trop = 0, k = (int)strtol(p, &p, 10) - 1;
            for (int s = 0; s < VIEUX; s++) {
                int v = (int)strtol(p, &p, 10);
                if (v > 1 && valid_action(v) && !is_macro(v)) { e[s] = v; trop |= s >= NE; }
            }
            if (k < 0 || k >= NM) continue;
            for (int s = 0, d = 0; s < VIEUX && d < NE; s++)
                if (!trop) { if (s < NE) macro[k][s] = (uint16_t)e[s]; }
                else if (e[s]) macro[k][d++] = (uint16_t)e[s];
            continue;
        }
        if (sscanf(line, "bouton %d %d %d %d %d", &n, a, a + 1, a + 2, a + 3) != 5) continue;
        if (n < 0 || n > NNOTE - 1 || by_note[n] < 0) continue;
        if (version < 4 && (n == 0x6C || n == 0x6D) && !(a[0] | a[1] | a[2] | a[3])) continue;   // jamais regles : defaut v4
        for (int g = 0; g < 4; g++) if (a[g] == 56 || a[g] == 57) a[g] -= 2;   // anciens "x16 en Mute"
        for (int g = 0; g < 4; g++) if (a[g] == 59) a[g] = 58;                 // ancien "Master (Track Edit)"
        for (int g = 0; g < 4; g++) if (valid_action(a[g])) act[by_note[n]][g] = (uint16_t)a[g];
    }
    fclose(f);
}

static void save_conf(void)                 // sans le verrou ; ecriture complete puis renommage
{
    uint16_t a[NB][4], m[NM][NE];
    pthread_mutex_lock(&mtx);
    memcpy(a, act, sizeof a);
    memcpy(m, macro, sizeof m);
    int on = enabled, lg = langue;
    pthread_mutex_unlock(&mtx);
    char tmp[520];
    snprintf(tmp, sizeof tmp, "%s.new", conf);
    FILE *f = fopen(tmp, "we");
    if (!f) { logf_("ERREUR reglages non enregistres"); return; }
    fprintf(f, "# Boutons : bouton <note> <appui> <double> <long> <shift> ; macro <numero> <4 etapes>\nversion 6\nactif %d\nlangue %d\n", on, lg);
    for (int i = 0; i < NB; i++) fprintf(f, "bouton %d %d %d %d %d\n", B_NOTE[i], a[i][0], a[i][1], a[i][2], a[i][3]);
    for (int k = 0; k < NM; k++) {
        fprintf(f, "macro %d", k + 1);
        for (int s = 0; s < NE; s++) fprintf(f, " %d", m[k][s]);
        fputc('\n', f);
    }
    int bad = fflush(f) || fsync(fileno(f));
    bad |= fclose(f) != 0;
    if (bad || rename(tmp, conf)) { unlink(tmp); logf_("ERREUR reglages non enregistres"); }
}

EXPORT int bp_ctl(int op, int a, int b, int c);
static void init(void)
{
    pthread_mutexattr_t a;
    pthread_mutexattr_init(&a);
    pthread_mutexattr_setprotocol(&a, PTHREAD_PRIO_INHERIT);
    pthread_mutex_init(&mtx, &a);
    memset(by_note, -1, sizeof by_note);
    for (int i = 0; i < NB; i++) by_note[B_NOTE[i]] = (int8_t)i;
    defaults();
    Dl_info d;
    if (dladdr((void *)init, &d) && d.dli_fname) {
        const char *s = strrchr(d.dli_fname, '/');
        snprintf(conf, sizeof conf, "%.*s/boutons.conf", s ? (int)(s - d.dli_fname) : 1, s ? d.dli_fname : ".");
        load_conf();
    }
}

#ifdef CATALOGUE
// Paquet Open MPC (installateur standard) : il ne pose que le dossier du module. Le module met donc lui-meme son script Lua
// dans MPC Documents/Devices au demarrage de MPC, et reprend les reglages d'une installation precedente.
static int lire(const char *p, char **b, size_t *n)
{
    FILE *f = fopen(p, "re");
    if (!f) return 0;
    *b = NULL; *n = 0;
    char t[4096];
    size_t k;
    while ((k = fread(t, 1, sizeof t, f)) > 0) {
        char *q = *n + k < 1u << 20 ? realloc(*b, *n + k) : NULL;
        if (!q) { free(*b); *b = NULL; fclose(f); return 0; }
        memcpy(q + *n, t, k);
        *b = q; *n += k;
    }
    int ok = !ferror(f) && *n;
    fclose(f);
    if (!ok) { free(*b); *b = NULL; }
    return ok;
}

static int copier(const char *de, const char *vers)   // 1 : copie ; 0 : deja pareil ; -1 : impossible
{
    char *a = NULL, *b = NULL, tmp[700];
    size_t na = 0, nb = 0;
    if (!lire(de, &a, &na)) return -1;
    int pareil = lire(vers, &b, &nb) && na == nb && !memcmp(a, b, na), r = pareil ? 0 : -1;
    free(b);
    if (!pareil) {
        snprintf(tmp, sizeof tmp, "%s.new", vers);
        FILE *f = fopen(tmp, "we");
        if (f) {
            int bad = fwrite(a, 1, na, f) != na || fflush(f) || fsync(fileno(f));
            bad |= fclose(f) != 0;
            if (bad || rename(tmp, vers)) unlink(tmp); else r = 1;
        }
    }
    free(a);
    return r;
}

#ifdef POSER_DOCUMENTS
// La machine de table.h, sans MockbaMod ? Le catalogue propose les paquets 32 bits a toutes les machines 32 bits.
static int bonne_machine(void)
{
    char *t = NULL, code[80];
    size_t n = 0;
    int ok = 0;
    if (!access("/dev/shm/.mmPath", F_OK)) return 0;
    if (lire("/sys/firmware/devicetree/base/inmusic,product-code", &t, &n)) {
        snprintf(code, sizeof code, " %.*s ", (int)strnlen(t, n < 64 ? n : 64), t);
        ok = strlen(code) > 2 && strstr(POSER_CODES, code);
        free(t);
        t = NULL;
    }
#ifdef POSER_CARTE
    if (!ok && lire("/proc/asound/cards", &t, &n)) { ok = memmem(t, n, POSER_CARTE, strlen(POSER_CARTE)) != NULL; free(t); }
#endif
    return ok;
}

static int poser_script(const char *dos, const char *devices)
{
    static const char *const f[] = { "boutonsPistes.lua", "boutonsPistes.ini" };
    char d[600], de[600], v[700];
    int ok = 1;
    snprintf(d, sizeof d, "%s/BoutonsPistes", devices);
    if (mkdir(d, 0755) && errno != EEXIST) { logf_("ERREUR dossier du script non cree : %s", d); return 0; }
    for (int j = 0; j < 2; j++) {
        snprintf(de, sizeof de, "%s/%s", dos, f[j]);
        snprintf(v, sizeof v, "%s/%s", d, f[j]);
        int r = copier(de, v);
        if (r) logf_(r > 0 ? "script mis a jour : %s" : "ERREUR script non copie : %s", v);
        if (r < 0) ok = 0;
    }
    return ok;
}
#endif

#ifdef DOCUMENTS                            // machines 32 bits (build_32.sh) : pas d'installateur pour tout remettre si MPC plante
#ifndef ATTENTE
#define ATTENTE 40
#endif
static char essais[500];
static void *tient(void *u) { (void)u; sleep(ATTENTE); unlink(essais); return NULL; }   // MPC tourne toujours : tout va bien
// 3 demarrages de suite sans tenir 40 secondes : le module ne fait rien cette fois, MPC reste utilisable.
static void securite(const char *dos)
{
    snprintf(essais, sizeof essais, "%s/demarrage.txt", dos);
    int n = 0;
    FILE *f = fopen(essais, "re");
    if (f) { if (fscanf(f, "%d", &n) != 1) n = 0; fclose(f); }
    if (n >= 3) { inerte = 1; logf_("SECURITE : MPC s'est arrete 3 fois au demarrage, module mis en pause cette fois"); }
    else if ((f = fopen(essais, "we"))) { fprintf(f, "%d\n", n + 1); fflush(f); fsync(fileno(f)); fclose(f); }
    pthread_t t;
    if (!pthread_create(&t, NULL, tient, NULL)) pthread_detach(t);
}
#define DISQUES "/sdcard", "/nvme", "/storage", "/data/UserData", "/data", "/media/az01-internal", "/media/az01-internal-sd"
#define NDISQUES 7
#else
#define DOCUMENTS "MPC Documents"
#define DISQUES "/nvme", "/sdcard", "/storage"
#define NDISQUES 3
#define securite(d) ((void)0)
#endif

__attribute__((constructor)) static void preparer(void)
{
    char exe[256], dos[400], de[600], vers[600];
    ssize_t k = readlink("/proc/self/exe", exe, sizeof exe - 1);
    if (k <= 0) return;
    exe[k] = 0;
    const char *nom = strrchr(exe, '/');
    if (strcmp(nom ? nom + 1 : exe, "MPC")) return;
    Dl_info d, o;
    if (!dladdr((void *)init, &d) || !d.dli_fname || !strrchr(d.dli_fname, '/')) return;
    void *premier = dlsym(RTLD_DEFAULT, "bp_ctl");
    if (premier && dladdr(premier, &o) && o.dli_fbase != d.dli_fbase) {
        inerte = 1;
        logf_("un autre exemplaire est deja charge : celui-ci ne fait rien");
        return;
    }
    snprintf(dos, sizeof dos, "%.*s", (int)(strrchr(d.dli_fname, '/') - d.dli_fname), d.dli_fname);
#ifdef POSER_DOCUMENTS
    if (!bonne_machine()) { inerte = etranger = 1; logf_("autre machine, ou MockbaMod : le module ne fait rien"); return; }
#endif
    securite(dos);
    snprintf(vers, sizeof vers, "%s/boutons.conf", dos);
    static const char *const anciens[] = { "/data/mpc-addins/boutons-pistes/boutons.conf", "/data/boutons-sauvegarde/boutons.conf" };
    for (int i = 0; i < 2 && access(vers, F_OK); i++) if (copier(anciens[i], vers) == 1) logf_("reglages repris de %s", anciens[i]);
#ifdef POSER_DOCUMENTS                         // le plugin a note tous les dossiers qu'il a trouves
    snprintf(vers, sizeof vers, "%s/dossiers.txt", dos);
    FILE *liste = fopen(vers, "re");
    int poses = 0;
    while (liste && fgets(vers, 480, liste)) {
        vers[strcspn(vers, "\n")] = 0;
        if (*vers == '/' && !access(vers, W_OK)) poses += poser_script(dos, vers);
    }
    if (liste) fclose(liste);
    if (poses) return;
#endif
    static const char *const disques[] = { DISQUES };
    for (int i = 0; i < NDISQUES; i++) {
        snprintf(vers, sizeof vers, "%s/" DOCUMENTS "/Devices", disques[i]);
        if (access(vers, W_OK)) continue;
        strcat(vers, "/BoutonsPistes");
        if (mkdir(vers, 0755) && errno != EEXIST) { logf_("ERREUR dossier du script non cree"); return; }
        static const char *const f[] = { "boutonsPistes.lua", "boutonsPistes.ini" };
        for (int j = 0; j < 2; j++) {
            char v[700];
            snprintf(de, sizeof de, "%s/%s", dos, f[j]);
            snprintf(v, sizeof v, "%s/%s", vers, f[j]);
            int r = copier(de, v);
            if (r) logf_(r > 0 ? "script mis a jour : %s" : "ERREUR script non copie : %s", v);
        }
        return;
    }
    logf_("ERREUR dossier " DOCUMENTS "/Devices introuvable");
}
#endif

static void kick(void) { if (wake[1] >= 0 && write(wake[1], "", 1) < 0) { /* plein : reveil deja demande */ } }

// Pour le plugin. op : 0 version ; 1 lire action (bouton, geste) ; 2 ecrire (bouton, geste, action) ; 3 apprentissage
// on/off ; 4 apprentissage actif ? ; 5 dernier bouton appris (compteur << 8 | bouton) ; 6 bouton par defaut ;
// 7 tout par defaut ; 8 etat (1 actif, 2 script absent, 3 desactive) ; 9 activer/desactiver ; 10 lire etape
// (macro, etape) ; 11 ecrire (macro, etape, action) ; 12 vider la macro ; 13 lire la langue (0 francais,
// 1 anglais) ; 14 la changer. -1 : erreur.
EXPORT int bp_ctl(int op, int a, int b, int c)
{
    pthread_once(&init_once, init);
    if (op == 0) return etranger ? 0 : 7;               // 7 : pistes 33 a 64
    int r = 0, changed = 0;
    pthread_mutex_lock(&mtx);
    switch (op) {
    case 1: r = a >= 0 && a < NB && b >= 0 && b < 4 ? act[a][b] : -1; break;
    case 2:
        if (a < 0 || a >= NB || b < 0 || b > 3 || !valid_action(c)) { r = -1; break; }
        if (act[a][b] != c) { act[a][b] = (uint16_t)c; bt[a].pending = 0; changed = 1; }
        break;
    case 3: learn_until = a ? now_ms() + LEARN_MS : 0; break;
    case 4: r = learn_until > now_ms(); break;
    case 5: r = learn_seq << 8 | learn_btn; break;
    case 6: if (a < 0 || a >= NB) r = -1; else { defaut(a); changed = 1; } break;
    case 7: defaults(); changed = 1; break;
    case 8: r = !enabled ? 3 : script_alive() ? 1 : 2; break;
    case 9: changed = enabled != (a != 0); enabled = a != 0; break;
    case 10: r = a >= 0 && a < NM && b >= 0 && b < NE ? macro[a][b] : -1; break;
    case 11:
        if (a < 0 || a >= NM || b < 0 || b >= NE || is_macro(c) || !valid_action(c)) { r = -1; break; }
        if (c == 1) c = 0;                  // "Rien" : etape vide
        if (macro[a][b] != c) { macro[a][b] = (uint16_t)c; changed = 1; }
        break;
    case 12: if (a < 0 || a >= NM) r = -1; else { memset(macro[a], 0, sizeof macro[a]); changed = 1; } break;
    case 13: r = langue; break;
    case 14: if (langue != (a == 1)) { langue = a == 1; changed = 1; if (script_alive()) send_cc(113, langue); } break;
    default: r = -1;
    }
    if (changed) { dirty = 1; dirty_ms = now_ms(); }
    pthread_mutex_unlock(&mtx);
    if (changed) kick();
    return r;
}

static int send_action(int a)
{
    int r = a >= 128 ? send_cc(111, a >> 7) : 0;
    if (r >= 0) r = send_cc(110, a & 127);
    logf_("action %d (%d)", a, r);
    return r;
}

// Macro : CC 112 annonce le nombre d'etapes, puis une etape toutes les 12 ms ; le script les execute l'une apres l'autre.
enum { PAS_MS = 12 };
static struct { uint16_t a[NE]; int n, k; long long next; } mac;

static int tenu = -1;                       // bouton tenu qui garde l'ecran Track Select ouvert ; -1 : aucun
enum { TSEL_A = 920, TSEL_D = 923 };
static void garder(int i, int a) { tenu = a >= TSEL_A && a <= TSEL_D ? i : -1; }

static int fire(int a)                      // verrou tenu
{
    if (a < 2) return 0;
    if (mac.k < mac.n) { mac.n = mac.k = 0; send_cc(112, 0); }   // un nouvel appui remplace la macro en cours d'envoi
    if (!is_macro(a)) return send_action(a);
    mac.n = mac.k = 0;
    for (int s = 0; s < NE; s++) if (macro[a - M_ID][s] > 1) mac.a[mac.n++] = macro[a - M_ID][s];
    logf_("macro %d, %d etapes", a - M_ID + 1, mac.n);
    mac.next = now_ms() + PAS_MS;
    return mac.n ? send_cc(112, mac.n) : 0;
}

// Echeances (verrou tenu) : appui long et appui simple differe. Rend les ms jusqu'a la prochaine, ou -1.
static int timers(long long t)
{
    long long next = -1;
#define NEXT(x) do { long long d_ = (x) - t; if (next < 0 || d_ < next) next = d_; } while (0)
    for (int i = 0; i < NB; i++) {
        if (bt[i].down && act[i][LONG] && !bt[i].fired_long && bt[i].press) {
            if (t - bt[i].press >= LONG_MS) { bt[i].fired_long = 1; bt[i].pending = 0; garder(i, act[i][LONG]); fire(act[i][LONG]); bt[i].press = 0; }
            else NEXT(bt[i].press + LONG_MS);
        }
        if (bt[i].pending && !bt[i].down) {
            if (t - bt[i].release >= ATTENTE_MS) { bt[i].pending = 0; bt[i].press = 0; fire(act[i][APPUI]); }
            else NEXT(bt[i].release + ATTENTE_MS);
        }
    }
    if (mac.k < mac.n) {
        if (t >= mac.next) { send_action(mac.a[mac.k++]); mac.next = t + PAS_MS; }
        if (mac.k < mac.n) NEXT(mac.next);
    }
    if (dirty) NEXT(dirty_ms + 300);
#undef NEXT
    return next < 0 ? -1 : next < 1 ? 1 : (int)next;
}


static void *worker(void *u)                // signe de vie du script (CC 119, canal 16), echeances, enregistrement
{
    (void)u;
    for (;;) {
        pthread_mutex_lock(&mtx);
        long long t = now_ms();
        int save = dirty && t - dirty_ms >= 300;
        if (save) dirty = 0;
        int wait = timers(t);
        pthread_mutex_unlock(&mtx);
        if (save) save_conf();
        struct pollfd p[5];
        int n = S.pfds(seq, p, 4, POLLIN);
        if (n < 0) n = 0;
        p[n] = (struct pollfd){ .fd = wake[0], .events = POLLIN };
        if (poll(p, (nfds_t)n + 1, wait) < 0 && errno != EINTR) return NULL;
        char drain[64];
        while (read(wake[0], drain, sizeof drain) > 0) {}
        seq_event_t *e = NULL;
        int r;
        while ((r = S.in(seq, &e)) >= 0 && e)
            if (e->type == 10 && e->data.control.param == 119 && (e->data.control.channel & 15) == 15)
            {
                if (!atomic_exchange(&alive_ms, now_ms())) logf_("script Lua detecte : boutons actifs");
                if (e->data.control.value == 1) send_cc(113, langue);   // le script ne connait pas encore la langue
            }
        if (r < 0 && r != -EAGAIN && r != -ENOSPC) nanosleep(&(struct timespec){ 0, 200000000 }, NULL);
    }
}

static void seq_start(void)
{
    *(void **)&S.open = dlsym(RTLD_DEFAULT, "snd_seq_open");
    *(void **)&S.name = dlsym(RTLD_DEFAULT, "snd_seq_set_client_name");
    *(void **)&S.port = dlsym(RTLD_DEFAULT, "snd_seq_create_simple_port");
    *(void **)&S.out = dlsym(RTLD_DEFAULT, "snd_seq_event_output_direct");
    *(void **)&S.in = dlsym(RTLD_DEFAULT, "snd_seq_event_input");
    *(void **)&S.pfds = dlsym(RTLD_DEFAULT, "snd_seq_poll_descriptors");
    if (!S.open || !S.name || !S.port || !S.out || !S.in || !S.pfds) { logf_("ERREUR sequenceur ALSA introuvable"); return; }
    if (S.open(&seq, "default", 3, 1) < 0) { seq = NULL; logf_("ERREUR sequenceur ALSA non ouvert"); return; }
    S.name(seq, NAME);
    // lecture + ecriture + abonnements (1|2|32|64) ; MIDI generique + application
    port = S.port(seq, NAME, 1 | 2 | 32 | 64, 1u << 1 | 1u << 20);
    if (port < 0) { logf_("ERREUR port virtuel non cree"); return; }
    if (pipe2(wake, O_NONBLOCK | O_CLOEXEC)) { port = -1; logf_("ERREUR pipe"); return; }
    pthread_t t;
    if (pthread_create(&t, NULL, worker, NULL)) { port = -1; logf_("ERREUR thread"); return; }
    pthread_detach(t);
    logf_("port virtuel \"" NAME "\" cree");
}

// Le flux de la facade : un seul lecteur (MPC).
static struct { uint8_t status, d1; int have, sysex, shift; } st;

static uint8_t press(int i, uint8_t vel)    // verrou tenu ; rend la velocite a transmettre a MPC
{
    const uint16_t *a = act[i];
    long long t = now_ms();
    if (learn_until > t) {                  // apprentissage : le bouton est choisi, MPC ne voit rien
        learn_btn = i;
        learn_seq++;
        learn_until = t + LEARN_MS;
        bt[i].down = bt[i].pending = 0;
        bt[i].press = 0;
        return 0;
    }
    if (!enabled) return vel;
    int alive = script_alive();
    if (st.shift) {
        if (a[SHIFT] == 0) return vel;
        if (a[SHIFT] == 1) return 0;
        garder(i, a[SHIFT]);
        return alive && fire(a[SHIFT]) >= 0 ? 0 : vel;
    }
    if (!(a[APPUI] | a[DOUBLE] | a[LONG])) return vel;
    if (a[APPUI] == 1 && !a[DOUBLE] && !a[LONG]) return 0;
    if (!alive) return a[APPUI] == 1 || (B_NOTE[i] == N_LOCATE && a[APPUI]) ? 0 : vel;
    int second = a[DOUBLE] && bt[i].press && (bt[i].pending || t - bt[i].press < DOUBLE_MS);
    bt[i].down = 1;
    bt[i].fired_long = 0;
    if (second) {
        bt[i].pending = 0;
        bt[i].press = 0;                    // ni long, ni triple
        garder(i, a[DOUBLE]);
        fire(a[DOUBLE]);
        return 0;
    }
    bt[i].press = t;
    if (a[APPUI] == 0) return vel;          // fonction d'origine, tout de suite
    if (a[LONG]) bt[i].pending = 1;         // decide au relachement
    else { garder(i, a[APPUI]); fire(a[APPUI]); }
    return 0;
}

static void released(int i)                 // verrou tenu
{
    if (tenu == i) { tenu = -1; send_cc(114, 0); }   // relache : le script ferme Track Select
    if (!bt[i].down) return;
    bt[i].down = 0;
    if (!bt[i].pending) return;
    if (act[i][DOUBLE]) { bt[i].release = now_ms(); return; }
    bt[i].pending = 0;
    bt[i].press = 0;
    fire(act[i][APPUI]);
}

static uint8_t button(uint8_t note, uint8_t vel)   // canal 1
{
    if (note == N_SHIFT) { st.shift = vel != 0; return vel; }
    int i = by_note[note & 127];
    if (i < 0) {                            // bouton absent de la table : le journal donne son numero pendant l'apprentissage
        pthread_mutex_lock(&mtx);
        int l = vel && learn_until > now_ms();
        pthread_mutex_unlock(&mtx);
        if (l) logf_("apprendre : bouton non reglable, note %d", note);
        return vel;
    }
    pthread_mutex_lock(&mtx);
    if (vel) vel = press(i, vel);
    else released(i);
    pthread_mutex_unlock(&mtx);
    kick();
    return vel;
}

static void filter(uint8_t *b, size_t n)
{
    for (size_t i = 0; i < n; i++) {
        uint8_t c = b[i];
        if (c >= 0xF8) continue;
        if (c & 0x80) {
            st.sysex = c == 0xF0;
            st.status = c < 0xF0 ? c : 0;
            st.have = 0;
            continue;
        }
        if (st.sysex || !st.status) continue;
        if ((st.status & 0xE0) == 0xC0) continue;       // Cn et Dn : une seule donnee
        if (!st.have) { st.d1 = c; st.have = 1; continue; }
        st.have = 0;
        if (st.status == 0x90) b[i] = button(st.d1, c);
        else if (st.status == 0x80) button(st.d1, 0);
    }
}

static int is_private(snd_rawmidi_t *h)
{
    size_t (*sz)(void) = dlsym(RTLD_DEFAULT, "snd_rawmidi_info_sizeof");
    int (*info)(snd_rawmidi_t *, void *) = dlsym(RTLD_DEFAULT, "snd_rawmidi_info");
    const char *(*sub)(const void *) = dlsym(RTLD_DEFAULT, "snd_rawmidi_info_get_subdevice_name");
    const char *(*dev)(const void *) = dlsym(RTLD_DEFAULT, "snd_rawmidi_info_get_name");
    if (!sz || !info || !sub || !dev) return 0;
    void *ri = calloc(1, sz());
    int ok = 0;
    if (ri && info(h, ri) == 0) {
        const char *a = sub(ri), *b = dev(ri);
        ok = (a && strstr(a, "Private")) || (b && strstr(b, "Private"));
    }
    free(ri);
    return ok;
}

EXPORT int snd_rawmidi_open(snd_rawmidi_t **in, snd_rawmidi_t **out, const char *name, int mode)
{
    pthread_once(&once, load);
    if (!R.open) return -ENOSYS;
    int r = R.open(in, out, name, mode);
    if (!inerte && r >= 0 && in && *in && is_private(*in)) {
        pthread_once(&init_once, init);
        memset(&st, 0, sizeof st);
        pthread_once(&seq_once, seq_start);
        logf_("facade ouverte (%s)", name ? name : "?");
        atomic_store(&priv, *in);
    }
    return r;
}

EXPORT int snd_rawmidi_close(snd_rawmidi_t *h)
{
    pthread_once(&once, load);
    if (!R.close) return -ENOSYS;
    if (h && h == atomic_load(&priv)) atomic_store(&priv, NULL);
    return R.close(h);
}

EXPORT ssize_t snd_rawmidi_read(snd_rawmidi_t *h, void *buf, size_t n)
{
    pthread_once(&once, load);
    if (!R.read) return -ENOSYS;
    ssize_t r = R.read(h, buf, n);
    if (r > 0 && h == atomic_load(&priv)) filter(buf, (size_t)r);
    return r;
}
