-- SPDX-License-Identifier: MIT, see LICENSE
-- Raid plan, only for editors: put guild members into the eight groups of
-- the raid, invite everyone with one click, and every player who joins is
-- moved into the group of the plan.
--
-- The plan is kept per guild in the save file of this computer, every
-- raid leader plans his own raid. It is not shared with Sync.

local _, ns = ...
ns = ns or _G.RedGuildForever

local GROUPS, SLOTS = 8, 5
local PARTY_SIZE = 5
local ARRANGE_SECONDS = 600 -- after an invite the groups are kept sorted this long
ns.PLAN_GROUPS, ns.PLAN_SLOTS = GROUPS, SLOTS

------------------------------------------------------------------------
-- The plan: groups[g][s] is a full name or nil
------------------------------------------------------------------------
local function store()
    local db = RedGuildForeverDB
    db.plans = db.plans or {}
    local key = (ns.IsTest() and "test:" or "") .. (ns.GuildKey() or "?")
    local plan = db.plans[key]
    if not plan then
        plan = { groups = {} }
        db.plans[key] = plan
    end
    for g = 1, GROUPS do plan.groups[g] = plan.groups[g] or {} end
    return plan
end

function ns.Plan()
    return store()
end

-- Where a player is in the plan: group and slot, or nil
function ns.PlanPlace(name)
    local full = ns.Resolve(name)
    local groups = store().groups
    for g = 1, GROUPS do
        for s = 1, SLOTS do
            if groups[g][s] == full then return g, s end
        end
    end
    return nil
end

-- Every planned player with its group, in the order of the groups
function ns.PlannedPlayers()
    local list = {}
    local groups = store().groups
    for g = 1, GROUPS do
        for s = 1, SLOTS do
            local name = groups[g][s]
            if name then table.insert(list, { name = name, group = g, slot = s }) end
        end
    end
    return list
end

local function changed()
    ns.Fire("RGF_PLAN_CHANGED")
end

-- The first free slot of a group, or nil when it is full
local function freeSlot(g)
    local group = store().groups[g]
    for s = 1, SLOTS do
        if not group[s] then return s end
    end
    return nil
end

-- Put a player into a group. Without a slot the first free one is taken.
-- A player who sits there already swaps places with him, or leaves the
-- plan when the newcomer was not planned before. Returns true when it worked.
function ns.PlanPut(name, g, s)
    if not ns.CanEdit() then return false end
    local full = ns.Resolve(name)
    if not full or not g or g < 1 or g > GROUPS then return false end
    local groups = store().groups
    local fromG, fromS = ns.PlanPlace(full)
    s = s or freeSlot(g)
    if not s then
        ns.Print("group " .. g .. " is full, drag the player onto somebody to swap")
        return false
    end
    if fromG == g and fromS == s then return true end
    local other = groups[g][s]
    if fromG then groups[fromG][fromS] = nil end
    groups[g][s] = full
    if other and fromG then groups[fromG][fromS] = other end
    changed()
    return true
end

-- Take a player out of the plan
function ns.PlanRemove(name)
    local g, s = ns.PlanPlace(name)
    if not g then return false end
    store().groups[g][s] = nil
    changed()
    return true
end

function ns.PlanClear()
    local plan = store()
    for g = 1, GROUPS do plan.groups[g] = {} end
    plan.arrangeUntil = nil
    changed()
end

------------------------------------------------------------------------
-- The raid as it is now
------------------------------------------------------------------------
-- { [full name] = { index, group, online } } of everyone in the raid or party
function ns.CurrentGroup()
    local now = {}
    local count = GetNumGroupMembers and GetNumGroupMembers() or 0
    if IsInRaid and IsInRaid() then
        for i = 1, count do
            local name, _, subgroup, _, _, _, _, online = GetRaidRosterInfo(i)
            if name then now[ns.Resolve(name)] = { index = i, group = subgroup or 1, online = online ~= false } end
        end
    else
        now[ns.PlayerName()] = { index = 0, group = 1, online = true }
        for i = 1, count - 1 do
            local full = ns.UnitFullName("party" .. i)
            if full then now[full] = { index = i, group = 1, online = true } end
        end
    end
    return now
end

-- Copy the raid as it is now into the plan
function ns.PlanFromRaid()
    if not ns.CanEdit() then return 0 end
    local plan = store()
    for g = 1, GROUPS do plan.groups[g] = {} end
    local count = 0
    local current = ns.CurrentGroup()
    local names = {}
    for full in pairs(current) do table.insert(names, full) end
    table.sort(names, function(a, b)
        if current[a].group ~= current[b].group then return current[a].group < current[b].group end
        return current[a].index < current[b].index
    end)
    for _, full in ipairs(names) do
        local g = current[full].group
        local s = freeSlot(g)
        if s then
            plan.groups[g][s] = full
            count = count + 1
        end
    end
    changed()
    return count
end

-- The state of a planned player: "here" (in the right group), "wrong"
-- (in the raid, other group), "invited", "online", "offline" or "guest"
function ns.PlanStatus(name, g, current)
    current = current or ns.CurrentGroup()
    local now = current[name]
    if now then return now.group == g and "here" or "wrong" end
    local plan = store()
    if plan.invited and plan.invited[name] and ns.Now() - plan.invited[name] < 120 then return "invited" end
    local m = ns.members[name]
    if not m then return "guest" end
    return m.online and "online" or "offline"
end

------------------------------------------------------------------------
-- Inviting. A party takes five players, so the first four are invited,
-- the party becomes a raid as soon as somebody joined, then the rest follows.
------------------------------------------------------------------------
local function inviteName(full)
    local m = ns.members[full]
    if m and m.raw then return m.raw end
    return ns.ShortName(full)
end

local function invite(full)
    local plan = store()
    plan.invited = plan.invited or {}
    plan.invited[full] = ns.Now()
    if ns.IsTest() then
        ns.Print(ns.TEST_TAG .. "invite " .. ns.ShortName(full))
        return
    end
    local f = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
    if f then pcall(f, inviteName(full)) end
end

local function convertToRaid()
    if ns.IsTest() then return end
    local f = (C_PartyInfo and C_PartyInfo.ConvertToRaid) or ConvertToRaid
    if f then pcall(f) end
end

local function isLeader()
    if not (IsInGroup and IsInGroup()) then return true end
    return UnitIsGroupLeader and UnitIsGroupLeader("player") or false
end

local function canMove()
    if not (IsInRaid and IsInRaid()) then return false end
    if UnitIsGroupLeader and UnitIsGroupLeader("player") then return true end
    return UnitIsGroupAssistant and UnitIsGroupAssistant("player") or false
end

local pending = {} -- names still to invite once the party is a raid

-- Invite every planned player who is online and not in the group yet.
-- Returns the number of invites sent now and later, and the names that are offline.
function ns.InviteFromPlan()
    if not ns.CanEdit() then
        ns.Print("only the guild leader and editors plan the raid")
        return 0, {}
    end
    if not isLeader() then
        ns.Print("only the raid leader can invite, ask for the lead first")
        return 0, {}
    end
    local current = ns.CurrentGroup()
    local planned = ns.PlannedPlayers()
    local toInvite, offline = {}, {}
    for _, p in ipairs(planned) do
        if not current[p.name] then
            local m = ns.members[p.name]
            if m and not m.online then
                table.insert(offline, p.name)
            else
                table.insert(toInvite, p.name)
            end
        end
    end
    local plan = store()
    plan.arrangeUntil = ns.Now() + ARRANGE_SECONDS
    wipe(pending)
    local inRaid = IsInRaid and IsInRaid()
    local size = GetNumGroupMembers and GetNumGroupMembers() or 0
    local needRaid = #planned > PARTY_SIZE
    if inRaid or not needRaid then
        for _, full in ipairs(toInvite) do invite(full) end
    elseif size > 1 then
        -- a party: make it a raid first, then everyone fits
        convertToRaid()
        for _, full in ipairs(toInvite) do table.insert(pending, full) end
        if ns.IsTest() or (IsInRaid and IsInRaid()) then ns.InvitePending() end
    else
        -- alone: four fit into a party, the rest follows when it is a raid
        for i, full in ipairs(toInvite) do
            if i <= PARTY_SIZE - 1 then invite(full) else table.insert(pending, full) end
        end
    end
    if #offline > 0 then
        local names = {}
        for _, full in ipairs(offline) do table.insert(names, ns.ShortName(full)) end
        ns.Print("not online, not invited: " .. table.concat(names, ", "))
    end
    changed()
    ns.ArrangeGroups()
    return #toInvite, offline
end

-- Invite the players who waited for the raid
function ns.InvitePending()
    if #pending == 0 then return 0 end
    local list = {}
    for _, full in ipairs(pending) do table.insert(list, full) end
    wipe(pending)
    for _, full in ipairs(list) do invite(full) end
    changed()
    return #list
end

function ns.PendingInvites()
    return #pending
end

------------------------------------------------------------------------
-- Sorting the raid into the groups of the plan. One move at a time: the
-- game sends a roster update after every move, then the next one follows.
------------------------------------------------------------------------
-- Returns true when a player was moved, false when everyone is in place or
-- nothing can be done now, and the reason in that case.
function ns.ArrangeStep()
    if not canMove() then return false, "lead" end
    if InCombatLockdown and InCombatLockdown() then return false, "combat" end
    local current = ns.CurrentGroup()
    local target = {}
    for _, p in ipairs(ns.PlannedPlayers()) do target[p.name] = p.group end
    local count = {}
    for _, now in pairs(current) do count[now.group] = (count[now.group] or 0) + 1 end
    for _, p in ipairs(ns.PlannedPlayers()) do
        local now = current[p.name]
        if now and now.group ~= p.group then
            if (count[p.group] or 0) < SLOTS then
                if ns.IsTest() then
                    ns.Print(ns.TEST_TAG .. "move " .. ns.ShortName(p.name) .. " to group " .. p.group)
                    now.group = p.group
                else
                    SetRaidSubgroup(now.index, p.group)
                end
                return true
            end
            -- the group is full: swap with somebody who is not planned for it
            for name, other in pairs(current) do
                if other.group == p.group and target[name] ~= p.group then
                    if not ns.IsTest() then SwapRaidSubgroup(now.index, other.index) end
                    return true
                end
            end
        end
    end
    return false, "done"
end

-- Keep sorting while the plan is being filled, and on the button
function ns.ArrangeGroups(force)
    local plan = store()
    if force then plan.arrangeUntil = ns.Now() + ARRANGE_SECONDS end
    if not plan.arrangeUntil or ns.Now() > plan.arrangeUntil then return false end
    local moved, why = ns.ArrangeStep()
    if force and not moved then
        if why == "lead" and IsInRaid and IsInRaid() then
            ns.Print("only the raid leader or an assistant can move players between groups")
        elseif why == "combat" then
            ns.Print("groups are sorted after the fight")
        end
    end
    return moved
end

local queued = false
ns.On("GROUP_ROSTER_UPDATE", function()
    if queued then return end
    queued = true
    ns.After(0.4, function()
        queued = false
        local plan = store()
        if not plan.arrangeUntil or ns.Now() > plan.arrangeUntil then return end
        -- somebody joined the party: now it can become a raid for the rest
        if #pending > 0 then
            if IsInRaid and IsInRaid() then
                ns.InvitePending()
            elseif (GetNumGroupMembers and GetNumGroupMembers() or 0) > 1 then
                convertToRaid()
            end
        end
        ns.ArrangeGroups()
        changed()
    end)
end)

-- after a fight the groups that waited are sorted
ns.On("PLAYER_REGEN_ENABLED", function() ns.ArrangeGroups() end)

------------------------------------------------------------------------
-- The Raid plan tab. Left the guild, right the eight groups. Drag a name
-- into a group, or click it and then click the slot. Drag it out of the
-- groups, or right click it, to take it out of the plan.
------------------------------------------------------------------------
if not CreateFrame then return end
local UI = ns.UI
local text, button, classColor, tip = UI.text, UI.button, UI.classColor, UI.tip

local CLASS_ICONS = "Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"
local STATUS = {
    here = { "|cff40ff40", "in the raid, in this group" },
    wrong = { "|cffffd100", "in the raid, but in another group. Sort groups moves him" },
    invited = { "|cff66c7ff", "invited, waiting for the answer" },
    online = { "|cffffffff", "online, not invited yet" },
    offline = { "|cff808080", "offline" },
    guest = { "|cffff8040", "not in the guild" },
}
local filter = { text = "", online = true }
local picked -- the name chosen with a click, placed with the next click on a slot
local drag   -- { name = full name } while a name is dragged
local dragFrame

local function setClassIcon(tex, class)
    local coords = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    if coords then
        tex:SetTexture(CLASS_ICONS)
        tex:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
        tex:Show()
    else
        tex:Hide()
    end
end

-- the frame under the mouse, also in newer clients
local function frameUnderMouse()
    if GetMouseFoci then
        local foci = GetMouseFoci()
        return foci and foci[1]
    end
    return GetMouseFocus and GetMouseFocus()
end

-- the slot or the roster under the mouse, walking up from the frame there
local function dropTarget()
    local f = frameUnderMouse()
    for _ = 1, 6 do
        if not f then return nil end
        if rawget(f, "planSlot") or rawget(f, "planRoster") then return f end
        f = f.GetParent and f:GetParent() or nil
    end
    return nil
end

local function startDrag(name)
    if not name then return end
    drag = { name = name }
    if not dragFrame then
        dragFrame = CreateFrame("Frame", nil, UIParent)
        dragFrame:SetSize(160, 20)
        dragFrame:SetFrameStrata("TOOLTIP")
        local bg = dragFrame:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0, 0, 0, 0.75)
        dragFrame.label = text(dragFrame, "GameFontNormal", "CENTER")
        dragFrame.label:SetAllPoints()
        dragFrame:SetScript("OnUpdate", function(self)
            local x, y = GetCursorPosition()
            local scale = UIParent:GetEffectiveScale()
            if type(x) == "number" and type(scale) == "number" then
                self:ClearAllPoints()
                self:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / scale + 12, y / scale - 10)
            end
        end)
    end
    dragFrame.label:SetText(ns.ShortName(name))
    dragFrame:Show()
end

-- Drop the dragged name where the mouse is: on a slot it goes there, on the
-- guild list it leaves the plan, anywhere else nothing happens.
local function stopDrag(target)
    local d = drag
    drag = nil
    if dragFrame then dragFrame:Hide() end
    if not d then return end
    target = target or dropTarget()
    if not target then return end
    if rawget(target, "planSlot") then
        ns.PlanPut(d.name, target.group, target.slot)
    elseif rawget(target, "planRoster") then
        ns.PlanRemove(d.name)
    end
end
ns.PlanDrop = stopDrag -- for the tests

local function buildGroupBox(page, parent, g)
    local box = CreateFrame("Frame", nil, parent)
    box:SetSize(116, 124)
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.3)
    box.title = text(box, "GameFontNormalSmall")
    box.title:SetPoint("TOPLEFT", 4, -3)
    box.slots = {}
    for s = 1, SLOTS do
        local slot = CreateFrame("Button", nil, box)
        slot:SetSize(110, 19)
        slot:SetPoint("TOPLEFT", 3, -4 - s * 20)
        slot.planSlot, slot.group, slot.slot = true, g, s
        local sbg = slot:CreateTexture(nil, "BACKGROUND")
        sbg:SetAllPoints()
        sbg:SetColorTexture(1, 1, 1, 0.06)
        slot.icon = slot:CreateTexture(nil, "ARTWORK")
        slot.icon:SetSize(14, 14)
        slot.icon:SetPoint("LEFT", 2, 0)
        slot.label = text(slot, "GameFontHighlightSmall")
        slot.label:SetPoint("LEFT", 18, 0)
        slot.label:SetWidth(78)
        slot.state = text(slot, "GameFontHighlightSmall", "RIGHT")
        slot.state:SetPoint("RIGHT", -2, 0)
        slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        slot:RegisterForDrag("LeftButton")
        slot:SetScript("OnDragStart", function(self) startDrag(self.name) end)
        slot:SetScript("OnDragStop", function() stopDrag() end)
        slot:SetScript("OnClick", function(self, mouse)
            if mouse == "RightButton" then
                if self.name then ns.PlanRemove(self.name) end
                return
            end
            if picked then
                local name = picked
                picked = nil
                ns.PlanPut(name, self.group, self.slot)
            elseif self.name then
                picked = self.name -- pick it up, the next click on a slot places it
                ns.Fire("RGF_PLAN_CHANGED")
            end
        end)
        slot:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if self.name then
                GameTooltip:SetText(ns.ShortName(self.name), classColor(self.class))
                local st = STATUS[self.status]
                if st then GameTooltip:AddLine(st[1] .. st[2] .. "|r", 1, 1, 1, true) end
                GameTooltip:AddLine("Drag to another slot, right click to take out of the plan", 0.6, 0.6, 0.6, true)
            else
                GameTooltip:SetText("Group " .. self.group)
                GameTooltip:AddLine(picked and ("Click to put " .. ns.ShortName(picked) .. " here")
                    or "Drag a name here from the guild list", 1, 1, 1, true)
            end
            GameTooltip:Show()
        end)
        slot:SetScript("OnLeave", function() GameTooltip:Hide() end)
        box.slots[s] = slot
    end
    return box
end

function ns.BuildPlannerPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()

    -- left: the guild
    local left = CreateFrame("Frame", nil, page)
    left:SetPoint("TOPLEFT")
    left:SetPoint("BOTTOMLEFT")
    left:SetWidth(222)
    left.planRoster = true
    page.left = left
    local searchLabel = text(left, "GameFontNormalSmall")
    searchLabel:SetPoint("TOPLEFT", 10, -10)
    searchLabel:SetText("Search")
    page.search = ns.UIInputBox(left, 110, false)
    page.search:SetMaxLetters(30)
    page.search:SetPoint("LEFT", searchLabel, "RIGHT", 8, 0)
    page.search:SetScript("OnTextChanged", function(self)
        filter.text = (self:GetText() or ""):lower()
        ns.RefreshStandings()
    end)
    page.online = UI.checkbox(left, "Online only", function(checked)
        filter.online = checked and true or false
        ns.RefreshStandings()
    end)
    page.online:SetPoint("TOPLEFT", 6, -30)
    page.online:SetChecked(filter.online)
    page.list = UI.scrollList(left, 18, function(row)
        row.planRoster = true
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(14, 14)
        row.icon:SetPoint("LEFT", 4, 0)
        row.label = text(row, "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", 22, 0)
        row.label:SetWidth(130)
        row.where = text(row, "GameFontDisableSmall", "RIGHT")
        row.where:SetPoint("RIGHT", -4, 0)
        row.where:SetWidth(40)
        row.selected = row:CreateTexture(nil, "BACKGROUND")
        row.selected:SetAllPoints()
        row.selected:SetColorTexture(1, 0.82, 0, 0.18)
        row:RegisterForDrag("LeftButton")
        row:SetScript("OnDragStart", function(self) startDrag(self.name) end)
        row:SetScript("OnDragStop", function() stopDrag() end)
        row:SetScript("OnClick", function(self)
            picked = picked ~= self.name and self.name or nil
            ns.Fire("RGF_PLAN_CHANGED")
        end)
        row:SetScript("OnDoubleClick", function(self)
            -- a double click puts the player into the first group with room
            picked = nil
            for g = 1, GROUPS do
                if not ns.PlanPlace(self.name) and #ns.PlanGroupNames(g) < SLOTS then
                    ns.PlanPut(self.name, g)
                    return
                end
            end
        end)
        row:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(ns.ShortName(self.name), classColor(self.class))
            GameTooltip:AddLine("Drag into a group, or click and then click a slot. Double click puts him into the first free group.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end)
    page.list:SetPoint("TOPLEFT", 4, -58)
    page.list:SetPoint("BOTTOMRIGHT", -26, 4)
    local divider = left:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("TOPRIGHT")
    divider:SetPoint("BOTTOMRIGHT", 0, 4)
    divider:SetWidth(1)
    divider:SetColorTexture(1, 0.82, 0, 0.25)

    -- right: the groups, four in a row
    local right = CreateFrame("Frame", nil, page)
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", 6, 0)
    right:SetPoint("BOTTOMRIGHT")
    page.groups = {}
    for g = 1, GROUPS do
        local box = buildGroupBox(page, right, g)
        local col, rowIndex = (g - 1) % 4, math.floor((g - 1) / 4)
        box:SetPoint("TOPLEFT", 4 + col * 122, -8 - rowIndex * 132)
        page.groups[g] = box
    end

    page.summary = text(right, "GameFontHighlight")
    page.summary:SetPoint("TOPLEFT", 6, -280)
    page.summary:SetWidth(480)
    page.summary:SetWordWrap(true)
    page.hint = text(right, "GameFontDisableSmall")
    page.hint:SetPoint("TOPLEFT", page.summary, "BOTTOMLEFT", 0, -4)
    page.hint:SetWidth(480)
    page.hint:SetWordWrap(true)

    page.invite = button(right, "Invite all", 140, function() ns.InviteFromPlan() end)
    page.invite:SetHeight(28)
    page.invite:SetPoint("BOTTOMLEFT", 6, 8)
    tip(page.invite, "Invite all", {
        "Invites every planned player who is online and not in your group yet.",
        "With more than five the group becomes a raid by itself, and everyone who joins is moved into the group of the plan.",
    })
    page.sort = button(right, "Sort groups", 110, function() ns.ArrangeGroups(true) end)
    page.sort:SetPoint("LEFT", page.invite, "RIGHT", 4, 0)
    tip(page.sort, "Sort groups", "Moves everyone in the raid into the group of the plan. You need to be the raid leader or an assistant.")
    page.fromRaid = button(right, "Take the current raid", 160, function()
        local n = ns.PlanFromRaid()
        ns.Print("the plan is now the current raid, " .. n .. " players")
    end)
    page.fromRaid:SetPoint("LEFT", page.sort, "RIGHT", 4, 0)
    tip(page.fromRaid, "Take the current raid", "Makes the plan the raid as it is now, with every player in the group he is in.")
    page.clear = button(right, "Clear", 70, function() ns.PlanClear() end)
    page.clear:SetPoint("LEFT", page.fromRaid, "RIGHT", 4, 0)
    return page
end

-- The names of a group in the plan, without empty slots
function ns.PlanGroupNames(g)
    local list = {}
    local group = ns.Plan().groups[g]
    for s = 1, SLOTS do if group[s] then table.insert(list, group[s]) end end
    return list
end

function ns.RefreshPlannerPage(page)
    local current = ns.CurrentGroup()
    local plan = ns.Plan()
    -- the guild list: everyone not planned yet
    local list = {}
    for full, m in pairs(ns.members) do
        local planned = ns.PlanPlace(full) ~= nil
        local nameOk = filter.text == "" or ns.ShortName(full):lower():find(filter.text, 1, true)
        if not planned and nameOk and (not filter.online or m.online or full == ns.PlayerName()) then
            table.insert(list, { name = full, class = m.class, online = m.online })
        end
    end
    table.sort(list, function(a, b)
        if (a.class or "") ~= (b.class or "") then return (a.class or "") < (b.class or "") end
        return a.name < b.name
    end)
    page.shown = list
    for i, e in ipairs(list) do
        local row = page.list:Row(i)
        row.name, row.class = e.name, e.class
        setClassIcon(row.icon, e.class)
        local r, g, b = classColor(e.class)
        if not e.online then r, g, b = r * 0.5, g * 0.5, b * 0.5 end
        row.label:SetText(ns.ShortName(e.name))
        row.label:SetTextColor(r, g, b)
        row.where:SetText(current[e.name] and "|cff40ff40raid|r" or "")
        row.selected:SetShown(picked == e.name)
        row:Show()
    end
    page.list:SetCount(#list)

    -- the groups
    local counts = { here = 0, wrong = 0, invited = 0, online = 0, offline = 0, guest = 0 }
    local planned = 0
    for gi = 1, GROUPS do
        local box = page.groups[gi]
        local n = 0
        for s = 1, SLOTS do
            local slot = box.slots[s]
            local name = plan.groups[gi][s]
            slot.name = name
            if name then
                n = n + 1
                planned = planned + 1
                local m = ns.members[name]
                slot.class = m and m.class
                setClassIcon(slot.icon, slot.class)
                slot.label:SetText(ns.ShortName(name))
                slot.label:SetTextColor(classColor(slot.class))
                local status = ns.PlanStatus(name, gi, current)
                slot.status = status
                counts[status] = counts[status] + 1
                local mark = status == "here" and "ok" or (status == "wrong" and ("in " .. current[name].group)
                    or (status == "invited" and "inv" or (status == "offline" and "off" or "")))
                slot.state:SetText(STATUS[status][1] .. mark .. "|r")
            else
                slot.class, slot.status = nil, nil
                slot.icon:Hide()
                slot.label:SetText(picked and "|cff808080click to place|r" or "")
                slot.state:SetText("")
            end
        end
        box.title:SetText("Group " .. gi .. (n > 0 and ("  |cffffffff" .. n .. "/" .. SLOTS .. "|r") or ""))
    end
    page.summary:SetText(string.format("%d planned:  |cff40ff40%d in place|r,  |cffffd100%d in another group|r,  |cff66c7ff%d invited|r,  %d online,  |cff808080%d offline|r",
        planned, counts.here, counts.wrong, counts.invited, counts.online, counts.offline))
    local hint
    if picked then
        hint = "|cffffd100" .. ns.ShortName(picked) .. "|r is picked up, click a slot to place him. Click the name again to put him back."
    elseif planned == 0 then
        hint = "Drag names from the guild list into the groups. Or click Take the current raid to start from the raid you have."
    elseif not isLeader() then
        hint = "|cffff8040Only the raid leader can invite.|r"
    elseif ns.PendingInvites() > 0 then
        hint = ns.PendingInvites() .. " more invites go out as soon as the group is a raid."
    else
        hint = "Invite all invites everyone online, the groups sort themselves as players join."
    end
    page.hint:SetText(hint)
    page.invite:SetEnabled(planned > 0)
    page.sort:SetEnabled(counts.wrong > 0)
    return planned
end

ns.On("RGF_PLAN_CHANGED", function() ns.RefreshStandings() end)
