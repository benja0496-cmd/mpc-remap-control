// Boutons : ecran de reglage des boutons de facade (MPC Remap Control 1.0). Ne produit aucun son.
// Les reglages vivent dans le module (boutons.conf) : le plugin les affiche et les change. Un projet recharge
// n'ecrase donc jamais les reglages : apres un chargement, c'est toujours le module qui a raison.
#include "mpc_plugin.h"
#include "table.h"
#include "poser.h"

#include <atomic>
#include <chrono>
#include <cstring>
#include <dlfcn.h>
#include <mutex>
#include <string>
#include <thread>

namespace {
enum P { kStatut = 0, kApprendre, kBouton, kAppui, kDouble, kLong, kShift, kActif, kRemettre, kToutRemettre, kListe, kOnglet, kChoixFonction, kChoixBouton,
         kBanque, kRond, kPiste, kMacro, kEtape, kVider = kEtape + NE,
         kTexte, kBus = kTexte + 2 * (4 + NM + 1),
         kLangue, kBoutonEn, kGesteEn, kEtapeEn = kGesteEn + 4, kPisteEn = kEtapeEn + NE, kNum };
// ...En : les memes choix avec les noms anglais. L'ecran montre l'un ou l'autre selon la langue.
//   // textes : 2 lignes par geste, par macro, et pour la macro affichee
enum { T_PISTES = 2, T_SORTIES = 3 };   // onglets ou l'on choisit d'abord une piste ou une sortie
constexpr int kAucun = NC + 2;   // case de repos : NC cases, Origine, Rien, aucun
using Ctl = int (*)(int, int, int, int);
int actionIndex(int id) { for (int i = 0; i < NA; ++i) if (A_ID[i] == id) return i; return 0; }
long long nowMs()
{
    using namespace std::chrono;
    return duration_cast<milliseconds>(steady_clock::now().time_since_epoch()).count();
}
} // namespace

class Boutons : public mpc::Plugin
{
public:
    Boutons() : mpc::Plugin(makeInfo())
    {
        for (auto& t : touched_) t.store(0);
        for (auto& t : pushed_) t.store(0);
        std::vector<std::string> b(B_NOM[0], B_NOM[0] + NB), a(A_NOM[0], A_NOM[0] + NA);
        add(mpc::choiceParam("statut", "Statut", {"Module absent", "Actif", "Script absent", "Désactivé", "Redémarre", "Addin Restore absent", "Autre machine"
#ifdef POSER_DOCUMENTS
            , "Dossier absent"
#endif
            }, 0));
        add(mpc::boolParam("apprendre", "Apprendre", false));
        add(mpc::choiceParam("bouton", "Bouton", b, 0));
        add(mpc::choiceParam("appui", "Appui", a, 0));
        add(mpc::choiceParam("double", "Double appui", a, 0));
        add(mpc::choiceParam("long", "Appui long", a, 0));
        add(mpc::choiceParam("shift", "Shift + bouton", a, 0));
        add(mpc::boolParam("actif", "Remappage", true));
        add(mpc::boolParam("remettre", "Remettre ce bouton", false));
        add(mpc::boolParam("tout", "Tout remettre", false));
        add(mpc::choiceParam("liste", "Liste", {"Fermée", "Boutons", "Appui", "Double appui", "Appui long", "Shift + bouton",
            "Étape 1", "Étape 2", "Étape 3", "Étape 4"
            }, 0));
        static_assert(NE == 4 && NO == 6, "listes a adapter");
        add(mpc::choiceParam("onglet", "Onglet", {"Vues", "Déplacer", "Pistes", "Sorties", "Commandes", "Macros"}, 0));
        // Cases des listes : un toucher y depose son numero, le plugin l'applique puis revient a "aucun".
        // Les cases n'ont donc jamais d'etat a redessiner (la MPC oublie de le faire sur une liste cachee).
        std::vector<std::string> c;
        for (int i = 0; i < NC; ++i) c.push_back("Case " + std::to_string(i + 1));
        c.push_back("Origine"); c.push_back("Rien"); c.push_back("-");
        b.push_back("-");
        add(mpc::choiceParam("choixf", "Choix fonction", c, kAucun));
        add(mpc::choiceParam("choixb", "Choix bouton", b, NB));
        // Deuxieme question (quelle page du mixeur ? que montrer de la piste ?), puis les macros.
        // La page de 16 pistes affichee, puis la case a entourer en rouge (0 : aucune ; sinon 1 + onglet x NC + case).
        add(mpc::choiceParam("banque", "Pistes", {"1-16", "17-32", "33-48", "49-64"}, 0));
        static_assert(NP == 64 && NBUS == 15, "pistes a adapter");
        add(mpc::intParam("rond", "Rond", 0, NO * NC, 0));
        std::vector<std::string> pistes, macros;
        for (int i = 1; i <= NP; ++i) pistes.push_back("Piste " + std::to_string(i));
        for (int i = 1; i <= NM; ++i) macros.push_back("Macro " + std::to_string(i));
        add(mpc::choiceParam("piste", "Piste", pistes, 0));
        add(mpc::choiceParam("macro", "Macro", macros, 0));
        a[0] = "Vide";
        static const char* const kIds[NE] = {"etape1", "etape2", "etape3", "etape4"};
        static const char* const kNoms[NE] = {"Etape 1", "Etape 2", "Etape 3", "Etape 4"};
        for (int i = 0; i < NE; ++i) add(mpc::choiceParam(kIds[i], kNoms[i], a, 0));
        add(mpc::boolParam("vider", "Vider la macro", false));
        // Lignes de texte libre : la valeur ne sert que de compteur, c'est le texte (formatValue) qui s'affiche.
        for (int i = kTexte; i < kBus; ++i)
        {
            const std::string n = std::to_string(i - kTexte + 1);
            noms_[i - kTexte][0] = "texte" + n;
            noms_[i - kTexte][1] = "Texte " + n;
            add(mpc::intParam(noms_[i - kTexte][0].c_str(), noms_[i - kTexte][1].c_str(), 0, 1000, 0));
        }
        add(mpc::choiceParam("bus", "Sortie", {"Submix 1", "Submix 2", "Submix 3", "Submix 4", "Submix 5", "Submix 6", "Submix 7", "Submix 8",
            "Return 1", "Return 2", "Return 3", "Return 4", "Master (1/2)", "Out 3/4", "Out 5/6"}, 0));
        add(mpc::choiceParam("langue", "Langue", {"Français", "English"}, 1));
        std::vector<std::string> be(B_NOM[1], B_NOM[1] + NB), ae(A_NOM[1], A_NOM[1] + NA), te;
        for (int i = 1; i <= NP; ++i) te.push_back("Track " + std::to_string(i));
        add(mpc::choiceParam("button", "Button", be, 0));
        static const char* const kGestes[4][2] = {{"press", "Press"}, {"doublepress", "Double press"}, {"longpress", "Long press"}, {"shiftbutton", "Shift + button"}};
        for (int g = 0; g < 4; ++g) add(mpc::choiceParam(kGestes[g][0], kGestes[g][1], ae, 0));
        ae[0] = "Empty";
        static const char* const kSteps[NE][2] = {{"step1", "Step 1"}, {"step2", "Step 2"}, {"step3", "Step 3"}, {"step4", "Step 4"}};
        for (int i = 0; i < NE; ++i) add(mpc::choiceParam(kSteps[i][0], kSteps[i][1], ae, 0));
        add(mpc::choiceParam("track", "Track", te, 0));
        ignoreUntil_.store(nowMs() + 1000);
        ready_.store(true);
        worker_ = std::thread([this] { run(); });
    }
    ~Boutons() override
    {
        stop_.store(true);
        if (worker_.joinable()) worker_.join();
        if (ctl_ && learning_) ctl_(3, 0, 0, 0);
    }

    void prepare(double, int) override { quiet(); }
    void reset() override { quiet(); }
    void process(mpc::ProcessContext&) override {}                        // silence
    void parameterChanged(int i, float) override
    {
        if (!ready_.load(std::memory_order_relaxed) || pushing() || i < 0 || i >= kNum) return;
        // Un echo tardif de l'hote juste apres notre propre mise a jour n'est pas un geste : run() recorrige l'ecran.
        const long long t = nowMs();
        // Une case touchee est toujours un geste : notre propre mise a jour n'y remet que la valeur de repos.
        const bool touche = (i == kChoixFonction && getInt(i) != kAucun) || (i == kChoixBouton && getInt(i) != NB);
        if (touche || t - pushed_[i].load() > 150) touched_[i].store(t);
    }
    bool formatValue(int i, float, std::string& out) override
    {
        if (i < kTexte || i >= kBus) return false;
        std::lock_guard<std::mutex> l(textes_);
        out = texte_[i - kTexte].empty() ? " " : texte_[i - kTexte];
        return true;
    }
    // Toujours un octet en plus : loadExtraState() est ainsi appele a chaque chargement de projet ou de preset.
    void saveExtraState(std::vector<uint8_t>& out) override { out.push_back(1); }
    void loadExtraState(const uint8_t*, size_t) override { quiet(); }

private:
    static mpc::PluginInfo makeInfo()
    {
        mpc::PluginInfo info;
        info.name = "MPC Remap Control";
        info.vendor = "ABRACADABJA";
        info.uniqueId = MPC_FOURCC(kUid[0], kUid[1], kUid[2], kUid[3]);
        info.version = 1000;
        info.isInstrument = true;
        info.numInputs = 0;
        info.numOutputs = 2;
        return info;
    }
    static constexpr char kUid[5] = "PjCn";

    static bool& pushing() { static thread_local bool p = false; return p; }
    void add(mpc::Param p) { p.automatable = false; addParam(p); }

    // Ce qui vient d'un chargement n'est pas un geste de l'utilisateur.
    void quiet()
    {
        ignoreUntil_.store(nowMs() + 400);
        for (auto& t : touched_) t.store(0);
    }
    void push(int i, int v)
    {
        if (getInt(i) == v) return;
        pushed_[i].store(nowMs());
        pushing() = true;
        set(i, (float)v);
        notifyHostParameterChanged(i);
        pushing() = false;
        touched_[i].store(0);
    }
    // Vrai une fois, 60 ms apres la derniere modification par l'utilisateur.
    bool changed(int i, long long t)
    {
        long long c = touched_[i].load();
        if (!c || t - c < 60) return false;
        return touched_[i].compare_exchange_strong(c, 0);
    }
    bool busy(int i) const { return touched_[i].load() != 0; }

    // Chaine d'une macro sur deux lignes de "large" pixels. Ce qui ne tient pas est compte : "+ 3 autres".
    void chaine(int m, int large, std::string out[2])
    {
        enum { PLUS = 24, AUTRES = 120 };
        int a[NE], n = 0, ligne = 0, x = 0;
        out[0].clear(); out[1].clear();
        for (int e = 0; e < NE; ++e) { const int id = ctl_(10, m, e, 0); if (id > 1) a[n++] = actionIndex(id); }
        if (!n) out[0] = langue_ ? "empty" : "vide";
        for (int k = 0; k < n; ++k)
        {
            const int w = A_LARGE[langue_][a[k]] + (k ? PLUS : 0);
            if (ligne == 0 && k && x + w > large) { ligne = 1; x = 0; }
            if (ligne == 1 && x + w > large - (k + 1 < n ? AUTRES : 0))
            {
                out[1] += " + " + std::to_string(n - k) + (langue_ ? " more" : n - k > 1 ? " autres" : " autre");
                return;
            }
            out[ligne] += std::string(k ? (x ? " + " : "+ ") : "") + A_COURT[langue_][a[k]];
            x += w;
        }
    }
    void textes(int rang, const std::string t[2], bool force)
    {
        for (int l = 0; l < 2; ++l)
        {
            const int i = rang * 2 + l;
            {
                std::lock_guard<std::mutex> g(textes_);
                if (texte_[i] == t[l] && !force) continue;
                texte_[i] = t[l];
            }
            push(kTexte + i, getInt(kTexte + i) >= 1000 ? 1 : getInt(kTexte + i) + 1);
            redessiner_ = true;
        }
    }
    void majTextes(bool force)
    {
        std::string t[2];
        for (int g = 0; g < 4; ++g)
        {
            const int id = ctl_(1, selected_, g, 0);
            if (id >= M_ID && id < M_ID + NM) chaine(id - M_ID, 500, t); else { t[0].clear(); t[1].clear(); }
            textes(g, t, force);
        }
        for (int m = 0; m < NM; ++m) { chaine(m, 572, t); textes(4 + m, t, force); }
        chaine(macro_, 930, t);
        textes(4 + NM, t, force);
    }

    // Numero de l'action d'une case (-1 : case vide). Pistes et Sorties : selon la piste ou la sortie choisie.
    int numero(int o, int v)
    {
        if (o == T_PISTES)
        {
            const int n = getInt(kPiste), i = v - 16;
            if (i < 0 || i >= NAP) return -1;
            const int k = ACT_PISTE[i];
            return n >= 32 ? 4096 + 16 * (n - 32) + k : k == 0 ? 65 + n : k < 8 ? 128 + n * 8 + k : 512 + n * 8 + k - 8;
        }
        if (o == T_SORTIES)
        {
            if (v >= NAB) return -1;
            const int k = ACT_BUS[v];
            return k < 8 ? 384 + getInt(kBus) * 8 + k : 512 + (32 + getInt(kBus)) * 8 + k - 8;
        }
        return CASE[o][v] ? CASE[o][v] : -1;
    }
    int actuel()
    {
        const int g = getInt(kListe) - 2;
        return g < 4 ? ctl_(1, selected_, g, 0) : ctl_(10, macro_, g - 4, 0);
    }
    int rond()                               // la case du choix actuel, si elle est sur l'onglet affiche
    {
        const int id = actuel(), o = getInt(kOnglet);
        for (int v = 0; id > 1 && v < NC; ++v) if (numero(o, v) == id) return 1 + o * NC + v;
        return 0;
    }
    // La MPC oublie de redessiner ce qui change pendant qu'une page est cachee : on renvoie ces valeurs quand elle s'affiche.
    void renvoyer(int i)
    {
        pushed_[i].store(nowMs());
        pushing() = true;
        notifyHostParameterChanged(i);
        pushing() = false;
    }
    void montrer()
    {
        push(kRond, rond());
        for (int i : {(int)kRond, (int)kBanque, (int)kPiste, (int)kPisteEn, (int)kBus}) renvoyer(i);
        redessiner_ = true;
    }
    void ouvrir()                            // la liste vient de s'ouvrir : montrer l'onglet, la piste et la sortie du choix actuel
    {
        const int id = actuel();
        push(kOnglet, A_ONGLET[actionIndex(id)]);
        int n = -1;
        if (id >= 4096) n = 32 + (id - 4096) / 16;
        else if (id >= 65 && id <= 96) n = id - 65;
        else if (id >= 128 && id < 384) n = (id - 128) / 8;
        else if (id >= 512 && id < 768) n = (id - 512) / 8;
        if (n >= 0) { push(kPiste, n); push(kPisteEn, n); push(kBanque, n / 16); }
        if (id >= 384 && id < 512) push(kBus, (id - 384) / 8);
        else if (id >= 768 && id < 888) push(kBus, (id - 512) / 8 - 32);
        montrer();
    }

    // Donne l'action au geste ou a l'etape dont la liste est ouverte.
    bool apply(int id)
    {
        const int g = getInt(kListe) - 2;
        if (g < 0) return false;
        return (g < 4 ? ctl_(2, selected_, g, id) : ctl_(11, macro_, g - 4, id)) >= 0;
    }

    void run()
    {
        int seen = -1;
        long long lookup = 0, resetAt = 0, closeAt = 0, dessin = 0;
        bool forcer = true;
        poser::faire();
        while (!stop_.load())
        {
            std::this_thread::sleep_for(std::chrono::milliseconds(30));
            const long long t = nowMs();
            if (!ctl_ && t >= lookup)
            {
                lookup = t + 1000;
                Ctl c = reinterpret_cast<Ctl>(dlsym(RTLD_DEFAULT, "bp_ctl"));
                if (c && c(0, 0, 0, 0) == 7) { ctl_ = c; seen = c(5, 0, 0, 0) >> 8; }
            }
            if (t < ignoreUntil_.load()) { closeAt = 0; push(kListe, 0); push(kRond, 0); push(kChoixFonction, kAucun); push(kChoixBouton, NB); forcer = true; continue; }
            if (!ctl_) { push(kStatut, poser::etat()); push(kApprendre, 0); push(kListe, 0); continue; }

            if (changed(kLangue, t)) { ctl_(14, getInt(kLangue), 0, 0); forcer = true; }
            langue_ = ctl_(13, 0, 0, 0) == 1;
            if (!busy(kLangue)) push(kLangue, langue_);

            // Une liste s'ouvre sur l'onglet du choix actuel, et se ferme apres un choix.
            if (changed(kListe, t))
            {
                const int g = getInt(kListe) - 2;
                if (g >= 0) ouvrir();
            }
            if (changed(kOnglet, t)) montrer();
            if (changed(kBus, t) || changed(kBanque, t) || changed(kPiste, t)) redessiner_ = true;
            if (changed(kChoixFonction, t))
            {
                const int v = getInt(kChoixFonction), o = getInt(kOnglet);
                if (v != kAucun) mpc::log("Boutons : case %d, onglet %d, liste %d", v, o, getInt(kListe));
                if (v < kAucun && getInt(kListe) >= 2 && !closeAt)
                {
                    if (v < 16 && o == T_PISTES) { push(kPiste, getInt(kBanque) * 16 + v); push(kPisteEn, getInt(kPiste)); }
                    else
                    {
                        const int id = v >= NC ? v - NC : numero(o, v);         // 0 Origine, 1 Rien ; case vide = -1
                        if (id >= 0 && apply(id)) closeAt = t + 150;
                    }
                }
                push(kChoixFonction, kAucun);
            }
            if (changed(kChoixBouton, t))
            {
                const int v = getInt(kChoixBouton);
                if (v != NB) mpc::log("Boutons : bouton %d, liste %d", v, getInt(kListe));
                if (v < NB && getInt(kListe) == 1 && !closeAt) { selected_ = v; closeAt = t + 150; }
                push(kChoixBouton, NB);
            }
            if (closeAt && t >= closeAt) { closeAt = 0; push(kRond, 0); push(kListe, 0); }
            if (!closeAt && getInt(kListe) >= 2 && getInt(kListe) < 6 + NE && !busy(kListe) && !busy(kOnglet)) push(kRond, rond());

            if (changed(kApprendre, t)) { learning_ = getBool(kApprendre); ctl_(3, learning_, 0, 0); }
            if (changed(kBouton, t)) { selected_ = getInt(kBouton); for (int g = 0; g < 4; ++g) touched_[kAppui + g].store(0); }
            const int l = ctl_(5, 0, 0, 0);
            if (learning_ && (l >> 8) != seen) { selected_ = l & 255; if (getInt(kListe) != 0) closeAt = t; }
            seen = l >> 8;
            if (!busy(kBouton)) push(kBouton, selected_);

            const int b = selected_;
            if (!busy(kBouton))
                for (int g = 0; g < 4; ++g)
                    if (changed(kAppui + g, t)) ctl_(2, b, g, A_ID[getInt(kAppui + g)]);
            if (changed(kActif, t)) ctl_(9, getBool(kActif), 0, 0);
            if (changed(kRemettre, t) && getBool(kRemettre)) { ctl_(6, b, 0, 0); resetAt = t + 400; }
            if (changed(kToutRemettre, t) && getBool(kToutRemettre)) { ctl_(7, 0, 0, 0); resetAt = t + 400; }
            if (resetAt && t >= resetAt) { resetAt = 0; push(kRemettre, 0); push(kToutRemettre, 0); push(kVider, 0); }

            if (changed(kMacro, t)) { macro_ = getInt(kMacro); for (int e = 0; e < NE; ++e) touched_[kEtape + e].store(0); }
            if (!busy(kMacro)) push(kMacro, macro_);
            if (changed(kVider, t) && getBool(kVider)) { ctl_(12, macro_, 0, 0); resetAt = t + 400; }
            if (!busy(kMacro))
                for (int e = 0; e < NE; ++e)
                {
                    if (changed(kEtape + e, t)) ctl_(11, macro_, e, A_ID[getInt(kEtape + e)]);   // refuse une macro
                    if (!busy(kEtape + e)) push(kEtape + e, actionIndex(ctl_(10, macro_, e, 0)));
                }

            // Les memes choix pour l'ecran anglais.
            push(kBoutonEn, selected_);
            push(kPisteEn, getInt(kPiste));
            for (int g = 0; g < 4; ++g) push(kGesteEn + g, actionIndex(ctl_(1, selected_, g, 0)));
            for (int e = 0; e < NE; ++e) push(kEtapeEn + e, actionIndex(ctl_(10, macro_, e, 0)));

            // L'ecran suit le module, sauf sur ce que l'utilisateur est en train de changer.
            const int etat = ctl_(8, 0, 0, 0);
            push(kStatut, etat);
            if (!busy(kActif)) push(kActif, etat != 3);
            if (!busy(kApprendre)) { learning_ = ctl_(4, 0, 0, 0) != 0; push(kApprendre, learning_); }
            if (!resetAt) { if (!busy(kRemettre)) push(kRemettre, 0); if (!busy(kToutRemettre)) push(kToutRemettre, 0); if (!busy(kVider)) push(kVider, 0); }
            if (!busy(kBouton))
                for (int g = 0; g < 4; ++g)
                    if (!busy(kAppui + g)) push(kAppui + g, actionIndex(ctl_(1, b, g, 0)));

            // Les chaines des macros. MPC ne relit un texte que si on le lui demande : une fois par changement, pas plus.
            majTextes(forcer);
            forcer = false;
            if (redessiner_ && t - dessin >= 150) { redessiner_ = false; dessin = t; requestDisplayUpdate(); }
        }
    }

    std::atomic<long long> touched_[kNum], pushed_[kNum];
    std::atomic<long long> ignoreUntil_{0};
    std::atomic<bool> stop_{false}, ready_{false};
    Ctl ctl_ = nullptr;
    bool learning_ = false;
    int langue_ = 1, selected_ = 0, macro_ = 0;
    std::mutex textes_;
    std::string texte_[kBus - kTexte], noms_[kBus - kTexte][2];
    bool redessiner_ = false;
    std::thread worker_;
};

// Le SDK coupe les textes a 31 caracteres ; la MPC en lit 99. On repond donc nous-memes pour les lignes de texte.
static AEffectDispatcherProc g_sdk = nullptr;
static VstIntPtr repondre(AEffect* e, VstInt32 op, VstInt32 i, VstIntPtr v, void* ptr, float f)
{
    std::string t;
    if (op != effGetParamDisplay || !ptr || i < kTexte || i >= kBus) return g_sdk(e, op, i, v, ptr, f);
    static_cast<Boutons*>(static_cast<mpc::Plugin*>(e->object))->formatValue(i, 0, t);
    size_t n = t.size();
    if (n > 98) { n = 98; while (n && (static_cast<unsigned char>(t[n]) & 0xC0) == 0x80) --n; }   // jamais au milieu d'une lettre
    std::memcpy(ptr, t.data(), n);
    static_cast<char*>(ptr)[n] = 0;
    return 0;
}
extern "C" MPC_EXPORT AEffect* VSTPluginMain(audioMasterCallback host)
{
    if (host != nullptr && host(nullptr, audioMasterVersion, 0, 0, nullptr, 0.0f) == 0) return nullptr;
    AEffect* e = mpc::detail::createEffect(new Boutons(), host);
    if (e) { g_sdk = e->dispatcher; e->dispatcher = repondre; }
    return e;
}
