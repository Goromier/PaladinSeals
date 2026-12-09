------------------------------------------------------------
-- Siegel-Helfer / Paladin Seals 1.0.0 – Goromier
-- Siegel-Slots fuer den Paladin (WoW Forever):
--  * 1 bis 7 Slots, waagerecht oder senkrecht, Klick wirkt das Siegel
--  * Restlaufzeit nur am aktiven Siegel, erst NACH dem Wirken
--  * Blinkt kurz vor Ablauf, auf Wunsch mit Warnton
--  * Warnung, wenn im Kampf kein Siegel aktiv ist
--  * Richturteil-Knopf mit Abklingzeit, leuchtet wenn bereit
-- Befehl: /siegel oder /seals oeffnet das Menue (Kurzform /sh), /siegel hilfe
------------------------------------------------------------
local ADDON, ns = ...
local VERSION = "1.0.0"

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
}

------------------------------------------------------------
-- Siegel (Namen werden ueber die Zauber-ID in der Spielsprache gelesen)
------------------------------------------------------------
local SEALS = {
  licht    = { ids = { 20165 },        de = "Siegel des Lichts",            en = "Seal of Light",
               tex = "Interface\\Icons\\Spell_Holy_HealingAura" },
  weisheit = { ids = { 20166 },        de = "Siegel der Weisheit",          en = "Seal of Wisdom",
               tex = "Interface\\Icons\\Spell_Holy_RighteousnessAura" },
  recht    = { ids = { 21084, 20154 }, de = "Siegel der Rechtschaffenheit", en = "Seal of Righteousness",
               tex = "Interface\\Icons\\Ability_ThunderBolt" },
  kreuz    = { ids = { 21082 },        de = "Siegel des Kreuzfahrers",      en = "Seal of the Crusader",
               tex = "Interface\\Icons\\Spell_Holy_HolySmite" },
  gerecht  = { ids = { 20164 },        de = "Siegel der Gerechtigkeit",     en = "Seal of Justice",
               tex = "Interface\\Icons\\Spell_Holy_SealOfWrath" },
  befehl   = { ids = { 20375 },        de = "Siegel des Befehls",           en = "Seal of Command",
               tex = "Interface\\Icons\\Ability_Warrior_InnerRage" },
  -- WoW-Forever-Tanksiegel (Stufe 10)
  furor    = { ids = { 20163 },        de = "Siegel des Furors",            en = "Seal of Fury",
               tex = "Interface\\Icons\\INV_Misc_QuestionMark" },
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

local WARN_SOUND = (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959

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
    local n = SpellName(s.ids[1])
    -- Nur uebernehmen, wenn es wirklich ein Siegel ist (falsche ID abfangen)
    local ok, isSeal = pcall(function() return n and (n:find("Siegel") or n:find("Seal")) end)
    if not (ok and isSeal) then n = nil end
    s.name  = n or (CLIENT_DE and s.de or s.en)
    s.icon  = SpellTexture(s.ids[1]) or s.tex
    s.known = Knows(s)
    if s.known then anyKnown = true end
  end
  JUDGE.ids   = { JUDGE.id }
  JUDGE.name  = SpellName(JUDGE.id) or (CLIENT_DE and JUDGE.de or JUDGE.en)
  JUDGE.icon  = SpellTexture(JUDGE.id) or JUDGE.tex
  JUDGE.known = Knows(JUDGE)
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
    local name, icon, _, _, dur, exp, _, _, _, spellId = try(UnitAura, unit, i, filter)
    if type(name) ~= "nil" then
      return { name = name, icon = icon, duration = dur, expirationTime = exp, spellId = spellId }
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
local function SealDur(key)
  return (db and db.durMem and db.durMem[key]) or DEFAULT_DUR
end
local function LearnDur(key, du)
  if db and du and du > 0 then
    db.durMem = db.durMem or {}
    db.durMem[key] = math.floor(du + 0.5)
  end
end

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

-- Warnung "Kein Siegel!" unter den Slots
local warn = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
warn:SetPoint("TOP", holder, "BOTTOM", 0, -6)
warn:SetTextColor(1, 0.2, 0.1)
warn:Hide()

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
    GameTooltip:SetText(s.name, 1, 0.82, 0)
    if s.known then
      GameTooltip:AddLine(L("Klick: Siegel wirken", "Click: cast seal"), 1, 1, 1)
    else
      GameTooltip:AddLine(L("Noch nicht gelernt", "Not learned yet"), 1, 0.3, 0.3)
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
end

local function ClearCD(b)
  if b.cdOn then
    if b.cd.Clear then b.cd:Clear() else b.cd:SetCooldown(0, 0) end
    b.cdOn, b.cdExp = nil, nil
  end
end

local function PlayWarn()
  if db.sound then pcall(PlaySound, WARN_SOUND, "Master") end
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
  local ok, onCD = pcall(function() return d and d > 1.6 and (s + d) > now end)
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

local function Draw()
  local now = GetTime()
  local rem
  if state.key and state.exp then
    rem = state.exp - now
    if rem <= 0 then Clear(); rem = nil end
  end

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
  menu:SetSize(350, 600)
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
        GameTooltip:SetText(s.name, 1, 0.82, 0)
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

  -- Haekchen, zwei Spalten
  y = y - 32
  menu.checks = {
    Check(menu, 12,  y,      "Senkrecht", "Vertical", "vertical", true),
    Check(menu, 180, y,      "Fenster sperren", "Lock frame", "locked", true),
    Check(menu, 12,  y - 26, "Warnung: kein Siegel", "Warn: no seal", "warnNoSeal"),
    Check(menu, 180, y - 26, "Warnton", "Warning sound", "sound"),
    Check(menu, 12,  y - 52, "Richturteil anzeigen", "Show Judgement", "judge", true),
  }

  -- Sprache: Automatisch / Deutsch / English
  y = y - 86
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
  Print(c .. L(" test  – Vorschau: Slot 1 läuft 8 Sek.", " test  – preview: slot 1 runs 8 sec"))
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
    Print(L("Slot ", "Slot ") .. i .. ": " .. SEALS[key].name ..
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
    Print(L("Buff gelesen: ", "Buff read: ") .. (key and SEALS[key].name or "–") ..
          (ex and string.format(" (%.1f s)", ex - GetTime()) or ""))
    Print(L("Gemerkt: ", "Tracked: ") .. (state.key and SEALS[state.key].name or "–") ..
          (state.exp and string.format(" (%.1f s)", state.exp - GetTime()) or ""))
    if state.key then Print(L("Dauer dieses Siegels: ", "Duration of this seal: ") .. SealDur(state.key) .. L(" Sek.", " sec")) end
    Print(L("Richturteil gelernt: ", "Judgement learned: ") .. tostring(JUDGE.known and true or false))
    Print(L("Im Kampf: ", "In combat: ") .. tostring(UnitAffectingCombat("player") and true or false))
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

    self:RegisterUnitEvent("UNIT_AURA", "player")
    self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
    self:RegisterEvent("PLAYER_DEAD")
    self:RegisterEvent("SPELLS_CHANGED")
    self:RegisterEvent("LEARNED_SPELL_IN_TAB")
    Print(L("geladen (", "loaded (") .. VERSION .. L("). Einstellungen: /siegel – Hilfe: /siegel hilfe",
                                                     "). Settings: /seals – Help: /seals help"))

  elseif event == "UNIT_AURA" then
    Rescan()
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    local _, _, spellID = ...
    OnCast(spellID)
  elseif event == "PLAYER_REGEN_ENABLED" then
    if pending then pending = false; ApplySlots(); Layout() end
    Rescan()
    UpdateMenu()
  elseif event == "PLAYER_DEAD" then
    Clear()
  elseif event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" then
    local hadJudge = JUDGE.known
    ResolveSpells()
    ApplySlots()
    if hadJudge ~= JUDGE.known then Layout() end
    UpdateMenu()
  end
end)
