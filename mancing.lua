--[[
    XYPHER by Dalu MauMandi — Fish an Anime RNG [HAZ v5 - ULTIMATE AFK + WEBHOOK PER EVENT]
    Support: Semua Executor | Fitur: AutoFarm, Deep Scan, Webhook, AFK Mode One-Click
    Cara pakai: Copy-paste seluruh kode ini ke executor, jalankan.
    Gunakan tombol "AFK MODE (ONE-CLICK)" di tab Main untuk aktifkan semua fitur sekaligus.
]]

-- ====================================================================
-- 1. UNIVERSAL EXECUTOR COMPATIBILITY
-- ====================================================================
local function getExecutorAPI()
    local api = {}
    -- Request function
    if syn and syn.request then
        api.request = syn.request
    elseif http and http.request then
        api.request = http.request
    elseif request then
        api.request = request
    elseif fluxus and fluxus.request then
        api.request = fluxus.request
    elseif is_sirhurt and is_sirhurt() and sirhurt and sirhurt.request then
        api.request = sirhurt.request
    else
        api.request = function(...) pcall(function() game:HttpGet(...) end) end
    end

    -- Set identity
    api.setidentity = function(level)
        local success = pcall(function()
            if setthreadidentity then setthreadidentity(level)
            elseif setidentity then setidentity(level)
            elseif syn and syn.set_thread_identity then syn.set_thread_identity(level)
            elseif fluxus and fluxus.setidentity then fluxus.setidentity(level)
            elseif getexecutorname and getexecutorname() == "Script-Ware" then
                _G.setidentity(level)
            elseif sethiddenproperty then
                sethiddenproperty(game, "Identity", level)
            end
        end)
        if not success then
            getgenv().identity = level
            getgenv().threadidentity = level
        end
    end

    -- Fire proximity prompt
    api.fireprompt = function(prompt)
        local ok = pcall(function()
            if fireproximityprompt then fireproximityprompt(prompt)
            elseif prompt and prompt:IsA("ProximityPrompt") then
                prompt:Prompt()
            end
        end)
        return ok
    end

    api.getgenv = getgenv or function() return _G end
    api.HttpService = game:GetService("HttpService")
    return api
end

local Exec = getExecutorAPI()
local GEN = Exec.getgenv()
GEN.__xypher_farn = (GEN.__xypher_farn or 0) + 1
local myRun = GEN.__xypher_farn
Exec.setidentity(8)

-- ====================================================================
-- 2. SERVICES & VARIABLES
-- ====================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local repo = "https://raw.githubusercontent.com/joustingmatch/ObsidianUltra/main/"
local ST = STATE or {
    alive = function() return true end,
    onCleanup = function() end,
    connect = function(sig, fn) return sig:Connect(fn) end,
}

local function loadLib(url)
    local ok, result = pcall(function()
        return loadstring(game:HttpGet(url))()
    end)
    if ok then return result else return nil end
end

local Constants = pcall(require, ReplicatedStorage:WaitForChild("Constants")) and require(ReplicatedStorage:WaitForChild("Constants")) or {}
local SpinModule = pcall(require, ReplicatedStorage:WaitForChild("SpinModule")) and require(ReplicatedStorage:WaitForChild("SpinModule")) or {}

local Library = loadLib(repo .. "Library.lua") or loadLib("https://raw.githubusercontent.com/7GrandDadPGN/VapeV4ForRoblox/main/Library.lua")
local ThemeManager = loadLib(repo .. "addons/ThemeManager.lua")
local SaveManager = loadLib(repo .. "addons/SaveManager.lua")

if not Library then
    Library = {
        CreateWindow = function() return {} end,
        Notify = function() end,
        Options = {},
        Toggles = {},
        Labels = {},
        KeybindFrame = { Visible = false },
        ShowCustomCursor = true,
        Unloaded = false,
        OnUnload = function() end,
        ToggleKeybind = nil,
        Scheme = {},
    }
end

local Options = Library.Options or {}
local Toggles = Library.Toggles or {}

-- ====================================================================
-- 3. REMOTE HELPERS
-- ====================================================================
local Remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage
local function R(name) return Remotes:FindFirstChild(name) end
local function Fire(name, ...)
    local r = R(name)
    if r and r:IsA("RemoteEvent") then
        local args = {...}
        local ok = pcall(function() r:FireServer(unpack(args)) end)
        return ok
    end
    return false
end
local function Invoke(name, ...)
    local r = R(name)
    if not r or not r:IsA("RemoteFunction") then return nil end
    local args = {...}
    local ok, a, b, c = pcall(function() return r:InvokeServer(unpack(args)) end)
    if ok then return a, b, c else return nil end
end

-- ====================================================================
-- 4. GETTERS
-- ====================================================================
local function cash()
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    if ls then
        local c = ls:FindFirstChild("Cash") or ls:FindFirstChild("CashNumber")
        if c then return c.Value end
    end
    return tonumber(LocalPlayer:GetAttribute("CashNumber")) or 0
end
local function rebirths()
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    if ls then
        local r = ls:FindFirstChild("Rebirths")
        if r then return r.Value end
    end
    return tonumber(LocalPlayer:GetAttribute("Rebirths")) or 0
end
local function character()
    local c = LocalPlayer.Character
    if c and c.Parent then return c end
    return nil
end
local function rootPart()
    local c = character()
    return c and c:FindFirstChild("HumanoidRootPart") or nil
end

local function Notify(title, desc, t)
    pcall(function()
        if Library and Library.Notify then
            Library:Notify({ Title = title, Description = desc, Time = t or 3 })
        else
            print(string.format("[%s] %s", title, desc))
        end
    end)
end

-- ====================================================================
-- 5. UI HELPERS
-- ====================================================================
local function addDivider(groupbox)
    if groupbox and groupbox.AddDivider then groupbox:AddDivider() end
end
local function addToggle(groupbox, key, text, default)
    if groupbox and groupbox.AddToggle then groupbox:AddToggle(key, { Text = text, Default = default }) end
end
local function addSlider(groupbox, key, text, min, max, default, suffix)
    if groupbox and groupbox.AddSlider then groupbox:AddSlider(key, { Text = text, Default = default, Min = min, Max = max, Rounding = 1, Suffix = suffix or "" }) end
end
local function addDropdown(groupbox, key, text, values, default)
    if groupbox and groupbox.AddDropdown then groupbox:AddDropdown(key, { Text = text, Values = values, Default = default }) end
end
local function addLabel(groupbox, text, isInfo, name)
    if groupbox and groupbox.AddLabel then groupbox:AddLabel(text, isInfo or false, name) end
end
local function addButton(groupbox, text, callback)
    if groupbox and groupbox.AddButton then groupbox:AddButton(text, callback) end
end

-- ====================================================================
-- 6. BUILD UI WINDOW
-- ====================================================================
local Window
if Library and Library.CreateWindow then
    Window = Library:CreateWindow({
        Title = "XYPHER by Dalu MauMandi",
        NotifySide = "Right",
        ShowCustomCursor = true,
        Minimizable = true,
        MinimizeKeybind = Enum.KeyCode.RightBracket,
        MinimizedWidth = 300,
        SearchbarSize = UDim2.fromScale(0.35, 1),
        DisableSearch = true,
        Footer = {
            "XYPHER by Dalu MauMandi | Fish an Anime RNG",
            { Text = "discord.gg/Vdt9a39uT", Copyable = true },
        },
    })
else
    Window = {}
end

local Tabs = {}
if Window and Window.AddTab then
    Tabs = {
        Main = Window:AddTab({ Name = "Main", Icon = "user" }),
        Farming = Window:AddTab({ Name = "Farming", Icon = "fish" }),
        Inventory = Window:AddTab({ Name = "Inventory", Icon = "backpack" }),
        Rebirth = Window:AddTab({ Name = "Rebirth", Icon = "refresh-cw" }),
        Settings = Window:AddTab({ Name = "UI Settings", Icon = "settings" }),
    }
else
    Tabs = {
        Main = { AddLeftGroupbox = function() return { AddLabel = function() end, AddToggle = function() end, AddButton = function() end } end },
        Farming = { AddSubTab = function() return { AddLeftGroupbox = function() return { AddToggle = function() end } end } end },
        Inventory = { AddSubTab = function() return { AddLeftGroupbox = function() return { AddToggle = function() end } end } end },
        Rebirth = { AddLeftGroupbox = function() return { AddToggle = function() end } end },
        Settings = { AddLeftGroupbox = function() return { AddToggle = function() end } end },
    }
end

-- ====================================================================
-- 7. TAB: MAIN (Dashboard + AFK Mode)
-- ====================================================================
local MainBox = Tabs.Main and Tabs.Main.AddLeftGroupbox and Tabs.Main:AddLeftGroupbox("Dashboard", "sparkles") or nil
if MainBox then
    addLabel(MainBox, "XYPHER by Dalu MauMandi | Fish an Anime RNG")
    addLabel(MainBox, "Session started at " .. os.date("%H:%M:%S"), false)
    addLabel(MainBox, "Cash: $" .. tostring(math.floor(cash())) .. " | Rebirths: " .. tostring(rebirths()), false, "MainStatsLabel")
    addButton(MainBox, "Refresh Stats", function()
        local lbl = Library.Labels and Library.Labels["MainStatsLabel"]
        if lbl then lbl:SetText("Cash: $" .. tostring(math.floor(cash())) .. " | Rebirths: " .. tostring(rebirths())) end
    end)
    addDivider(MainBox)
    addButton(MainBox, "🚀 AFK MODE (ONE-CLICK)", function()
        local toggles = {
            "AutoFish", "AutoRod", "AutoSell", "AutoUpgrades",
            "AutoRebirth", "AutoSpin", "AutoPickup", "AutoCollectCash", "AntiAFK"
        }
        for _, key in ipairs(toggles) do
            if Toggles[key] then
                Toggles[key]:SetValue(true)
            end
        end
        Notify("AFK Mode", "All auto features activated! Ready to farm.", 3)
    end)
    addButton(MainBox, "⏹️ STOP ALL", function()
        local toggles = {
            "AutoFish", "AutoRod", "AutoSell", "AutoUpgrades",
            "AutoRebirth", "AutoSpin", "AutoPickup", "AutoCollectCash", "AntiAFK"
        }
        for _, key in ipairs(toggles) do
            if Toggles[key] then
                Toggles[key]:SetValue(false)
            end
        end
        Notify("AFK Mode", "All features stopped.", 2)
    end)
end

-- ====================================================================
-- 8. TAB: FARMING (Fishing, Collecting, Sell Filter)
-- ====================================================================
local FishingSub = Tabs.Farming and Tabs.Farming.AddSubTab and Tabs.Farming:AddSubTab("Fishing", "fish") or nil
local CollectSub = Tabs.Farming and Tabs.Farming.AddSubTab and Tabs.Farming:AddSubTab("Collecting", "coins") or nil
local SellSub = Tabs.Farming and Tabs.Farming.AddSubTab and Tabs.Farming:AddSubTab("Sell Filter", "trash-2") or nil

if FishingSub then
    local FishBox = FishingSub:AddLeftGroupbox("Auto Fish", "fish") or {}
    addToggle(FishBox, "AutoFish", "Auto Fish", false)
    addSlider(FishBox, "AutoFishInterval", "Interval (s)", 0.05, 10, 0.15, "s")
    addButton(FishBox, "Stop After Current Catch", function()
        if type(_G.__FishRequestStopAfterCatch) == "function" then pcall(_G.__FishRequestStopAfterCatch) end
        FS.fishing = false; FS.hooked = false
    end)
    addDivider(FishBox)
    -- DEEP SCAN UI
    addLabel(FishBox, "🔬 DEEP SCAN RESULT:", false, "DeepScanTitle")
    addLabel(FishBox, "Waiting for fish...", false, "DeepScanLabel")
    addDivider(FishBox)
    addToggle(FishBox, "AutoCancelLowRarity", "🚫 Auto Cancel Low Rarity", false)
    addDropdown(FishBox, "CancelRarityThreshold", "Cancel below this rarity",
        { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }, 3)
    addDivider(FishBox)

    local RodBox = FishingSub:AddRightGroupbox("Auto Buy Rods", "fishing-rod") or {}
    addToggle(RodBox, "AutoRod", "Auto Buy Fishing Rods", false)
    addSlider(RodBox, "AutoRodInterval", "Interval (s)", 0.1, 10, 1, "s")
    addDropdown(RodBox, "RodTier", "Max Rod Tier", {
        "Auto (Best Affordable)", "Steel Rod", "Iron Rod", "Ice Rod", "Amethyst Rod",
        "Gold Rod", "Ruby Rod", "Astral Rod", "Void Rod", "Rod of the Heavens"
    }, 1)
end

if CollectSub then
    local PickBox = CollectSub:AddLeftGroupbox("Auto Pick Up Food", "apple") or {}
    addToggle(PickBox, "AutoPickup", "Auto Pick Up Food", false)
    addSlider(PickBox, "AutoPickupInterval", "Interval (s)", 0.1, 10, 1, "s")

    local CashBox = CollectSub:AddRightGroupbox("Auto Collect Cash", "coins") or {}
    addToggle(CashBox, "AutoCollectCash", "Auto Collect Cash", false)
    addSlider(CashBox, "AutoCollectCashInterval", "Interval (s)", 0.1, 10, 1, "s")

    local SpinBox = CollectSub:AddRightGroupbox("Auto Spin Wheel", "refresh-cw") or {}
    addToggle(SpinBox, "AutoSpin", "Auto Spin Wheel", false)
    addSlider(SpinBox, "AutoSpinInterval", "Interval (s)", 0.1, 10, 2, "s")
end

if SellSub then
    local SellBox = SellSub:AddLeftGroupbox("Auto Sell Filter", "trash-2") or {}
    addToggle(SellBox, "AutoSell", "Auto Sell Below Rarity", false)
    addDropdown(SellBox, "SellRarityThreshold", "Sell below this rarity",
        { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }, 4)
end

-- ====================================================================
-- 9. TAB: INVENTORY
-- ====================================================================
local AnimeSub = Tabs.Inventory and Tabs.Inventory.AddSubTab and Tabs.Inventory:AddSubTab("Anime", "users") or nil
local UpgradeSub = Tabs.Inventory and Tabs.Inventory.AddSubTab and Tabs.Inventory:AddSubTab("Upgrades", "trending-up") or nil
local ResearchSub = Tabs.Inventory and Tabs.Inventory.AddSubTab and Tabs.Inventory:AddSubTab("Research", "flask-conical") or nil

if AnimeSub then
    local PlaceBox = AnimeSub:AddLeftGroupbox("Auto Place Best Anime", "star") or {}
    addToggle(PlaceBox, "AutoPlaceBest", "Auto Place Best Anime", false)
    addSlider(PlaceBox, "AutoPlaceBestInterval", "Interval (s)", 0.1, 10, 2, "s")
    addToggle(PlaceBox, "AutoPlaceDrop", "Also Drop Held Character", false)

    local LevelBox = AnimeSub:AddRightGroupbox("Auto Level Up Anime", "arrow-up-circle") or {}
    addToggle(LevelBox, "AutoLevelUp", "Auto Level Up Anime", false)
    addSlider(LevelBox, "AutoLevelUpInterval", "Interval (s)", 0.1, 10, 1, "s")
    addDropdown(LevelBox, "LevelUpMode", "Level Up Mode", { "Level Up", "Max Level Up", "Level Up x10" }, 1)
end

if UpgradeSub then
    local UpgBox = UpgradeSub:AddLeftGroupbox("Auto Upgrades", "trending-up") or {}
    addToggle(UpgBox, "AutoUpgrades", "Auto Buy All Toggled Upgrades", false)
    addSlider(UpgBox, "AutoUpgradesInterval", "Interval (s)", 0.1, 10, 1, "s")
    local upgradeList = {
        "Cash Upgrade", "Luck Upgrade", "Mutation Upgrade", "Better Mutations",
        "Cheaper Level Up", "Offline Earnings", "Potion Time Upgrade",
        "Faster Catch Upgrade", "Secret Chances", "Rainbow Chances",
        "Ancient Chances", "GOD Chances", "Omniscient Chances"
    }
    local keys = {"T1O1","T1O2","T2O1","T2O2","T2O3","T3O1","T3O2","T3O3","T4O1","T4O2","T4O3","T5O1","T5O2"}
    for i, lbl in ipairs(upgradeList) do
        addToggle(UpgBox, "Upg_" .. keys[i], lbl, false)
    end
end

if ResearchSub then
    local ResearchBox = ResearchSub:AddLeftGroupbox("Auto Research", "flask-conical") or {}
    addToggle(ResearchBox, "AutoResearch", "Auto Research Upgrades", false)
    addSlider(ResearchBox, "AutoResearchInterval", "Interval (s)", 0.1, 10, 1, "s")
end

-- ====================================================================
-- 10. TAB: REBIRTH
-- ====================================================================
local RebirthBox = Tabs.Rebirth and Tabs.Rebirth.AddLeftGroupbox and Tabs.Rebirth:AddLeftGroupbox("Auto Rebirth", "refresh-cw") or nil
if RebirthBox then
    addToggle(RebirthBox, "AutoRebirth", "Auto Rebirth", false)
    addSlider(RebirthBox, "AutoRebirthInterval", "Interval (s)", 0.1, 10, 1, "s")
end

-- ====================================================================
-- 11. TAB: SETTINGS (Menu, Webhook, Anti-AFK)
-- ====================================================================
local MenuGroup = Tabs.Settings and Tabs.Settings.AddLeftGroupbox and Tabs.Settings:AddLeftGroupbox("Menu", "wrench") or nil
if MenuGroup then
    addToggle(MenuGroup, "KeybindMenuOpen", "Open Keybind Menu", false)
    addToggle(MenuGroup, "ShowCustomCursor", "Custom Cursor", true)
    addButton(MenuGroup, "Test Notification", function() Notify("HAZ", "Loaded!", 3) end)
    if MenuGroup.AddKeyPicker then
        MenuGroup:AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
    end
    Library.ToggleKeybind = Options.MenuKeybind
end

local WebhookGroup = Tabs.Settings and Tabs.Settings.AddRightGroupbox and Tabs.Settings:AddRightGroupbox("Discord Webhook", "bell") or nil
if WebhookGroup then
    addToggle(WebhookGroup, "WebhookEnabled", "Enable Webhook", false)
    if WebhookGroup.AddInput then
        WebhookGroup:AddInput("WebhookURL", { Text = "Webhook URL", Default = "", Placeholder = "https://discord.com/api/webhooks/..." })
    end
    addDropdown(WebhookGroup, "WebhookRarity", "Minimum Rarity to Log", { "Epic", "Legendary", "Mythic", "Exclusive" }, 2)
    addDivider(WebhookGroup)
    addLabel(WebhookGroup, "Event Notifications:", false)
    addToggle(WebhookGroup, "WebhookNotifyCatch", "🔔 Rare Catch", true)
    addToggle(WebhookGroup, "WebhookNotifySell", "💰 Auto-Sell", true)
    addToggle(WebhookGroup, "WebhookNotifyRebirth", "🔄 Rebirth", true)
    addToggle(WebhookGroup, "WebhookNotifyLevelUp", "⬆️ Level Up", true)
    addToggle(WebhookGroup, "WebhookNotifyRod", "🎣 New Rod", true)
    addToggle(WebhookGroup, "WebhookNotifySpin", "🎡 Spin Reward", true)
end

local AFKBox = Tabs.Settings and Tabs.Settings.AddLeftGroupbox and Tabs.Settings:AddLeftGroupbox("Anti-AFK", "activity") or nil
if AFKBox then
    addToggle(AFKBox, "AntiAFK", "Anti-AFK", true)
    addSlider(AFKBox, "AntiAFKInterval", "Nudge every (s)", 10, 300, 60, "s")
end

-- ====================================================================
-- 12. SAVE & THEME
-- ====================================================================
pcall(function()
    if ThemeManager and ThemeManager.SetLibrary then ThemeManager:SetLibrary(Library) end
    if SaveManager and SaveManager.SetLibrary then SaveManager:SetLibrary(Library) end
    if SaveManager and SaveManager.IgnoreThemeSettings then SaveManager:IgnoreThemeSettings() end
    if SaveManager and SaveManager.SetIgnoreIndexes then SaveManager:SetIgnoreIndexes({ "MenuKeybind", "KeybindMenuOpen", "ShowCustomCursor", "WebhookURL" }) end
    if ThemeManager and ThemeManager.SetFolder then ThemeManager:SetFolder("XYPHER") end
    if SaveManager and SaveManager.SetFolder then SaveManager:SetFolder("XYPHER/FishAnimeRNG") end
    if SaveManager and SaveManager.SetSubFolder then SaveManager:SetSubFolder(tostring(game.PlaceId)) end
    if SaveManager and SaveManager.BuildConfigSection and Tabs.Settings then SaveManager:BuildConfigSection(Tabs.Settings) end
    if ThemeManager and ThemeManager.ApplyToTab and Tabs.Settings then ThemeManager:ApplyToTab(Tabs.Settings) end
    if SaveManager and SaveManager.LoadAutoloadConfig then SaveManager:LoadAutoloadConfig() end
end)

-- ====================================================================
-- 13. WEBHOOK SENDER (Per Event)
-- ====================================================================
local function sendWebhook(eventType, title, desc, color)
    if not Toggles.WebhookEnabled or not Toggles.WebhookEnabled.Value then return end
    local url = Options.WebhookURL and Options.WebhookURL.Value
    if not url or url == "" then return end
    local notifyKey = "WebhookNotify" .. eventType
    if Toggles[notifyKey] and not Toggles[notifyKey].Value then return end
    task.spawn(function()
        local data = {
            embeds = {{
                title = "📢 " .. title,
                description = desc,
                color = color or 3066993,
                footer = { text = "XYPHER by Dalu MauMandi | " .. os.date("%H:%M:%S") }
            }}
        }
        local json = pcall(HttpService.JSONEncode, HttpService, data) and HttpService:JSONEncode(data) or '{"embeds":[]}'
        local req = Exec.request
        if req then
            pcall(function()
                req({
                    Url = url,
                    Method = "POST",
                    Headers = {["Content-Type"] = "application/json"},
                    Body = json
                })
            end)
        end
    end)
end

-- ====================================================================
-- 14. CORE STATE + DEEP SCAN LISTENER
-- ====================================================================
local FS = { fishing = false, hooked = false, deniedAt = 0, currentFish = "Unknown" }

local fsRemote = R("FishingState")
if fsRemote then
    ST.connect(fsRemote.OnClientEvent, function(p)
        if type(p) ~= "table" then return end
        local k = tostring(p.kind or "")
        if k == "Started" then
            FS.fishing, FS.hooked = true, false
            FS.currentFish = "Hooking..."
            pcall(function() local lbl = Library.Labels["DeepScanLabel"] if lbl then lbl:SetText("🎣 Casting... Waiting for bite") end end)
        elseif k == "Hooked" then
            FS.hooked = true
            local fishName = p.fishName or p.name or "Unknown"
            local fishId = p.fishId or p.id or "Unknown"
            FS.currentFish = fishName
            local rarity = "Unknown"; local value = 0; local isShiny = false; local isMutation = false
            local fishData = Constants.Fish and Constants.Fish[fishName] or Constants.Fishes and Constants.Fishes[fishName]
            if not fishData and fishId ~= "Unknown" then
                fishData = Constants.Fish and Constants.Fish[fishId] or Constants.Fishes and Constants.Fishes[fishId]
            end
            if fishData then
                rarity = fishData.Rarity or fishData.rarity or "Common"
                value = fishData.Value or fishData.CashValue or fishData.cost or 0
                isShiny = fishData.Shiny == true or fishData.shiny == true
                isMutation = fishData.Mutation == true or fishData.mutation == true
            else
                rarity = p.rarity or p.Rarity or "Common"
                value = p.value or p.Value or 0
                isShiny = p.shiny == true or p.Shiny == true
                isMutation = p.mutation == true or p.Mutation == true
            end
            local shinyIcon = isShiny and " ✨" or ""; local mutIcon = isMutation and " 🧬" or ""
            local rarityColors = { Common="⬜", Uncommon="🟩", Rare="🟦", Epic="🟪", Legendary="🟧", Mythic="❤️", Exclusive="💎" }
            local icon = rarityColors[rarity] or "❓"
            local scanText = string.format("%s %s%s%s | Rarity: %s | Value: $%s", icon, fishName, shinyIcon, mutIcon, rarity, tostring(math.floor(value)))
            pcall(function() local lbl = Library.Labels["DeepScanLabel"] if lbl then lbl:SetText(scanText) end end)

            -- Auto Cancel Low Rarity
            if Toggles.AutoCancelLowRarity and Toggles.AutoCancelLowRarity.Value then
                local threshold = Options.CancelRarityThreshold and Options.CancelRarityThreshold.Value or "Rare"
                local rank = { Common=1, Uncommon=2, Rare=3, Epic=4, Legendary=5, Mythic=6, Exclusive=7 }
                local threshRank = rank[threshold] or 3; local fishRank = rank[rarity] or 1
                if fishRank < threshRank then
                    Fire("CancelCast"); FS.hooked = false; FS.fishing = false
                    pcall(function() local lbl = Library.Labels["DeepScanLabel"] if lbl then lbl:SetText("⛔ Cancelled (Below " .. threshold .. ")") end end)
                    Notify("Deep Scan", "Cancelled " .. fishName .. " (" .. rarity .. ")", 2)
                    return
                end
            end
            -- Instant Reel
            Fire("FishingClick")
        elseif k == "Completed" then
            FS.fishing, FS.hooked = false, false
            pcall(function() local lbl = Library.Labels["DeepScanLabel"] if lbl then lbl:SetText("✅ Caught! Waiting for next...") end end)
            task.spawn(function()
                local rarity = p.rarity or p.Rarity or "Common"
                local fishName = p.fishName or p.name or "Unknown"
                local value = p.value or p.Value or 0
                local threshold = Options.SellRarityThreshold and Options.SellRarityThreshold.Value or "Legendary"
                local rank = { Common=1, Uncommon=2, Rare=3, Epic=4, Legendary=5, Mythic=6, Exclusive=7 }
                local threshRank = rank[threshold] or 4; local fishRank = rank[rarity] or 1
                if Toggles.AutoSell and Toggles.AutoSell.Value and fishRank < threshRank then
                    Fire("SellFish")
                    Notify("Auto-Sell", "Sold " .. rarity .. " fish!", 2)
                    sendWebhook("Sell", "Auto-Sell", "Sold " .. rarity .. " fish for $" .. tostring(math.floor(value)), 0x00FF00)
                end
                if Toggles.WebhookEnabled and Toggles.WebhookEnabled.Value then
                    local webMin = Options.WebhookRarity and Options.WebhookRarity.Value or "Legendary"
                    local minRank = rank[webMin] or 5
                    if fishRank >= minRank then
                        sendWebhook("Catch", "Rare Catch!", "Fish: " .. fishName .. "\nRarity: " .. rarity, 0x5865F2)
                    end
                end
            end)
        elseif k == "Stopped" or k == "Denied" then
            FS.fishing, FS.hooked = false, false
            if k == "Denied" then FS.deniedAt = os.clock() end
            pcall(function() local lbl = Library.Labels["DeepScanLabel"] if lbl then lbl:SetText("Idle / Denied") end end)
        end
    end)
end

-- ====================================================================
-- 15. FISHING & OTHER FUNCTIONS
-- ====================================================================
local function castPos()
    local scripted = workspace:FindFirstChild("Scripted")
    if scripted then
        local cast = scripted:FindFirstChild("CASTAFK")
        if cast and cast:IsA("BasePart") then return cast.Position end
        local afk = scripted:FindFirstChild("AFK")
        if afk then
            for _, c in afk:GetChildren() do
                if c:IsA("BasePart") and (c.Name:find("CASTAFK") or c.Name:find("^AFK")) then
                    return c.Position
                end
            end
        end
    end
    local me = rootPart()
    if not me then return nil end
    local best, bd
    for _, d in workspace:GetDescendants() do
        if d:IsA("BasePart") and d.Name:match("^PONDAREA%d+$") then
            local dist = (d.Position - me.Position).Magnitude
            if not bd or dist < bd then bd, best = dist, d end
        end
    end
    return best and best.Position or nil
end

local function resolvePond()
    local me = rootPart()
    local pond, bd
    if me then
        for _, d in workspace:GetDescendants() do
            if d:IsA("BasePart") and d.Name:match("^PONDAREA%d+$") then
                local dist = (d.Position - me.Position).Magnitude
                if not bd or dist < bd then bd, pond = dist, d end
            end
        end
    end
    if not pond then return nil, castPos() end
    return pond, pond.Position + Vector3.new(0, 3, 0)
end

local function doAutoFish()
    if FS.hooked then
        Fire("FishingClick")
        return
    end
    if FS.fishing then return end
    if os.clock() - FS.deniedAt < 0.5 then return end
    local root = rootPart()
    if not root then return end
    local pond, pos = resolvePond()
    if not pos then return end
    if (root.Position - pos).Magnitude > 35 then
        Fire("TeleportRequest", "AreaPond:PONDAREA1")
        task.wait(0.8)
    end
    Fire("FishingRequestStart", pond, pos, false)
end

local function doAutoRod()
    local me = cash(); local rebs = rebirths()
    local rodTierMap = {
        ["Auto (Best Affordable)"] = "Offer9",
        ["Steel Rod"] = "Offer1",
        ["Iron Rod"] = "Offer2",
        ["Ice Rod"] = "Offer3",
        ["Amethyst Rod"] = "Offer4",
        ["Gold Rod"] = "Offer5",
        ["Ruby Rod"] = "Offer6",
        ["Astral Rod"] = "Offer7",
        ["Void Rod"] = "Offer8",
        ["Rod of the Heavens"] = "Offer9",
    }
    local startKey = rodTierMap[Options.RodTier and Options.RodTier.Value] or "Offer9"
    local rodOrder = { "Offer9", "Offer8", "Offer7", "Offer6", "Offer5", "Offer4", "Offer3", "Offer2", "Offer1" }
    local keys = {}; local found = false
    for _, k in ipairs(rodOrder) do
        if k == startKey then found = true end
        if found then keys[#keys + 1] = k end
    end
    if not found then keys = rodOrder end
    local state = Invoke("FishingStoreGetState")
    local owned = {}
    if type(state) == "table" then
        for k, v in pairs(state) do
            if k == "rods" and type(v) == "table" then for rk, rv in pairs(v) do owned[tostring(rk)] = rv end end
            if k == "owned" and type(v) == "table" then for rk, rv in pairs(v) do owned[tostring(rk)] = rv end end
        end
    end
    for _, k in ipairs(keys) do
        local o = Constants.FishingStore and Constants.FishingStore.Offers and Constants.FishingStore.Offers[k]
        if o and not owned[k] and not owned[o.RodName] then
            local cost = o.CashCost or 0
            if me >= cost and rebs >= (o.RebirthRequired or 0) then
                Invoke("FishingStorePurchase", k, "Cash")
                sendWebhook("Rod", "New Rod Purchased!", "Rod: " .. o.RodName, 0xFF69B4)
                return
            end
        end
    end
end

local function doAutoLevelUp()
    local plotName = LocalPlayer:GetAttribute("PlotName")
    local plots = workspace:FindFirstChild("PlayerPlots")
    if not plotName or not plots then return end
    local plot = plots:FindFirstChild(plotName)
    if not plot then return end
    local root = rootPart()
    if not root then return end
    local mode = Options.LevelUpMode and Options.LevelUpMode.Value or "Level Up"
    local targetNames = (mode == "Max Level Up") and { "MaxLevelUpPrompt" } or
                        (mode == "Level Up x10") and { "LevelUp10Prompt" } or
                        { "LevelUpPrompt", "MaxLevelUpPrompt" }
    for _, pr in plot:GetDescendants() do
        if GEN.__xypher_farn ~= myRun then return end
        if pr:IsA("ProximityPrompt") and pr:GetAttribute("ServerEnabled") == true then
            for _, n in ipairs(targetNames) do
                if pr.Name == n then
                    local part = pr:FindFirstAncestorWhichIsA("BasePart")
                    if part then
                        root.CFrame = CFrame.new(part.Position + Vector3.new(0, 3, 2))
                        task.wait(0.15)
                        local ok = pcall(function() pr:Prompt() end)
                        if not ok then Exec.fireprompt(pr) end
                        task.wait(0.5)
                        sendWebhook("LevelUp", "Anime Level Up!", "Character level increased!", 0x00BFFF)
                        return
                    end
                end
            end
        end
    end
end

local function doAutoSpin()
    local ps = LocalPlayer:FindFirstChild("PlayerStats")
    local spins = ps and ps:FindFirstChild("Spin") and ps.Spin.Value or 0
    if spins > 0 then
        Fire("Spin", "Spin")
        sendWebhook("Spin", "Spin Reward", "Used a daily spin!", 0x9B59B6)
    end
end

local function doAutoResearch()
    local worlds = workspace:FindFirstChild("WorldsFolder")
    local research = worlds and worlds:FindFirstChild("Research")
    if not research then return end
    local nodesFolder = research:FindFirstChild("Nodes")
    if not nodesFolder then return end
    local data = Invoke("ResearchGetData")
    if type(data) ~= "table" then return end
    local me = cash(); local bestNode
    for _, part in ipairs(nodesFolder:GetChildren()) do
        if part:IsA("BasePart") then
            local cost = tonumber(part:GetAttribute("CostCash")) or 0
            if cost > 0 and cost <= me then
                if not bestNode or cost < bestNode.cost then
                    bestNode = { part = part, cost = cost }
                end
            end
        end
    end
    if bestNode then
        Invoke("ResearchStart", bestNode.part.Name, "Cash")
    end
end

local function doAutoRebirth()
    local state = Invoke("RebirthGetState")
    if type(state) ~= "table" then return end
    local costText = state.nextCostText
    if type(costText) == "string" then
        local clean = costText:gsub("[$%,%s]", "")
        local mult = 1
        if clean:find("[Kk]") then mult = 1e3 clean = clean:gsub("[Kk]", "")
        elseif clean:find("[Mm]") then mult = 1e6 clean = clean:gsub("[Mm]", "")
        elseif clean:find("[Bb]") then mult = 1e9 clean = clean:gsub("[Bb]", "")
        elseif clean:find("[Tt]") then mult = 1e12 clean = clean:gsub("[Tt]", "") end
        local cost = tonumber(clean)
        if cost and cash() >= cost * mult then
            Invoke("RebirthPurchase", "Cash")
            sendWebhook("Rebirth", "Rebirth Achieved!", "Rebirth #" .. tostring(rebirths()), 0xFFAA00)
        end
    end
end

local function doAutoUpgrades()
    if not Toggles.AutoUpgrades or not Toggles.AutoUpgrades.Value then return end
    local upgradeDefs = {
        "T1O1", "T1O2", "T2O1", "T2O2", "T2O3", "T3O1", "T3O2", "T3O3", "T4O1", "T4O2", "T4O3", "T5O1", "T5O2"
    }
    local me = cash()
    for _, key in ipairs(upgradeDefs) do
        if Toggles["Upg_" .. key] and Toggles["Upg_" .. key].Value then
            local o = Constants.UpgradesStore and Constants.UpgradesStore.Offers and Constants.UpgradesStore.Offers[key]
            if o then
                local lvl = tonumber(LocalPlayer:GetAttribute(o.AttrKey or "")) or 0
                if lvl < (o.MaxLevels or 1) then
                    local cost
                    if o.Costs and o.Costs[lvl + 1] then cost = o.Costs[lvl + 1]
                    elseif o.CostBase and o.CostScale then cost = math.floor(o.CostBase * o.CostScale ^ lvl) end
                    if cost and me >= cost then
                        Invoke("UpgradesStorePurchase", key)
                        return
                    end
                end
            end
        end
    end
end

-- ====================================================================
-- 16. FEATURE LOOPS
-- ====================================================================
local function safeLoop(optKey, intervalKey, fn)
    task.spawn(function()
        while ST.alive() and GEN.__xypher_farn == myRun do
            local shouldRun = (Toggles[optKey] and Toggles[optKey].Value)
            if shouldRun then
                local iv = Options[intervalKey] and Options[intervalKey].Value
                local ok = pcall(fn)
                if not ok then end
                task.wait(math.max(0.05, tonumber(iv) or 0.5))
            else
                task.wait(0.5)
            end
        end
    end)
end

safeLoop("AutoFish", "AutoFishInterval", doAutoFish)
safeLoop("AutoRod", "AutoRodInterval", doAutoRod)
safeLoop("AutoPickup", "AutoPickupInterval", function() Fire("BackpackPickUpAll") end)
safeLoop("AutoCollectCash", "AutoCollectCashInterval", function()
    if LocalPlayer:GetAttribute("AutoCollectEnabled") ~= true then Fire("SetAutoCollectState", true) end
end)
safeLoop("AutoPlaceBest", "AutoPlaceBestInterval", function()
    Fire("BackpackEquipBest")
    if Toggles.AutoPlaceDrop and Toggles.AutoPlaceDrop.Value then
        task.delay(0.5, function() if GEN.__xypher_farn == myRun then Fire("RequestDropCharacter") end end)
    end
end)
safeLoop("AutoLevelUp", "AutoLevelUpInterval", doAutoLevelUp)
safeLoop("AutoUpgrades", "AutoUpgradesInterval", doAutoUpgrades)
safeLoop("AutoResearch", "AutoResearchInterval", doAutoResearch)
safeLoop("AutoRebirth", "AutoRebirthInterval", doAutoRebirth)
safeLoop("AutoSpin", "AutoSpinInterval", doAutoSpin)

-- Anti-AFK Loop
task.spawn(function()
    while ST.alive() and GEN.__xypher_farn == myRun do
        if Toggles.AntiAFK and Toggles.AntiAFK.Value then
            local iv = Options.AntiAFKInterval and Options.AntiAFKInterval.Value
            pcall(function()
                local root = rootPart()
                local hum = character() and character():FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health > 0 then
                    local autoFishOn = false
                    if type(_G.__AF_IsAutoFishing) == "function" then
                        local ok, v = pcall(_G.__AF_IsAutoFishing)
                        if ok then autoFishOn = v end
                    end
                    if not autoFishOn then
                        root.CFrame = root.CFrame * CFrame.new(0.3, 0, 0)
                        task.wait(0.2)
                        if GEN.__xypher_farn == myRun and root then
                            root.CFrame = root.CFrame * CFrame.new(-0.3, 0, 0)
                        end
                    end
                end
            end)
            task.wait(math.max(10, tonumber(iv) or 60))
        else
            task.wait(1)
        end
    end
end)

-- ====================================================================
-- 17. UNLOAD HANDLER
-- ====================================================================
if Library and Library.OnUnload then
    Library:OnUnload(function()
        GEN.__xypher_farn = GEN.__xypher_farn + 1
        if type(_G.__AF_SetForcedAutoFish) == "function" then pcall(_G.__AF_SetForcedAutoFish, false) end
        Fire("SetAutoCollectState", false)
    end)
end

if ST.onCleanup then
    ST.onCleanup(function()
        GEN.__xypher_farn = GEN.__xypher_farn + 1
        pcall(function()
            if Library and not Library.Unloaded then
                Library:Unload()
            end
        end)
    end)
end

Notify("XYPHER by Dalu MauMandi", "Full Code + AFK Mode + Webhook Notifications Ready!", 4)
