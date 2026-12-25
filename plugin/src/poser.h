// Version a copier (sans installateur) : le dossier du plugin contient Module/, que le plugin pose dans /data/mpc-addins.
// Au prochain allumage, Addin Restore (Open MPC) charge le module, et le module met son script dans MPC Documents/Devices.
// Rien n'est lance ni redemarre ici. Sans dossier Module/ (version avec installateur), rien n'est fait.
#pragma once
#include <cstdio>
#include <cstring>
#include <dlfcn.h>
#include <string>
#include <sys/stat.h>
#include <unistd.h>
#include <utility>
#include <vector>

namespace poser {
enum { ABSENT = 0, REDEMARRER = 4, SANS_RESTORE = 5, AUTRE_MACHINE = 6, SANS_DOSSIER = 7 };
inline int& memo() { static int e = ABSENT; return e; }
inline int etat() { return memo(); }

inline bool lire(const std::string& p, std::string& out)
{
    FILE* f = std::fopen(p.c_str(), "re");
    if (!f) return false;
    out.clear();
    char t[4096];
    size_t k;
    while ((k = std::fread(t, 1, sizeof t, f)) > 0) out.append(t, k);
    const bool ok = !std::ferror(f) && !out.empty();
    std::fclose(f);
    return ok;
}

// Ecrit a cote puis renomme : le fichier n'est jamais a moitie ecrit, et un module deja charge n'est pas touche.
inline bool copier(const std::string& de, const std::string& vers, mode_t mode)
{
    std::string a, b;
    if (!lire(de, a)) return false;
    if (lire(vers, b) && a == b) return true;
    const std::string tmp = vers + ".new";
    FILE* f = std::fopen(tmp.c_str(), "we");
    if (!f) return false;
    bool ok = std::fwrite(a.data(), 1, a.size(), f) == a.size() && !std::fflush(f) && !fsync(fileno(f));
    ok = !std::fclose(f) && ok && !chmod(tmp.c_str(), mode) && !std::rename(tmp.c_str(), vers.c_str());
    if (!ok) unlink(tmp.c_str());
    return ok;
}

#ifdef POSER_DOCUMENTS                        // machines 32 bits : table.h dit laquelle
// Le bon modele, et MockbaMod absent. ABSENT : tout va bien.
inline int machine()
{
    std::string t;
    if (!access("/dev/shm/.mmPath", F_OK)) return SANS_RESTORE;                     // affiche "MockbaMod"
    if (!lire("/sys/firmware/devicetree/base/inmusic,product-code", t)) t.clear();
    t = " " + std::string(t.c_str()) + " ";
    if (t.size() > 2 && std::strstr(POSER_CODES, t.c_str())) return ABSENT;
#ifdef POSER_CARTE
    std::string c;
    if (lire("/proc/asound/cards", c) && c.find(POSER_CARTE) != std::string::npos) return ABSENT;
#endif
    return AUTRE_MACHINE;
}

// Tous les ".../MPC Documents/Devices" (ou Force Documents) : aux endroits connus, sinon a la racine de chaque disque monte.
// Une machine peut en avoir deux ; on les sert tous, MPC ignore un script en double.
inline std::vector<std::string> documents()
{
    std::vector<std::string> l;
    std::vector<std::pair<dev_t, ino_t>> vus;
    auto voir = [&](const std::string& racine) {
        const std::string d = racine + "/" POSER_DOCUMENTS;
        struct stat s;
        if (stat(d.c_str(), &s) || !S_ISDIR(s.st_mode) || access(d.c_str(), W_OK)) return;
        for (const auto& v : vus) if (v.first == s.st_dev && v.second == s.st_ino) return;   // le meme par un autre chemin
        vus.emplace_back(s.st_dev, s.st_ino);
        mkdir((d + "/Devices").c_str(), 0755);
        l.push_back(d + "/Devices");
    };
    for (const char* r : {"/sdcard", "/nvme", "/storage", "/data/UserData", "/data", "/media/az01-internal", "/media/az01-internal-sd"}) voir(r);
    if (!l.empty()) return l;
    if (FILE* f = std::fopen("/proc/mounts", "re")) {
        char ligne[1024], ou[512];
        while (std::fgets(ligne, sizeof ligne, f)) if (std::sscanf(ligne, "%*s %511s", ou) == 1 && !std::strchr(ou, '\\')) voir(std::strcmp(ou, "/") ? ou : "");
        std::fclose(f);
    }
    return l;
}

inline bool ecrire(const std::string& vers, const std::vector<std::string>& l)   // la liste, pour le module et retirer.sh
{
    FILE* f = std::fopen(vers.c_str(), "we");
    if (!f) return false;
    for (const auto& d : l) std::fprintf(f, "%s\n", d.c_str());
    return !std::fclose(f);
}

// Le script qui recharge les modules a l'allumage (Addin Restore). S'il y est deja, quel qu'il soit, on n'y touche pas,
// sauf si c'est nous qui l'avons mis (fichier mpc-remap-control.txt).
inline bool redemarrage(const std::string& src, const std::string& docs)
{
    const std::string d = docs + "/Addin Restore/", nous = d + "mpc-remap-control.txt";
    if (!access((d + "addin_restore.lua").c_str(), F_OK) && access(nous.c_str(), F_OK)) return true;
    mkdir((docs + "/Addin Restore").c_str(), 0755);
    return copier(src + "Restore/mpc-remap-control.txt", nous, 0644) && copier(src + "Restore/addin_restore.bin", d + "addin_restore.so", 0755) &&
           copier(src + "Restore/addin_restore.lua", d + "addin_restore.lua", 0644) && copier(src + "Restore/addin_restore.ini", d + "addin_restore.ini", 0644);
}
#endif

inline void faire()
{
    char exe[256];
    const ssize_t k = readlink("/proc/self/exe", exe, sizeof exe - 1);
    if (k <= 0) return;
    exe[k] = 0;
    const char* nom = std::strrchr(exe, '/');
    if (!nom || std::strcmp(nom, "/MPC")) return;             // seulement dans le programme MPC
    Dl_info d;
    if (!dladdr(reinterpret_cast<void*>(&faire), &d) || !d.dli_fname) return;
    std::string ici = d.dli_fname;                            // .../<dossier du plugin>/VST/boutons-arm64.so
    for (int i = 0; i < 2; ++i) { const size_t p = ici.rfind('/'); if (p == std::string::npos) return; ici.resize(p); }
    const std::string src = ici + "/Module/";
#ifdef POSER_DOCUMENTS                        // dit aussi pour la version du catalogue, sans dossier Module/
    const int refus = machine();
    if (refus != ABSENT) { memo() = refus; return; }
#endif
    if (access((src + "boutons_pistes.bin").c_str(), R_OK)) return;
#ifdef POSER_DOCUMENTS
    const std::vector<std::string> docs = documents();
    if (docs.empty()) { memo() = SANS_DOSSIER; return; }
#else
    std::string cartes;
    if (!lire("/proc/asound/cards", cartes) || cartes.find("MPC LIVE III") == std::string::npos) { memo() = AUTRE_MACHINE; return; }
#endif
    const std::string dst = "/data/mpc-addins/boutons-pistes/";
    mkdir("/data/mpc-addins", 0755);
    mkdir("/data/mpc-addins/boutons-pistes", 0755);
    // Le module en dernier : s'il est la, tout le reste y est deja.
    if (!copier(src + "boutonsPistes.lua", dst + "boutonsPistes.lua", 0644) || !copier(src + "boutonsPistes.ini", dst + "boutonsPistes.ini", 0644) ||
        !copier(src + "retirer.sh", dst + "retirer.sh", 0755) || !copier(src + "boutons_pistes.bin", dst + "boutons_pistes.so", 0755))
        return;
#ifdef POSER_DOCUMENTS
    if (!ecrire(dst + "dossiers.txt", docs)) return;
    bool un = false;
    for (const auto& d : docs) un = redemarrage(src, d) || un;
    if (!un) return;
    sync();
    memo() = REDEMARRER;
#else
    sync();
    memo() = SANS_RESTORE;
    for (const char* r : {"/nvme", "/sdcard", "/data/UserData", "/storage"})
        if (!access((std::string(r) + "/MPC Documents/Devices/Addin Restore/addin_restore.lua").c_str(), R_OK)) memo() = REDEMARRER;
#endif
}
} // namespace poser
