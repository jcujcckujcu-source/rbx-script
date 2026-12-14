-- ChopEgg_REAL_v5.lua
-- Chop a Tree and Grow an Egg (place 86473586185495)
-- Авто-рубка + авто-сбор фруктов + авто-кормление яйца на базе

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local WS = workspace
local LP = Players.LocalPlayer

-- ================= CONFIG =================
local CFG = {
    auto_chop      = true,
    auto_pickup    = true,
    auto_feed      = true,      -- кормить яйцо на базе
    auto_train     = false,     -- бег на дорожке (включи, если надо)
    esp_trees      = true,
    esp_fruits     = true,
    esp_eggs       = true,
    delay          = 0.35,      -- НЕ СТАВЬ МЕНЬШЕ 0.25 — бан
    radius_chop    = 200,
    radius_pickup  = 60,
    radius_base    = 30,
    key_toggle     = Enum.KeyCode.RightShift,
}
-- ==========================================

local running = true
local last_action = 0
local hl_trees, hl_fruits, hl_eggs = {}, {}, {}

-- ============ helpers ============
local function root()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function lower(s) return string.lower(s or "") end

-- Деревья: ищем по именам, но исключаем декор
local function is_tree(name)
    local s = lower(name)
    if s:find("decor") or s:find("sign") or s:find("billboard") then return false end
    return s:find("tree") or s:find("oak") or s:find("maple") or s:find("birch") or s:find("pine") or s:find("fruit tree")
end

-- Фрукты: то, что можно подобрать (Pick up)
local function is_fruit(name)
    local s = lower(name)
    if s:find("tree") or s:find("sign") or s:find("decor") then return false end
    return s:find("apple") or s:find("banana") or s:find("grape") or s:find("fruit") or s:find("choco") or s:find("orange") or s:find("pear")
end

-- Яйца на базе: ищем модели/части с именем egg или incubator
local function is_egg(name)
    local s = lower(name)
    return s:find("egg") or s:find("incubat") or s:find("nest")
end

-- Универсальный поиск объектов
local function find_all(pred)
    local res = {}
    for _, v in ipairs(WS:GetDescendants()) do
        if v:IsA("Model") or v:IsA("BasePart") then
            if pred(v.Name) then table.insert(res, v) end
        end
    end
    return res
end

-- Телепорт + взаимодействие (ProximityPrompt / ClickDetector)
local function interact(target)
    local r = root()
    if not r or not target then return end
    local pos = target:IsA("BasePart") and target.Position
        or (target:FindFirstChildWhichIsA("BasePart") and target:FindFirstChildWhichIsA("BasePart").Position)
    if not pos then return end

    local old_cf = r.CFrame
    r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
    task.wait(0.1)

    local prompt = target:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        if fireproximityprompt then pcall(fireproximityprompt, prompt)
        else
            prompt:InputHoldBegin()
            task.wait(prompt.HoldDuration or 0.1)
            prompt:InputHoldEnd()
        end
    else
        local cd = target:FindFirstChildWhichIsA("ClickDetector", true)
        if cd then pcall(fireclickdetector, cd) end
    end

    task.wait(0.05)
    r.CFrame = old_cf
end

-- ESP (Highlight)
local function add_hl(map, obj, color)
    if map[obj] and map[obj].Parent then return end
    local h = Instance.new("Highlight")
    h.FillColor = color
    h.OutlineColor = color
    h.FillTransparency = 0.6
    h.Adornee = obj
    h.Parent = CoreGui
    map[obj] = h
end

local function clean_hl(map)
    for obj, h in pairs(map) do
        if not obj or not obj.Parent then h:Destroy(); map[obj] = nil end
    end
end

-- ============ Toggle ============
game:GetService("UserInputService").InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == CFG.key_toggle then
        running = not running
        print("[REAL v5] " .. (running and "ON" or "OFF"))
    end
end)

-- ============ Main loop ============
task.spawn(function()
    while true do
        task.wait(0.4)
        if not running then continue end
        local r = root()
        if not r then continue end

        local now = os.clock()
        if now - last_action < CFG.delay then continue end

        -- 1. Сбор фруктов (рядом)
        if CFG.auto_pickup then
            for _, f in ipairs(find_all(is_fruit)) do
                if (f.Position - r.Position).Magnitude < CFG.radius_pickup then
                    interact(f); last_action = now; task.wait(0.1); break
                end
            end
        end

        -- 2. Рубка деревьев
        if CFG.auto_chop then
            for _, t in ipairs(find_all(is_tree)) do
                local tpos = t:GetPivot().Position
                if (tpos - r.Position).Magnitude < CFG.radius_chop then
                    interact(t); last_action = now; task.wait(0.1); break
                end
            end
        end

        -- 3. Кормление яйца (если рядом с базой и есть фрукты в инвентаре)
        if CFG.auto_feed then
            for _, e in ipairs(find_all(is_egg)) do
                if (e.Position - r.Position).Magnitude < CFG.radius_base then
                    interact(e); last_action = now; task.wait(0.15); break
                end
            end
        end

        -- 4. ESP
        if CFG.esp_trees then
            for _, t in ipairs(find_all(is_tree)) do add_hl(hl_trees, t, Color3.fromRGB(0,255,100)) end
            clean_hl(hl_trees)
        end
        if CFG.esp_fruits then
            for _, f in ipairs(find_all(is_fruit)) do add_hl(hl_fruits, f, Color3.fromRGB(255,220,0)) end
            clean_hl(hl_fruits)
        end
        if CFG.esp_eggs then
            for _, e in ipairs(find_all(is_egg)) do add_hl(hl_eggs, e, Color3.fromRGB(0,200,255)) end
            clean_hl(hl_eggs)
        end
    end
end)

print("[REAL v5] Загружен. Рубка + сбор + кормление. RightShift — вкл/выкл.")
