------------------------------------------------------------
-- Siegel-Helfer / Paladin Seals 1.3.0 – Goromier
-- Siegel-Slots fuer den Paladin (WoW Forever):
--  * 1 bis 7 Slots, waagerecht oder senkrecht, Klick wirkt das Siegel
--  * Restlaufzeit nur am aktiven Siegel, erst NACH dem Wirken
--  * Blinkt kurz vor Ablauf, auf Wunsch mit Warnton
--  * Warnung, wenn im Kampf kein Siegel aktiv ist
--  * Richturteil-Knopf mit Abklingzeit, leuchtet wenn bereit
--  * NEU 1.1.0: Stapel von "Entfesselter Zorn" (Echo-Buffs) am Siegel,
--    Hinweis zum Wechseln bei vollen Stapeln und zum Zurueckwechseln
-- Befehl: /siegel oder /seals oeffnet das Menue (Kurzform /sh), /siegel hilfe
------------------------------------------------------------
local ADDON, ns = ...
local VERSION = "1.3.0"

-- Sprache: CLIENT_DE = Sprache des Spiels (fuer Zaubernamen zum Wirken),
-- IS_DE = Anzeigesprache des Addons (automatisch oder selbst gewaehlt)
local CLIENT_DE = (GetLocale() == "deDE")
local IS_DE = CLIENT_DE
local function L(de, en) return IS_DE and de or en end
local function AddonName() return L("Siegel-Helfer", "Paladin Seals") end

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
      local ex, du
      pcall(function()
        if a.duration and a.duration > 0 and a.expirationTime and a.expirationTime > GetTime() then
          ex, du = a.expirationTime + 0, a.duration + 0
        end
      end)
      return key, ex, du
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
end

local function SetSeal(key, exp, dur)
  if key ~= state.key or not state.exp or math.abs(exp - state.exp) > 0.5 then
    state.warned = false            -- neues Siegel / erneuert: Warnton wieder erlauben
  end
  state.key, state.exp, state.dur = key, exp, dur
end

local function Rescan()
  local now = GetTime()
  local key, ex, du = ReadSealAura()
  if key then
    if du then LearnDur(key, du) end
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
local function OnCast(spellID)
  local n = SpellName(spellID)
  if not n then return end
  pcall(function() if spellID == JUDGE.id or n == JUDGE.name then judgeCast = GetTime() end end)
  local key
  pcall(function()
    for k, s in pairs(SEALS) do if n == s.name then key = k end end
  end)
  if key then
    local d = SealDur(key)
    state.castAt = GetTime()
    SetSeal(key, GetTime() + d, d)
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
local SWING_WINDOW, SWING_LEAD = 0.75, 0.25   -- Aura-Aenderung nach / vor dem Schlag

local isSecret = (type(issecretvalue) == "function") and issecretvalue or function() return false end
local function plain(v)
  if v == nil then return nil end
  local ok, sec = pcall(isSecret, v)
  if ok and sec then return nil end
  return v
end

-- echo[key] = { n = Stapel, exp = Ablauf, est = nur mitgezaehlt }
local echo = {}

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
        db.echoSeen = true
      elseif echo[key] then
        echo[key] = nil
        OnUnleash(key)
      end
    end
  end
end

-- Zaehlung: ein getroffener Schlag mit Siegel key
local function CountHit(key, stored)
  local now = GetTime()
  for k, e in pairs(echo) do
    if k ~= key and e.exp > now then
      echo[k] = nil                     -- anderes Siegel: Stapel ausgeloest
      OnUnleash(k)
    elseif e.exp <= now then
      echo[k] = nil
    end
  end
  if stored and key and SEALS[key] and SEALS[key].echo then
    local e = echo[key]
    echo[key] = { n = math.min(ECHO_MAX, (e and e.n or 0) + 1), exp = now + ECHO_DUR, est = true }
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
  if has("addedAuras") or has("updatedAuraInstanceIDs") then return "store" end
  if has("removedAuraInstanceIDs") then return "remove" end
  return nil
end

local swingAt, swingKey, auraAt, auraKind
local function MatchSwing(key, kind)
  if kind == "remove" then CountHit(key, false); return false end   -- nur ausgeloest, nichts gespeichert
  CountHit(key, true)
  return true
end

local function OnSwing(swingType)
  if not db.stacks or not TalentKnown() then return end
  local types = (Enum and Enum.PlayerSwingType) or {}
  local st = plain(swingType)
  if st ~= nil and st ~= (types.MainHand or 0) and st ~= (types.OffHand or 1) then return end
  local now = GetTime()
  swingAt, swingKey = now, state.key
  if auraAt and now - auraAt <= SWING_LEAD then
    local kind = auraKind
    auraAt, auraKind = nil, nil
    if MatchSwing(swingKey, kind) then swingAt = nil end
  end
end

local function OnEchoAura(info)
  if not db.stacks then return end
  local now = GetTime()
  local kind = AuraKind(info)
  if swingAt and now - swingAt <= SWING_WINDOW then
    if MatchSwing(swingKey, kind) then swingAt = nil end
  else
    swingAt, auraAt, auraKind = nil, now, kind
  end
  ScanEchoes()
end

local function ResetEchoes()
  wipe(echo)
  swingAt, swingKey, auraAt, auraKind = nil, nil, nil, nil
  state.swapFrom, state.backTo = nil, nil
end

-- Auf welches Siegel wechseln, um die Stapel von key auszuloesen?
local function NextSeal(key)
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
local swing = { start = nil, dur = nil }
local function OnSwingTimer(dur, swingType)
  local types = (Enum and Enum.PlayerSwingType) or {}
  local st, d = plain(swingType), plain(dur)
  if st ~= nil and st ~= (types.MainHand or 0) then return end
  if type(d) ~= "number" or d <= 0 then
    local ok, sp = pcall(UnitAttackSpeed, "player")
    d = ok and plain(sp) or nil
  end
  if type(d) == "number" and d > 0 then swing.start, swing.dur = GetTime(), d end
end

------------------------------------------------------------
-- Oberflaeche
------------------------------------------------------------
local holder = CreateFrame("Frame", "SiegelHelferFrame", UIParent)
holder:SetMovable(true)
holder:SetClampedToScreen(true)
holder:Hide()

local ToggleMenu        -- wird weiter unten gesetzt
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

local function BuildNative(b, key, size)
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
    slot("SiegelHelferEchoA" .. key, function(button) pip(button, 1); fromStacks(button, 2) end)
    slot("SiegelHelferEchoB" .. key, function(button) fromStacks(button, 3) end)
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
  end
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
  RefreshNative()
end

local function ApplySlots()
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
    b.cdOn, b.cdExp = nil, nil
  end
end

local function SoundIndex()
  for i, snd in ipairs(SOUNDS) do if snd.key == db.soundKind then return i end end
  return 1
end

local function PlaySoundNow()
  local snd = SOUNDS[SoundIndex()]
  if snd.key == "custom" then
    for _, f in ipairs(CUSTOM_FILES) do
      local ok, will = pcall(PlaySoundFile, "Interface\\AddOns\\SiegelHelfer\\" .. f, "Master")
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

local function Draw()
  local now = GetTime()
  local rem
  if state.key and state.exp then
    rem = state.exp - now
    if rem <= 0 then Clear(); rem = nil end
  end

  -- Stapel von Entfesselter Zorn (5x pro Sekunde nachfragen, sonst bei UNIT_AURA)
  if db.stacks and now >= echoScanAt then
    echoScanAt = now + 0.2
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
      if rem < db.flashAt then
        b.time:SetFormattedText("%.1f", rem)
      else
        b.time:SetFormattedText("%d", math.ceil(rem))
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
      if b.cdExp ~= state.exp then
        if pcall(b.cd.SetCooldown, b.cd, state.exp - state.dur, state.dur) then b.cdOn = true end
        b.cdExp = state.exp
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
  if db.stacks and rem then
    local e = E[state.key]
    if e and e.n and e.n >= db.stackAt then
      hintKey = NextSeal(state.key)
      state.swapFrom = state.key
      state.backTo = nil
      if hintKey then hintText = L("Wechseln: ", "Switch: ") .. ShowName(SEALS[hintKey])
      else hintText = L("Siegel wechseln!", "Switch seal!") end
    elseif state.backTo then
      hintKey = state.backTo
      hintText = L("Zurück: ", "Back: ") .. ShowName(SEALS[hintKey])
    end
  end
  if hintText then
    local p = 0.5 + 0.5 * math.sin(now * 8)
    swapTxt:SetText(hintText)
    swapTxt:SetAlpha(0.5 + 0.5 * p)
    swapTxt:Show()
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
holder:SetScript("OnUpdate", function(_, e)
  elapsed = elapsed + e
  if elapsed < 0.05 then return end
  elapsed = 0
  Draw()
end)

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
  menu:SetSize(350, 694)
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
    function() db.stackAt = math.max(1, db.stackAt - 1); UpdateMenu() end,
    function() db.stackAt = math.min(ECHO_MAX, db.stackAt + 1); UpdateMenu() end)

  -- Haekchen, zwei Spalten
  -- NEU 1.3.0: Ton auswaehlen (spielt ihn gleich zur Probe)
  y = y - 28
  menu.soundText = Stepper(menu, y,
    function() db.soundKind = SOUNDS[(SoundIndex() - 2) % #SOUNDS + 1].key; PlaySoundNow(); UpdateMenu() end,
    function() db.soundKind = SOUNDS[SoundIndex() % #SOUNDS + 1].key; PlaySoundNow(); UpdateMenu() end)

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
  }

  -- Sprache: Automatisch / Deutsch / English
  y = y - 112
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
  icon:SetTexture("Interface\\AddOns\\SiegelHelfer\\Logo")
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
  elseif cmd == "stapel" or cmd == "stacks" or cmd == "stack" then
    local n = tonumber(a)
    if a == "an" or a == "on" then db.stacks = true
    elseif a == "aus" or a == "off" then db.stacks = false
    elseif n and n >= 1 and n <= ECHO_MAX then db.stackAt = math.floor(n); db.stacks = true end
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
  elseif cmd == "schwung" or cmd == "swing" then
    db.swingBar = not db.swingBar
    Print(L("Schwungbalken: ", "Swing bar: ") .. (db.swingBar and L("an", "on") or L("aus", "off")))
  elseif cmd == "echo" then
    ScanEchoes()
    local now = GetTime()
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
ev:SetScript("OnEvent", function(self, event, ...)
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

    ResolveSpells()
    holder:ClearAllPoints()
    if db.point then
      holder:SetPoint(db.point[1], UIParent, db.point[2], db.point[3], db.point[4])
    else
      holder:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
    end
    ApplySlots(); Layout(); Rescan()
    holder:Show()
    pcall(RegisterBlizzOptions)
    UpdateMinimapButton()

    self:RegisterUnitEvent("UNIT_AURA", "player")
    self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
    self:RegisterEvent("PLAYER_DEAD")
    self:RegisterEvent("SPELLS_CHANGED")
    self:RegisterEvent("LEARNED_SPELL_IN_TAB")
    -- NEU 1.2.0: Schlaege (Schwungbalken, Stapel im Kampf zaehlen)
    pcall(self.RegisterEvent, self, "PLAYER_SWING")
    pcall(self.RegisterEvent, self, "PLAYER_ENTERING_WORLD")
    Print(L("geladen (", "loaded (") .. VERSION .. L("). Einstellungen: /siegel – Hilfe: /siegel hilfe",
                                                     "). Settings: /seals – Help: /seals help"))

  elseif event == "UNIT_AURA" then
    Rescan()
    if db.stacks then
      local _, info = ...
      local had = db.echoSeen
      OnEchoAura(info)
      if db.echoSeen and not had then RefreshNative() end
    end
  elseif event == "PLAYER_SWING" then
    local dur, swingType = ...
    OnSwingTimer(dur, swingType)
    OnSwing(swingType)
  elseif event == "PLAYER_ENTERING_WORLD" then
    ResetEchoes()
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    local _, _, spellID = ...
    OnCast(spellID)
  elseif event == "PLAYER_REGEN_ENABLED" then
    if pending then pending = false; ApplySlots(); Layout() end
    Rescan()
    UpdateMenu()
  elseif event == "PLAYER_DEAD" then
    Clear()
    ResetEchoes()
  elseif event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" then
    local hadJudge = JUDGE.known
    ResolveSpells()
    ApplySlots()
    if hadJudge ~= JUDGE.known then Layout() end
    RefreshNative()
    UpdateMenu()
  end
end)
