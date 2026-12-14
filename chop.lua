-- ChopEgg_ULTIMATE.lua
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local WS = workspace
local LP = Players.LocalPlayer

local SETTINGS = {
    AutoChop = true,
    AutoPickup = true,
    AutoSell = true,
    AutoBuyEgg = true,
    ESP = true,
    Delay = 0.3,
    RadiusChop = 300,
    RadiusPickup = 100,
    KeyToggle = Enum.KeyCode.RightShift,
}

local running = true
local last_act = 0
local hl_map = {}

local function get_root() return LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") end
local function lower(n) return string.lower(n or "") end

local function is_tree(n)
    local s = lower(n)
    return s:find("tree") or s:find("oak") or s:find("maple") or s:find("birch") or s:find("pine") or s:find("log")
end
local function is_drop(n)
    local s = lower(n)
    return s:find("log") or s:find("wood") or s:find("fruit") or s:find("grape") or s:find("choco") or s:find("banana") or s:find("apple") or s:find("egg")
end
local function is_sell(n)
    local s = lower(n)
    return s:find("sell") or s:find("sale") or s:find("shop") or s:find("merchant")
end
local function is_buy_egg(n)
    local s = lower(n)
    return s:find("buy") and s:find("egg") or s:find("nest")
end

local function find_all(pred)
    local res = {}
    for _, v in ipairs(WS:GetDescendants()) do
        if v:IsA("Model") or v:IsA("BasePart") then
            if pred(v.Name) then table.insert(res, v) end
        end
    end
    return res
end

local function interact(target)
    local r = get_root()
    if not r or not target then return end
    local pos = target:IsA("BasePart") and target.Position or (target:FindFirstChildWhichIsA("BasePart") and target:FindFirstChildWhichIsA("BasePart").Position)
    if not pos then return end
    local old = r.CFrame
    r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
    task.wait(0.1)
    local prompt = target:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        if fireproximityprompt then pcall(fireproximityprompt, prompt)
        else prompt:InputHoldBegin(); task.wait(0.1); prompt:InputHoldEnd() end
    else
        local cd = target:FindFirstChildWhichIsA("ClickDetector", true)
        if cd then pcall(fireclickdetector, cd) end
    end
    task.wait(0.05)
    r.CFrame = old
end

local function add_hl(obj, color)
    if hl_map[obj] and hl_map[obj].Parent then return end
    local h = Instance.new("Highlight")
    h.FillColor = color; h.OutlineColor = color; h.FillTransparency = 0.6
    h.Adornee = obj; h.Parent = CoreGui
    hl_map[obj] = h
end
local function clean_hl() for obj, h in pairs(hl_map) do if not obj or not obj.Parent then h:Destroy(); hl_map[obj] = nil end end end

task.spawn(function()
    while true do
        task.wait(0.4)
        if not running then continue end
        local r = get_root()
        if not r then continue end
        local now = os.clock()
        if now - last_act < SETTINGS.Delay then continue end

        if SETTINGS.AutoPickup then
            for _, d in ipairs(find_all(is_drop)) do
                if (d.Position - r.Position).Magnitude < SETTINGS.RadiusPickup then
                    interact(d); last_act = now; task.wait(0.1); break
                end
            end
        end

        if SETTINGS.AutoChop then
            for _, t in ipairs(find_all(is_tree)) do
                if (t:GetPivot().Position - r.Position).Magnitude < SETTINGS.RadiusChop then
                    interact(t); last_act = now; task.wait(0.1); break
                end
            end
        end

        if SETTINGS.AutoSell then
            for _, s in ipairs(find_all(is_sell)) do
                if (s.Position - r.Position).Magnitude < 300 then interact(s); last_act = now; break end
            end
        end

        if SETTINGS.AutoBuyEgg then
            for _, e in ipairs(find_all(is_buy_egg)) do
                if (e.Position - r.Position).Magnitude < 300 then interact(e); last_act = now; break end
            end
        end

        if SETTINGS.ESP then
            for _, t in ipairs(find_all(is_tree)) do add_hl(t, Color3.fromRGB(0, 255, 100)) end
            for _, d in ipairs(find_all(is_drop)) do add_hl(d, Color3.fromRGB(255, 220, 0)) end
            clean_hl()
        end
    end
end)

game:GetService("UserInputService").InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == SETTINGS.KeyToggle then running = not running; print("[ULTIMATE] " .. (running and "ON" or "OFF")) end
end)
print("[ULTIMATE] Загружен. RightShift - вкл/выкл.")
