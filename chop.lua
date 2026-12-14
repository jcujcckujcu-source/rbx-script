-- ChopEgg_v2_Universal.lua
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local WS = workspace
local LP = Players.LocalPlayer

local running = true
local tree_hl, egg_hl = {}, {}
local scanned_log = false

-- ============ Универсальный поиск ============
local function get_root()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function is_tree(obj)
    local n = string.lower(obj.Name)
    return n:find("tree") or n:find("wood") or n:find("log") or n:find("chop") or n:find("oak") or n:find("pine")
end

local function is_egg(obj)
    local n = string.lower(obj.Name)
    return n:find("egg") or n:find("grow") or n:find("incubat") or n:find("hatch") or n:find("nest")
end

local function scan()
    local trees, eggs = {}, {}
    for _, v in ipairs(WS:GetDescendants()) do
        if v:IsA("BasePart") or v:IsA("Model") then
            if is_tree(v) then table.insert(trees, v) end
            if is_egg(v) then table.insert(eggs, v) end
        end
    end
    return trees, eggs
end

local function draw_hl(map, obj, color)
    if map[obj] and map[obj].Parent then return end
    local h = Instance.new("Highlight")
    h.FillColor = color
    h.FillTransparency = 0.5
    h.OutlineColor = color
    h.Adornee = obj
    h.Parent = CoreGui
    map[obj] = h
end

local function clean_hl(map)
    for obj, h in pairs(map) do
        if not obj or not obj.Parent then h:Destroy(); map[obj] = nil end
    end
end

-- ============ Логика клика ============
local function interact(obj)
    local r = get_root()
    if not r then return end
    -- 1. Если это ProximityPrompt внутри
    local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        local old = r.CFrame
        r.CFrame = CFrame.new(obj.Position + Vector3.new(0,3,0))
        task.wait(0.1)
        if fireproximityprompt then pcall(fireproximityprompt, prompt) else
            prompt:InputHoldBegin(); task.wait(0.1); prompt:InputHoldEnd()
        end
        r.CFrame = old
    -- 2. Если это ClickDetector
    elseif obj:FindFirstChildWhichIsA("ClickDetector", true) then
        pcall(function() fireclickdetector(obj:FindFirstChildWhichIsA("ClickDetector", true)) end)
    -- 3. Если это Tool
    elseif obj:IsA("Tool") and obj:FindFirstChild("Handle") then
        -- просто пытаемся активировать
        obj:Activate()
    end
end

-- ============ Toggle ============
game:GetService("UserInputService").InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        running = not running
        print("[v2] " .. (running and "ON" or "OFF"))
    end
end)

-- ============ Main loop ============
task.spawn(function()
    while true do
        task.wait(1)
        local trees, eggs = scan()
        if not scanned_log then
            print("[v2] Найдено деревьев: " .. #trees .. ", яиц: " .. #eggs)
            if #trees > 0 then print("Первое дерево: " .. trees[1].Name) end
            if #eggs > 0 then print("Первое яйцо: " .. eggs[1].Name) end
            scanned_log = true
        end
        for _, t in ipairs(trees) do draw_hl(tree_hl, t, Color3.fromRGB(0,255,0)) end
        for _, e in ipairs(eggs) do draw_hl(egg_hl, e, Color3.fromRGB(255,255,0)) end
        clean_hl(tree_hl); clean_hl(egg_hl)
        
        if running then
            local r = get_root()
            if r then
                for _, t in ipairs(trees) do if (t.Position - r.Position).Magnitude < 200 then interact(t) end end
                for _, e in ipairs(eggs) do if (e.Position - r.Position).Magnitude < 200 then interact(e) end end
            end
        end
    end
end)
print("[v2] Загружен. RightShift - вкл/выкл. Смотри консоль.")
