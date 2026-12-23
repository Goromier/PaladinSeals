------------------------------------------------------------
-- Siegel-Helfer / Paladin Seals 1.4.3 – Goromier
-- Siegel-Slots fuer den Paladin (WoW Forever):
--  * 1 bis 7 Slots, waagerecht oder senkrecht, Klick wirkt das Siegel
--  * Restlaufzeit nur am aktiven Siegel, erst NACH dem Wirken
--  * Blinkt kurz vor Ablauf, auf Wunsch mit Warnton
--  * Warnung, wenn im Kampf kein Siegel aktiv ist
--  * Richturteil-Knopf mit Abklingzeit, leuchtet wenn bereit
--  * NEU 1.1.0: Stapel von "Entfesselter Zorn" (Echo-Buffs) am Siegel,
--    Hinweis zum Wechseln bei vollen Stapeln und zum Zurueckwechseln
--  * NEU 1.4.0: genaue Siegelzeit im Kampf (Dauer-Objekt vom Spiel),
--    Treffer ueber die Kampfmeldungen des Ziels, Siegel-Paar nach
--    Waffentempo, Glocke mit einstellbarer Lautstaerke
--  * NEU 1.4.0: Siegel-Bogen neben der Figur (links oder rechts), mit
--    Schwungtimer und klickbarem Haupt- und Wechsel-Siegel
-- Befehl: /siegel oder /seals oeffnet das Menue (Kurzform /sh), /siegel hilfe
------------------------------------------------------------
local ADDON, ns = ...
local VERSION = "1.4.3"
-- Optik: "bogen" = Siegel-Bogen neben der Figur + Siegel-Leiste (beides abschaltbar),
-- "klassik" = nur die Siegel-Slots
local STYLE = "bogen"
local TEST_NAME_DE, TEST_NAME_EN = nil, nil   -- Test-Addons: Zusatz im Namen

-- Sprache: CLIENT_DE = Sprache des Spiels (fuer Zaubernamen zum Wirken),
-- IS_DE = Anzeigesprache des Addons (automatisch oder selbst gewaehlt)
local CLIENT_DE = (GetLocale() == "deDE")
local IS_DE = CLIENT_DE
local function L(de, en) return IS_DE and de or en end
local function AddonName()
  local n = L("Siegel-Helfer", "Paladin Seals")
  if TEST_NAME_DE then n = n .. " " .. L(TEST_NAME_DE, TEST_NAME_EN) end
  return n
end
local ADDON_PATH = "Interface\\AddOns\\SiegelHelfer\\"

local MAX_SLOTS   = 7
local DEFAULT_DUR = 30          -- Ersatzwert, bis die echte Dauer gelesen wurde

local DEFAULTS = {
  slots      = { "licht", "weisheit", "recht", "furor", "kreuz", "gerecht", "befehl" },
  count      = 3,
  vertical   = false,
  size       = 44,
  locked     = false,
  flashAt    = 3,
  sound      = false,
  warnNoSeal = true,
  judge      = true,
  lang       = "auto",      -- "auto", "de" oder "en"
  swingBar   = true,        -- NEU 1.2.0: Schwungbalken (nur mit Entfesselter Zorn)
  soundSwap  = true,        -- NEU 1.3.0: eigener Ton fuer den Wechsel-Hinweis
  soundKind  = "raid",      -- NEU 1.3.0: welcher Ton
  stacks     = true,        -- NEU 1.1.0: Stapel von Entfesselter Zorn zeigen
  stackAt    = 3,           -- ab so vielen Stapeln zum Wechseln raten
  wsPlan     = false,       -- NEU 1.4.0: Siegel-Paar nach Waffentempo
  volume     = 0.7,         -- NEU 1.4.0: Lautstaerke der Glocke (0.1 - 1)
  hud        = true,        -- NEU 1.4.0: Siegel-Bogen anzeigen
  bar        = true,        -- NEU 1.4.0: Siegel-Leiste anzeigen
  hudRight   = false,       -- NEU 1.4.0: Bogen rechts statt links (gespiegelt)
  hudSwing   = true,        -- NEU 1.4.1: Schwungtimer im Bogen (eigene Option)
  hintText   = true,        -- NEU 1.4.2: Text "Wechseln/Zurueck" anzeigen (Ton und Leuchten bleiben)
  hudScale   = 1,           -- NEU 1.4.0: Groesse des Bogens
}

------------------------------------------------------------
-- Siegel (Namen werden ueber die Zauber-ID in der Spielsprache gelesen)
------------------------------------------------------------
-- 1.2.0: alle Raenge je Siegel (Rang-IDs von talentsforever.com, CC BY 4.0,
-- wie im Addon "Pally Seal Cooldowns") und die Zauber-ID des Echo-Buffs
-- von Entfesselter Zorn (Kreuzfahrer hat keinen).
local SEALS = {
  licht    = { ids = { 20165, 20347, 20348, 20349 }, echo = 1328198,
               de = "Siegel des Lichts", en = "Seal of Light",
               tex = "Interface\\Icons\\Spell_Holy_HealingAura" },
  weisheit = { ids = { 20166, 20356, 20357 }, echo = 1328206,
               de = "Siegel der Weisheit", en = "Seal of Wisdom",
               tex = "Interface\\Icons\\Spell_Holy_RighteousnessAura" },
  recht    = { ids = { 21084, 20154, 20287, 20288, 20289, 20290, 20291, 20292, 20293 }, echo = 1311704,
               de = "Siegel der Rechtschaffenheit", en = "Seal of Righteousness",
               tex = "Interface\\Icons\\Ability_ThunderBolt" },
  kreuz    = { ids = { 21082, 20162, 20305, 20306, 20307, 20308 },
               de = "Siegel des Kreuzfahrers", en = "Seal of the Crusader",
               tex = "Interface\\Icons\\Spell_Holy_HolySmite" },
  gerecht  = { ids = { 20164 }, echo = 1311705,
               de = "Siegel der Gerechtigkeit", en = "Seal of Justice",
               tex = "Interface\\Icons\\Spell_Holy_SealOfWrath" },
  befehl   = { ids = { 20375, 20915, 20918, 20919, 20920 }, echo = 1311703,
               de = "Siegel des Befehls", en = "Seal of Command",
               tex = "Interface\\Icons\\Ability_Warrior_InnerRage" },
  -- WoW-Forever-Tanksiegel (Stufe 10)
  -- FIX 1.1.0: richtige Zauber-IDs und echtes Symbol statt Fragezeichen
  furor    = { ids = { 1311649, 1311656, 20163, 20419, 20421, 20422, 20423 }, echo = 1311701,
               de = "Siegel des Furors", en = "Seal of Fury",
               tex = "Interface\\Icons\\Spell_Holy_RetributionAura" },
}
-- NEU 1.3.0: Farbe je Siegel (Schwungbalken)
local SEAL_COL = {
  befehl = { 1, 0.6, 0.1 }, recht = { 1, 0.9, 0.4 }, furor = { 1, 0.35, 0.2 },
  gerecht = { 0.7, 0.45, 1 }, licht = { 1, 1, 0.75 }, weisheit = { 0.35, 0.65, 1 },
  kreuz = { 0.4, 0.9, 0.4 },
}
-- Reihenfolge nach Lernstufe in WoW Forever
local ORDER = { "recht", "kreuz", "furor", "gerecht", "licht", "weisheit", "befehl" }

local ALIAS = {
  licht = "licht", light = "licht",
  weisheit = "weisheit", wisdom = "weisheit",
  recht = "recht", rechtschaffenheit = "recht", righteousness = "recht",
  kreuz = "kreuz", kreuzfahrer = "kreuz", crusader = "kreuz",
  gerecht = "gerecht", gerechtigkeit = "gerecht", justice = "gerecht",
  befehl = "befehl", command = "befehl",
  furor = "furor", fury = "furor",
}

local JUDGE = { id = 20271, de = "Richturteil", en = "Judgement",
                tex = "Interface\\Icons\\Spell_Holy_RighteousFury" }

-- NEU 1.3.0: Tonauswahl (Wunsch aus den CurseForge-Kommentaren zu "Pally
-- Seal Cooldowns": lautere / eigene Toene). "eigene Datei" spielt
-- Interface\AddOns\SiegelHelfer\Warnton.ogg (oder .mp3 / .wav), die man selbst
-- in den Addon-Ordner legt (danach das Spiel neu starten, /reload reicht nicht).
local SK = SOUNDKIT or {}
local SOUNDS = {
  { key = "raid",   de = "Raid-Warnung",  en = "Raid warning", kit = SK.RAID_WARNING or 8959 },
  { key = "ready",  de = "Bereitschaft",  en = "Ready check",  kit = SK.READY_CHECK or 8960 },
  { key = "alarm",  de = "Wecker",        en = "Alarm clock",  kit = SK.ALARM_CLOCK_WARNING_3 or 12889 },
  { key = "tell",   de = "Flüstern",      en = "Whisper",      kit = SK.TELL_MESSAGE or 3081 },
  { key = "glocke", de = "Glocke",        en = "Chime", file = true },   -- NEU 1.4.0, mit Lautstaerke
  { key = "custom", de = "eigene Datei",  en = "custom file" },
}
local CUSTOM_FILES = { "Warnton.ogg", "Warnton.mp3", "Warnton.wav" }

------------------------------------------------------------
-- Hilfen (alles in pcall: im Kampf koennen Werte "geheim" sein)
------------------------------------------------------------
local CUA = C_UnitAuras
local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100" .. AddonName() .. ":|r " .. msg) end

local function pack(...) return { n = select("#", ...), ... } end
local function try(f, ...)
  local r = pack(pcall(f, ...))
  if r[1] then return unpack(r, 2, r.n) end
end

local function SpellName(id)
  if C_Spell and C_Spell.GetSpellName then
    local ok, n = pcall(C_Spell.GetSpellName, id)
    if ok and n then return n end
  end
  if GetSpellInfo then
    local ok, n = pcall(GetSpellInfo, id)
    if ok and n then return n end
  end
end

local function SpellTexture(id)
  if C_Spell and C_Spell.GetSpellTexture then
    local ok, t = pcall(C_Spell.GetSpellTexture, id)
    if ok and t then return t end
  end
  if GetSpellTexture then
    local ok, t = pcall(GetSpellTexture, id)
    if ok and t then return t end
  end
end

local function Knows(s)
  for _, id in ipairs(s.ids) do
    if IsPlayerSpell and try(IsPlayerSpell, id) then return true end
    if IsSpellKnown and try(IsSpellKnown, id) then return true end
  end
  if C_Spell and C_Spell.GetSpellInfo then
    local ok, info = pcall(C_Spell.GetSpellInfo, s.name)
    if ok and info then return true end
  end
  if GetSpellInfo then
    local ok, n = pcall(GetSpellInfo, s.name)
    if ok and n then return true end
  end
  return false
end

local anyKnown = false
local function ResolveSpells()
  anyKnown = false
  for _, s in pairs(SEALS) do
    -- FIX 1.1.0: alle IDs probieren; Name und Symbol nur von einer ID nehmen,
    -- die wirklich ein Siegel ist (sonst kam z. B. beim Furor ein Fragezeichen)
    local n, icon
    for _, id in ipairs(s.ids) do
      local nn = SpellName(id)
      local ok, isSeal = pcall(function() return nn and (nn:find("Siegel") or nn:find("Seal")) end)
      if ok and isSeal then n, icon = nn, SpellTexture(id); break end
    end
    s.name  = n or (CLIENT_DE and s.de or s.en)
    if not icon or icon == 134400 or icon == "Interface\\Icons\\INV_Misc_QuestionMark" then
      icon = SpellTexture(s.name)                   -- aus dem Zauberbuch per Name
    end
    if icon == 134400 then icon = nil end           -- 134400 = Fragezeichen-Symbol
    s.icon  = icon or s.tex
    s.known = Knows(s)
    if s.known then anyKnown = true end
  end
  JUDGE.ids   = { JUDGE.id }
  JUDGE.name  = SpellName(JUDGE.id) or (CLIENT_DE and JUDGE.de or JUDGE.en)
  JUDGE.icon  = SpellTexture(JUDGE.id) or JUDGE.tex
  JUDGE.known = Knows(JUDGE)
end

-- FIX 1.3.0: Anzeigename in der Addon-Sprache. s.name ist der Zaubername
-- der Spielsprache (zum Wirken noetig); stellt man das Addon auf eine
-- andere Sprache, zeigt es den eigenen Namen aus der Tabelle.
local function ShowName(s)
  if not s then return "?" end
  if IS_DE == CLIENT_DE then return s.name end
  return IS_DE and s.de or s.en
end

local function GetAura(unit, i, filter)
  if CUA and CUA.GetAuraDataByIndex then
    local ok, a = pcall(CUA.GetAuraDataByIndex, unit, i, filter)
    if ok then
      if type(a) == "table" then return a end
      return nil
    end
  end
  if UnitAura then
    local name, icon, count, _, dur, exp, _, _, _, spellId = try(UnitAura, unit, i, filter)
    if type(name) ~= "nil" then
      return { name = name, icon = icon, applications = count, duration = dur, expirationTime = exp, spellId = spellId }
    end
  end
  return nil
end

-- Welches Siegel ist dieser Buff? (Name, dann Zauber-ID, dann Symbol)
local function MatchAura(a)
  local key
  pcall(function()
    local n = a.name
    for k, s in pairs(SEALS) do if n == s.name then key = k return end end
  end)
  if key then return key end
  pcall(function()
    local n = SpellName(a.spellId)
    for k, s in pairs(SEALS) do if n == s.name then key = k return end end
  end)
  if key then return key end
  pcall(function()
    local ic = a.icon
    for k, s in pairs(SEALS) do if ic == s.icon then key = k return end end
  end)
  return key
end

-- Aktives Siegel aus den Buffs: key, Ablauf, Dauer (Zeiten nur, wenn lesbar)
local function ReadSealAura()
  for i = 1, 40 do
    local a = GetAura("player", i, "HELPFUL")
    if not a then break end
    local key = MatchAura(a)
    if key then
      local ex, du, iid
      pcall(function()
        if a.duration and a.duration > 0 and a.expirationTime and a.expirationTime > GetTime() then
          ex, du = a.expirationTime + 0, a.duration + 0
        end
      end)
      pcall(function() if type(a.auraInstanceID) == "number" then iid = a.auraInstanceID + 0 end end)
      return key, ex, du, iid
    end
  end
end

------------------------------------------------------------
-- Zustand: welches Siegel laeuft und bis wann
------------------------------------------------------------
local db
local state = { key = nil, exp = nil, dur = DEFAULT_DUR, castAt = 0, testUntil = 0, warned = false }

-- Echte Siegeldauer merken, sobald der Buff sie verraet
-- NEU 1.0.1: Mit "Addon Schmiede: Paladin" teilen sich die Module das Gedaechtnis
local function Forge() return PaladinForge and PaladinForge.SealDur and PaladinForge or nil end

local function SealDur(key)
  local f = Forge()
  return (db and db.durMem and db.durMem[key]) or (f and f.SealDur(key)) or DEFAULT_DUR
end
local function LearnDur(key, du)
  if db and du and du > 0 then
    db.durMem = db.durMem or {}
    db.durMem[key] = math.floor(du + 0.5)
    local f = Forge()
    if f then f.LearnSealDur(key, du) end
  end
end

-- NEU 1.0.1: Richturteil selbst mitzaehlen (im Kampf ist die Abklingzeit oft nicht lesbar)
local JUDGE_CD = 10
local judgeCast

local function Clear()
  state.key, state.exp, state.warned = nil, nil, false
  state.iid, state.exact, state.durObj = nil, nil, nil
end

------------------------------------------------------------
-- NEU 1.4.0: Genaue Siegelzeit auch im Kampf.
-- Jeder Buff hat eine Instanz-Nummer. Kennt das Addon die des Siegels,
-- gibt das Spiel dazu ein "Dauer-Objekt" heraus (C_UnitAuras.GetAuraDuration).
-- Sind dessen Zahlen lesbar, stimmt die Restzeit genau; sind sie im Kampf
-- geheim, zeichnet das Spiel die Uhr am Slot selbst. Ausserdem meldet das
-- Spiel, wenn genau diese Instanz verschwindet (Siegel weg).
-- Die Nummer kommt ausserhalb des Kampfes aus der Buff-Liste, im Kampf aus
-- dem ersten neuen Buff kurz nach dem eigenen Siegel-Wirken.
------------------------------------------------------------
local isSecretFn = (type(issecretvalue) == "function") and issecretvalue or function() return false end
local function pl(v)
  if v == nil then return nil end
  local ok, sec = pcall(isSecretFn, v)
  if ok and sec then return nil end
  return v
end

-- NEU 1.4.2: Protokoll fuer die Fehlersuche (/siegel log an), landet in den
-- SavedVariables. Geheime Werte erscheinen als "S".
local LOG_MAX = 800
local function LV(v, depth)
  if v == nil then return "-" end
  if pl(v) == nil then return "S" end
  local t = type(v)
  if t == "number" then return (math.floor(v) == v) and tostring(v) or string.format("%.2f", v) end
  if t == "table" then
    if (depth or 0) > 1 then return "{..}" end
    local out, n = {}, 0
    for k, x in pairs(v) do
      n = n + 1
      if n > 6 then out[#out + 1] = "..."; break end
      local kk = (type(k) == "number") and "" or (tostring(k):gsub("AuraInstanceIDs", "Ids"):gsub("Auras", "") .. "=")
      out[#out + 1] = kk .. LV(x, (depth or 0) + 1)
    end
    return "{" .. table.concat(out, ",") .. "}"
  end
  return tostring(v)
end
local function Log(...)
  if not (db and db.debug) then return end
  local parts = { string.format("%.2f", GetTime()) }
  for i = 1, select("#", ...) do parts[#parts + 1] = LV((select(i, ...))) end
  db.log = db.log or {}
  local L_ = db.log
  L_[#L_ + 1] = table.concat(parts, " ")
  if #L_ > LOG_MAX then table.remove(L_, 1) end
end

local function DurObj(iid)
  if not (iid and CUA and CUA.GetAuraDuration) then return nil end
  local ok, o = pcall(CUA.GetAuraDuration, "player", iid)
  if ok and o ~= nil then return o end
end

-- Lesbare Endzeit und Dauer aus dem Dauer-Objekt (nil, wenn geheim)
local function DurTimes(o)
  local function call(name)
    local f = o and o[name]
    if type(f) ~= "function" then return nil end
    local ok, v = pcall(f, o)
    v = ok and pl(v) or nil
    return type(v) == "number" and v or nil
  end
  local total = call("GetTotalDuration") or call("GetDuration")
  local endT = call("GetEndTime") or call("GetExpirationTime")
  if not endT then
    local st = call("GetStartTime")
    if st and total then endT = st + total end
  end
  if not endT then
    local rem = call("GetRemainingDuration") or call("GetRemaining")
    if rem then endT = GetTime() + rem end
  end
  if endT and total and total > 0 and endT > GetTime() then return endT, total end
  return nil
end

-- Kandidat aus UNIT_AURA: ein neuer Buff kurz nach dem Siegel-Wirken
local function TryBind(info)
  if state.iid or not state.key or GetTime() > (state.bindUntil or 0) then return end
  if type(info) ~= "table" or pl(info) == nil then return end
  -- gleiches Siegel erneuert: das Spiel aktualisiert oft die alte Instanz
  local upd = pl(info.updatedAuraInstanceIDs)
  if state.prevIid and type(upd) == "table" then
    for _, id in ipairs(upd) do
      if pl(id) == state.prevIid then state.iid, state.bindUntil = state.prevIid, nil; Log("BIND-OLD", state.iid); return end
    end
  end
  local added = pl(info.addedAuras)
  if type(added) ~= "table" then return end
  for _, a in ipairs(added) do
    local okA, iid, sid = pcall(function() return pl(a.auraInstanceID), pl(a.spellId) end)
    if okA and type(iid) == "number" then
      local isSeal = nil
      if type(sid) == "number" then
        isSeal = false
        for _, id in ipairs(SEALS[state.key].ids) do if id == sid then isSeal = true end end
      end
      if isSeal ~= false then            -- passt, oder im Kampf nicht pruefbar
        state.iid, state.bindUntil = iid, nil
        Log("BIND", iid, sid)
        return
      end
    end
  end
end

-- Ist das gemerkte Siegel verschwunden? (Instanz in removedAuraInstanceIDs)
local function SealRemoved(info)
  if not state.iid or type(info) ~= "table" or pl(info) == nil then return false end
  local rem = pl(info.removedAuraInstanceIDs)
  if type(rem) ~= "table" then return false end
  for _, id in ipairs(rem) do
    if pl(id) == state.iid then return true end
  end
  return false
end

local function SetSeal(key, exp, dur)
  if key ~= state.key or not state.exp or math.abs(exp - state.exp) > 0.5 then
    state.warned = false            -- neues Siegel / erneuert: Warnton wieder erlauben
  end
  state.key, state.exp, state.dur = key, exp, dur
  Log("SEAL", key, exp and (exp - GetTime()), dur)
end

local function Rescan()
  local now = GetTime()
  local key, ex, du, iid = ReadSealAura()
  if key then
    if du then LearnDur(key, du) end
    if iid then state.iid = iid end
    if ex then
      SetSeal(key, ex, du)
    elseif key ~= state.key or not state.exp then
      SetSeal(key, now + SealDur(key), SealDur(key))
    end
    return
  end
  -- Kein Siegel gefunden. Im Kampf kann die Buff-Liste leer/geheim sein:
  -- dann bleibt der gemerkte Stand bis zum Ablauf. Ausserhalb des Kampfes
  -- ist die Liste verlaesslich -> Siegel ist weg.
  if UnitAffectingCombat("player") then return end
  if now - state.castAt < 1 or now < state.testUntil then return end
  Clear()
end

-- In WoW Forever verbraucht Richturteil das Siegel NICHT mehr,
-- deshalb zaehlt hier nur das Wirken eines Siegels.
-- Treffer-/Proc-Zauber, die wie ein Siegel heissen (kein Wirken des Siegels)
local SEAL_PROC = { [20424] = true, [20167] = true, [20168] = true, [20170] = true }
local function SealKeyForCast(spellID, n)
  local id = pl(spellID)
  if type(id) == "number" then
    if SEAL_PROC[id] then return nil end
    for k, s in pairs(SEALS) do
      for _, sid in ipairs(s.ids) do if sid == id then return k end end
    end
    -- unbekannte Rang-ID: nur wenn es ein eigener Zauber aus dem Zauberbuch ist
    local own = (IsPlayerSpell and try(IsPlayerSpell, id)) or (IsSpellKnown and try(IsSpellKnown, id))
    if not own then return nil end
  end
  local key
  pcall(function()
    for k, s in pairs(SEALS) do if n == s.name then key = k end end
  end)
  return key
end

local lastAuraInfo, lastAuraAt     -- NEU 1.4.0: Aura kann vor der Wirk-Meldung kommen
local function OnCast(spellID)
  local n = SpellName(spellID)
  if not n then return end
  pcall(function() if spellID == JUDGE.id or n == JUDGE.name then judgeCast = GetTime() end end)
  -- FIX 1.4.2: nur das echte Wirken eines Siegels zaehlt. Der Befehl-Treffer
  -- (Zauber 20424, heisst auch "Siegel des Befehls") kommt bei jedem Proc als
  -- Wirk-Meldung und hat die Restzeit jedes Mal auf 30 gesetzt.
  local key = SealKeyForCast(spellID, n)
  if key then
    local d = SealDur(key)
    state.prevIid = (state.key == key) and state.iid or nil
    state.castAt = GetTime()
    SetSeal(key, GetTime() + d, d)
    state.iid, state.exact = nil, nil          -- NEU 1.4.0: neue Instanz binden
    state.bindUntil = GetTime() + 1.0
    if lastAuraInfo and GetTime() - (lastAuraAt or 0) < 0.4 then TryBind(lastAuraInfo) end
  end
end

------------------------------------------------------------
-- Stapel von "Entfesselter Zorn" (Vergelter-Talent, NEU 1.1.0, ueberarbeitet 1.2.0)
-- Jeder Nahkampftreffer speichert eine Kopie des aktiven Siegels als
-- Buff "Echo ..." (15 Sek., bis zu 3 Stapel). Ein Treffer mit einem ANDEREN
-- Siegel loest alle Stapel aus. Das Addon zeigt die Stapel am Siegel-Slot
-- und raet bei vollen Stapeln zum Wechsel (Befehl <-> Rechtschaffenheit),
-- danach zum Zurueckwechseln.
--
-- 1.2.0: Im Kampf liefert WoW Forever bei Echo-Abfragen einfach NICHTS
-- (nicht mal "geheim"). Deshalb:
--   * Ausserhalb des Kampfes: Buff direkt ueber die Zauber-ID lesen.
--   * Im Kampf: eigene Schlaege zaehlen. PLAYER_SWING meldet jeden Schlag;
--     kommt kurz danach eine Aura-Aenderung (hinzu/aktualisiert), hat der
--     Schlag getroffen und einen Stapel gespeichert. Ein Fehlschlag aendert
--     keine Aura und zaehlt nicht.
--   * Die Punkte am Slot zeichnet das Spiel selbst (Aura-Container), die
--     sind auch im Kampf genau; die Zahl und der Hinweis kommen aus der Zaehlung.
-- Idee und Zauber-IDs der Echo-Buffs: Addon "Pally Seal Cooldowns" (MIT).
------------------------------------------------------------
local UNSEALED_ID = 1310735
local ECHO_MAX    = 3
local ECHO_DUR    = 15
local BACK_TIME   = 15         -- so lange nach dem Ausloesen "Zurueck" zeigen
local PARTNER     = { befehl = "recht", recht = "befehl" }
local SWING_WINDOW, SWING_LEAD = 1.1, 0.25    -- Aura-Aenderung nach / vor dem Schlag (1.4.2: Meldungen vom Server kommen spaeter)

local isSecret = (type(issecretvalue) == "function") and issecretvalue or function() return false end
local function plain(v)
  if v == nil then return nil end
  local ok, sec = pcall(isSecret, v)
  if ok and sec then return nil end
  return v
end

-- echo[key] = { n = Stapel, exp = Ablauf, est = nur mitgezaehlt }
local echo = {}
local echoIid = {}     -- NEU 1.4.1: Buff-Nummer eines Echos -> Siegel
local tally = { hit = 0, avoided = 0, aura = 0, none = 0, uc = 0, ucRead = 0 }
local ucReadAt          -- letzte lesbare Meldung vom Ziel

local function Suffix(name)
  if type(name) ~= "string" then return nil end
  return name:match("^%S+%s+(.+)$")
end

-- Namen des Echo-Buffs: zuerst vom Spiel (Zauber-ID), dann Ersatz
local function EchoNames(key)
  local s = SEALS[key]
  local t, seen = {}, {}
  local function add(n)
    if type(n) == "string" and n ~= "" and not seen[n] then seen[n] = true; t[#t + 1] = n end
  end
  if s.echo then add(SpellName(s.echo)) end
  local suf = Suffix(s.name)
  if suf then add("Echo " .. suf) end
  if Suffix(s.en) then add("Echo " .. Suffix(s.en)) end
  return t
end

local function TalentKnown()
  if db and db.echoSeen then return true end
  return (IsPlayerSpell and try(IsPlayerSpell, UNSEALED_ID)) or (IsSpellKnown and try(IsSpellKnown, UNSEALED_ID)) or false
end

local function ReadEcho(key)
  if not CUA then return nil end
  local s = SEALS[key]
  if s.echo and CUA.GetUnitAuraBySpellID then
    local ok, a = pcall(CUA.GetUnitAuraBySpellID, "player", s.echo)
    if ok and type(a) == "table" then return a end
  end
  if CUA.GetAuraDataBySpellName then
    for _, n in ipairs(EchoNames(key)) do
      local ok, a = pcall(CUA.GetAuraDataBySpellName, "player", n, "HELPFUL")
      if ok and type(a) == "table" then return a end
    end
  end
end

local function OnUnleash(key)
  -- Stapel von key wurden mit einem anderen Siegel ausgeloest: zurueck raten
  if state.swapFrom == key and state.key and state.key ~= key then
    state.backTo, state.backUntil = key, GetTime() + BACK_TIME
  end
  if state.swapFrom == key then state.swapFrom = nil end
end

-- Ausserhalb des Kampfes: echte Stapel lesen und die Zaehlung berichtigen
local function ScanEchoes()
  if not db or UnitAffectingCombat("player") then return end
  local now = GetTime()
  for key, s in pairs(SEALS) do
    if s.echo then
      local a = ReadEcho(key)
      if a then
        local n = plain(a.applications)
        n = (type(n) == "number" and n > 0) and math.min(n, ECHO_MAX) or 1
        local ex = plain(a.expirationTime)
        echo[key] = { n = n, exp = (type(ex) == "number" and ex > now) and ex or now + ECHO_DUR, est = false }
        local iid = plain(a.auraInstanceID)
        if type(iid) == "number" then echoIid[iid] = key end
        db.echoSeen = true
      elseif echo[key] then
        echo[key] = nil
        OnUnleash(key)
      end
    end
  end
end

-- Zaehlung: ein getroffener Schlag mit Siegel key
local function CountHit(key, stored, at)
  local now = GetTime()
  local hitAt = (at and at <= now and now - at < 3) and at or now   -- 1.4.2: Echo laeuft ab dem Schlag, nicht ab der (spaeteren) Meldung
  Log("COUNT", key, stored)
  for k, e in pairs(echo) do
    if k ~= key and e.exp > hitAt then
      echo[k] = nil                     -- anderes Siegel: Stapel ausgeloest
      OnUnleash(k)
    elseif e.exp <= hitAt then
      echo[k] = nil
    end
  end
  if stored and key and SEALS[key] and SEALS[key].echo then
    local e = echo[key]
    echo[key] = { n = math.min(ECHO_MAX, (e and e.n or 0) + 1), exp = hitAt + ECHO_DUR, est = true }
  end
end

-- "store" = Aura hinzu/aktualisiert, "remove" = nur entfernt, nil = unklar
local function AuraKind(info)
  if type(info) ~= "table" or plain(info) == nil then return nil end
  if plain(info.isFullUpdate) == true then return nil end
  local function has(k)
    local v = info[k]
    if v ~= nil and plain(v) == nil then return true end    -- geheim, aber vorhanden
    return type(v) == "table" and #v > 0
  end
  -- NEU 1.4.1: Nur neue Buffs oder ein bekanntes Echo zaehlen als "gespeichert".
  -- Andere Buffs aendern sich im Kampf staendig; das hat frueher falsch gezaehlt.
  if has("addedAuras") then
    local added = plain(info.addedAuras)
    if type(added) == "table" then
      for _, a in ipairs(added) do
        local iid = (type(a) == "table") and plain(a.auraInstanceID) or nil
        if iid ~= nil and iid == state.iid then return nil end     -- das Siegel selbst
      end
    end
    return "store"
  end
  local upd = plain(info.updatedAuraInstanceIDs)
  if type(upd) == "table" then
    for _, id in ipairs(upd) do
      local iid = plain(id)
      if iid == nil and id ~= nil then return "store" end       -- geheime Nummer: nicht pruefbar
      if iid ~= nil and echoIid[iid] then return "store" end
    end
  end
  if has("removedAuraInstanceIDs") then return "remove" end
  return nil
end

local auraAt, auraKind
local function MatchSwing(key, kind, at)
  if kind == "remove" then CountHit(key, false, at); return end   -- nur ausgeloest, nichts gespeichert
  CountHit(key, true, at)
end

------------------------------------------------------------
-- NEU 1.4.0: Hat der Schlag getroffen? Das Ziel meldet jeden Treffer,
-- Fehlschlag, jedes Ausweichen und Parieren (UNIT_COMBAT). Dazu kommt wie
-- bisher die Aura-Aenderung kurz nach dem Schlag. Regeln:
--   * Ziel meldet Treffer            -> Stapel zaehlen
--   * Ziel meldet nur Verfehlen o.ae. -> nichts zaehlen
--   * Ziel meldet nichts (z. B. kein Ziel): wie 1.3.0 ueber die Aura-Aenderung
-- Hinweis: Das Ziel meldet auch Schlaege anderer Spieler, ein Treffer geht vor.
------------------------------------------------------------
local hits = {}
local HIT_WIN = 0.35            -- fruehestens so lange nach dem Schlag auswerten
local HIT_LEAD, HIT_LAG = 0.25, 1.8   -- NEU 1.4.2: Ziel-Meldung kommt NACH dem Schlag (im Spiel-Log gemessen: 0,4 bis 1,7 Sek.)
local lagSum, lagN = 0, 0
local AVOID = { MISS = true, DODGE = true, PARRY = true, EVADE = true, IMMUNE = true, DEFLECT = true }
local lastVerdict

local function OnTargetCombat(action, school)
  tally.uc = tally.uc + 1
  action, school = pl(action), pl(school)
  if type(action) ~= "string" then return end
  tally.ucRead = tally.ucRead + 1
  if type(school) == "number" and school ~= 1 then return end   -- nur koerperlich (Nahkampf)
  local landed = (action == "WOUND" or action == "BLOCK")
  if not landed and not AVOID[action] then return end
  local now = GetTime()
  -- Nur koerperliche Treffer/Fehlschlaege zaehlen als "Ziel meldet lesbar".
  -- (Heiliger Schaden der Siegel kommt bei jedem Schlag und sagt nichts ueber den Schlag.)
  ucReadAt = now
  tally.ucMelee = (tally.ucMelee or 0) + 1
  hits[#hits + 1] = { at = now, landed = landed }
  while #hits > 0 and now - hits[1].at > 2 do table.remove(hits, 1) end
end

local function Verdict(at)
  local landed, avoided, first
  for _, h in ipairs(hits) do
    local d = h.at - at
    if not h.used and d >= -HIT_LEAD and d <= HIT_LAG then
      if h.landed then landed = true else avoided = true end
      first = first or h
      h.used = true                      -- jede Meldung gehoert nur zu einem Schlag
    end
  end
  if first then lagSum, lagN = lagSum + (first.at - at), lagN + 1 end
  return (landed and "hit") or (avoided and "avoided") or nil
end

local pend      -- offener Schlag: { at, key, aura = Art der Aura-Aenderung }
local function Resolve(force)
  local p = pend
  if not p then return end
  local now = GetTime()
  local v = Verdict(p.at)
  -- Meldet das Ziel lesbar, verlassen wir uns nur darauf (keine Aura-Raterei)
  local targetTalks = ucReadAt and now - ucReadAt < 3
  Log("RESOLVE", v, p.aura, targetTalks, now - p.at, force)
  if v == "hit" then
    pend = nil; lastVerdict = "hit"; tally.hit = tally.hit + 1
    MatchSwing(p.key, p.aura or "store", p.at)
  elseif v == "avoided" then
    pend = nil; lastVerdict = "avoided"; tally.avoided = tally.avoided + 1
  elseif p.aura and not targetTalks and (force or now - p.at >= HIT_WIN) then
    pend = nil; lastVerdict = "aura"; tally.aura = tally.aura + 1
    MatchSwing(p.key, p.aura, p.at)
  elseif force or now - p.at > math.max(SWING_WINDOW, HIT_LAG) then
    pend = nil; lastVerdict = "none"; tally.none = tally.none + 1
  end
end

local function OnSwing(swingType)
  if not db.stacks or not TalentKnown() then return end
  local types = (Enum and Enum.PlayerSwingType) or {}
  local st = plain(swingType)
  if st ~= nil and st ~= (types.MainHand or 0) and st ~= (types.OffHand or 1) then return end
  local now = GetTime()
  if pend then Resolve(true) end
  pend = { at = now, key = state.key }
  if auraAt and now - auraAt <= SWING_LEAD then
    pend.aura = auraKind
    auraAt, auraKind = nil, nil
  end
  if C_Timer and C_Timer.After then
    C_Timer.After(HIT_WIN + 0.05, function() Resolve(false) end)
    C_Timer.After(math.max(SWING_WINDOW, HIT_LAG) + 0.05, function() Resolve(true) end)
  end
  Resolve(false)
end

local function OnEchoAura(info)
  if not db.stacks then return end
  local now = GetTime()
  local kind = AuraKind(info)
  if pend and now - pend.at <= SWING_WINDOW then
    if kind and not pend.aura then pend.aura = kind end
    -- Im Kampf die Buff-Nummer des Echos lernen (neuer Buff direkt nach unserem Treffer)
    if kind == "store" and type(info) == "table" then
      local added = plain(info.addedAuras)
      if type(added) == "table" and #added == 1 and type(added[1]) == "table" then
        local iid = plain(added[1].auraInstanceID)
        if type(iid) == "number" and iid ~= state.iid and pend.key then echoIid[iid] = pend.key end
      end
    end
    Resolve(false)
  else
    auraAt, auraKind = now, kind
  end
  ScanEchoes()
end

local function ResetEchoes()
  wipe(echo)
  wipe(echoIid)
  pend, auraAt, auraKind = nil, nil, nil
  wipe(hits)
  state.swapFrom, state.backTo = nil, nil
end

-- Auf welches Siegel wechseln, um die Stapel von key auszuloesen?
-- NEU 1.4.0: Siegel-Paar nach Waffentempo (Option "wsPlan").
-- Langsame Waffen profitieren von Befehl, schnelle von Rechtschaffenheit:
--   bis 2.5 Sek.: Rechtschaffenheit 3 Stapel, dann 1 Schlag Furor
--   2.6 - 3.2   : Rechtschaffenheit 2 Stapel, dann 1 Schlag Befehl
--   ab 3.3      : Befehl 3 Stapel, dann 1 Schlag Rechtschaffenheit
local WS_PLANS = {
  { max = 2.55, keep = "recht",  n = 3, swap = "furor" },
  { max = 3.25, keep = "recht",  n = 2, swap = "befehl" },
  { max = 99,   keep = "befehl", n = 3, swap = "recht" },
}
local weaponSpeed, weaponSrc
local function ReadWeaponSpeed()
  local sp, src
  if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
    pcall(function()
      local data = C_TooltipInfo.GetInventoryItem("player", 16)
      local label = (WEAPON_SPEED or "Speed"):lower()
      for _, line in ipairs(data and data.lines or {}) do
        for _, txt in ipairs({ line.leftText, line.rightText }) do
          if type(txt) == "string" and txt:lower():find(label, 1, true) then
            local num = txt:match("(%d+[%.,]%d+)")
            if num then sp = tonumber((num:gsub(",", "."))); src = "tooltip" end
          end
        end
      end
    end)
  end
  if not sp then
    local ok, v = pcall(UnitAttackSpeed, "player")
    v = ok and plain(v) or nil
    if type(v) == "number" and v > 0 then sp, src = v, "attack" end
  end
  if sp then weaponSpeed, weaponSrc = math.floor(sp * 100 + 0.5) / 100, src end
end
local function WsPlan()
  if not (db and db.wsPlan and weaponSpeed) then return nil end
  for _, p in ipairs(WS_PLANS) do
    if weaponSpeed <= p.max then
      if SEALS[p.keep].known and SEALS[p.swap].known then return p end
      return nil
    end
  end
end

local function NextSeal(key)
  local plan = WsPlan()
  if plan and key == plan.keep then return plan.swap end
  local p = PARTNER[key]
  if p and SEALS[p].known then return p end
  for i = 1, db.count do
    local k = db.slots[i]
    if k ~= key and SEALS[k] and SEALS[k].known then return k end
  end
  return p
end

------------------------------------------------------------
-- NEU 1.2.0: Schwungbalken (wann kommt der naechste Schlag?)
-- PLAYER_SWING liefert die Schlagdauer auch im Kampf lesbar.
------------------------------------------------------------
local startErrors
local swing = { start = nil, dur = nil, last = nil, lastDur = nil, src = nil, n = 0 }
local function OnSwingTimer(dur, swingType)
  local types = (Enum and Enum.PlayerSwingType) or {}
  local st, d = plain(swingType), plain(dur)
  -- Nebenhand und Fernkampf ueberspringen (geheimer Typ zaehlt als Haupthand)
  if st ~= nil and (st == (types.OffHand or 1) or st == (types.Ranged or 2)) then return end
  swing.n = swing.n + 1
  swing.last = GetTime()
  local src = "event"
  if type(d) ~= "number" or d <= 0 then
    -- NEU 1.4.1: Dauer geheim? Tempo lesen, sonst letzte bekannte Dauer nehmen
    local ok, sp = pcall(UnitAttackSpeed, "player")
    d, src = ok and plain(sp) or nil, "tempo"
    if type(d) ~= "number" or d <= 0 then d, src = swing.lastDur, "gemerkt" end
    if type(d) ~= "number" or d <= 0 then d, src = weaponSpeed, "waffe" end
  end
  if type(d) == "number" and d > 0 then
    swing.start, swing.dur, swing.src = GetTime(), d, src
    swing.lastDur = d
  else
    swing.src = "geheim"
  end
end
-- NEU 1.4.1: ausserhalb des Kampfes das Tempo merken (im Kampf ist es oft geheim)
local function SwingSpeedRefresh(now)
  if swing.chk and now - swing.chk < 1 then return end
  swing.chk = now
  local ok, sp = pcall(UnitAttackSpeed, "player")
  sp = ok and plain(sp) or nil
  if type(sp) == "number" and sp > 0 then swing.lastDur = sp end
end

------------------------------------------------------------
-- Oberflaeche
------------------------------------------------------------
local holder = CreateFrame("Frame", "SiegelHelferFrame", UIParent)
holder:SetMovable(true)
holder:SetClampedToScreen(true)
holder:Hide()

local ToggleMenu        -- wird weiter unten gesetzt
local Hud, HudLayout    -- Siegel-Bogen (weiter unten), bei "klassik" nil
local HudCombatStart, HudCombatEnd
local SetLanguage       -- wird weiter unten gesetzt

local handle = CreateFrame("Frame", nil, holder)
handle:SetHeight(14)
handle:SetPoint("BOTTOMLEFT", holder, "TOPLEFT", 0, 2)
handle:SetPoint("BOTTOMRIGHT", holder, "TOPRIGHT", 0, 2)
handle.bg = handle:CreateTexture(nil, "BACKGROUND")
handle.bg:SetAllPoints()
handle.bg:SetColorTexture(0.1, 0.1, 0.2, 0.8)
handle.text = handle:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
handle.text:SetPoint("CENTER")
handle:EnableMouse(true)
handle:RegisterForDrag("LeftButton")
handle:SetScript("OnDragStart", function() holder:StartMoving() end)
handle:SetScript("OnDragStop", function()
  holder:StopMovingOrSizing()
  local p, _, rp, x, y = holder:GetPoint()
  db.point = { p, rp, x, y }
end)
handle:SetScript("OnMouseUp", function(_, btn)
  if btn == "RightButton" and ToggleMenu then ToggleMenu() end
end)

-- NEU 1.2.0: duenner Schwungbalken direkt unter den Slots
local swingBar = CreateFrame("StatusBar", nil, holder)
swingBar:SetPoint("TOPLEFT", holder, "BOTTOMLEFT", 0, -3)
swingBar:SetPoint("TOPRIGHT", holder, "BOTTOMRIGHT", 0, -3)
swingBar:SetHeight(4)
swingBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
swingBar:SetMinMaxValues(0, 1)
swingBar:SetValue(0)
swingBar:EnableMouse(false)
swingBar.bg = swingBar:CreateTexture(nil, "BACKGROUND")
swingBar.bg:SetAllPoints()
swingBar.bg:SetColorTexture(0, 0, 0, 0.65)
swingBar:Hide()

-- Warnung "Kein Siegel!" unter den Slots
local warn = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
warn:SetPoint("TOP", swingBar, "BOTTOM", 0, -4)
warn:SetTextColor(1, 0.2, 0.1)
warn:Hide()

-- NEU 1.1.0: Hinweis "Wechseln: ..." / "Zurueck: ..." (Entfesselter Zorn)
local swapTxt = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
swapTxt:SetPoint("TOP", swingBar, "BOTTOM", 0, -4)
swapTxt:SetTextColor(0.45, 0.8, 1)
swapTxt:Hide()

local slots = {}
local pending = false

-- Gemeinsamer Aufbau fuer Siegel-Slots und den Richturteil-Knopf
local function MakeButton(name)
  local b = CreateFrame("Button", name, holder, "SecureActionButtonTemplate")
  -- Neuere Clients werten Klicks bei "Taste runter" aus; die sichere
  -- Vorlage nimmt davon nur das passende Ereignis.
  b:RegisterForClicks("AnyUp", "AnyDown")

  b.glow = b:CreateTexture(nil, "BACKGROUND")
  b.glow:SetPoint("TOPLEFT", -3, 3)
  b.glow:SetPoint("BOTTOMRIGHT", 3, -3)

  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")

  b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
  b.cd:SetAllPoints()
  b.cd.noCooldownCount = true                      -- OmniCC & Co. fernhalten
  if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(true) end
  if b.cd.SetDrawEdge then b.cd:SetDrawEdge(false) end

  local ov = CreateFrame("Frame", nil, b)
  ov:SetAllPoints()
  ov:SetFrameLevel(b.cd:GetFrameLevel() + 2)
  -- FontStrings mit Schrift-Vorlage anlegen: ohne Schrift bricht
  -- SetText() mit "Font not set" ab und das ganze Addon laedt nicht.
  b.time = ov:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  b.time:SetPoint("CENTER", 0, 0)
  b.num = ov:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.num:SetPoint("TOPLEFT", 2, -2)
  b.num:SetTextColor(0.8, 0.8, 0.8)
  -- NEU 1.1.0: Stapelzahl oben rechts und drei Punkte unten
  b.stack = ov:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  b.stack:SetPoint("TOPRIGHT", -1, -1)
  b.pips = {}
  for p = 1, ECHO_MAX do
    local t = ov:CreateTexture(nil, "OVERLAY")
    t:Hide()
    b.pips[p] = t
  end
  -- NEU 1.2.0: Rahmen fuer die vom Spiel gezeichneten Stapel-Punkte
  b.pipHost = CreateFrame("Frame", nil, b)
  b.pipHost:SetAllPoints()
  b.pipHost:SetFrameLevel(ov:GetFrameLevel() + 1)
  b.nativeCache = {}

  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

for i = 1, MAX_SLOTS do
  local b = MakeButton("SiegelHelferSlot" .. i)
  b.num:SetText(i)
  b:SetScript("OnEnter", function(self)
    local s = SEALS[self.key]
    if not s then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(ShowName(s), 1, 0.82, 0)
    if s.known then
      GameTooltip:AddLine(L("Klick: Siegel wirken", "Click: cast seal"), 1, 1, 1)
    else
      GameTooltip:AddLine(L("Noch nicht gelernt", "Not learned yet"), 1, 0.3, 0.3)
    end
    local e = echo[self.key]
    if db.stacks and e and e.n and e.exp > GetTime() then
      GameTooltip:AddLine(L("Entfesselter Zorn: ", "Unsealed Wrath: ") .. e.n .. "/" .. ECHO_MAX ..
                          L(" Stapel", " stacks") .. (e.est and L(" (gezählt)", " (counted)") or ""), 0.45, 0.8, 1)
    end
    GameTooltip:AddLine(L("Einstellungen: /siegel", "Settings: /seals"), 0.6, 0.6, 0.6)
    GameTooltip:Show()
  end)
  slots[i] = b
end

local judgeBtn = MakeButton("SiegelHelferJudge")
judgeBtn:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  GameTooltip:SetText(JUDGE.name or (CLIENT_DE and JUDGE.de or JUDGE.en), 1, 0.82, 0)
  GameTooltip:AddLine(L("Klick: Richturteil auf dein Ziel", "Click: Judgement on your target"), 1, 1, 1)
  GameTooltip:AddLine(L("Grün: bereit", "Green: ready"), 0.3, 1, 0.3)
  GameTooltip:Show()
end)

------------------------------------------------------------
-- NEU 1.2.0: Stapel-Punkte vom Spiel zeichnen lassen (Aura-Container).
-- Das Spiel zeigt den Echo-Buff samt Stapelzahl selbst an, auch im Kampf;
-- das Addon liest davon nichts zurueck. Punkt 1 erscheint mit dem Buff,
-- Punkt 2 und 3 ueber "Application Bars" ab 2 bzw. 3 Stapeln.
-- Regeln: nur ausserhalb des Kampfes bauen/aendern, Maus aus.
------------------------------------------------------------
local PIP_COL = { { 1, 1, 1 }, { 1, 0.82, 0 }, { 1, 0.45, 0.1 } }
local nativeErr

local function PipRect(size, p)
  local pw = math.floor((size - 8) / ECHO_MAX) - 2
  local ph = math.max(3, math.floor(size * 0.09))
  return 4 + (p - 1) * (pw + 2), pw, ph
end

local function BuildNative(b, key, size, prefix)
  prefix = prefix or "SiegelHelferEcho"
  local s = SEALS[key]
  if not s.echo then return nil end
  local ok, c = pcall(CreateFrame, "AuraContainer", nil, b.pipHost, "CustomAuraContainerTemplate")
  if not ok or not c or type(c.AddAuraSlot) ~= "function" then
    nativeErr = "CreateFrame: " .. tostring(c)
    return nil
  end
  local host = b.pipHost
  local okB, err = pcall(function()
    if c.SetEnabled then c:SetEnabled(false) end
    if c.SetAuraProcessingPolicy and CustomAuraContainerAuraProcessingPolicy then
      c:SetAuraProcessingPolicy(CustomAuraContainerAuraProcessingPolicy.None)
    end
    c:ClearAllPoints()
    c:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
    c:SetSize(size, size)
    if c.SetMouseClickEnabled then c:SetMouseClickEnabled(false) end
    if c.SetMouseMotionEnabled then c:SetMouseMotionEnabled(false) end
    c:SetUnit("player")
    local function pip(parent, p)
      local x, w, h = PipRect(size, p)
      local t = parent:CreateTexture(nil, "OVERLAY")
      t:SetSize(w, h)
      t:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", x, 3)
      local col = PIP_COL[p]
      t:SetColorTexture(col[1], col[2], col[3], 1)
    end
    local function fromStacks(button, n)
      local bar = CreateFrame("StatusBar", nil, button)
      bar:SetSize(size, size)
      bar:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
      bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
      bar:SetStatusBarColor(0, 0, 0, 0)
      bar:EnableMouse(false)
      pip(bar, n)
      button:SetApplicationBar(bar, { minApplications = n, maxApplications = n + 1 })
    end
    local function slot(name, build)
      c:AddAuraSlot(name, "HELPFUL", {
        candidateFilters = { includeSpellIDs = { [s.echo] = true } },
        initializeFrame = function(button)
          button:EnableMouse(false)
          button:ClearAllPoints()
          button:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
          button:SetSize(size, size)
          build(button)
        end,
      })
    end
    slot(prefix .. "A" .. key, function(button) pip(button, 1); fromStacks(button, 2) end)
    slot(prefix .. "B" .. key, function(button) fromStacks(button, 3) end)
    c:SetEnabled(true)
  end)
  if not okB then
    nativeErr = tostring(err)
    pcall(c.Hide, c)
    if c.SetEnabled then pcall(c.SetEnabled, c, false) end
    return nil
  end
  nativeErr = nil
  return c
end

------------------------------------------------------------
-- NEU 1.4.2: Restzeiten und Hinweise zeichnet das Spiel selbst.
-- Im Kampf sind Buff-Werte geheim; eigenes Mitzaehlen lag immer wieder
-- daneben. Ein Aura-Container zeigt die Restzeit (SetDurationText) und
-- die Stapel (Application Bars) direkt vom Buff an, auch im Kampf.
-- Das Addon liest davon nichts zurueck. Idee wie in "Pally Seal Cooldowns"
-- (MIT) und iSealTwist, eigener Code.
------------------------------------------------------------
-- NV.textBroken: das Spiel bietet keine Zeit-Bindung
-- NV.hint[Siegel] = "full"/"back", vom Spiel gezeigt (OnShow); NV.hintSeen: kam schon einmal
-- NV.hintHold[Siegel] = { frame, c }; NV.hintsNative: Hinweis-Texte kommen vom Spiel
-- NV.hudNote: Text unter dem Bogen
local NV = { hint = {}, hintHold = {} }
do

local function IdSet(ids)
  local t = {}
  for _, id in ipairs(ids) do t[id] = true end
  return t
end

local function NewContainer(parent, anchor, size)
  local c = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")
  if not c or type(c.AddAuraSlot) ~= "function" then error("AuraContainer fehlt") end
  if c.SetEnabled then c:SetEnabled(false) end
  if c.SetAuraProcessingPolicy and CustomAuraContainerAuraProcessingPolicy then
    c:SetAuraProcessingPolicy(CustomAuraContainerAuraProcessingPolicy.None)
  end
  c:ClearAllPoints()
  c:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, 0)
  c:SetSize(size, size)
  if c.SetMouseClickEnabled then c:SetMouseClickEnabled(false) end
  if c.SetMouseMotionEnabled then c:SetMouseMotionEnabled(false) end
  c:SetUnit("player")
  return c
end

local function BindTime(button, fs)
  if type(button.SetDurationText) ~= "function" or not pcall(button.SetDurationText, button, fs, {}) then
    NV.textBroken = true
    fs:Hide()
  end
end

-- Container bauen; build(c) legt die Slots an. Fehler -> nil (dann eigene Anzeige).
local function MakeNative(parent, anchor, size, build)
  local ok, c = pcall(NewContainer, parent, anchor, size)
  if not ok then nativeErr = tostring(c); return nil end
  local okB, err = pcall(build, c)
  if not okB then
    nativeErr = tostring(err)
    pcall(c.Hide, c)
    if c.SetEnabled then pcall(c.SetEnabled, c, false) end
    return nil
  end
  if c.SetFrameLevel and anchor.GetFrameLevel then pcall(c.SetFrameLevel, c, anchor:GetFrameLevel() + 6) end
  c:SetEnabled(true)
  return c
end

-- Restzeit eines Buffs (Zauber-IDs) als Zahl mitten auf anchor
local function NativeTimer(parent, anchor, size, ids, name, fontSize, extra)
  return MakeNative(parent, anchor, size, function(c)
    c:AddAuraSlot(name, "HELPFUL", {
      candidateFilters = { includeSpellIDs = IdSet(ids) },
      initializeFrame = function(button)
        button:EnableMouse(false)
        button:ClearAllPoints()
        button:SetAllPoints(anchor)
        if extra then extra(button) end
        local fs = button:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        fs:SetFont(STANDARD_TEXT_FONT, fontSize, "THICKOUTLINE")
        fs:SetPoint("CENTER", anchor, "CENTER", 0, 0)
        fs:SetTextColor(1, 1, 1)
        BindTime(button, fs)
      end,
    })
  end)
end

-- Container wechseln (nur ausserhalb des Kampfes): t[field] = aktiver Container
local function UseNative(t, field, id, build)
  if InCombatLockdown() then return end
  if t[field .. "Id"] == id then return end
  local old = t[field]
  if old then
    pcall(old.Hide, old)
    if old.SetEnabled then pcall(old.SetEnabled, old, false) end
  end
  t[field], t[field .. "Id"] = nil, id
  if not id then return end
  t.ncache = t.ncache or {}
  local c = t.ncache[id]
  if c == nil then
    c = build() or false
    t.ncache[id] = c
  elseif c then
    pcall(c.Show, c)
    if c.SetEnabled then pcall(c.SetEnabled, c, true) end
  end
  if c then t[field] = c end
end

-- Zeigt das Spiel die Zeit an dieser Stelle? (dann eigene Zahl weglassen)
local function NativeTime(t, field)
  return t[field] ~= nil and not NV.textBroken
end

-- Wechsel-/Zurueck-Hinweis vom Spiel: je Echo ein Rahmen mit Text, den das
-- Spiel bei 3 Stapeln (bzw. beim Wechsel-Siegel ab 1 Stapel) einblendet.
-- Das Addon blendet nur den Rahmen des gerade aktiven Siegels ein, im Kampf.

local function HintKeys()
  local plan = WsPlan()
  if plan then return plan.keep, plan.swap end
  local main = db.slots[1]
  return main, NextSeal(main)
end

local function BuildHint(key, kind, text, fontSize)
  local h = NV.hintHold[key]
  local f = h.frame
  return MakeNative(f, f, 30, function(c)
    c:SetSize(320, 30)
    c:AddAuraSlot("SiegelHelferHint" .. kind .. key .. fontSize, "HELPFUL", {
      candidateFilters = { includeSpellIDs = { [SEALS[key].echo] = true } },
      initializeFrame = function(button)
        button:EnableMouse(false)
        button:ClearAllPoints()
        button:SetAllPoints(f)
        local host = button
        do   -- 1.4.2: beide Hinweise erst bei 3 Stapeln (Wunsch von Michael)
          local bar = CreateFrame("StatusBar", nil, button)
          bar:SetAllPoints(f)
          bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
          bar:SetStatusBarColor(0, 0, 0, 0)
          bar:EnableMouse(false)
          local need = math.max(1, math.min(ECHO_MAX, db.stackAt or ECHO_MAX))
          button:SetApplicationBar(bar, { minApplications = need, maxApplications = ECHO_MAX + 1 })
          host = bar
        end
        local fs = host:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        fs:SetFont(STANDARD_TEXT_FONT, fontSize, "OUTLINE")
        fs:SetPoint("CENTER", f, "CENTER", 0, 0)
        fs:SetTextColor(0.45, 0.8, 1)
        fs:SetText(text)
        -- sagt dem Addon, wann das Spiel den Hinweis zeigt (fuer Ton und Leuchten)
        local det = CreateFrame("Frame", nil, host)
        -- FIX 1.4.3: WoW sperrt OnShow/OnHide hier teilweise (geheime Buff-Werte).
        -- Dann bleibt NV.hintSeen leer, Ton und Leuchten folgen der eigenen Zaehlung.
        -- OnHide zuerst: ohne OnHide darf OnShow den Hinweis nie setzen.
        if pcall(det.SetScript, det, "OnHide", function() if NV.hint[key] == kind then NV.hint[key] = nil end end) then
          pcall(det.SetScript, det, "OnShow", function() NV.hint[key] = kind; NV.hintSeen = true end)
        end
      end,
    })
  end)
end

local function RefreshHints()
  if InCombatLockdown() or not db then return end
  local on = db.stacks and TalentKnown()
  local main, swap = HintKeys()
  local fontSize = math.floor(15 * ((db.hud and db.hudScale) or 1))
  local any = false
  for _, key in ipairs(ORDER) do
    local s = SEALS[key]
    if s.echo then
      local id
      if on and s.known then
        if key == swap and main and SEALS[main] and SEALS[main].known then
          id = "back:" .. L("Zurück: ", "Back: ") .. ShowName(SEALS[main])
        else
          local nk = NextSeal(key)
          id = "full:" .. (nk and (L("Wechseln: ", "Switch: ") .. ShowName(SEALS[nk])) or L("Siegel wechseln!", "Switch seal!"))
        end
        id = id .. ":" .. (db.stackAt or ECHO_MAX) .. ":" .. fontSize
      end
      local h = NV.hintHold[key]
      if not h then
        h = { frame = CreateFrame("Frame", nil, UIParent) }
        h.frame:SetSize(320, 30)
        h.frame:Hide()
        NV.hintHold[key] = h
      end
      UseNative(h, "c", id, function()
        local kind, text = id:match("^(%a+):(.*):%d+:%d+$")
        return BuildHint(key, kind, text, fontSize)
      end)
      if h.c then any = true end
      h.frame:ClearAllPoints()
      if db.hud and NV.hudNote then h.frame:SetPoint("TOP", NV.hudNote, "TOP", 0, 6)
      else h.frame:SetPoint("CENTER", swapTxt, "CENTER", 0, 0) end
    end
  end
  NV.hintsNative = any
end

  NV.UseNative, NV.NativeTimer, NV.NativeTime = UseNative, NativeTimer, NativeTime
  NV.RefreshHints, NV.HintKeys = RefreshHints, HintKeys
end

-- Pro Slot den passenden Container einschalten (nur ausserhalb des Kampfes)
local function RefreshNative()
  if InCombatLockdown() or not db then return end
  for _, b in ipairs(slots) do
    local key = b.key
    local want = db.stacks and TalentKnown() and key and SEALS[key] and SEALS[key].echo and key or nil
    local id = want and (want .. ":" .. db.size)
    if b.nativeId ~= id then
      if b.native then
        pcall(b.native.Hide, b.native)
        if b.native.SetEnabled then pcall(b.native.SetEnabled, b.native, false) end
      end
      b.native, b.nativeId = nil, nil
      if id then
        local c = b.nativeCache[id]
        if c == nil then
          c = BuildNative(b, want, db.size)
          b.nativeCache[id] = c or false
        elseif c then
          pcall(c.Show, c)
          if c.SetEnabled then pcall(c.SetEnabled, c, true) end
        end
        if c then b.native, b.nativeId = c, id end
      end
    end
    -- NEU 1.4.2: Restzeit des Siegels vom Spiel
    local sk = key and SEALS[key] and key
    NV.UseNative(b, "nTime", sk and (sk .. ":" .. db.size), function()
      return NV.NativeTimer(b.pipHost, b, db.size, SEALS[sk].ids,
        (b:GetName() or "SiegelHelferSlot") .. "Zeit" .. sk .. db.size, math.floor(db.size * 0.42))
    end)
  end
  NV.RefreshHints()
end

local function Layout()
  if InCombatLockdown() then pending = true return end
  local size, gap = db.size, 6
  local n = db.count
  local showJudge = db.judge and JUDGE.known
  local function place(b, idx, extra)
    b:SetSize(size, size)
    b:ClearAllPoints()
    local off = (idx - 1) * (size + gap) + (extra or 0)
    if db.vertical then
      b:SetPoint("TOP", holder, "TOP", 0, -off)
    else
      b:SetPoint("LEFT", holder, "LEFT", off, 0)
    end
    b.time:SetFont(STANDARD_TEXT_FONT, math.floor(size * 0.42), "OUTLINE")
    b.num:SetFont(STANDARD_TEXT_FONT, math.max(8, math.floor(size * 0.22)), "OUTLINE")
    if b.stack then
      b.stack:SetFont(STANDARD_TEXT_FONT, math.max(10, math.floor(size * 0.32)), "THICKOUTLINE")
      local pw = math.floor((size - 8) / ECHO_MAX) - 2
      local ph = math.max(3, math.floor(size * 0.09))
      for p, t in ipairs(b.pips) do
        t:SetSize(pw, ph)
        t:ClearAllPoints()
        t:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 4 + (p - 1) * (pw + 2), 3)
      end
    end
  end
  for i, b in ipairs(slots) do
    if i <= n then
      place(b, i)
      b:Show()
    else
      b:Hide()
    end
  end
  local total = n * size + (n - 1) * gap
  if showJudge then
    place(judgeBtn, n + 1, 6)                      -- etwas Abstand zu den Siegeln
    judgeBtn:Show()
    total = total + gap + 6 + size
  else
    judgeBtn:Hide()
  end
  if db.vertical then holder:SetSize(size, total) else holder:SetSize(total, size) end
  if db.locked then handle:Hide() else handle:Show() end
  -- Siegel-Leiste ein-/ausschaltbar (der Bogen bleibt)
  if STYLE ~= "klassik" and db.bar == false then holder:Hide() else holder:Show() end
  RefreshNative()
  if HudLayout then pcall(HudLayout) end
end

local function ApplySlots()
  if HudLayout then pcall(HudLayout) end
  for i, b in ipairs(slots) do
    local key = db.slots[i]
    if not SEALS[key] then key = DEFAULTS.slots[i]; db.slots[i] = key end
    b.key = key
    b.icon:SetTexture(SEALS[key].icon)
  end
  judgeBtn.icon:SetTexture(JUDGE.icon)
  if InCombatLockdown() then pending = true return end
  for _, b in ipairs(slots) do
    b:SetAttribute("type", "spell")
    b:SetAttribute("spell", SEALS[b.key].name)
  end
  judgeBtn:SetAttribute("type", "spell")
  judgeBtn:SetAttribute("spell", JUDGE.name)
  RefreshNative()
end

local function ClearCD(b)
  if b.cdOn then
    if b.cd.Clear then b.cd:Clear() else b.cd:SetCooldown(0, 0) end
    b.cdOn, b.cdExp, b.cdIid = nil, nil, nil
  end
end

local function SoundIndex()
  for i, snd in ipairs(SOUNDS) do if snd.key == db.soundKind then return i end end
  return 1
end

local function VolStep()
  return math.max(1, math.min(10, math.floor((db.volume or 0.7) * 10 + 0.5))) * 10
end

local function PlaySoundNow()
  local snd = SOUNDS[SoundIndex()]
  if snd.key == "glocke" then
    -- eigene Tondatei je Lautstaerke (10 % - 100 %), so haengt sie nicht an der Spiel-Lautstaerke
    local ok, will = pcall(PlaySoundFile, ADDON_PATH .. "Sounds\\Glocke_" .. VolStep() .. ".ogg", "Master")
    if ok and will then return true end
    pcall(PlaySound, SOUNDS[1].kit, "Master")
    return false
  end
  if snd.key == "custom" then
    for _, f in ipairs(CUSTOM_FILES) do
      local ok, will = pcall(PlaySoundFile, ADDON_PATH .. f, "Master")
      if ok and will then return true end
    end
    pcall(PlaySound, SOUNDS[1].kit, "Master")    -- Datei fehlt: Raid-Warnung
    return false
  end
  pcall(PlaySound, snd.kit, "Master")
  return true
end

-- kind = "swap" fuer den Wechsel-Hinweis, sonst Ablauf / kein Siegel
local function PlayWarn(kind)
  if kind == "swap" then
    if db.soundSwap then PlaySoundNow() end
  elseif db.sound then
    PlaySoundNow()
  end
end

------------------------------------------------------------
-- Zeichnen (20x pro Sekunde)
------------------------------------------------------------
local noSealShown = false

local function DrawJudge(now)
  if not judgeBtn:IsShown() then return end
  local s, d
  if C_Spell and C_Spell.GetSpellCooldown then
    local ok, info = pcall(C_Spell.GetSpellCooldown, JUDGE.id)
    if ok and type(info) == "table" then s, d = info.startTime, info.duration end
  elseif GetSpellCooldown then
    s, d = try(GetSpellCooldown, JUDGE.id)
  end
  -- Abklingzeit laenger als die globale Abklingzeit?
  local readable, onCD = pcall(function()
    if s == nil or d == nil then error("unbekannt") end
    return d > 1.6 and (s + d) > now
  end)
  local f = Forge()
  if readable and onCD and f then pcall(f.LearnCD, "richt", d) end
  -- eigene Zaehlung ab dem Wirken: wenn das Spiel nichts Lesbares liefert,
  -- oder kurz nach dem Wirken "bereit" meldet
  local cast = judgeCast or (f and f.CastAt(JUDGE.id))
  local dur = (f and f.GetCD("richt")) or JUDGE_CD
  if cast and now < cast + dur and (not readable or (not onCD and now - cast < 1.5)) then
    if not judgeBtn.cdOn or judgeBtn.cdExp ~= cast + dur then
      if pcall(judgeBtn.cd.SetCooldown, judgeBtn.cd, cast, dur) then judgeBtn.cdOn = true; judgeBtn.cdExp = cast + dur end
    end
    judgeBtn.icon:SetVertexColor(0.6, 0.6, 0.6)
    judgeBtn.glow:SetColorTexture(0, 0, 0, 0.6)
    return
  end
  local ok = readable
  -- gar keine Werte: als bereit zeigen; geheime Werte: unten an die Uhr geben (wie bisher)
  if not readable and (s == nil or d == nil) then ok, onCD = true, false end
  if ok and not onCD then
    ClearCD(judgeBtn)
    judgeBtn.icon:SetVertexColor(1, 1, 1)
    if state.key then
      local p = 0.5 + 0.5 * math.sin(now * 6)    -- gruen: Richturteil bereit
      judgeBtn.glow:SetColorTexture(0.1, 1, 0.1, 0.4 + 0.5 * p)
    else
      judgeBtn.glow:SetColorTexture(0, 0, 0, 0.6)
    end
    return
  end
  -- Auf Abklingzeit (oder Werte im Kampf geheim): Uhr zeigen
  if not judgeBtn.cdOn or not ok then
    if pcall(judgeBtn.cd.SetCooldown, judgeBtn.cd, s, d) then judgeBtn.cdOn = true end
  end
  judgeBtn.icon:SetVertexColor(0.6, 0.6, 0.6)
  judgeBtn.glow:SetColorTexture(0, 0, 0, 0.6)
end

-- Stapel an einem Slot zeichnen (Zahl + drei Punkte)
-- e = Stapel (gelesen oder gezaehlt), native = das Spiel zeichnet die Punkte
local function DrawStacks(b, e, full, now, native, showBg)
  local n = e and e.n
  -- Zahl: gelesen immer; nur gezaehlt bloss dann, wenn das Spiel keine Punkte zeichnet
  if n and (not e.est or not native) then
    local c = PIP_COL[math.min(n, ECHO_MAX)]
    b.stack:SetText(n)
    b.stack:SetTextColor(c[1], c[2], c[3])
  else
    b.stack:SetText("")
  end
  local p = full and (0.5 + 0.5 * math.sin(now * 10)) or 1
  for i, t in ipairs(b.pips) do
    if native then
      -- leere Punkte als Hintergrund, die farbigen kommen vom Spiel
      if showBg then t:SetColorTexture(0, 0, 0, 0.7); t:Show() else t:Hide() end
    elseif n then
      local c = PIP_COL[math.min(n, ECHO_MAX)]
      if i <= n then t:SetColorTexture(c[1], c[2], c[3], 0.6 + 0.4 * p)
      else t:SetColorTexture(0, 0, 0, 0.7) end
      t:Show()
    else
      t:Hide()
    end
  end
end

local swapShown = false
local echoScanAt = 0

local exactAt = 0
-- NEU 1.4.0: genaue Restzeit aus dem Dauer-Objekt (5x pro Sekunde)
local function ExactUpdate(now)
  if now < exactAt then return end
  exactAt = now + 0.2
  if not (state.key and state.iid) then state.durObj = nil; return end
  local o = DurObj(state.iid)
  state.durObj = o
  if not o then return end
  local endT, total = DurTimes(o)
  if (state.logDur or 0) < now then
    state.logDur = now + 1
    Log("DUROBJ", state.iid, endT and (endT - now), total, state.exp and (state.exp - now))
  end
  if endT then
    if not state.exp or math.abs(endT - state.exp) > 0.05 then state.exp, state.dur = endT, total end
    if not state.exact then LearnDur(state.key, total) end
    state.exact = true
  end
end


local function Draw()
  local now = GetTime()
  ExactUpdate(now)
  SwingSpeedRefresh(now)
  if db.debug and now >= (state.logSnap or 0) and UnitAffectingCombat("player") then
    state.logSnap = now + 2
    local e = state.key and echo[state.key]
    Log("SNAP", state.key, state.exp and (state.exp - now), state.iid, state.exact, state.durObj ~= nil,
        e and e.n, e and (e.exp - now))
  end
  local rem
  if state.key and state.exp then
    rem = state.exp - now
    if rem <= 0 then Clear(); rem = nil end
  end

  -- Stapel von Entfesselter Zorn (5x pro Sekunde nachfragen, sonst bei UNIT_AURA)
  if db.stacks and now >= echoScanAt then
    echoScanAt = now + 0.2
    Resolve(false)                -- offenen Schlag auswerten (falls kein Timer kam)
    ScanEchoes()
  end
  local E = {}
  for k, e in pairs(echo) do
    if e.exp > now then E[k] = e else echo[k] = nil end
  end
  local testing = now < state.testUntil
  if testing then E = { [db.slots[1]] = { n = ECHO_MAX, exp = state.testUntil } } end
  local talent = db.stacks and TalentKnown()

  for i = 1, db.count do
    local b = slots[i]
    local s = SEALS[b.key]
    if rem and state.key == b.key then
      -- aktives Siegel: hell, Restzeit, goldener Rahmen
      b.icon:SetDesaturated(false)
      b.icon:SetVertexColor(1, 1, 1)
      if NV.NativeTime(b, "nTime") and not testing then
        b.time:SetText("")                              -- 1.4.2: Zahl kommt vom Spiel
      elseif rem < db.flashAt then
        b.time:SetFormattedText("%.1f", rem)
      else
        b.time:SetFormattedText("%d", math.floor(rem))   -- 1.4.2: abgerundet wie die Buff-Leiste
      end
      if rem <= db.flashAt then
        local p = 0.5 + 0.5 * math.sin(now * 12)       -- schnelles Blinken
        b.glow:SetColorTexture(1, 0.15, 0.05, 0.3 + 0.7 * p)
        b.icon:SetAlpha(0.5 + 0.5 * p)
        b.time:SetTextColor(1, 0.3, 0.2)
      else
        b.glow:SetColorTexture(1, 0.82, 0, 0.9)
        b.icon:SetAlpha(1)
        b.time:SetTextColor(1, 1, 1)
      end
      if state.durObj and not state.exact and b.cd.SetCooldownFromDurationObject then
        -- Zahlen geheim: das Spiel zeichnet die Uhr selbst genau
        if b.cdIid ~= state.iid then
          if pcall(b.cd.SetCooldownFromDurationObject, b.cd, state.durObj) then b.cdOn = true end
          b.cdIid, b.cdExp = state.iid, state.exp
        end
      elseif b.cdExp ~= state.exp or b.cdIid then
        if pcall(b.cd.SetCooldown, b.cd, state.exp - state.dur, state.dur) then b.cdOn = true end
        b.cdExp, b.cdIid = state.exp, nil
      end
    else
      -- nicht aktiv: gedimmt, keine Zeit, kein Blinken
      b.time:SetText("")
      ClearCD(b)
      b.glow:SetColorTexture(0, 0, 0, 0.6)
      local known = s and s.known
      b.icon:SetDesaturated(not known)
      b.icon:SetVertexColor(0.6, 0.6, 0.6)
      b.icon:SetAlpha(known and 0.8 or 0.45)
    end
    local e = db.stacks and E[b.key]
    local native = b.native ~= nil and not testing
    if native then b.pipHost:Show() else b.pipHost:Hide() end
    DrawStacks(b, e, e and e.n and e.n >= db.stackAt and b.key == state.key, now,
               native, talent and s and s.echo and true)
  end

  -- NEU 1.1.0: Wechsel-Hinweis. Volle Stapel am aktiven Siegel -> anderes
  -- Siegel wirken, damit der naechste Treffer die Stapel ausloest.
  -- Danach zum gestapelten Siegel zurueck.
  if state.backTo and (state.key == state.backTo or now > (state.backUntil or 0)) then
    state.backTo = nil
  end
  local hintKey, hintText
  local plan = WsPlan()
  local need = (plan and state.key == plan.keep) and plan.n or db.stackAt
  -- FIX 1.4.2: Hinweise nur im Kampf (ausserhalb hat "Zurueck" noch 15 Sek.
  -- weitergeblinkt). Die Vorschau zeigt sie trotzdem.
  local inFight = UnitAffectingCombat("player") or testing
  if not inFight then state.backTo = nil end
  if db.stacks and rem and inFight then
    local e = E[state.key]
    if e and e.n and e.n >= need then
      local hm, hs = NV.HintKeys()
      state.swapFrom = state.key
      state.backTo = nil
      if state.key == hs and hm and SEALS[hm] and SEALS[hm].known then
        hintKey = hm
        hintText = L("Zurück: ", "Back: ") .. ShowName(SEALS[hm])
      else
        hintKey = NextSeal(state.key)
        if hintKey then hintText = L("Wechseln: ", "Switch: ") .. ShowName(SEALS[hintKey])
        else hintText = L("Siegel wechseln!", "Switch seal!") end
      end
    end
  end
  -- NEU 1.4.2: Hinweis-Text vom Spiel. Ton und Leuchten folgen dem Spiel,
  -- sobald es den Hinweis einmal gemeldet hat, sonst der eigenen Zaehlung.
  local nativeText = NV.hintsNative and not testing
  if nativeText and NV.hintSeen then
    local kind = inFight and state.key and NV.hint[state.key]
    if kind == "full" then
      hintKey = NextSeal(state.key)
      hintText = hintKey and (L("Wechseln: ", "Switch: ") .. ShowName(SEALS[hintKey])) or L("Siegel wechseln!", "Switch seal!")
    elseif kind == "back" then
      hintKey = NV.HintKeys()
      hintText = hintKey and (L("Zurück: ", "Back: ") .. ShowName(SEALS[hintKey])) or nil
    else
      hintKey, hintText = nil, nil
    end
  end
  do
    local fightNow = UnitAffectingCombat("player") and not UnitIsDeadOrGhost("player")
    local pa = 0.5 + 0.5 * (0.5 + 0.5 * math.sin(now * 8))
    for key, h in pairs(NV.hintHold) do
      local sh = nativeText and fightNow and db.stacks and rem and h.c ~= nil and state.key == key and true or false
      if h.frame:IsShown() ~= sh then h.frame:SetShown(sh) end
      if sh then h.frame:SetAlpha(db.hintText ~= false and pa or 0) end
    end
  end
  local hudShown = Hud and Hud(now, rem, E, hintKey, hintText, testing, nativeText)
  if hintText then
    local p = 0.5 + 0.5 * math.sin(now * 8)
    -- FIX 1.4.2: steht der Bogen, zeigt nur er den Text (sonst stand er doppelt da)
    if hudShown or nativeText or db.hintText == false then swapTxt:Hide() else
      swapTxt:SetText(hintText)
      swapTxt:SetAlpha(0.5 + 0.5 * p)
      swapTxt:Show()
    end
    for i = 1, db.count do
      if slots[i].key == hintKey then
        slots[i].glow:SetColorTexture(0.3, 0.7, 1, 0.35 + 0.6 * p)
        slots[i].icon:SetVertexColor(1, 1, 1)
        slots[i].icon:SetAlpha(1)
      end
    end
    if not swapShown then swapShown = true; PlayWarn("swap") end
  else
    swapTxt:Hide()
    swapShown = false
  end

  -- Warnton einmal pro Siegel, wenn das Blinken beginnt
  -- (bei der Vorschau nur, wenn der Ton eingeschaltet ist – wie im Spiel)
  if rem and rem <= db.flashAt and not state.warned then
    state.warned = true
    PlayWarn()
  end

  -- Warnung: im Kampf kein Siegel aktiv
  local noSeal = db.warnNoSeal and anyKnown and not rem
                 and UnitAffectingCombat("player") and not UnitIsDeadOrGhost("player")
  if noSeal then
    local p = 0.5 + 0.5 * math.sin(now * 8)
    warn:SetAlpha(0.4 + 0.6 * p)
    warn:Show()
    for i = 1, db.count do
      if SEALS[slots[i].key].known then
        slots[i].glow:SetColorTexture(1, 0.1, 0.05, 0.25 + 0.5 * p)
      end
    end
    if not noSealShown then noSealShown = true; PlayWarn() end
  else
    warn:Hide()
    noSealShown = false
  end

  -- NEU 1.2.0: Schwungbalken
  local sw = db.swingBar and (talent or testing)
  if sw and swing.start and now < swing.start + swing.dur then
    swingBar:SetValue((now - swing.start) / swing.dur)
    -- NEU 1.3.0: Farbe des aktiven Siegels (blau, solange ein Wechsel-Hinweis steht)
    local c = hintText and { 0.3, 0.7, 1 } or SEAL_COL[state.key or ""] or { 1, 0.82, 0.3 }
    swingBar:SetStatusBarColor(c[1], c[2], c[3])
    swingBar:Show()
  elseif sw and testing then
    swingBar:SetValue((now % 2.6) / 2.6)
    swingBar:SetStatusBarColor(0.3, 0.7, 1)
    swingBar:Show()
  elseif sw and UnitAffectingCombat("player") then
    swingBar:SetValue(0)
    swingBar:Show()
  else
    swingBar:Hide()
  end

  DrawJudge(now)
end

local elapsed = 0
local driver = CreateFrame("Frame")       -- zeichnet auch, wenn die Leiste aus ist
driver:Hide()
-- NEU 1.4.1: Fehler beim Zeichnen nicht stumm schlucken, sondern melden
local errSeen, errCount = {}, 0
local function ReportError(where, err)
  local msg = tostring(err)
  if errSeen[msg] or errCount >= 5 then return end
  errSeen[msg], errCount = true, errCount + 1
  if DEFAULT_CHAT_FRAME then
    DEFAULT_CHAT_FRAME:AddMessage("|cffff5555Siegel-Helfer " .. VERSION .. " Fehler (" .. where .. "): " .. msg .. "|r")
  end
end
driver:SetScript("OnUpdate", function(_, e)
  elapsed = elapsed + e
  if elapsed < 0.05 then return end
  elapsed = 0
  local ok, err = pcall(Draw)
  if not ok then ReportError("Draw", err) end
end)


------------------------------------------------------------
-- NEU 1.4.0: Siegel-Bogen (STYLE "bogen")
-- Weicher, leuchtender Bogen links neben der Figur in der Farbe des
-- Siegels (eigene Grafiken im Ordner Textures, keine Einzelstuecke).
-- Er leert sich von oben, ein Funke sitzt am Kopf. Innen laeuft der
-- Schwungtimer als duenner Bogen mit. Dazu Siegel-Symbol mit grosser
-- Restzeit, Echo-Symbol mit Restzeit des Echos und Stapel-Quadrate.
-- Beim Wechsel-Hinweis leuchtet der Bogen blau, das naechste Siegel
-- erscheint an der Spitze. Komplett eigener Code.
------------------------------------------------------------
if STYLE ~= "klassik" then
  local TEX = ADDON_PATH .. "Textures\\"
  -- Geometrie der Grafiken (128 x 256): Kreismitte (162|128), Radius 150,
  -- Bogen von 128 Grad (oben) bis 232 Grad (unten), Schwung innen Radius 141
  local TW, TH, TCX, TCY, TR = 128, 256, 162, 128, 150
  local A_TOP, A_BOT = math.rad(128), math.rad(232)

  local hud = CreateFrame("Frame", "SiegelHelferHUD", UIParent)
  hud:SetMovable(true)
  hud:SetClampedToScreen(true)
  hud:SetFrameStrata("MEDIUM")
  hud:Hide()
  local origin = CreateFrame("Frame", nil, hud)        -- Kreismitte = Figur
  origin:SetSize(1, 1)

  hud.bg = hud:CreateTexture(nil, "BACKGROUND")
  hud.bg:SetAllPoints()
  hud.bg:SetColorTexture(0.1, 0.25, 0.5, 0.25)
  hud.lbl = hud:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  hud.lbl:SetPoint("BOTTOM", hud, "TOP", 0, 2)
  hud:RegisterForDrag("LeftButton")
  hud:SetScript("OnDragStart", function(self) if not db.locked and not InCombatLockdown() then self:StartMoving() end end)
  hud:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    db.hudPoint = { p, rp, x, y }
  end)
  hud:SetScript("OnMouseUp", function(_, btn)
    if btn == "RightButton" and ToggleMenu then ToggleMenu() end
  end)

  local function ArcTex(file, layer, sub, add)
    local t = origin:CreateTexture(nil, layer, nil, sub)
    t:SetTexture(TEX .. file)
    if add then pcall(t.SetBlendMode, t, "ADD") end
    return t
  end
  local track = ArcTex("ArcCore", "BACKGROUND", 1)
  local glow  = ArcTex("ArcGlow", "BORDER", 0, true)
  local fill  = ArcTex("ArcFill", "ARTWORK", 0)
  local swTrack = ArcTex("ArcSwing", "BACKGROUND", 2)
  local swFill  = ArcTex("ArcSwing", "ARTWORK", 1, true)
  local function Spark(file)
    local t = origin:CreateTexture(nil, "OVERLAY")
    t:SetTexture(TEX .. file)
    pcall(t.SetBlendMode, t, "ADD")
    return t
  end
  -- Funke und Leuchten: Grafiken mit Higgsfield erstellt
  local halo, spark, swSpark = Spark("Glow"), Spark("Spark"), Spark("Spark")

  -- Symbol mit duennem dunklen Rahmen und grosser Zahl
  local function Icon(parent, secureName)
    local f
    if secureName then
      -- klickbar: wirkt das Siegel (sichere Vorlage, im Kampf nicht aenderbar)
      f = CreateFrame("Button", secureName, parent, "SecureActionButtonTemplate")
      f:RegisterForClicks("AnyUp", "AnyDown")
      f:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
      f:SetScript("OnEnter", function(self)
        local s = self.key and SEALS[self.key]
        if not s then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ShowName(s), 1, 0.82, 0)
        GameTooltip:AddLine(L("Klick: Siegel wirken", "Click: cast seal"), 1, 1, 1)
        GameTooltip:AddLine(self.role == "swap" and L("Wechsel-Siegel (oben am Bogen)", "Switch seal (top of the arc)")
                            or L("Haupt-Siegel (Mitte)", "Main seal (middle)"), 0.6, 0.6, 0.6)
        GameTooltip:Show()
      end)
      f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    else
      f = CreateFrame("Frame", nil, parent)
    end
    f.border = f:CreateTexture(nil, "BACKGROUND")
    f.border:SetPoint("TOPLEFT", -1, 1)
    f.border:SetPoint("BOTTOMRIGHT", 1, -1)
    f.border:SetColorTexture(0, 0, 0, 0.9)
    -- goldener Zierrahmen (mit Higgsfield erstellt) ueber dem Symbol
    f.frame = f:CreateTexture(nil, "OVERLAY", nil, -1)
    f.frame:SetTexture(TEX .. "Frame")
    f.frame:SetPoint("TOPLEFT", -4, 4)
    f.frame:SetPoint("BOTTOMRIGHT", 4, -4)
    f.glow = f:CreateTexture(nil, "BACKGROUND", nil, -1)
    f.glow:SetPoint("TOPLEFT", -5, 5)
    f.glow:SetPoint("BOTTOMRIGHT", 5, -5)
    f.glow:SetColorTexture(0, 0, 0, 0)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetAllPoints()
    f.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.txt = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.txt:SetPoint("CENTER", 0, 0)
    if not secureName then f:Hide() end
    return f
  end
  local sealIc, echoIc, nextIc = Icon(origin, "SiegelHelferHUDMain"), Icon(origin), Icon(origin, "SiegelHelferHUDSwap")
  sealIc.role, nextIc.role = "main", "swap"

  -- Haupt-Siegel (Mitte) und Wechsel-Siegel (oben). Fest bis zum naechsten
  -- Umbau ausserhalb des Kampfes: Haupt = Plan nach Waffentempo oder Slot 1,
  -- Wechsel = das Siegel, auf das der Hinweis wechselt.
  local hudPending
  local function HudKeys()
    local plan = WsPlan()
    if plan then return plan.keep, plan.swap end
    local main = db.slots[1]
    return main, NextSeal(main)
  end
  local function ApplyHudSpells()
    if InCombatLockdown() then hudPending = true; return end
    local main, swap = HudKeys()
    for _, b in ipairs({ { sealIc, main }, { nextIc, swap } }) do
      local f, key = b[1], b[2]
      f.key = key
      local s = key and SEALS[key]
      f:SetAttribute("type", "spell")
      f:SetAttribute("spell", s and s.name or nil)
      if s then f.icon:SetTexture(s.icon or s.tex) end
    end
  end
  local note = origin:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  NV.hudNote = note
  -- NEU 1.4.2: Restzeiten vom Spiel (Mitte, oben, Echo)
  local hudN = {}
  local echoHold = {}

  -- Stapel-Quadrate (eigene Zaehlung) und Platz fuer die vom Spiel gezeichneten Punkte
  local pipHost = CreateFrame("Frame", nil, origin)
  local hudPip = { pipHost = pipHost, natives = {}, cache = {} }
  local squares = {}
  for p = 1, ECHO_MAX do squares[p] = pipHost:CreateTexture(nil, "ARTWORK") end

  local geo = {}
  -- Seite: links (Standard) oder rechts = alles waagerecht gespiegelt
  local function SX() return (db and db.hudRight) and -1 or 1 end
  local function Pos(a, r) return math.cos(a) * r * SX(), math.sin(a) * r end
  local function TC(t, top)
    if SX() < 0 then t:SetTexCoord(1, 0, top, 1) else t:SetTexCoord(0, 1, top, 1) end
  end

  -- Bogen-Grafik von unten bis zum Anteil f (0..1) zeigen; der Bogen
  -- steigt von unten nach oben stetig an, deshalb reicht ein Zuschnitt.
  local function Crop(t, f)
    local k = geo.k
    if f <= 0 then t:Hide(); return end
    f = math.min(1, f)
    local a = A_BOT + (A_TOP - A_BOT) * f
    local topY = (f >= 1) and 0 or math.max(0, math.min(TH, TCY - math.sin(a) * TR))
    local h = TH - topY
    if h < 1 then t:Hide(); return end
    TC(t, topY / TH)
    t:SetSize(TW * k, h * k)
    t:Show()
  end
  local function PlaceArc(t)
    local k = geo.k
    t:ClearAllPoints()
    local x = (SX() < 0) and (TCX - TW) * k or -TCX * k
    t:SetPoint("BOTTOMLEFT", origin, "CENTER", x, -(TH - TCY) * k)
  end

  HudLayout = function()
    if not db then return end
    if InCombatLockdown() then hudPending = true; return end
    hudPending = nil
    local s = db.hudScale or 1
    local R = 120 * s
    local k = R / TR
    local isz = math.floor(40 * s + 0.5)
    geo.R, geo.s, geo.isz, geo.k, geo.rs = R, s, isz, k, R * 141 / TR
    local W, H = R * 0.75 + 30 * s, 2 * R * 0.85
    hud:SetSize(W, H)
    origin:ClearAllPoints()
    local sx = SX()
    if sx < 0 then origin:SetPoint("CENTER", hud, "RIGHT", -(R + 12 * s), 0)
    else origin:SetPoint("CENTER", hud, "LEFT", R + 12 * s, 0) end
    if not hud.placed or hud.placedScale ~= s or hud.placedSide ~= sx then
      hud:ClearAllPoints()
      if db.hudPoint then
        hud:SetPoint(db.hudPoint[1], UIParent, db.hudPoint[2], db.hudPoint[3], db.hudPoint[4])
      else
        hud:SetPoint("CENTER", UIParent, "CENTER", (W / 2 - R - 12 * s) * sx, -30)
      end
      hud.placed, hud.placedScale, hud.placedSide = true, s, sx
    end
    for _, t in ipairs({ track, glow, fill, swTrack, swFill }) do PlaceArc(t) end
    TC(track, 0); track:SetSize(TW * k, TH * k)
    TC(swTrack, 0); swTrack:SetSize(TW * k, TH * k)
    track:SetVertexColor(0, 0, 0, 0.35)
    swTrack:SetVertexColor(0, 0, 0, 0.4)
    halo:SetSize(34 * s, 34 * s)
    spark:SetSize(30 * s, 30 * s)
    swSpark:SetSize(18 * s, 18 * s)
    -- Symbole
    for _, f in ipairs({ sealIc, echoIc, nextIc }) do
      local sz = (f == sealIc) and isz or math.floor(isz * 0.8 + 0.5)
      f:SetSize(sz, sz)
      f.txt:SetFont(STANDARD_TEXT_FONT, math.floor(sz * 0.5), "THICKOUTLINE")
      f:ClearAllPoints()
    end
    sealIc:SetPoint("CENTER", origin, "CENTER", (-R + 16 * s + isz * 0.5) * sx, 0)
    if sx < 0 then echoIc:SetPoint("RIGHT", sealIc, "LEFT", -6 * s, 0)
    else echoIc:SetPoint("LEFT", sealIc, "RIGHT", 6 * s, 0) end
    local tx, ty = Pos(A_TOP, R)
    nextIc:SetPoint("CENTER", origin, "CENTER", tx + isz * 0.55 * sx, ty + isz * 0.2)
    local bx, by = Pos(A_BOT, R)
    note:ClearAllPoints()
    note:SetPoint("TOP", origin, "CENTER", bx, by - 10 * s)   -- unter dem unteren Ende des Bogens
    note:SetFont(STANDARD_TEXT_FONT, math.floor(15 * s), "OUTLINE")
    -- Stapel: Host so gross wie das Symbol, Punkte direkt darunter
    local _, pw, ph = PipRect(isz, 1)
    pipHost:SetSize(isz, isz)
    pipHost:ClearAllPoints()
    pipHost:SetPoint("BOTTOMLEFT", sealIc, "BOTTOMLEFT", 0, -(ph + 8))
    for p, t in ipairs(squares) do
      local x = PipRect(isz, p)
      t:SetSize(pw, ph)
      t:ClearAllPoints()
      t:SetPoint("BOTTOMLEFT", pipHost, "BOTTOMLEFT", x, 3)
    end
    -- vom Spiel gezeichnete Punkte (je Echo ein Container, nur ausserhalb des Kampfes)
    if not InCombatLockdown() then
      for kk, c in pairs(hudPip.natives) do
        if c then pcall(c.Hide, c); if c.SetEnabled then pcall(c.SetEnabled, c, false) end end
        hudPip.natives[kk] = nil
      end
      if db.stacks and TalentKnown() then
        for _, kk in ipairs(ORDER) do
          if SEALS[kk].echo and SEALS[kk].known then
            local id = kk .. ":" .. isz
            local c = hudPip.cache[id]
            if c == nil then
              c = BuildNative(hudPip, kk, isz, "SiegelHelferHudEcho" .. isz) or false
              hudPip.cache[id] = c
            elseif c then
              pcall(c.Show, c)
              if c.SetEnabled then pcall(c.SetEnabled, c, true) end
            end
            hudPip.natives[kk] = c
          end
        end
      end
    end
    ApplyHudSpells()
    -- NEU 1.4.2: Zahlen vom Spiel an Mitte, oben und am Echo
    local main, swap = sealIc.key, nextIc.key
    local nsz = math.floor(isz * 0.8 + 0.5)
    NV.UseNative(hudN, "main", main and SEALS[main] and (main .. ":" .. isz), function()
      return NV.NativeTimer(origin, sealIc, isz, SEALS[main].ids, "SiegelHelferHudZeitM" .. main .. isz, math.floor(isz * 0.5))
    end)
    NV.UseNative(hudN, "swap", swap and SEALS[swap] and (swap .. ":" .. nsz), function()
      return NV.NativeTimer(origin, nextIc, nsz, SEALS[swap].ids, "SiegelHelferHudZeitS" .. swap .. nsz, math.floor(nsz * 0.5))
    end)
    hudN.mainKey, hudN.swapKey = hudN.main and main, hudN.swap and swap
    local anyEcho = false
    for _, kk in ipairs(ORDER) do
      local sl = SEALS[kk]
      if sl.echo then
        local h = echoHold[kk]
        if not h then
          h = { frame = CreateFrame("Frame", nil, origin) }
          h.frame:SetAllPoints(echoIc)
          h.frame:Hide()
          echoHold[kk] = h
        end
        local want = db.stacks and TalentKnown() and sl.known
        NV.UseNative(h, "c", want and (kk .. ":" .. nsz), function()
          return NV.NativeTimer(h.frame, echoIc, nsz, { sl.echo }, "SiegelHelferHudEchoZeit" .. kk .. nsz, math.floor(nsz * 0.5),
            function(button)
              local bd = button:CreateTexture(nil, "BACKGROUND")
              bd:SetPoint("TOPLEFT", echoIc, "TOPLEFT", -1, 1)
              bd:SetPoint("BOTTOMRIGHT", echoIc, "BOTTOMRIGHT", 1, -1)
              bd:SetColorTexture(0.3, 0.7, 1, 0.5)
              local t = button:CreateTexture(nil, "ARTWORK")
              t:SetAllPoints(echoIc)
              t:SetTexture(sl.icon or sl.tex)
              t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            end)
        end)
        if h.c then anyEcho = true end
      end
    end
    hudN.echoOk = anyEcho
    NV.RefreshHints()
    if db.locked then
      hud:EnableMouse(false); hud.bg:Hide(); hud.lbl:Hide()
    else
      hud:EnableMouse(true); hud.bg:Show(); hud.lbl:Show()
      hud.lbl:SetText(L("Bogen – ziehen", "Arc – drag"))
    end
  end

  local function SetIcon(f, key)
    local sl = key and SEALS[key]
    if not sl then f:Hide(); return end
    f.icon:SetTexture(sl.icon or sl.tex)
    f:Show()
  end

  local function PlaceAt(t, a, r)
    local x, y = Pos(a, r)
    t:ClearAllPoints()
    t:SetPoint("CENTER", origin, "CENTER", x, y)
  end

  -- Der Bogen enthaelt klickbare (sichere) Knoepfe: im Kampf darf er nicht
  -- ein- oder ausgeblendet werden, deshalb dort nur durchsichtig.
  local function HudVisible(want)
    if InCombatLockdown() then
      hud:SetAlpha(want and 1 or 0)
    else
      hud:SetAlpha(1)
      if want then hud:Show() else hud:Hide() end
    end
  end
  HudCombatStart = function()
    if db and db.hud and not InCombatLockdown() then
      if hudPending then HudLayout() end
      hud:SetAlpha(1); hud:Show()
    end
  end
  HudCombatEnd = function()
    if hudPending then HudLayout() end
  end

  Hud = function(now, rem, E, hintKey, hintText, testing, nativeText)
    if not db.hud then HudVisible(false); return end
    local fight = UnitAffectingCombat("player") and not UnitIsDeadOrGhost("player")
    local noSeal = db.warnNoSeal and anyKnown and not rem and fight
    if not (rem or noSeal or testing or not db.locked) then HudVisible(false); return end
    if not geo.R then HudLayout() end
    if not hud:IsShown() and InCombatLockdown() then return end
    HudVisible(true)

    -- Farbe: Siegel, blau beim Wechsel-Hinweis, rot kurz vor Ablauf / ohne Siegel
    local c = SEAL_COL[state.key or ""] or { 1, 0.82, 0.3 }
    local pulse = 0.5 + 0.5 * math.sin(now * 6)
    local alpha = 1
    if hintText then
      c = { 0.3, 0.7, 1 }; alpha = 0.65 + 0.35 * pulse
    elseif rem and rem <= db.flashAt then
      c = { 1, 0.25, 0.1 }; alpha = 0.55 + 0.45 * (0.5 + 0.5 * math.sin(now * 10))
    elseif noSeal then
      c = { 1, 0.1, 0.05 }; alpha = 0.35 + 0.65 * pulse
    end

    -- Bogen: Anteil Restzeit, leert sich von oben
    local f = 0
    if rem and state.dur and state.dur > 0 then f = math.max(0, math.min(1, rem / state.dur)) end
    if noSeal then f = 1 end
    if not rem and not noSeal and not db.locked then f = 0.6 end
    Crop(fill, f); Crop(glow, f)
    fill:SetVertexColor(c[1], c[2], c[3], alpha)
    glow:SetVertexColor(c[1], c[2], c[3], 0.7 * alpha)
    if f > 0.01 and not noSeal then
      local a = A_BOT + (A_TOP - A_BOT) * f
      PlaceAt(halo, a, geo.R); PlaceAt(spark, a, geo.R)
      halo:SetVertexColor(c[1], c[2], c[3], 0.6 * alpha)
      spark:SetVertexColor(1, 1, 1, 0.95)
      halo:Show(); spark:Show()
    else
      halo:Hide(); spark:Hide()
    end

    -- Schwungtimer innen im Bogen: fuellt sich von unten bis zum naechsten Schlag
    local sf
    if db.hudSwing ~= false then
      if swing.start and swing.dur and now < swing.start + swing.dur then
        sf = (now - swing.start) / swing.dur
      elseif testing then
        sf = (now % 2.6) / 2.6
      end
    end
    if sf then
      swTrack:Show()
      Crop(swFill, sf)
      local sc = hintText and { 0.45, 0.8, 1 } or { 1, 1, 1 }
      swFill:SetVertexColor(sc[1], sc[2], sc[3], 0.95)
      PlaceAt(swSpark, A_BOT + (A_TOP - A_BOT) * sf, geo.rs)
      swSpark:SetVertexColor(sc[1], sc[2], sc[3], 0.9)
      swSpark:Show()
    else
      swTrack:SetShown(db.hudSwing ~= false and fight and true or false)
      swFill:Hide(); swSpark:Hide()
    end

    -- Mitte: aktives Siegel mit Restzeit (Klick wirkt immer das Haupt-Siegel).
    -- Oben: Wechsel-Siegel; laeuft es gerade, steht dort die Restzeit.
    local function Timer(f)
      local nat = (f == sealIc and state.key == hudN.mainKey and NV.NativeTime(hudN, "main"))
               or (f == nextIc and state.key == hudN.swapKey and NV.NativeTime(hudN, "swap"))
      if nat and not testing then f.txt:SetText(""); return end
      if rem < db.flashAt then f.txt:SetFormattedText("%.1f", rem)
      else f.txt:SetFormattedText("%d", math.floor(rem)) end
      if rem <= db.flashAt then f.txt:SetTextColor(1, 0.3, 0.2) else f.txt:SetTextColor(1, 1, 1) end
    end
    local function Look(f, key, bright)
      local s = key and SEALS[key]
      if s then f.icon:SetTexture(s.icon or s.tex) end
      f.icon:SetDesaturated(false)
      f.icon:SetVertexColor(bright and 1 or 0.55, bright and 1 or 0.55, bright and 1 or 0.55)
      f.glow:SetColorTexture(0, 0, 0, 0)
    end
    local swapActive = rem and state.key == nextIc.key
    if rem and not swapActive then
      Look(sealIc, state.key, true); Timer(sealIc)
    elseif noSeal then
      Look(sealIc, sealIc.key, true)
      sealIc.txt:SetText("!"); sealIc.txt:SetTextColor(1, 0.2, 0.1)
    else
      Look(sealIc, sealIc.key, false); sealIc.txt:SetText("")
    end
    if swapActive then
      Look(nextIc, nextIc.key, true); Timer(nextIc)
    else
      Look(nextIc, nextIc.key, false); nextIc.txt:SetText("")
    end

    -- Echo: gespeichertes Siegel mit Restzeit des Echos, Quadrate je Stapel
    local ek, e = nil, nil
    if db.stacks then
      e = state.key and E[state.key]
      if e then ek = state.key else for kk, v in pairs(E) do ek, e = kk, v end end
    end
    local native = false
    for _, cn in pairs(hudPip.natives) do if cn then native = true end end
    native = native and not testing
    local nEcho = hudN.echoOk and not NV.textBroken and not testing
    for kk, h in pairs(echoHold) do
      local sh = nEcho and h.c ~= nil and kk == state.key and rem and db.stacks and true or false
      if h.frame:IsShown() ~= sh then h.frame:SetShown(sh) end
    end
    if nEcho then
      echoIc:Hide()                                  -- Echo-Symbol und Zeit kommen vom Spiel
    elseif e and e.n then
      SetIcon(echoIc, ek)
      echoIc.txt:SetFormattedText("%d", math.max(0, math.floor(e.exp - now)))
      echoIc.txt:SetTextColor(0.75, 0.9, 1)
      echoIc.glow:SetColorTexture(0.3, 0.7, 1, 0.5)
    else
      echoIc:Hide()
    end
    local n = e and e.n
    for p, t in ipairs(squares) do
      if native then
        if n or TalentKnown() and db.stacks and rem then t:SetColorTexture(0, 0, 0, 0.7); t:Show() else t:Hide() end
      elseif n then
        if p <= n then t:SetColorTexture(1, 0.8, 0.35, 1) else t:SetColorTexture(0, 0, 0, 0.7) end
        t:Show()
      else
        t:Hide()
      end
    end
    pipHost:SetShown(rem and true or false)

    -- Hinweis: das Symbol, auf das gewechselt werden soll, leuchtet blau
    if hintKey then
      for _, f in ipairs({ sealIc, nextIc }) do
        if f.key == hintKey then
          f.glow:SetColorTexture(0.3, 0.7, 1, 0.35 + 0.6 * pulse)
          f.icon:SetVertexColor(1, 1, 1)
        end
      end
    end
    if hintText and (nativeText or db.hintText == false) then
      note:Hide()                                    -- Text zeigt das Spiel selbst
    elseif hintText then
      note:SetText(hintText); note:SetTextColor(0.45, 0.8, 1); note:SetAlpha(0.5 + 0.5 * pulse); note:Show()
    elseif noSeal then
      note:SetText(L("KEIN SIEGEL!", "NO SEAL!")); note:SetTextColor(1, 0.2, 0.1); note:SetAlpha(0.4 + 0.6 * pulse); note:Show()
    else
      note:Hide()
    end
    return true
  end
end

------------------------------------------------------------
-- Sprache: automatisch (Spielsprache) oder selbst gewaehlt
------------------------------------------------------------
local menu
local UpdateMenu

local function ApplyLanguage()
  if db.lang == "de" then IS_DE = true
  elseif db.lang == "en" then IS_DE = false
  else IS_DE = CLIENT_DE end
  handle.text:SetText(L("Siegel – ziehen", "Seals – drag"))
  warn:SetText(L("KEIN SIEGEL!", "NO SEAL!"))
  BINDING_HEADER_SIEGELHELFER = AddonName()
  for i = 1, MAX_SLOTS do
    _G["BINDING_NAME_CLICK SiegelHelferSlot" .. i .. ":LeftButton"] = L("Siegel-Slot ", "Seal slot ") .. i
  end
  _G["BINDING_NAME_CLICK SiegelHelferJudge:LeftButton"] = L("Richturteil", "Judgement")
end

SetLanguage = function(lang)
  db.lang = lang
  ApplyLanguage()
  if UpdateMenu then UpdateMenu() end
  local names = { auto = L("Automatisch (Spielsprache)", "Automatic (game language)"), de = "Deutsch", en = "English" }
  Print(L("Sprache: ", "Language: ") .. names[lang])
end

------------------------------------------------------------
-- Einstellungsmenue (/siegel)
------------------------------------------------------------

local function DoReset()
  if InCombatLockdown() then Print(L("Nicht im Kampf.", "Not in combat.")) return end
  local mem, lang = db.durMem, db.lang
  for k in pairs(db) do db[k] = nil end
  for k, v in pairs(DEFAULTS) do db[k] = type(v) == "table" and CopyTable(v) or v end
  db.durMem, db.lang = mem, lang                   -- gelernte Dauern und Sprache behalten
  holder:ClearAllPoints()
  holder:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
  Layout(); ApplySlots()
  if UpdateMenu then UpdateMenu() end
  Print(L("Zurückgesetzt.", "Reset."))
end

local function StartTest()
  local d = SealDur(db.slots[1])
  state.testUntil = GetTime() + 8
  SetSeal(db.slots[1], GetTime() + 8, d)
end

local function Edge(f, r, g, b)
  local function line(p1, p2, w, h)
    local t = f:CreateTexture(nil, "BORDER")
    t:SetColorTexture(r, g, b, 1)
    t:SetPoint(p1); t:SetPoint(p2)
    if w then t:SetWidth(w) else t:SetHeight(h) end
  end
  line("TOPLEFT", "TOPRIGHT", nil, 2)
  line("BOTTOMLEFT", "BOTTOMRIGHT", nil, 2)
  line("TOPLEFT", "BOTTOMLEFT", 2, nil)
  line("TOPRIGHT", "BOTTOMRIGHT", 2, nil)
end

local function SmallButton(parent, text, w, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(w, 22)
  b:SetText(text)
  b:SetScript("OnClick", onClick)
  return b
end

-- Zeile mit Text und -/+ Knoepfen
local function Stepper(parent, y, onMinus, onPlus)
  local t = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  t:SetPoint("TOPLEFT", 16, y - 4)
  SmallButton(parent, "-", 28, onMinus):SetPoint("TOPLEFT", 250, y)
  SmallButton(parent, "+", 28, onPlus):SetPoint("TOPLEFT", 284, y)
  return t
end

-- Haekchen fuer eine Einstellung in db
local function Check(parent, x, y, de, en, field, relayout)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", x, y)
  cb:SetScript("OnClick", function(self)
    if relayout and InCombatLockdown() then
      self:SetChecked(db[field])
      Print(L("Im Kampf nicht möglich.", "Not possible in combat."))
      return
    end
    db[field] = self:GetChecked() and true or false
    if field == "hudRight" then db.hudPoint = nil end   -- neue Seite: Standardplatz
    if relayout then Layout() end
    UpdateMenu()
  end)
  local t = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  t:SetPoint("LEFT", cb, "RIGHT", 2, 0)
  cb.label, cb.de, cb.en = t, de, en
  cb.field = field
  return cb
end

local ROW_H = 38

local function BuildMenu()
  menu = CreateFrame("Frame", "SiegelHelferMenu", UIParent)
  local HUDV = (STYLE ~= "klassik")
  menu:SetSize(350, 694 + 54 + 26 + (HUDV and 80 or 0))
  menu:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  menu:SetFrameStrata("DIALOG")
  menu:SetMovable(true)
  menu:SetClampedToScreen(true)
  menu:EnableMouse(true)
  menu:RegisterForDrag("LeftButton")
  menu:SetScript("OnDragStart", menu.StartMoving)
  menu:SetScript("OnDragStop", menu.StopMovingOrSizing)
  tinsert(UISpecialFrames, "SiegelHelferMenu")      -- ESC schliesst

  local bg = menu:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0.05, 0.05, 0.12, 0.94)
  Edge(menu, 0.8, 0.65, 0.1)

  local title = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOP", 0, -12)
  menu.title = title

  local close = CreateFrame("Button", nil, menu, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 2, 2)

  -- Je Slot eine Reihe mit allen Siegel-Symbolen zum Anklicken
  menu.rows = {}
  for i = 1, MAX_SLOTS do
    local top = -44 - (i - 1) * ROW_H
    local row = { icons = {} }
    row.label = menu:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.label:SetPoint("TOPLEFT", 16, top - 8)
    row.label:SetText("Slot " .. i)
    for j, key in ipairs(ORDER) do
      local ib = CreateFrame("Button", nil, menu)
      ib:SetSize(30, 30)
      ib:SetPoint("TOPLEFT", 80 + (j - 1) * 36, top)
      ib.sel = ib:CreateTexture(nil, "BACKGROUND")
      ib.sel:SetPoint("TOPLEFT", -3, 3)
      ib.sel:SetPoint("BOTTOMRIGHT", 3, -3)
      ib.icon = ib:CreateTexture(nil, "ARTWORK")
      ib.icon:SetAllPoints()
      ib.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
      ib:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
      ib.key = key
      ib:SetScript("OnClick", function()
        db.slots[i] = key
        ApplySlots()
        UpdateMenu()
      end)
      ib:SetScript("OnEnter", function(self)
        local s = SEALS[self.key]
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(ShowName(s), 1, 0.82, 0)
        GameTooltip:AddLine(L("Klick: in Slot ", "Click: put in slot ") .. i, 1, 1, 1)
        if not s.known then GameTooltip:AddLine(L("Noch nicht gelernt", "Not learned yet"), 1, 0.3, 0.3) end
        if i > db.count then
          GameTooltip:AddLine(L("Slot ist ausgeblendet (Anzahl Slots)", "Slot is hidden (number of slots)"), 0.6, 0.6, 0.6)
        end
        GameTooltip:Show()
      end)
      ib:SetScript("OnLeave", function() GameTooltip:Hide() end)
      row.icons[j] = ib
    end
    menu.rows[i] = row
  end

  local y = -44 - MAX_SLOTS * ROW_H - 10

  -- Anzahl Slots
  menu.countText = Stepper(menu, y,
    function()
      if InCombatLockdown() then return end
      db.count = math.max(1, db.count - 1); Layout(); UpdateMenu()
    end,
    function()
      if InCombatLockdown() then return end
      db.count = math.min(MAX_SLOTS, db.count + 1); Layout(); UpdateMenu()
    end)

  -- Groesse
  y = y - 28
  menu.sizeText = Stepper(menu, y,
    function()
      if InCombatLockdown() then return end
      db.size = math.max(24, db.size - 2); Layout(); UpdateMenu()
    end,
    function()
      if InCombatLockdown() then return end
      db.size = math.min(80, db.size + 2); Layout(); UpdateMenu()
    end)

  -- Blinken
  y = y - 28
  menu.flashText = Stepper(menu, y,
    function() db.flashAt = math.max(1, db.flashAt - 1); UpdateMenu() end,
    function() db.flashAt = math.min(10, db.flashAt + 1); UpdateMenu() end)

  -- NEU 1.1.0: Wechseln ab N Stapeln (Entfesselter Zorn)
  y = y - 28
  menu.stackText = Stepper(menu, y,
    function() db.stackAt = math.max(1, db.stackAt - 1); NV.RefreshHints(); UpdateMenu() end,
    function() db.stackAt = math.min(ECHO_MAX, db.stackAt + 1); NV.RefreshHints(); UpdateMenu() end)

  -- Haekchen, zwei Spalten
  -- NEU 1.3.0: Ton auswaehlen (spielt ihn gleich zur Probe)
  y = y - 28
  menu.soundText = Stepper(menu, y,
    function() db.soundKind = SOUNDS[(SoundIndex() - 2) % #SOUNDS + 1].key; PlaySoundNow(); UpdateMenu() end,
    function() db.soundKind = SOUNDS[SoundIndex() % #SOUNDS + 1].key; PlaySoundNow(); UpdateMenu() end)

  -- NEU 1.4.0: Lautstaerke der Glocke
  y = y - 28
  menu.volText = Stepper(menu, y,
    function() db.volume = math.max(0.1, VolStep() / 100 - 0.1); db.soundKind = "glocke"; PlaySoundNow(); UpdateMenu() end,
    function() db.volume = math.min(1, VolStep() / 100 + 0.1); db.soundKind = "glocke"; PlaySoundNow(); UpdateMenu() end)

  -- Groesse des Bogens
  if HUDV then
    y = y - 28
    menu.hudText = Stepper(menu, y,
      function() db.hudScale = math.max(0.5, math.floor(db.hudScale * 10 - 0.5) / 10); if HudLayout then HudLayout() end; UpdateMenu() end,
      function() db.hudScale = math.min(2, math.floor(db.hudScale * 10 + 1.5) / 10); if HudLayout then HudLayout() end; UpdateMenu() end)
  end

  y = y - 32
  menu.checks = {
    Check(menu, 12,  y,      "Senkrecht", "Vertical", "vertical", true),
    Check(menu, 180, y,      "Fenster sperren", "Lock frame", "locked", true),
    Check(menu, 12,  y - 26, "Warnung: kein Siegel", "Warn: no seal", "warnNoSeal"),
    Check(menu, 180, y - 26, "Warnton", "Warning sound", "sound"),
    Check(menu, 12,  y - 52, "Richturteil anzeigen", "Show Judgement", "judge", true),
    Check(menu, 180, y - 52, "Stapel (Entf. Zorn)", "Stacks (Unsealed W.)", "stacks", true),
    Check(menu, 12,  y - 78, "Schwungbalken", "Swing bar", "swingBar"),
    Check(menu, 180, y - 78, "Ton beim Wechseln", "Sound on switch", "soundSwap"),
    Check(menu, 12,  y - 104, "Siegel-Paar nach Waffentempo", "Seal pair by weapon speed", "wsPlan", true),
  }
  if HUDV then
    menu.checks[#menu.checks + 1] = Check(menu, 12, y - 130,
      "Bogen anzeigen", "Show arc", "hud", true)
    menu.checks[#menu.checks + 1] = Check(menu, 180, y - 130,
      "Siegel-Leiste anzeigen", "Show seal bar", "bar", true)
    menu.checks[#menu.checks + 1] = Check(menu, 12, y - 156,
      "Bogen rechts (gespiegelt)", "Arc on the right (mirrored)", "hudRight", true)
    menu.checks[#menu.checks + 1] = Check(menu, 180, y - 156,
      "Schwungtimer im Bogen", "Swing timer in arc", "hudSwing")
    y = y - 52
  end
  -- NEU 1.4.2: Hinweis-Text "Wechseln/Zurueck" ein/aus
  menu.checks[#menu.checks + 1] = Check(menu, 12, y - 130,
    "Wechsel-Hinweis als Text", "Switch hint as text", "hintText")
  y = y - 26

  -- Sprache: Automatisch / Deutsch / English
  y = y - 138
  menu.langText = menu:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  menu.langText:SetPoint("TOPLEFT", 16, y - 4)
  menu.langBtns = {}
  for j, opt in ipairs({ { "auto", "Auto" }, { "de", "Deutsch" }, { "en", "English" } }) do
    local lb = SmallButton(menu, opt[2], 74, function() SetLanguage(opt[1]) end)
    lb:SetPoint("TOPLEFT", 100 + (j - 1) * 78, y)
    lb.lang = opt[1]
    menu.langBtns[j] = lb
  end

  -- Hinweis (Kampf)
  menu.note = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  menu.note:SetPoint("BOTTOM", 0, 44)
  menu.note:SetTextColor(1, 0.4, 0.3)

  -- Vorschau / Zuruecksetzen
  menu.btnTest = SmallButton(menu, "", 140, StartTest)
  menu.btnTest:SetPoint("BOTTOMLEFT", 16, 14)
  menu.btnReset = SmallButton(menu, "", 140, DoReset)
  menu.btnReset:SetPoint("BOTTOMRIGHT", -16, 14)

  menu:SetScript("OnShow", function() UpdateMenu() end)
  menu:Hide()           -- neue Fenster sind sichtbar; ToggleMenu zeigt es gleich an
end

UpdateMenu = function()
  if not menu or not menu:IsShown() then return end
  for i, row in ipairs(menu.rows) do
    local active = i <= db.count
    if active then row.label:SetTextColor(1, 1, 1) else row.label:SetTextColor(0.45, 0.45, 0.45) end
    for _, ib in ipairs(row.icons) do
      local s = SEALS[ib.key]
      ib.icon:SetTexture(s.icon)
      ib.icon:SetDesaturated(not s.known or not active)
      if db.slots[i] == ib.key then
        ib.sel:SetColorTexture(1, 0.82, 0, active and 1 or 0.35)
        ib.icon:SetAlpha(active and 1 or 0.5)
      else
        ib.sel:SetColorTexture(0, 0, 0, 0.7)
        ib.icon:SetAlpha((s.known and active) and 0.75 or 0.35)
      end
    end
  end
  menu.countText:SetText(L("Anzahl Slots: ", "Number of slots: ") .. db.count)
  menu.sizeText:SetText(L("Symbolgröße: ", "Icon size: ") .. db.size)
  menu.flashText:SetText(L("Blinken ab: ", "Flash at: ") .. db.flashAt .. L(" Sek.", " sec"))
  local snd = SOUNDS[SoundIndex()]
  menu.soundText:SetText(L("Ton: ", "Sound: ") .. L(snd.de, snd.en))
  menu.stackText:SetText(L("Wechseln ab: ", "Switch at: ") .. db.stackAt .. L(" Stapeln", " stacks"))
  menu.volText:SetText(L("Lautstärke (Glocke): ", "Volume (chime): ") .. VolStep() .. " %")
  if menu.hudText then
    menu.hudText:SetText(L("Bogen-Größe: ", "Arc size: ") ..
                         math.floor(db.hudScale * 100 + 0.5) .. " %")
  end
  for _, cb in ipairs(menu.checks) do
    cb:SetChecked(db[cb.field] and true or false)
    cb.label:SetText(L(cb.de, cb.en))
  end
  menu.title:SetText(AddonName() .. L(" – Einstellungen", " – Settings"))
  menu.btnTest:SetText(L("Vorschau", "Preview"))
  menu.btnReset:SetText(L("Zurücksetzen", "Reset"))
  menu.langText:SetText(L("Sprache:", "Language:"))
  for _, lb in ipairs(menu.langBtns) do
    if lb.lang == db.lang then lb:LockHighlight() else lb:UnlockHighlight() end
  end
  if InCombatLockdown() then
    menu.note:SetText(L("Im Kampf: Änderungen gelten nach dem Kampf.", "In combat: changes apply after combat."))
  elseif db.judge and not JUDGE.known then
    menu.note:SetText(L("Richturteil noch nicht gelernt.", "Judgement not learned yet."))
  else
    menu.note:SetText("")
  end
end

ToggleMenu = function()
  if not menu then BuildMenu() end
  if menu:IsShown() then menu:Hide() else menu:Show() end
end

------------------------------------------------------------
-- NEU 1.3.0: Minimap-Knopf (wie beim Tank-Guide)
-- Linksklick: Menue, Rechtsklick: Fenster sperren/entsperren, ziehen
-- verschiebt ihn am Rand. Laeuft "Addon Schmiede: Paladin", gibt es nur
-- dessen Knopf.
------------------------------------------------------------
local mmBtn
local function PlaceMinimapButton()
  if not mmBtn then return end
  local a = math.rad(db.minimapAngle or 235)
  local r = (Minimap:GetWidth() / 2) + 6
  mmBtn:ClearAllPoints()
  mmBtn:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

local function CreateMinimapButton()
  if mmBtn or not Minimap then return end
  mmBtn = CreateFrame("Button", "SiegelHelferMinimapButton", Minimap)
  mmBtn:SetSize(31, 31)
  mmBtn:SetFrameStrata("HIGH")
  mmBtn:SetFrameLevel((Minimap:GetFrameLevel() or 0) + 10)
  mmBtn:SetToplevel(true)
  mmBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  mmBtn:RegisterForDrag("LeftButton")
  mmBtn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local bgTex = mmBtn:CreateTexture(nil, "BACKGROUND")
  bgTex:SetSize(24, 24)
  bgTex:SetPoint("TOPLEFT", 5, -3)
  bgTex:SetColorTexture(0, 0, 0, 0.8)
  if bgTex.SetMask then pcall(bgTex.SetMask, bgTex, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end
  local icon = mmBtn:CreateTexture(nil, "ARTWORK")
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", 7, -5)
  icon:SetTexture(ADDON_PATH .. "Logo")
  mmBtn.icon = icon
  local border = mmBtn:CreateTexture(nil, "OVERLAY")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

  mmBtn:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
      if InCombatLockdown() then Print(L("Im Kampf nicht möglich.", "Not possible in combat.")) return end
      db.locked = not db.locked
      Layout(); UpdateMenu()
      Print(db.locked and L("Gesperrt.", "Locked.") or L("Entsperrt – oben an der Leiste ziehen.", "Unlocked – drag the bar on top."))
    else
      ToggleMenu()
    end
  end)
  mmBtn:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local cx, cy = GetCursorPosition()
      local sc = Minimap:GetEffectiveScale()
      db.minimapAngle = math.deg(math.atan2(cy / sc - my, cx / sc - mx))
      PlaceMinimapButton()
    end)
  end)
  mmBtn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  mmBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(AddonName() .. " " .. VERSION)
    GameTooltip:AddLine(L("Linksklick: Einstellungen öffnen/schließen", "Left-click: open/close settings"), 1, 1, 1)
    GameTooltip:AddLine(L("Rechtsklick: Fenster sperren/entsperren", "Right-click: lock/unlock frame"), 1, 1, 1)
    GameTooltip:AddLine(L("Ziehen: Knopf verschieben", "Drag: move button"), 0.6, 0.6, 0.6)
    GameTooltip:AddLine((IS_DE and "/siegel minimap " or "/seals minimap ") .. L("blendet ihn aus", "hides it"), 0.6, 0.6, 0.6)
    GameTooltip:Show()
  end)
  mmBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  PlaceMinimapButton()
end

local function ForgeOwnsMinimap()
  return PaladinForge and PaladinForge.minimap and true or false
end

local function UpdateMinimapButton()
  if ForgeOwnsMinimap() or db.hideMinimap then
    if mmBtn then mmBtn:Hide() end
    return
  end
  local ok, err = pcall(CreateMinimapButton)
  if not ok then Print(L("Minimap-Knopf konnte nicht erstellt werden: ", "Could not create minimap button: ") .. tostring(err)) end
  if mmBtn then
    mmBtn:Show(); PlaceMinimapButton()
    if C_Timer and C_Timer.After then C_Timer.After(2, PlaceMinimapButton) end
  end
end

------------------------------------------------------------
-- NEU 1.3.0: Eintrag unter Esc > Optionen > AddOns
------------------------------------------------------------
local function RegisterBlizzOptions()
  local p = CreateFrame("Frame")
  p.name = AddonName()
  local t = p:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  t:SetPoint("TOPLEFT", 16, -16)
  t:SetText(p.name .. " " .. VERSION .. " – Goromier")
  local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  b:SetSize(240, 26)
  b:SetPoint("TOPLEFT", 16, -50)
  b:SetText(L("Einstellungsmenü öffnen", "Open settings menu"))
  b:SetScript("OnClick", function()
    if SettingsPanel and SettingsPanel:IsShown() then pcall(HideUIPanel, SettingsPanel) end
    if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then pcall(HideUIPanel, InterfaceOptionsFrame) end
    if not (menu and menu:IsShown()) then ToggleMenu() end
  end)
  local h = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  h:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -14)
  h:SetJustifyH("LEFT")
  h:SetText(L("Befehle: /siegel (Menü), /siegel hilfe (alle Befehle), /siegel test (Vorschau)",
              "Commands: /seals (menu), /seals help (all commands), /seals test (preview)"))
  if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    local cat = Settings.RegisterCanvasLayoutCategory(p, p.name)
    Settings.RegisterAddOnCategory(cat)
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(p)
  end
end

------------------------------------------------------------
-- Befehle
------------------------------------------------------------
local EN_KEY = { recht = "righteousness", kreuz = "crusader", furor = "fury", gerecht = "justice",
                 licht = "light", weisheit = "wisdom", befehl = "command" }
local function SealList()
  local t = {}
  for _, k in ipairs(ORDER) do t[#t + 1] = IS_DE and k or EN_KEY[k] end
  return table.concat(t, ", ")
end

local function Help()
  local c = IS_DE and "/siegel" or "/seals"
  Print(L("Befehle:", "Commands:"))
  Print(c .. "  – " .. L("Einstellungsmenü öffnen", "open settings menu"))
  Print(c .. L(" slot <1-7> <", " slot <1-7> <") .. SealList() .. ">")
  Print(c .. L(" anzahl <1-7>  – Anzahl Slots", " count <1-7>  – number of slots") .. " (" .. db.count .. ")")
  Print(c .. L(" sperren | entsperren  – Fenster festmachen / verschieben", " lock | unlock  – lock / unlock frame"))
  Print(c .. L(" groesse <24-80>  – Symbolgröße", " size <24-80>  – icon size") .. " (" .. db.size .. ")")
  Print(c .. L(" blinken <1-10>  – Blinken ab Sekunden", " flash <1-10>  – flash at seconds") .. " (" .. db.flashAt .. ")")
  Print(c .. L(" stapel an | aus | <1-3>  – Stapel von Entfesselter Zorn, Wechseln ab N Stapeln",
               " stacks on | off | <1-3>  – Unsealed Wrath stacks, switch at N stacks") .. " (" .. db.stackAt .. ")")
  Print(c .. L(" echo  – zeigt, was das Addon über die Echo-Buffs weiß", " echo  – shows what the addon knows about the Echo buffs"))
  Print(c .. L(" schwung  – Schwungbalken an/aus", " swing  – swing bar on/off"))
  Print(c .. L(" hinweis  – Wechsel-Hinweis als Text an/aus", " hint  – switch hint as text on/off"))
  if STYLE ~= "klassik" then
    Print(c .. L(" leiste  – Siegel-Leiste an/aus (der Bogen bleibt)", " bar  – seal bar on/off (the arc stays)"))
    Print(c .. L(" seite links | rechts  – Bogen links oder rechts (gespiegelt)", " side left | right  – arc on the left or right (mirrored)"))
  end
  Print(c .. L(" tempo  – Siegel-Paar nach Waffentempo an/aus", " speed  – seal pair by weapon speed on/off") ..
        " (" .. (db.wsPlan and L("an", "on") or L("aus", "off")) .. ")")
  Print(c .. L(" lautstaerke <10-100>  – Glocke mit dieser Lautstärke", " volume <10-100>  – chime at this volume") ..
        " (" .. VolStep() .. " %)")
  Print(c .. L(" minimap  – Minimap-Knopf an/aus (minimap reset: zurück an den Standardplatz)",
               " minimap  – minimap button on/off (minimap reset: back to default spot)"))
  Print(c .. L(" ton  – nächsten Warnton wählen und abspielen (eigene Datei: Warnton.ogg in den Addon-Ordner)",
               " sound  – pick the next warning sound and play it (custom file: Warnton.ogg in the addon folder)"))
  Print(c .. L(" test  – Vorschau: Slot 1 läuft 8 Sek. mit vollen Stapeln", " test  – preview: slot 1 runs 8 sec with full stacks"))
  Print(c .. L(" sprache auto | de | en  – Sprache des Addons", " language auto | de | en  – addon language"))
  Print(c .. " status | reset")
  Print(L("Tasten belegen: Menü > Tastaturbelegung > AddOns > ", "Key bindings: Menu > Key Bindings > AddOns > ") .. AddonName())
end

SLASH_SIEGELHELFER1 = "/siegel"
SLASH_SIEGELHELFER2 = "/sh"
SLASH_SIEGELHELFER3 = "/seals"
SlashCmdList.SIEGELHELFER = function(msg)
  if not db then
    Print(L("Nur für Paladine aktiv.", "Only active on Paladins."))
    return
  end
  local cmd, a, b = strsplit(" ", (msg or ""):lower():gsub("^%s+", ""), 3)
  if cmd == "menu" or cmd == "menü" or cmd == "optionen" then cmd = "" end
  if cmd == "slot" then
    local i, key = tonumber(a), ALIAS[b or ""]
    if not i or i < 1 or i > MAX_SLOTS or not key then
      Print((IS_DE and "/siegel" or "/seals") .. " slot <1-7> <" .. SealList() .. ">")
      return
    end
    db.slots[i] = key
    ApplySlots()
    Print(L("Slot ", "Slot ") .. i .. ": " .. ShowName(SEALS[key]) ..
          (pending and L(" (nach dem Kampf)", " (after combat)") or ""))
  elseif cmd == "anzahl" or cmd == "count" then
    local n = tonumber(a)
    if n and n >= 1 and n <= MAX_SLOTS then db.count = math.floor(n); Layout() end
    Print(L("Anzahl Slots: ", "Number of slots: ") .. db.count)
  elseif cmd == "sperren" or cmd == "lock" then
    db.locked = true; Layout(); Print(L("Gesperrt.", "Locked."))
  elseif cmd == "entsperren" or cmd == "unlock" then
    db.locked = false; Layout(); Print(L("Entsperrt – oben an der Leiste ziehen.", "Unlocked – drag the bar on top."))
  elseif cmd == "groesse" or cmd == "größe" or cmd == "size" then
    local n = tonumber(a)
    if n and n >= 24 and n <= 80 then db.size = math.floor(n); Layout() end
    Print(L("Größe: ", "Size: ") .. db.size)
  elseif cmd == "blinken" or cmd == "flash" then
    local n = tonumber(a)
    if n and n >= 1 and n <= 10 then db.flashAt = n end
    Print(L("Blinken ab ", "Flash at ") .. db.flashAt .. L(" Sek.", " sec"))
  elseif cmd == "test" then
    StartTest()
    Print(L("Vorschau läuft.", "Preview running."))
  elseif cmd == "log" then
    if a == "an" or a == "on" then db.debug = true; db.log = {}
    elseif a == "aus" or a == "off" then db.debug = false
    elseif a == "leeren" or a == "clear" then db.log = {}
    else db.debug = not db.debug end
    Print(L("Protokoll: ", "Log: ") .. (db.debug and L("an", "on") or L("aus", "off")) .. " (" .. #(db.log or {}) ..
          L(" Zeilen, wird beim Ausloggen oder /reload gespeichert)", " lines, saved on logout or /reload)"))
  elseif cmd == "status" then
    local key, ex = ReadSealAura()
    Print(L("Buff gelesen: ", "Buff read: ") .. (key and ShowName(SEALS[key]) or "–") ..
          (ex and string.format(" (%.1f s)", ex - GetTime()) or ""))
    Print(L("Gemerkt: ", "Tracked: ") .. (state.key and ShowName(SEALS[state.key]) or "–") ..
          (state.exp and string.format(" (%.1f s)", state.exp - GetTime()) or ""))
    if state.key then Print(L("Dauer dieses Siegels: ", "Duration of this seal: ") .. SealDur(state.key) .. L(" Sek.", " sec")) end
    Print(L("Richturteil gelernt: ", "Judgement learned: ") .. tostring(JUDGE.known and true or false))
    Print(L("Im Kampf: ", "In combat: ") .. tostring(UnitAffectingCombat("player") and true or false))
    local e = state.key and echo[state.key]
    Print(L("Stapel am aktiven Siegel: ", "Stacks on active seal: ") .. ((e and e.n) or 0) .. "/" .. ECHO_MAX)
    Print(L("Restzeit-Quelle: ", "Time source: ") .. (state.exact and L("Spiel (genau)", "game (exact)")
          or (state.durObj and L("Spiel-Uhr (Zahlen geheim)", "game clock (values secret)"))
          or L("eigene Zählung", "own count")))
    ReadWeaponSpeed()
    local plan = WsPlan()
    Print(L("Waffentempo: ", "Weapon speed: ") .. (weaponSpeed and string.format("%.2f", weaponSpeed) or "?") ..
          (plan and (" – " .. ShowName(SEALS[plan.keep]) .. " x" .. plan.n .. " > " .. ShowName(SEALS[plan.swap])) or ""))
    -- NEU 1.4.1: Schwungtimer pruefen
    Print("Version " .. VERSION .. L(", Startfehler: ", ", startup errors: ") .. (startErrors or 0) ..
          L(", Schlag-Ereignisse: ", ", swing events: ") .. (swing.raw or 0) ..
          (swing.rawType and (" (Typ " .. swing.rawType .. ")") or ""))
    Print(L("Schwünge gemeldet: ", "Swings reported: ") .. swing.n ..
          (swing.last and string.format(L(" (letzter vor %.1f s", " (last %.1f s ago"), GetTime() - swing.last) ..
            (swing.dur and string.format(", %.2f s, %s)", swing.dur, swing.src or "?") or ")") or "") ..
          L(" – im Bogen: ", " – in arc: ") .. (db.hudSwing ~= false and L("an", "on") or L("aus", "off")) ..
          L(", Balken: ", ", bar: ") .. (db.swingBar and L("an", "on") or L("aus", "off")))
  elseif cmd == "stapel" or cmd == "stacks" or cmd == "stack" then
    local n = tonumber(a)
    if a == "an" or a == "on" then db.stacks = true
    elseif a == "aus" or a == "off" then db.stacks = false
    elseif n and n >= 1 and n <= ECHO_MAX then db.stackAt = math.floor(n); db.stacks = true end
    NV.RefreshHints()
    Print(L("Stapel-Anzeige: ", "Stack display: ") .. (db.stacks and L("an", "on") or L("aus", "off")) ..
          L(" – Wechseln ab ", " – switch at ") .. db.stackAt .. L(" Stapeln", " stacks"))
  elseif cmd == "minimap" then
    if ForgeOwnsMinimap() then
      Print(L("Den Minimap-Knopf stellt hier „Addon Schmiede: Paladin“ (/paladin minimap).",
              "The minimap button comes from Paladin Forge here (/paladin minimap)."))
    else
      if a == "reset" then db.hideMinimap, db.minimapAngle = nil, nil else db.hideMinimap = not db.hideMinimap end
      UpdateMinimapButton()
      Print(L("Minimap-Knopf: ", "Minimap button: ") .. (db.hideMinimap and L("aus", "off") or L("an", "on")))
    end
  elseif cmd == "ton" or cmd == "sound" then
    db.soundKind = SOUNDS[SoundIndex() % #SOUNDS + 1].key
    local snd = SOUNDS[SoundIndex()]
    local ok = PlaySoundNow()
    Print(L("Ton: ", "Sound: ") .. L(snd.de, snd.en) ..
          ((snd.key == "custom" and not ok) and L(" – Datei Warnton.ogg/.mp3/.wav nicht gefunden", " – file Warnton.ogg/.mp3/.wav not found") or ""))
  elseif cmd == "lautstaerke" or cmd == "lautstärke" or cmd == "volume" or cmd == "vol" then
    local n = tonumber(a)
    if n and n >= 10 and n <= 100 then db.volume = math.floor(n / 10 + 0.5) / 10 end
    db.soundKind = "glocke"
    local ok = PlaySoundNow()
    Print(L("Glocke, Lautstärke ", "Chime, volume ") .. VolStep() .. " %" ..
          (ok and "" or L(" – Tondatei fehlt (Ordner Sounds)", " – sound file missing (Sounds folder)")))
  elseif cmd == "tempo" or cmd == "waffentempo" or cmd == "speed" then
    if a == "an" or a == "on" then db.wsPlan = true
    elseif a == "aus" or a == "off" then db.wsPlan = false
    else db.wsPlan = not db.wsPlan end
    ReadWeaponSpeed()
    if HudLayout then pcall(HudLayout) end
    local plan = WsPlan()
    Print(L("Siegel-Paar nach Waffentempo: ", "Seal pair by weapon speed: ") .. (db.wsPlan and L("an", "on") or L("aus", "off")) ..
          " – " .. L("Waffentempo ", "weapon speed ") .. (weaponSpeed and string.format("%.2f", weaponSpeed) or "?"))
    if plan then
      Print(ShowName(SEALS[plan.keep]) .. " " .. plan.n .. L(" Stapel, dann ", " stacks, then ") .. ShowName(SEALS[plan.swap]))
    elseif db.wsPlan then
      Print(L("Kein passendes Siegel-Paar gelernt – es gilt der normale Wechsel.", "Matching seals not learned – normal switching applies."))
    end
  elseif (cmd == "seite" or cmd == "side") and STYLE ~= "klassik" then
    if InCombatLockdown() then Print(L("Im Kampf nicht möglich.", "Not possible in combat.")) return end
    if a == "rechts" or a == "right" then db.hudRight = true
    elseif a == "links" or a == "left" then db.hudRight = false
    else db.hudRight = not db.hudRight end
    db.hudPoint = nil                     -- neue Seite: an den Standardplatz
    Layout()
    Print(L("Bogen: ", "Arc: ") .. (db.hudRight and L("rechts", "right") or L("links", "left")))
  elseif (cmd == "leiste" or cmd == "bar") and STYLE ~= "klassik" then
    if InCombatLockdown() then Print(L("Im Kampf nicht möglich.", "Not possible in combat.")) return end
    db.bar = not (db.bar ~= false)
    Layout()
    Print(L("Siegel-Leiste: ", "Seal bar: ") .. (db.bar and L("an", "on") or L("aus", "off")))
  elseif cmd == "hinweis" or cmd == "hint" then
    if a == "an" or a == "on" then db.hintText = true
    elseif a == "aus" or a == "off" then db.hintText = false
    else db.hintText = (db.hintText == false) end
    Print(L("Wechsel-Hinweis als Text: ", "Switch hint as text: ") .. (db.hintText ~= false and L("an", "on") or L("aus", "off")) ..
          L(" (Ton und Leuchten bleiben)", " (sound and glow stay)"))
    UpdateMenu()
  elseif cmd == "schwung" or cmd == "swing" then
    db.swingBar = not db.swingBar
    Print(L("Schwungbalken: ", "Swing bar: ") .. (db.swingBar and L("an", "on") or L("aus", "off")))
  elseif cmd == "echo" then
    ScanEchoes()
    local now = GetTime()
    Print(string.format(L("Schläge: %d Treffer, %d verfehlt, %d über Buffs, %d ohne Wertung. Ziel-Meldungen: %d (lesbar %d)",
                          "Swings: %d hit, %d avoided, %d via buffs, %d unrated. Target reports: %d (readable %d)"),
          tally.hit, tally.avoided, tally.aura, tally.none, tally.uc, tally.ucRead) ..
          L(", davon Nahkampf ", ", melee ") .. (tally.ucMelee or 0) ..
          (lagN > 0 and string.format(L(", Verzögerung %.2f s", ", delay %.2f s"), lagSum / lagN) or ""))
    Print(L("Talent Entfesselter Zorn: ", "Talent Unsealed Wrath: ") .. tostring(TalentKnown() and true or false) ..
          (db.echoSeen and L(" (Echo schon gesehen)", " (Echo seen before)") or ""))
    for _, k in ipairs(ORDER) do
      local sl = SEALS[k]
      if sl.echo then
        local e = echo[k]
        local live = e and e.exp > now
        Print(sl.name .. ": " .. (SpellName(sl.echo) or "?") .. " #" .. sl.echo .. " – " ..
              (live and (e.n .. L(" Stapel", " stacks") .. (e.est and L(" (gezählt)", " (counted)") or L(" (gelesen)", " (read)")))
               or L("kein Buff", "no buff")))
      end
    end
    local np = 0
    for _, sb in ipairs(slots) do if sb.native then np = np + 1 end end
    local VN = { hit = L("Treffer (Ziel)", "hit (target)"), avoided = L("verfehlt / ausgewichen", "missed / avoided"),
                 aura = L("Aura-Änderung", "aura change"), none = L("nichts erkannt", "nothing seen") }
    Print(L("Letzter Schlag: ", "Last swing: ") .. (lastVerdict and VN[lastVerdict] or "–"))
    Print(L("Punkte vom Spiel gezeichnet: ", "Pips drawn by the game: ") .. np .. L(" Slots", " slots") ..
          (nativeErr and (" – " .. L("Fehler: ", "error: ") .. nativeErr) or ""))
  elseif cmd == "sprache" or cmd == "language" or cmd == "lang" then
    local map = { auto = "auto", de = "de", deutsch = "de", german = "de", en = "en", english = "en", englisch = "en" }
    if map[a or ""] then
      SetLanguage(map[a])
    else
      Print(L("/siegel sprache auto | de | en", "/seals language auto | de | en"))
    end
  elseif cmd == "reset" then
    DoReset()
  elseif cmd == "hilfe" or cmd == "help" or cmd == "?" then
    Help()
  else
    ToggleMenu()
  end
  UpdateMenu()
end

-- Tastaturbelegung (Bindings.xml): Startwerte, nach dem Login in der gewaehlten Sprache
BINDING_HEADER_SIEGELHELFER = AddonName()
for i = 1, MAX_SLOTS do
  _G["BINDING_NAME_CLICK SiegelHelferSlot" .. i .. ":LeftButton"] = L("Siegel-Slot ", "Seal slot ") .. i
end
_G["BINDING_NAME_CLICK SiegelHelferJudge:LeftButton"] = L("Richturteil", "Judgement")

------------------------------------------------------------
-- Ereignisse
------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
local OnEventBody
ev:SetScript("OnEvent", function(self, event, ...)
  local ok, err = pcall(OnEventBody, self, event, ...)
  if not ok then ReportError(event, err) end
end)
OnEventBody = (function(self, event, ...)
  if db and db.debug and event ~= "PLAYER_LOGIN" then
    if event == "UNIT_AURA" then
      local u, info = ...
      if u == "player" and type(info) == "table" then
        local add = {}
        local a = pl(info.addedAuras)
        if type(a) == "table" then
          for _, x in ipairs(a) do
            if type(x) == "table" then
              add[#add + 1] = LV(x.auraInstanceID) .. ":" .. LV(x.spellId) .. ":" .. LV(x.name) .. ":" .. LV(x.duration) .. ":" .. LV(x.applications)
            else add[#add + 1] = LV(x) end
          end
        elseif info.addedAuras ~= nil then add[1] = "S" end
        Log("AURA", "add[" .. table.concat(add, " ") .. "]", "upd", info.updatedAuraInstanceIDs,
            "rem", info.removedAuraInstanceIDs, "full", info.isFullUpdate)
      end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
      local u, _, sid = ...
      if u == "player" then Log("CAST", sid, SpellName(pl(sid) or 0)) end
    elseif event == "UNIT_COMBAT" then
      Log("COMBAT", ...)
    elseif event == "PLAYER_SWING" then
      Log("SWING", ...)
    else
      Log("EV", event)
    end
  end
  if event == "PLAYER_LOGIN" then
    local _, class = UnitClass("player")
    if class ~= "PALADIN" then return end

    SiegelHelferDB = SiegelHelferDB or {}
    db = SiegelHelferDB
    for k, v in pairs(DEFAULTS) do
      if db[k] == nil then db[k] = type(v) == "table" and CopyTable(v) or v end
    end
    db.count = math.max(1, math.min(MAX_SLOTS, tonumber(db.count) or 3))
    if db.lang ~= "de" and db.lang ~= "en" then db.lang = "auto" end
    db.stackAt = math.max(1, math.min(ECHO_MAX, tonumber(db.stackAt) or 3))
    ApplyLanguage()

    -- NEU 1.4.1: Ereignisse zuerst anmelden, damit ein Fehler beim Aufbau
    -- nicht Schlaege, Buffs und Stapel abschaltet.
    -- Jede Anmeldung einzeln geschuetzt: Forever kennt nicht jedes Ereignis
    -- (LEARNED_SPELL_IN_TAB gibt es dort nicht mehr; das brach bis 1.4.0 hier ab,
    -- darum kamen Schlaege, Treffer und Waffenwechsel nie an).
    if not pcall(self.RegisterUnitEvent, self, "UNIT_AURA", "player") then pcall(self.RegisterEvent, self, "UNIT_AURA") end
    if not pcall(self.RegisterUnitEvent, self, "UNIT_SPELLCAST_SUCCEEDED", "player") then
      pcall(self.RegisterEvent, self, "UNIT_SPELLCAST_SUCCEEDED")
    end
    for _, e in ipairs({ "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "PLAYER_DEAD", "SPELLS_CHANGED",
                         "LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE" }) do
      pcall(self.RegisterEvent, self, e)
    end
    -- NEU 1.2.0: Schlaege (Schwungbalken, Stapel im Kampf zaehlen)
    pcall(self.RegisterEvent, self, "PLAYER_SWING")
    pcall(self.RegisterEvent, self, "PLAYER_ENTERING_WORLD")
    -- NEU 1.4.0: Treffer/Fehlschlag am Ziel, Waffenwechsel
    if not pcall(self.RegisterUnitEvent, self, "UNIT_COMBAT", "target") then
      pcall(self.RegisterEvent, self, "UNIT_COMBAT")
    end
    pcall(self.RegisterEvent, self, "PLAYER_EQUIPMENT_CHANGED")

    -- Aufbau: jeder Schritt einzeln geschuetzt, Fehler landen im Chat
    local function Safe(name, fn)
      local ok, err = pcall(fn)
      if not ok then
        startErrors = (startErrors or 0) + 1
        Print("|cffff5555" .. L("Fehler beim Start (", "Startup error (") .. name .. "): " .. tostring(err) .. "|r")
      end
    end
    Safe("Zauber", ResolveSpells)
    Safe("Position", function()
      holder:ClearAllPoints()
      if db.point then
        holder:SetPoint(db.point[1], UIParent, db.point[2], db.point[3], db.point[4])
      else
        holder:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
      end
    end)
    Safe("Slots", ApplySlots)
    Safe("Layout", Layout)
    Safe("Scan", Rescan)
    driver:Show()
    pcall(RegisterBlizzOptions)
    Safe("Minimap", UpdateMinimapButton)
    Safe("Tempo", ReadWeaponSpeed)
    if HudLayout then Safe("Bogen", HudLayout) end
    Print(L("geladen (", "loaded (") .. VERSION .. L("). Einstellungen: /siegel – Hilfe: /siegel hilfe",
                                                     "). Settings: /seals – Help: /seals help"))

  elseif event == "UNIT_AURA" then
    local unit, ainfo = ...
    if unit ~= "player" then return end
    lastAuraInfo, lastAuraAt = ainfo, GetTime()
    TryBind(ainfo)
    if SealRemoved(ainfo) then Clear() end
    Rescan()
    if db.stacks then
      local _, info = ...
      local had = db.echoSeen
      OnEchoAura(info)
      if db.echoSeen and not had then RefreshNative() end
    end
  elseif event == "PLAYER_SWING" then
    local dur, swingType = ...
    swing.raw = (swing.raw or 0) + 1
    swing.rawType = plain(swingType) == nil and "geheim" or tostring(swingType)
    OnSwingTimer(dur, swingType)
    OnSwing(swingType)
  elseif event == "PLAYER_ENTERING_WORLD" then
    ResetEchoes()
    ReadWeaponSpeed()
  elseif event == "UNIT_COMBAT" then
    local unit, action, _, _, school = ...
    if unit == "target" then OnTargetCombat(action, school) end
  elseif event == "PLAYER_EQUIPMENT_CHANGED" then
    local slot = ...
    if slot == 16 or slot == nil then
      local function upd() ReadWeaponSpeed(); if HudLayout then pcall(HudLayout) end end
      if C_Timer and C_Timer.After then C_Timer.After(0.5, upd) else upd() end
    end
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    local unit, _, spellID = ...
    if unit ~= "player" then return end
    OnCast(spellID)
  elseif event == "PLAYER_REGEN_DISABLED" then
    if HudCombatStart then HudCombatStart() end
  elseif event == "PLAYER_REGEN_ENABLED" then
    if pending then pending = false; ApplySlots(); Layout() end
    if HudCombatEnd then HudCombatEnd() end
    Rescan()
    UpdateMenu()
  elseif event == "PLAYER_DEAD" then
    Clear()
    ResetEchoes()
  elseif event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" or event == "LEARNED_SPELL_IN_SKILL_LINE" then
    local hadJudge = JUDGE.known
    ResolveSpells()
    ApplySlots()
    if hadJudge ~= JUDGE.known then Layout() end
    RefreshNative()
    UpdateMenu()
  end
end)
