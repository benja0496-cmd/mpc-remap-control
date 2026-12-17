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

namespace poser {
enum { ABSENT = 0, REDEMARRER = 4, SANS_RESTORE = 5, AUTRE_MACHINE = 6 };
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
    if (access((src + "boutons_pistes.bin").c_str(), R_OK)) return;
    std::string cartes;
    if (!lire("/proc/asound/cards", cartes) || cartes.find("MPC LIVE III") == std::string::npos) { memo() = AUTRE_MACHINE; return; }
    const std::string dst = "/data/mpc-addins/boutons-pistes/";
    mkdir("/data/mpc-addins", 0755);
    mkdir("/data/mpc-addins/boutons-pistes", 0755);
    // Le module en dernier : s'il est la, tout le reste y est deja.
    if (!copier(src + "boutonsPistes.lua", dst + "boutonsPistes.lua", 0644) || !copier(src + "boutonsPistes.ini", dst + "boutonsPistes.ini", 0644) ||
        !copier(src + "retirer.sh", dst + "retirer.sh", 0755) || !copier(src + "boutons_pistes.bin", dst + "boutons_pistes.so", 0755))
        return;
    sync();
    memo() = SANS_RESTORE;
    for (const char* r : {"/nvme", "/sdcard", "/data/UserData", "/storage"})
        if (!access((std::string(r) + "/MPC Documents/Devices/Addin Restore/addin_restore.lua").c_str(), R_OK)) memo() = REDEMARRER;
}
} // namespace poser
