-- boutonsPistes (MPC Remap Control 1.0) : execute les actions des boutons de la facade MPC Live III.
-- Le module boutons_pistes.so reconnait les gestes et envoie le numero de l'action en CC 110 (canal 16) sur le port
-- virtuel "Boutons Pistes" (CC 111 avant, pour les numeros de 128 et plus ; CC 112 : nombre d'etapes d'une macro). Les reglages se font dans le plugin "Boutons". Les numeros viennent de spec.py.

local CANAL = 15            -- canal 16 (numerote a partir de 0)
local SIGNE_DE_VIE = 119
local TICK = 20             -- ms
local ATTENTE = 8           -- ticks laisses a MPC pour changer de piste (160 ms)

local VUES = {
  [10] = "Main Mode",
  [11] = "Track Edit",
  [12] = "Track Mixer",
  [13] = "Pad Mixer",
  [14] = "Arrange",
  [15] = "Clip Matrix",
  [16] = "Clip Editor",
  [17] = "Grid View",
  [18] = "Step Sequencer",
  [19] = "List Edit",
  [20] = "Q-Link Edit",
  [21] = "MIDI Learn",
  [22] = "MIDI Control",
  [23] = "Browser",
  [24] = "Sampler",
  [25] = "Sample Edit",
  [26] = "Sounds",
  [27] = "Looper",
  [28] = "Song",
  [29] = "Next Sequence",
  [30] = "Track Mute",
  [31] = "Pad Mute",
  [32] = "XYFX",
  [33] = "Input",
  [34] = "Navigate",
}

local ticks = 0
local file = 0              -- pas restants, un par un (negatif : vers la gauche)
local attente = nil         -- { depuis = index avant le pas, pas = +1/-1, fin = tick limite }
local saut = nil            -- { but = index vise, fin = tick limite }
local annonce = false
local erreurVue = false

local anglais = nil           -- langue de l'ecran du plugin, donnee par le module (CC 113)
local function dire(fr, en)
  pcall(function() mpc.ui.ShowTUIFeedback(anglais and en or fr) end)
end

local function erreur(ou, e)
  print("[boutonsPistes] ERREUR " .. ou .. " : " .. tostring(e))
  if not erreurVue then
    erreurVue = true
    dire("ERREUR MPC Remap : " .. ou, "MPC Remap ERROR: " .. ou)
  end
end

local function essayer(ou, f)
  local ok, r = pcall(f)
  if not ok then erreur(ou, r); return nil, false end
  return r, true
end

local verif = nil           -- { nom = vue demandee, fin = tick, secours = deja essaye }

local function modeActuel()
  local ok, v = pcall(function() return mpc.engineMode.CurrentMode.value end)
  if ok and type(v) == "string" then return v end
  return nil
end

local function ouvrir(nom)
  essayer("vue " .. nom, function() mpc.engineMode.RequestModeChange(nom) end)
  verif = { nom = nom, fin = ticks + 10 }
end

local function verifier()
  if not verif or ticks < verif.fin then return end
  local v, m = verif, modeActuel()
  verif = nil
  if not m or m == v.nom then return end
  if v.nom == "Clip Matrix" and not v.secours then
    essayer("bouton Matrix", function() mpc.controlSurface.matrix.Press() end)
    verif = { nom = v.nom, fin = ticks + 10, secours = true }
    return
  end
  if v.nom == "Track Mixer" and not v.secours then
    essayer("bouton Mixer", function() mpc.controlSurface.mix.Press() end)
    verif = { nom = v.nom, fin = ticks + 10, secours = true }
    return
  end
  print("[boutonsPistes] vue demandee : " .. v.nom .. ", vue affichee : " .. m)
end

local function index()
  local ok, v = pcall(function() return mpc.tracks.currentTrack.Index.value end)
  if ok and type(v) == "number" then return math.floor(v) end
  return nil
end

local function nombre()     -- nombre de pistes, ou nil si MPC ne le donne pas
  for _, nom in ipairs({ "GetCount", "SizeNormalTracks" }) do
    local ok, n = pcall(function() return mpc.tracks[nom]() end)
    if ok and type(n) == "number" and n > 0 then return math.floor(n) end
  end
  return nil
end

local function avancer()
  if saut then
    local i = index()
    if i ~= saut.but and ticks < saut.fin then return end
    -- MPC est arrive ailleurs que prevu : on termine pas a pas
    if i and i ~= saut.but then file = file + math.max(-16, math.min(16, saut.but - i)) end
    saut = nil
  end
  if attente then
    local i = index()
    if i and i ~= attente.depuis then
      attente = nil
    elseif ticks < attente.fin then
      return
    else
      if i then file = 0 end          -- rien n'a bouge : bout de la liste
      attente = nil
    end
  end
  if file == 0 then return end
  local i = index()
  if file < 0 and i and i <= 0 then file = 0; return end
  local _, ok
  local pas = file > 0 and 1 or -1
  if file > 0 then
    _, ok = essayer("suivante", function() mpc.tracks.currentTrack.Next() end)
    file = file - 1
  else
    _, ok = essayer("precedente", function() mpc.tracks.currentTrack.Previous() end)
    file = file + 1
  end
  if not ok then file = 0; return end
  attente = { depuis = i, pas = pas, fin = ticks + ATTENTE }
end

local function sauter(d)
  local i = index()
  if not i then file = file + d; return end
  local enCours = (attente and attente.depuis == i) and attente.pas or 0   -- pas pas encore visible
  local but = (saut and saut.but or i + enCours + file) + d
  local n = nombre()
  if but < 0 then but = 0 end
  if n and but > n - 1 then but = math.max(n - 1, 0) end
  file = 0
  attente = nil
  if but == i then saut = nil; return end
  if not n and d > 0 then file = but - i; saut = nil; return end   -- fin inconnue : pas a pas
  local _, ok = essayer("saut", function() mpc.clipMatrix.SelectTrack(but) end)
  if ok then saut = { but = but, fin = ticks + ATTENTE } else saut = nil; file = but - i end
end

local function aller(but)    -- piste absolue, numerotee a partir de 0
  local n = nombre()
  if n and but > n - 1 then
    dire("Piste " .. (but + 1) .. " : absente", "Track " .. (but + 1) .. ": not in this project")
    return false
  end
  file, attente, saut = 0, nil, nil
  local _, ok = essayer("piste", function() mpc.clipMatrix.SelectTrack(but) end)
  return ok
end

-- Master et Submix : pas de fonction documentee pour les choisir. On essaie plusieurs methodes, et apres chacune
-- on lit le nom de la piste courante. Le journal dit laquelle a marche.
local ouvrirMixer           -- definie plus bas
local MASTER, RETURN1 = { "master", "main", "output" }, { "return 1", "ret 1" }
local BUS = {
  [61] = { titre = "Master", mots = MASTER, touche = 2 },      -- touche : sous-vue du mixeur (F2 Pan/Volume, F4 Effets)
  [62] = { titre = "Master", mots = MASTER, touche = 4 },
  [63] = { titre = "Return 1", mots = RETURN1, touche = 2 },
  [64] = { titre = "Return 1", mots = RETURN1, touche = 4 },
  [58] = { titre = "Master", mots = MASTER, vue = "Track Mixer" },
  [60] = { titre = "Submix 1", mots = { "submix 1", "submix" }, vue = "Track Mixer" },
}
-- Place de chaque sortie dans le mixeur, de gauche a droite : Submix 1 a 8, Return 1 a 4, puis sorties 1/2, 3/4, 5/6.
-- Rend place -> { rang, nom } et nom -> place, d'apres le type des pistes de sortie (ou leur nom si le type manque).
local DEBUT = { Submix = 0, Send = 8, Output = 12 }
local FIN = { Submix = 8, Send = 12, Output = 15 }
local function sorties()
  local parPlace, parNom, vus = {}, {}, { Submix = 0, Send = 0, Output = 0 }
  local ok, n = pcall(function() return mpc.tracks.SizeMasterTracks() end)
  for i = 0, math.min(ok and type(n) == "number" and n or 0, 64) - 1 do
    local bon, nom = pcall(function() return mpc.tracks.masterTracks[i].Name.value end)
    local bonT, t = pcall(function() return mpc.tracks.masterTracks[i].Type.value end)
    if bon and type(nom) == "string" and nom ~= "" then
      if not bonT or not DEBUT[t] then
        local m = nom:lower()
        t = m:find("submix", 1, true) and "Submix" or (m:find("return", 1, true) or m:find("send", 1, true)) and "Send" or "Output"
      end
      local place = DEBUT[t] + vus[t]
      vus[t] = vus[t] + 1
      if place < FIN[t] then parPlace[place], parNom[nom] = { rang = i, nom = nom }, place end
    end
  end
  return parPlace, parNom
end

local function defSortie(place, d)      -- d : 0 afficher, 1 pan/volume, 2 a 5 effet 1 a 4
  local def = { place = place }
  if place < 8 then def.titre = "Submix " .. (place + 1); def.mots = { "submix " .. (place + 1) }
  elseif place < 12 then def.titre = "Return " .. (place - 7); def.mots = { "return " .. (place - 7) }
  elseif place == 12 then def.titre, def.mots = "Master", MASTER
  elseif place == 13 then def.titre, def.mots = "Out 3/4", { "3/4", "3,4", "3-4" }
  else def.titre, def.mots = "Out 5/6", { "5/6", "5,6", "5-6" } end
  if d == 0 then def.vue = "Track Mixer" elseif d == 1 then def.touche = 2 else def.slot = d - 1 end
  return def
end

local effetSortie           -- definie plus bas
local bus = nil             -- { def, rang, nom, essais, k, fin, pas }

local function nomCourant()
  local ok, v = pcall(function() return mpc.tracks.currentTrack.Name.value end)
  if ok and type(v) == "string" then return v end
  return ""
end

local function tailleBus(nom)
  local ok, n = pcall(function() return mpc.tracks[nom]() end)
  if ok and type(n) == "number" and n > 0 then return math.floor(n) end
  return nil
end

local function trouverBus(mots)  -- rang (a partir de 0) et nom exact, parmi les pistes de sortie
  local noms = {}
  for i = 0, math.min(tailleBus("SizeMasterTracks") or 0, 64) - 1 do
    local ok, v = pcall(function() return mpc.tracks.masterTracks[i].Name.value end)
    if ok and type(v) == "string" then noms[i] = v end
  end
  local liste = {}
  for i = 0, 63 do if noms[i] then liste[#liste + 1] = i .. "=" .. noms[i] end end
  print("[boutonsPistes] pistes de sortie : " .. table.concat(liste, ", "))
  for _, mot in ipairs(mots) do
    for i = 0, 63 do
      if noms[i] and noms[i]:lower():find(mot, 1, true) then return i, noms[i] end
    end
  end
  return nil, nil
end

local function surBus()
  local nom = nomCourant()
  if bus.nom then return nom == bus.nom end
  for _, mot in ipairs(bus.def.mots) do
    if nom:lower():find(mot, 1, true) then return true end
  end
  return false
end

local function allerBus(def)
  file, attente, saut = 0, nil, nil
  local rang, nom
  if def.place then
    local s = sorties()[def.place]
    if s then rang, nom = s.rang, s.nom end
  end
  if not rang then rang, nom = trouverBus(def.mots) end
  bus = { def = def, rang = rang, nom = nom, k = 0, fin = ticks, essais = {}, depart = index() }
  local e = bus.essais
  if rang then
    e[#e + 1] = { "masterClipMatrix", function() mpc.masterClipMatrix.SelectTrack(rang) end }
    e[#e + 1] = { "SetCurrentTrack", function()
      mpc.tracks.SetCurrentTrack((tailleBus("SizeNormalTracks") or error("nombre inconnu")) + rang) end }
  end
  e[#e + 1] = { "pas a pas", nil }
end

local function finBus(ok)
  local b = bus
  bus = nil
  print("[boutonsPistes] " .. b.def.titre .. " : " .. (ok and "trouve" or "introuvable") .. ", piste : " .. nomCourant())
  if ok and b.def.slot then
    effetSortie(b.def, nomCourant(), b.essais[math.max(b.k, 1)][2])
  elseif ok and b.def.touche then
    ouvrirMixer(b.def.touche)
  elseif ok then
    ouvrir(b.def.vue)
  else
    dire(b.def.titre .. " : introuvable", b.def.titre .. ": not found")
    if b.depart and index() ~= b.depart then   -- on revient a la piste de depart
      pcall(function() mpc.clipMatrix.SelectTrack(b.depart) end)
    end
  end
end

local function avancerBus()
  if not bus then return end
  if surBus() then finBus(true); return end
  if bus.pas then            -- dernier recours : de piste en piste jusqu'au nom cherche
    local i = index()
    if i == bus.pas.depuis and ticks < bus.pas.fin then return end
    if i == bus.pas.depuis or bus.pas.reste == 0 then finBus(false); return end
    bus.pas = { depuis = i, fin = ticks + 12, reste = bus.pas.reste - 1 }
    if not pcall(function() mpc.tracks.currentTrack.Next() end) then finBus(false) end
    return
  end
  if ticks < bus.fin then return end
  bus.k = bus.k + 1
  local e = bus.essais[bus.k]
  if not e[2] then
    bus.pas = { depuis = nil, fin = ticks, reste = 96 }
    return
  end
  local ok, err = pcall(e[2])
  print("[boutonsPistes] essai " .. e[1] .. " : " .. (ok and "envoye" or tostring(err)))
  bus.fin = ticks + (ok and 10 or 0)
end

-- Onglets du mixeur : touches de fonction F1 a F5 de MPC (Volume, Pan/Volume, Send, Effets, I/O).
-- TOUCHER = true : toucher l'onglet a l'ecran au lieu de la touche de fonction.
local TOUCHER = false
local MIXER = { [35] = 1, [36] = 2, [37] = 3, [38] = 4, [39] = 5 }
local onglet = nil          -- { n = touche, fin = tick limite, pret = tick ou appuyer }

function ouvrirMixer(n)
  local deja = modeActuel() == "Track Mixer"
  if not deja then ouvrir("Track Mixer") end
  onglet = { n = n, fin = ticks + 60, pret = deja and ticks or nil }
end

local function avancerOnglet()
  if not onglet then return end
  if modeActuel() ~= "Track Mixer" then      -- jamais d'appui dans une autre vue
    onglet.pret = nil
    if ticks >= onglet.fin then
      print("[boutonsPistes] mixeur pas ouvert, vue : " .. tostring(modeActuel()))
      onglet = nil
    end
    return
  end
  if not onglet.pret then onglet.pret = ticks + 8; return end   -- le temps que l'ecran s'affiche
  if ticks < onglet.pret then return end
  -- Une fenetre encore ouverte (un effet) prendrait la touche a la place du mixeur.
  local lu, f = pcall(function() return mpc.engineMode.CurrentPopup.value end)
  if lu and type(f) == "string" and f ~= "No Popup" then
    if ticks >= onglet.fin then print("[boutonsPistes] onglet mixeur : fenetre ouverte " .. f); onglet = nil end
    return
  end
  local n = onglet.n
  onglet = nil
  essayer("onglet mixeur " .. n, function()
    if TOUCHER then
      local x, y = math.floor(1280 / 6 * (n - 0.5)), 769
      mpc.tui.MouseDown(x, y)
      mpc.tui.MouseUp(x, y)
    else
      local touche = mpc.controlSurface["fKey" .. n]
      touche.Press()
      touche.Release()
    end
  end)
end

-- Fenetres : celle d'un effet couvre le mixeur, il faut la fermer avant de toucher autre chose.
local FENETRE_EFFET = "Insert Effect Parameter Edit"
local fenetreOuverte = nil  -- fenetre apparue apres notre toucher (effet, ou choix d'un effet si l'emplacement est vide)

local function fenetre()    -- nom de la fenetre ouverte, "" s'il n'y en a pas, nil si MPC ne le dit pas
  local ok, v = pcall(function() return mpc.engineMode.CurrentPopup.value end)
  if not ok or type(v) ~= "string" then return nil end
  return v == "No Popup" and "" or v
end

local function fermerFenetre()
  local f = fenetre()
  if f and f ~= "" and (f == FENETRE_EFFET or f == fenetreOuverte) then
    essayer("fermer la fenetre", function() mpc.ui.popups.CloseCurrentPopup() end)
  end
  fenetreOuverte = nil
end

-- Doigt virtuel, sur l'ecran de 1280 x 800. Il se pose a un tick et se leve au suivant.
local doigt = nil           -- { x, y, dx = reste a glisser, tenir = ticks avant de lever }

local function toucher(x, y, dx)
  local _, ok = essayer("toucher", function() mpc.tui.MouseDown(x, y) end)
  if ok then doigt = { x = x, y = y, dx = dx or 0, tenir = dx and 6 or 1 } end
end

local function lever()
  if not doigt then return end
  local d = doigt
  doigt = nil
  pcall(function() mpc.tui.MouseUp(d.x, d.y) end)
end

local function avancerDoigt()
  if not doigt then return end
  local d = doigt
  if d.dx ~= 0 then         -- glisse lentement : un geste rapide ferait defiler jusqu'aux sorties
    local p = math.max(-40, math.min(40, d.dx))
    d.x, d.dx = d.x + p, d.dx - p
    if not pcall(function() mpc.tui.MouseDrag(d.x, d.y) end) then d.dx = 0 end
    return
  end
  d.tenir = d.tenir - 1
  if d.tenir < 0 then lever() end
end

-- Piste + affichage (son plugin, ou un de ses 4 effets).
-- Effet : vue Effets du mixeur, 8 colonnes de 160 px, emplacements les uns sous les autres (positions du manuel 3.10).
-- MPC ne dit pas quelle colonne montre la piste. On touche donc le nom d'une voisine, on lit la piste obtenue, on en
-- deduit la colonne, on touche le nom de la bonne piste et on ne touche l'effet que si MPC confirme que c'est elle.
local Y_NOM, Y_ONGLETS, Y_VIDE = 60, 771, 700
local function xCol(c) return 80 + 160 * c end
local function ySlot(n) return 368 + math.floor(86.5 * (n - 1)) end
local effet = nil           -- { but, slot, quoi, etape, fin, base, essais, col, avant }

-- e.nom : une sortie, reconnue par son nom ; sinon une piste, reconnue par son numero.
local function dessus(e)
  if e.nom then return nomCourant() == e.nom end
  return index() == e.but + e.base
end

local function ecart(e, i)               -- colonnes entre la piste affichee (index i) et celle qu'on cherche
  if not e.nom then return e.but + e.base - i end
  local place = e.places[nomCourant()]
  if not place then place = i - (tailleBus("SizeNormalTracks") or i + 1) end   -- une piste : a gauche des sorties
  return e.place - place
end

local function choisir(e)
  if e.nom then pcall(e.choix) else pcall(function() mpc.clipMatrix.SelectTrack(e.but) end) end
end

local ANGLAIS = {
  ["piste introuvable"] = "track not found", ["une fenetre est ouverte"] = "close the open window first",
  ["mixeur pas ouvert"] = "mixer did not open", ["a toucher a l'ecran"] = "tap it on the screen",
  ["rien ne s'est ouvert"] = "nothing opened", ["vue changee"] = "view changed",
}
local function finEffet(message)
  local e = effet
  effet = nil
  lever()
  if not message then return end
  print("[boutonsPistes] effet " .. e.slot .. " de " .. e.titre .. " : " .. message .. ", vue "
    .. tostring(modeActuel()) .. ", fenetre " .. tostring(fenetre()) .. ", piste " .. tostring(index()))
  if e.touche then choisir(e) end
  dire("Effet " .. e.slot .. " : " .. message, "Effect " .. e.slot .. ": " .. (ANGLAIS[message] or message))
end

local function afficher(but, d, vue)     -- d : 1 plugin, 2 a 5 effet 1 a 4 ; vue : page du mixeur (1 a 5)
  if not aller(but) then return end
  effet = { titre = "Piste " .. (but + 1), but = but, slot = d - 1, vue = vue, etape = "piste", fin = ticks + 12, base = 0, essais = 0 }
end

function effetSortie(def, nom, choix)
  local _, places = sorties()
  if not places[nom] then places[nom] = def.place end
  effet = { titre = def.titre, nom = nom, place = def.place, places = places, slot = def.slot, etape = "piste", fin = ticks + 12,
    base = 0, essais = 0, choix = choix or function() end }
end

local ETAPES = {}

function ETAPES.piste(e)                 -- la piste est-elle choisie ?
  local i = index()
  if not e.nom and i ~= e.but then
    if ticks < e.fin then return end
    if i == e.but + 1 then e.base = 1    -- index compte a partir de 1
    else finEffet("piste introuvable"); return end
  end
  if e.vue then effet = nil; ouvrirMixer(e.vue); return end
  if e.slot == 0 then effet = nil; ouvrir("Track Edit"); return end
  if fenetre() == "" or fenetre() == nil then
    ouvrirMixer(4)
    e.etape = "mixeur"
  elseif ticks >= e.fin + 20 then finEffet("une fenetre est ouverte") end
end

function ETAPES.mixeur(e)                -- le mixeur est-il sur sa vue Effets ?
  if onglet then return end
  if modeActuel() ~= "Track Mixer" then finEffet("mixeur pas ouvert"); return end
  if not e.pret then e.pret = ticks + 8 end
  if ticks < e.pret then return end
  if not e.nom and nombre() == 1 then e.col, e.etape = 0, "slot"; return end
  local c = e.nom and 4 or math.min(e.but, 7)
  e.voisines = c > 0 and { c - 1, c < 7 and c + 1 or c - 2 } or { 1, 2 }
  e.k, e.etape = 0, "voisine"
end

function ETAPES.voisine(e)               -- quelle piste est dans cette colonne ?
  if e.k > 0 then
    local i = index()
    if i and i ~= e.avant then
      e.col = e.voisines[e.k] + ecart(e, i)
      toucher(math.floor(1280 / 6 * 3.5), Y_ONGLETS)      -- les touchers marchent : on confirme l'onglet Effets
      e.etape, e.fin = "nom", ticks + 8
      return
    end
    if ticks < e.fin then return end
  end
  e.k = e.k + 1
  if not e.voisines[e.k] then finEffet("a toucher a l'ecran"); return end
  e.avant, e.touche, e.fin = index(), true, ticks + 15
  toucher(xCol(e.voisines[e.k]), Y_NOM)
end

function ETAPES.nom(e)
  if ticks < e.fin then return end
  if e.col >= 0 and e.col <= 7 then
    toucher(xCol(e.col), Y_NOM)
    e.etape, e.fin = "confirme", ticks + 15
    return
  end
  e.essais = e.essais + 1                -- hors de l'ecran : on fait defiler, puis on recommence
  if e.essais > 14 then finEffet("a toucher a l'ecran"); return end
  local n = e.col > 7 and math.min(e.col - 4, 6) or math.max(e.col - 3, -6)
  toucher(n > 0 and 1200 or 80, Y_VIDE, -160 * n)
  choisir(e)
  e.voisines, e.k, e.etape, e.fin = { 3, 4 }, 0, "defile", ticks + 45
end

function ETAPES.defile(e)
  if ticks >= e.fin then e.etape = "voisine" end
end

function ETAPES.confirme(e)
  if dessus(e) then e.etape, e.fin = "slot", ticks + 3
  elseif ticks >= e.fin then finEffet("a toucher a l'ecran") end
end

function ETAPES.slot(e)
  if ticks < (e.fin or 0) then return end
  local f = fenetre()
  if f ~= nil and f ~= "" then finEffet("une fenetre est ouverte"); return end
  if not dessus(e) then finEffet("a toucher a l'ecran"); return end
  toucher(xCol(e.col), ySlot(e.slot))
  e.etape, e.fin = "ouvert", ticks + 25
end

function ETAPES.ouvert(e)
  local f = fenetre()
  if f and f ~= "" then
    fenetreOuverte = f
    print("[boutonsPistes] effet " .. e.slot .. " de " .. e.titre .. " : fenetre " .. f)
    effet = nil
  elseif ticks >= e.fin then
    if f == "" then finEffet("rien ne s'est ouvert") else effet = nil end
  end
end

local function avancerEffet()
  avancerDoigt()
  if not effet or doigt then return end
  if effet.etape ~= "piste" and effet.etape ~= "mixeur" and modeActuel() ~= "Track Mixer" then
    finEffet("vue changee")
    return
  end
  ETAPES[effet.etape](effet)
end

local COMMANDES = {
  [42] = { "Preset precedent", function() mpc.tracks.currentTrack.PrevPluginPreset() end },
  [43] = { "Preset suivant", function() mpc.tracks.currentTrack.NextPluginPreset() end },
  [50] = { "Undo", function() mpc.commandManager.Undo() end },
  [51] = { "Redo", function() mpc.commandManager.Redo() end },
  [52] = { "Metronome", function() mpc.controlSurface.metronome.Press() end },
  [53] = { "Tap Tempo", function() mpc.controlSurface.tapTempo.Press() end },
}

-- Next / Prev du sequenceur a pas, repetes. Un appui par tick : MPC ignore les rafales envoyees d'un coup.
local pasRestants = 0       -- appuis encore a envoyer (negatif : Prev)

local function pas(n)
  if pasRestants * n < 0 then pasRestants = 0 end
  pasRestants = math.max(-64, math.min(64, pasRestants + n))
end

local function avancerPas()
  if pasRestants == 0 then return end
  local nom = pasRestants > 0 and "stepSeqNext" or "stepSeqPrev"
  pasRestants = pasRestants + (pasRestants > 0 and -1 or 1)
  local _, ok = essayer(nom, function()
    mpc.controlSurface[nom].Press()
    mpc.controlSurface[nom].Release()
  end)
  if not ok then pasRestants = 0 end
end

-- Matrice de clips : deplace la case choisie (900 + 4 x sens + distance), puis fait suivre l'affichage de la MPC.
local CASES = { [0] = 1, 4, 8 }
local derniere = nil        -- { col, lig, fin } : MPC met un instant a confirmer, un appui rapide part donc de la

local function nombreDe(f, defaut)
  local ok, v = pcall(f)
  if ok and type(v) == "number" then return math.floor(v) end
  return defaut
end

local function bougerMatrice(sens, n)
  local m = mpc.clipMatrix
  local col = nombreDe(function() return m.GetSelectedClipColumn() end, -1)
  local lig = nombreDe(function() return m.GetSelectedClipRow() end, -1)
  if derniere and ticks < derniere.fin then col, lig = derniere.col, derniere.lig end
  if col < 0 then col = math.max(index() or 0, 0) end
  if lig < 0 then lig = 0 end
  local cols = nombreDe(function() return m.GetColumns() end, nombre() or 128)
  local ligs = nombreDe(function() return m.GetRows() end, 128)
  if sens == 0 then lig = lig - n elseif sens == 1 then lig = lig + n elseif sens == 2 then col = col - n else col = col + n end
  col = math.max(0, math.min(col, math.max(cols, 1) - 1))
  lig = math.max(0, math.min(lig, math.max(ligs, 1) - 1))
  local _, ok = essayer("matrice", function() m.SelectClip(col, lig) end)
  if not ok then derniere = nil; return end
  derniere = { col = col, lig = lig, fin = ticks + 15 }
  pcall(function()           -- la case doit rester visible
    local a = mpc.clipMatrixAperture
    local x, y, w, h = a.OriginX.value, a.OriginY.value, a.GetColumns(), a.GetRows()
    if col < x then a.MoveToColumn(col) elseif col >= x + w then a.MoveToColumn(col - w + 1) end
    if lig < y then a.MoveToRow(lig) elseif lig >= y + h then a.MoveToRow(lig - h + 1) end
  end)
end

-- Mode des 16 boutons Step (930 a 945 : boutons 1 a 16), comme a la main : tenir Set, appuyer sur le bouton, relacher.
-- Un geste tous les 3 ticks. Ensuite la MPC dit son mode ; s'il n'est pas le bon, on l'affiche, sans recommencer : un appui de
-- trop pourrait ajouter un pas dans la sequence.
local MODES_STEP = { "Drum Seq", "Note Seq", "Step Edit", "Note Length", "Last Step", "Automation", "Clip Launch", "Row Launch",
  "Track Select", "Track Arm", "Track Mute", "Pad Mute", "Next Seq", "Q-Link Pad Grid", "Visuals", "Edit Actions" }
local modeStep = nil        -- { n = bouton, etape, quand = tick du geste suivant, tient = Set est tenu }

local function nomMode()    -- mode actuel, ou nil si la MPC ne le dit pas
  local ok, v = pcall(function() return mpc.controlSurface.stepSequencer.GetCurrentMode() end)
  if ok and type(v) == "string" and v ~= "" then return v end
end
local function pareil(a, b) return a:lower():gsub("[^%a]", "") == b:lower():gsub("[^%a]", "") end

local function lacherSet()
  if modeStep and modeStep.tient then
    modeStep.tient = nil
    essayer("relacher Set", function() mpc.controlSurface.stepSeqSet.Release() end)
  end
end

-- Last Step ouvre une fenetre avec un bouton Close : elle se ferme seule apres 3 s (ou a l'action suivante).
-- Une fois fermee, seule ou a la main, la MPC reprend le mode d'avant ; on passe alors en Drum Seq (sauf si une action suit).
local DERNIER_PAS, TROIS_S = 5, 150
local retour = nil          -- tick ou passer en Drum Seq
local rappel = nil          -- { avant = fenetre d'avant, nom = fenetre apparue, fin = tick limite }

local function fermerRappel()
  local r = rappel
  rappel = nil
  if r and r.nom and fenetre() == r.nom then
    essayer("fermer la fenetre", function() mpc.ui.popups.CloseCurrentPopup() end)
  end
end

local function avancerRappel()
  if not rappel or not rappel.fin then return end
  local f = fenetre()
  if rappel.nom then
    if f ~= rappel.nom then                                  -- deja fermee a la main
      rappel = nil
      if f == "" then retour = ticks + 15 end
    elseif ticks >= rappel.fin then
      fermerRappel()
      retour = ticks + 15
    end
  elseif f and f ~= "" and f ~= rappel.avant then
    rappel.nom, rappel.fin = f, ticks + TROIS_S
  elseif ticks >= rappel.fin then
    rappel = nil
    dire("Last Step : fenetre pas trouvee (" .. tostring(f) .. ")", "Last Step: window not found (" .. tostring(f) .. ")")
  end
end

local function changerMode(n, muet)
  local m = nomMode()
  if m and pareil(m, MODES_STEP[n]) then return end          -- deja dans ce mode
  if n == DERNIER_PAS then rappel = { avant = fenetre() } end
  modeStep = { n = n, etape = 1, quand = ticks + 3, tient = true, muet = muet }
  local _, ok = essayer("tenir Set", function() mpc.controlSurface.stepSeqSet.Hold() end)
  if not ok then modeStep, rappel = nil, nil end
end

local function avancerMode()
  if not modeStep or ticks < modeStep.quand then return end
  local e, n, muet = modeStep.etape, modeStep.n, modeStep.muet
  modeStep.etape, modeStep.quand = e + 1, ticks + (e == 3 and 10 or 3)
  if e == 1 then
    local _, ok = essayer("bouton Step " .. n, function() mpc.controlSurface.stepSequencer.Press(n) end)
    if not ok then lacherSet(); modeStep, rappel = nil, nil end
  elseif e == 2 then essayer("bouton Step " .. n, function() mpc.controlSurface.stepSequencer.Release(n) end)
  elseif e == 3 then lacherSet()
  else
    modeStep = nil
    if rappel then rappel.fin = ticks + 50 end                 -- la fenetre a 1 s pour apparaitre
    local m = nomMode()
    if m and not muet and not pareil(m, MODES_STEP[n]) then dire("Boutons Step : " .. m .. ", pas " .. MODES_STEP[n], "Step buttons: " .. m .. ", not " .. MODES_STEP[n]) end
  end
end

-- Ecran Track Select ouvert sur une banque (920 a 923 : A a D). Le script tient Main comme un doigt, attend la fenetre, puis
-- appuie sur la banque. Le module envoie CC 114 quand le vrai bouton est relache.
--   bouton tenu : l'ecran se ferme au relachement ; appui court : il reste jusqu'au choix d'une piste (4 s au plus).
local TENIR = { "main", "trackSelect", "programSelect" }   -- touches essayees, dans l'ordre
local choix = nil           -- { banque, rang = touche tenue, fin = tick limite, ouvert, libre, piste }

local function tenirTouche()
  local nom = TENIR[choix.rang]
  choix.tient = nil
  local ok = pcall(function() mpc.controlSurface[nom].Hold() end)
  if ok then choix.tient = nom end
  choix.fin = ticks + (ok and 50 or 0)
end

local function fermerChoix()
  if not choix then return end
  local nom = choix.tient
  choix = nil
  if nom then essayer("relacher " .. nom, function() mpc.controlSurface[nom].Release() end) end
end

local function ouvrirChoix(banque)
  choix = { banque = banque, rang = 1, fin = ticks + 50 }
  if fenetre() ~= "Track Select" then tenirTouche() end     -- deja ouvert par la MPC (Main tenu) : seulement la banque
end

local function relacherChoix()   -- CC 114
  if not choix then return end
  if choix.ouvert then fermerChoix() else choix.libre = true end
end

local function avancerChoix()
  if not choix then return end
  if choix.ouvert then
    if ticks >= choix.fin or (choix.libre and index() ~= choix.piste) then fermerChoix() end
    return
  end
  local f = fenetre()
  if f == "Track Select" or (f == nil and ticks >= choix.fin) then
    choix.ouvert = true
    choix.piste = index()
    choix.fin = ticks + (choix.libre and 200 or 3000)        -- 4 s, ou 60 s au plus si le bouton est tenu
    essayer("banque", function() mpc.controlSurface["bank" .. choix.banque].Press() end)
  elseif ticks >= choix.fin then
    if choix.tient then pcall(function() mpc.controlSurface[choix.tient].Release() end) end
    choix.rang = choix.rang + 1
    if TENIR[choix.rang] then tenirTouche()
    else
      choix = nil
      dire("Track Select : ne s'ouvre pas (" .. tostring(f) .. ")", "Track Select: did not open (" .. tostring(f) .. ")")
    end
  end
end

local PAS_PISTES = { [4] = -8, [5] = 8, [8] = -4, [9] = 4, [40] = -16, [41] = 16 }
local PAS_STEP = { [48] = 1, [49] = -1, [44] = 4, [45] = -4, [46] = 8, [47] = -8, [54] = 16, [55] = -16 }

local function executer(a)
  local avant = choix and choix.libre and choix.banque
  fermerChoix()
  if avant and a == 919 + avant then return end              -- deuxieme appui court : ferme
  if modeStep then
    if modeStep.etape == 2 then pcall(function() mpc.controlSurface.stepSequencer.Release(modeStep.n) end) end
    lacherSet()
    modeStep = nil
  end
  fermerRappel()
  retour = nil
  bus = nil                  -- un nouvel appui arrete une recherche en cours
  onglet = nil
  effet = nil
  lever()
  if VUES[a] or MIXER[a] or BUS[a] or a >= 65 then fermerFenetre() end
  if a == 2 then file = file - 1
  elseif a == 3 then file = file + 1
  elseif PAS_PISTES[a] then sauter(PAS_PISTES[a])
  elseif a == 6 then aller(0)
  elseif a == 7 then
    local n = nombre()
    if n then aller(n - 1) else erreur("derniere piste", "nombre de pistes inconnu") end
  elseif VUES[a] then ouvrir(VUES[a])
  elseif COMMANDES[a] then essayer(COMMANDES[a][1], COMMANDES[a][2])
  elseif PAS_STEP[a] then pas(PAS_STEP[a])
  elseif BUS[a] then allerBus(BUS[a])
  elseif MIXER[a] then ouvrirMixer(MIXER[a])
  elseif a >= 65 and a <= 96 then aller(a - 65)
  elseif a >= 128 and a < 384 and (a - 128) % 8 >= 1 and (a - 128) % 8 <= 5 then
    afficher(math.floor((a - 128) / 8), (a - 128) % 8)
  elseif a >= 4096 and a < 4608 then                    -- pistes 33 a 64 : 4096 + 16 x (piste - 33) + quoi
    local p, k = 32 + math.floor((a - 4096) / 16), a % 16
    if k == 0 then aller(p) elseif k <= 5 then afficher(p, k) elseif k >= 8 and k <= 12 then afficher(p, 1, k - 7) end
  elseif a >= 930 and a <= 945 then changerMode(a - 929)
  elseif a >= 920 and a <= 923 then ouvrirChoix(a - 919)
  elseif a >= 900 and a < 916 and a % 4 <= 2 then bougerMatrice(math.floor((a - 900) / 4), CASES[a % 4])
  elseif a >= 512 and a < 888 and a % 8 <= 4 then       -- une vue du mixeur, pour une piste ou une sortie
    local k, v = math.floor((a - 512) / 8), a % 8 + 1
    if k < 32 then afficher(k, 1, v)
    else
      local def = defSortie(k - 32, 0)
      def.vue, def.touche = nil, v
      allerBus(def)
    end
  elseif a >= 384 and a < 504 and (a - 384) % 8 <= 5 then
    allerBus(defSortie(math.floor((a - 384) / 8), (a - 384) % 8))
  end
  avancer()
  avancerPas()
  avancerBus()
  avancerOnglet()
end

-- Macros : les etapes attendent leur tour, la suivante part quand la precedente est finie.
local etapes = {}
local attendues, limite = 0, 0   -- etapes annoncees, pas encore recues
local libre = 0                  -- tick a partir duquel l'etape suivante peut partir
local haut = 0                   -- CC 111 : numero divise par 128

local function occupe()
  return file ~= 0 or attente or saut or bus or onglet or verif or pasRestants ~= 0 or effet or doigt or (choix and not choix.ouvert) or modeStep or (rappel and not rappel.nom)
end

local function avancerMacro()
  if attendues > 0 and ticks > limite then attendues = 0 end
  if not etapes[1] then return end
  if occupe() then libre = ticks + 5; return end
  if ticks < libre then return end
  executer(table.remove(etapes, 1))
  libre = ticks + ATTENTE
end

function boutonsPistes.HandleMIDICC(channel, cc, value)
  if cc == 111 then haut = value
  elseif cc == 113 then anglais = value == 1
  elseif cc == 114 then relacherChoix()
  elseif cc == 112 then
    etapes, attendues, limite, libre = {}, value, ticks + 50, ticks
  elseif cc == 110 then
    local a = haut * 128 + value
    haut = 0
    if attendues > 0 then
      attendues = attendues - 1
      etapes[#etapes + 1] = a
    elseif a > 1 then
      etapes = {}
      executer(a)
    end
  end
end

function boutonsPistes.HandleTimer()
  ticks = ticks + 1
  if ticks % 50 == 1 then
    essayer("signe de vie", function() boutonsPistes.midiOut.SendMIDICC(CANAL, SIGNE_DE_VIE, anglais == nil and 1 or 127, 0) end)
  end
  verifier()
  avancer()
  avancerPas()
  avancerBus()
  avancerOnglet()
  avancerEffet()
  avancerChoix()
  avancerMode()
  avancerRappel()
  if retour and ticks >= retour and not modeStep then
    retour = nil
    changerMode(1, true)
  end
  avancerMacro()
end

function boutonsPistes.OnLoad()
  essayer("mapping", function() boutonsPistes.mappings.script.AddCCToScript(CANAL, 110) end)
  essayer("mapping", function() boutonsPistes.mappings.script.AddCCToScript(CANAL, 111) end)
  essayer("mapping", function() boutonsPistes.mappings.script.AddCCToScript(CANAL, 112) end)
  essayer("mapping", function() boutonsPistes.mappings.script.AddCCToScript(CANAL, 113) end)
  essayer("mapping", function() boutonsPistes.mappings.script.AddCCToScript(CANAL, 114) end)
  essayer("timer", function() boutonsPistes.timer.Start(TICK) end)
  print("[boutonsPistes] pret, pistes : " .. tostring(nombre()) .. ", courante : " .. tostring(index()))
  if not annonce then
    annonce = true
    pcall(function() mpc.ui.ShowTUIFeedback("MPC Remap Control 2.0 : OK") end)
  end
end
