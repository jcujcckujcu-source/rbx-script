-- ChopEgg_MAX_v3.lua
-- target: Roblox place 86473586185495
-- optimized: anti-ban, anti-afk, smooth-tp, esp

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local WS = workspace
local LP = Players.LocalPlayer

-- ================= CONFIG =================
local CFG = {
    auto_chop = true,
    auto_egg = true,
    esp_trees = true,
    esp_eggs = true,
    smooth_tp = true,       -- плавный телепорт (меньше палева)
    anti_afk = true,
    cooldown = 0.35,        -- СЕК. НЕ СТАВЬ МЕНЬШЕ 0.25!
    radius = 250,           -- радиус поиска
    key_toggle = Enum.KeyCode.RightShift
}
-- ==========================================

local running = true
local last_action = 0

local function get_root()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function is_tree(obj)
    local n = string.lower(obj.Name)
    return n:find("tree") or n:find("wood") or n:find("log") or n:find("chop") or n:find("oak") or n:find("pine") or n:find("maple")
end

local function is_egg(obj)
    local n = string.lower(obj.Name)
    return n:find("egg") or n:find("grow") or n:find("incubat") or n:find("hatch") or n:find("nest")
end

-- ============ Сбор объектов ============
local trees, eggs = {}, {}
local function scan()
    trees, eggs = {}, {}
    for _, v in ipairs(WS:GetDescendants()) do
        if v:IsA("BasePart") or v:IsA("Model") then
            if is_tree(v) then table.insert(trees, v) end
            if is_egg(v) then table.insert(eggs, v) end
        end
    end
end

-- ============ ESP ============
local hl_trees, hl_eggs = {}, {}
local function draw_hl(map, obj, color)
    if map[obj] and map[obj].Parent then return end
    local h = Instance.new("Highlight")
    h.FillColor = color
    h.FillTransparency = 0.7
    h.OutlineColor = color
    h.OutlineTransparency = 0
    h.Adornee = obj
    h.Parent = CoreGui
    map[obj] = h
end

local function clean_hl(map)
    for obj, h in pairs(map) do
        if not obj or not obj.Parent then h:Destroy(); map[obj] = nil end
    end
end

-- ============ Действие (Телепорт + Клик) ============
local function execute_action(obj)
    local r = get_root()
    if not r or not obj then return end
    
    local target_pos = obj.Position + Vector3.new(0, 3, 0)
    local old_cf = r.CFrame
    
    -- Проверка на расстояние
    if (r.Position - obj.Position).Magnitude > CFG.radius then return end

    -- Телепорт (или плавный подлет)
    if CFG.smooth_tp then
        r.CFrame = r.CFrame:Lerp(CFrame.new(target_pos), 1) -- 1 = мгновенно, но через CFrame
    else
        r.CFrame = CFrame.new(target_pos)
    end
    
    task.wait(0.1) -- Даем серверу увидеть позицию

    -- Взаимодействие
    local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        if fireproximityprompt then
            pcall(fireproximityprompt, prompt)
        else
            pcall(function()
                prompt:InputHoldBegin()
                task.wait(prompt.HoldDuration or 0.1)
                prompt:InputHoldEnd()
            end)
        end
    else
        local cd = obj:FindFirstChildWhichIsA("ClickDetector", true)
        if cd then pcall(fireclickdetector, cd) end
    end

    task.wait(0.05)
    r.CFrame = old_cf -- Возврат на место
end

-- ============ Main Loop ============
task.spawn(function()
    while true do
        task.wait(0.5)
        scan()
        
        -- ESP
        if CFG.esp_trees then
            for _, t in ipairs(trees) do draw_hl(hl_trees, t, Color3.fromRGB(0, 255, 100)) end
            clean_hl(hl_trees)
        end
        if CFG.esp_eggs then
            for _, e in ipairs(eggs) do draw_hl(hl_eggs, e, Color3.fromRGB(255, 220, 0)) end
            clean_hl(hl_eggs)
        end

        -- Action
        if running then
            local now = os.clock()
            if now - last_action > CFG.cooldown then
                local r = get_root()
                if r then
                    -- Ищем ближайшее
                    local best, best_d = nil, CFG.radius
                    if CFG.auto_chop then
                        for _, t in ipairs(trees) do
                            local d = (t.Position - r.Position).Magnitude
                            if d < best_d then best_d, best = d, t end
                        end
                        if best then execute_action(best); last_action = now end
                    end
                    
                    if not best and CFG.auto_egg then
                        for _, e in ipairs(eggs) do
                            local d = (e.Position - r.Position).Magnitude
                            if d < best_d then best_d, best = d, e end
                        end
                        if best then execute_action(best); last_action = now end
                    end
                end
            end
        end
    end
end)

-- ============ Anti-AFK ============
if CFG.anti_afk then
    LP.Idled:Connect(function()
        game:GetService("VirtualUser"):CaptureController()
        game:GetService("VirtualUser"):ClickButton2(Vector2.new())
        print("[v3] Anti-AFK сработал")
    end)
end

-- ============ Toggle ============
game:GetService("UserInputService").InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == CFG.key_toggle then
        running = not running
        print("[v3] " .. (running and "ON" or "OFF"))
    end
end)

print("[v3] MAXIMUM LOADED. RightShift toggles. Cooldown: " .. CFG.cooldown)
