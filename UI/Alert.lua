local _, NS = ...
-- Aviso en pantalla al conseguir un logro. Varios a la vez salen de uno en uno.
NS.Alert = {}
local Alert = NS.Alert
local Parts, Achievements = NS.Parts, NS.Achievements
local SECONDS, SOUND = 6, 12891
local frame
local queue = {}
local showing

NS.Settings:Define({ key = "alerts.show", type = "toggle", default = true, section = "general", label = "ALERTS", order = 3 })

local function build()
    frame = CreateFrame("Button", nil, UIParent)
    frame:Hide()
    frame:SetSize(340, 84)
    frame:SetPoint("BOTTOM", 0, 190)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local back = frame:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    Parts.Atlas(back, "Legacy-Challenge-Cards")
    frame.Icon = frame:CreateTexture(nil, "ARTWORK")
    frame.Icon:SetSize(46, 46)
    frame.Icon:SetPoint("LEFT", 18, 0)
    local edge = frame:CreateTexture(nil, "OVERLAY")
    edge:SetSize(56, 56)
    edge:SetPoint("CENTER", frame.Icon)
    Parts.Atlas(edge, "Legacy-Tree-Frame-icon-frame")
    frame.Title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.Title:SetPoint("TOPLEFT", 78, -22)
    frame.Name = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.Name:SetPoint("TOPLEFT", 78, -38)
    frame.Name:SetPoint("RIGHT", -70, 0)
    frame.Name:SetHeight(28)
    frame.Name:SetJustifyH("LEFT")
    frame.Name:SetJustifyV("TOP")
    frame.Shield = frame:CreateTexture(nil, "ARTWORK")
    frame.Shield:SetSize(35, 51)
    frame.Shield:SetPoint("RIGHT", -20, 0)
    Parts.Atlas(frame.Shield, "Legacy-Tree-Frame-Points-Icon")
    frame.Points = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalMed3")
    frame.Points:SetPoint("CENTER", frame.Shield, "CENTER", 0, -3)
    frame:SetScript("OnClick", function(self, button)
        local id = self.id
        Alert.Next()
        if button == "LeftButton" and id then NS.AchievementsPage.Open(id) end
    end)
    frame:SetScript("OnEnter", function(self) Parts.Tooltip(self, self.name, { self.text, NS.L.ALERT_CLICK }) end)
    frame:SetScript("OnLeave", Parts.HideTooltip)
    frame.Fade = frame:CreateAnimationGroup()
    local alpha = frame.Fade:CreateAnimation("Alpha")
    alpha:SetFromAlpha(0)
    alpha:SetToAlpha(1)
    alpha:SetDuration(0.3)
    frame.Fade:SetToFinalAlpha(true)
end

local turn = 0
function Alert.Next()
    turn = turn + 1
    local entry = table.remove(queue, 1)
    if not entry then
        showing = false
        if frame then frame:Hide() end
        return
    end
    if not frame then build() end
    showing = true
    frame.id = entry[1]
    frame.name, frame.text = Achievements.Text(entry)
    frame.Icon:SetTexture(entry[5] or 134400)
    frame.Title:SetText(NS.L.ALERT_TITLE)
    frame.Name:SetText(frame.name)
    frame.Points:SetText(entry[3] > 0 and entry[3] or "")
    frame.Shield:SetShown(entry[3] > 0)
    frame:Show()
    frame.Fade:Stop()
    frame.Fade:Play()
    if PlaySound then PlaySound(SOUND) end
    local mine = turn
    C_Timer.After(SECONDS, function() if mine == turn then Alert.Next() end end)
end
Achievements.OnEarned(function(entry)
    if not NS.Settings:Get("alerts.show") then return end
    queue[#queue + 1] = entry
    if not showing then Alert.Next() end
end)
