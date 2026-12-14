-- ChopEgg_ULTIMATE.lua
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local WS = workspace
local LP = Players.LocalPlayer

-- ========== НАСТРОЙКИ ==========
local SETTINGS = {
    AutoChop = true,       -- Рубить деревья
    AutoPickup = true,     -- Подбирать бревна/фрукты
    AutoSell = true,       -- Лететь сдавать
    AutoBuyEgg = true,     -- Покупать яйца
    ESP = true,            -- Подсветка
    Delay = 0.3,           -- Задержка (не ставь меньше 0.2, выкинет)
    RadiusChop = 300,      -- Радиус поиска деревьев
    RadiusPickup = 100,    -- Радиус сбора
    KeyToggle = Enum.KeyCode.RightShift,
}

local running = true
local last_act = 0

-- ========== ФУНКЦИИ ==========
local function get_root()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function is_tree(name)
    local n = string.lower(name)
    return n:find("tree") or n:find("oak") or n:find("maple") or n:find("birch") or n:find("pine") or n:find("log")
end

local function is_drop(name)
    local n = string.lower(name)
    return n:find("log") or n:find("wood") or n:find("fruit") or n:find("grape") or n:find("choco") or n:find("banana") or n:find("apple")
end

local function find_all(predicate)
    local result = {}
    for _, v in ipairs(WS:GetDescendants()) do
        if v:IsA("Model") or v:IsA("BasePart") then
            if predicate(v.Name) then
                table.insert(result, v)
            end
        end
    end
    return result
end

local function teleport_and_interact(target)
    local r = get_root()
    if not r or not target then return end
    
    local pos
    if target:IsA("BasePart") then pos = target.Position
    else
        local p = target:FindFirstChildWhichIsA("BasePart")
        if p then pos = p.Position end
    end
    if not pos then return end

    -- Сохраняем позицию
    local old = r.CFrame
    
    -- Плавный телепорт (Lerp)
    for i = 0, 1, 0.2 do
        r.CFrame = old:Lerp(CFrame.new(pos + Vector3.new(0, 3, 0)), i)
        task.wait(0.02)
    end
    task.wait(0.05)

    -- Взаимодействие
    local prompt = target:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        if fireproximityprompt then pcall(fireproximityprompt, prompt)
        else
            prompt:InputHoldBegin(); task.wait(0.05); prompt:InputHoldEnd()
        end
    else
        local cd = target:FindFirstChildWhichIsA("ClickDetector", true)
        if cd then pcall(fireclickdetector, cd) end
    end
    
    task.wait(0.05)
    r.CFrame = old
end

-- ========== ESP ==========
local hl_map = {}
local function add_hl(obj, color)
    if hl_map[obj] and hl_map[obj].Parent then return end
    local h = Instance.new("Highlight")
    h.FillColor = color
    h.OutlineColor = color
    h.FillTransparency = 0.6
    h.Adornee = obj
    h.Parent = CoreGui
    hl_map[obj] = h
end

local function clean_hl()
    for obj, h in pairs(hl_map) do
        if not obj or not obj.Parent then h:Destroy(); hl_map[obj] = nil end
    end
end

-- ========== Поиск зоны продажи (Sales) ==========
-- Ищем объекты с именами "Sell", "Sale", "Shop"
local function find_sell_zone()
    for _, v in ipairs(WS:GetDescendants()) do
        if v:IsA("BasePart") and (v.Name:lower():find("sell") or v.Name:lower():find("sale") or v.Name:lower():find("shop")) then
            return v
        end
    end
    return nil
end

-- ========== Основной цикл ==========
task.spawn(function()
    while true do
        task.wait(0.4)
        if not running then continue end
        
        local r = get_root()
        if not r then continue end

        local now = os.clock()
        if now - last_act < SETTINGS.Delay then continue end

        -- 1. СБОР
        if SETTINGS.AutoPickup then
            local drops = find_all(is_drop)
            for _, d in ipairs(drops) do
                if (d.Position - r.Position).Magnitude < SETTINGS.RadiusPickup then
                    teleport_and_interact(d)
                    last_act = now
                    task.wait(0.1)
                    break
                end
            end
        end

        -- 2. РУБКА
        if SETTINGS.AutoChop then
            local trees = find_all(is_tree)
            for _, t in ipairs(trees) do
                local tpos = t:GetPivot().Position
                if (tpos - r.Position).Magnitude < SETTINGS.RadiusChop then
                    teleport_and_interact(t)
                    last_act = now
                    task.wait(0.1)
                    break
                end
            end
        end

        -- 3. ПРОДАЖА (если инвентарь полный или просто для профилактики)
        if SETTINGS.AutoSell then
            local sell_zone = find_sell_zone()
            if sell_zone and (sell_zone.Position - r.Position).Magnitude < 50 then
                -- Если мы уже рядом со скупщиком, просто кликаем
                local prompt = sell_zone:FindFirstChildWhichIsA("ProximityPrompt", true)
                if prompt then fireproximityprompt(prompt) end
            elseif sell_zone and (sell_zone.Position - r.Position).Magnitude > 100 then
                -- Если далеко, но у нас есть лут, летим сдавать
                local drops = find_all(is_drop)
                if #drops > 5 then
                    teleport_and_interact(sell_zone)
                    last_act = now
                end
            end
        end

        -- 4. ESP
        if SETTINGS.ESP then
            local trees = find_all(is_tree)
            local drops = find_all(is_drop)
            for _, t in ipairs(trees) do add_hl(t, Color3.fromRGB(0, 255, 100)) end
            for _, d in ipairs(drops) do add_hl(d, Color3.fromRGB(255, 220, 0)) end
            clean_hl()
        end
    end
end)

-- ========== Toggle ==========
game:GetService("UserInputService").InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == SETTINGS.KeyToggle then
        running = not running
        print("[ULTIMATE] " .. (running and "ON" or "OFF"))
    end
end)

print("[ULTIMATE] Загружен. Ищет деревья, лут и продажу. RightShift - вкл/выкл.")
