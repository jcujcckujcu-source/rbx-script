-- ChopEgg_FINAL_REAL.lua
-- Игра: Chop a Tree and Grow an Egg (86473586185495)
-- Что делает: Жмет Auto Swing, подбирает упавшие фрукты, подсвечивает деревья и лут.

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local VirtualInputManager = game:GetService("VirtualInputManager")
local WS = workspace
local LP = Players.LocalPlayer

-- ================= НАСТРОЙКИ =================
local SETTINGS = {
    AutoSwing   = true,      -- Авто-удар по деревьям
    AutoPickup  = true,      -- Авто-подбор упавших фруктов
    ESP_Trees   = true,      -- Подсветка деревьев (Зеленый)
    ESP_Fruits  = true,      -- Подсветка упавших фруктов (Желтый)
    Delay       = 0.25,      -- Задержка (не ставь меньше 0.2, выкинет)
    PickupDist  = 80,        -- Радиус подбора (не летим через всю карту)
}
-- ============================================

local running = true
local hl_map = {}

local function get_root()
    local char = LP.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

-- Проверка, является ли объект упавшим фруктом
local function is_fruit(name)
    local n = string.lower(name)
    if n:find("tree") or n:find("sign") or n:find("decor") or n:find("ui") then return false end
    return n:find("apple") or n:find("banana") or n:find("orange") or 
           n:find("grape")  or n:find("pear")   or n:find("pepper")
end

-- Проверка, является ли объект деревом
local function is_tree(name)
    local n = string.lower(name)
    if n:find("sign") or n:find("decor") or n:find("ui") then return false end
    return n:find("tree") or n:find("oak") or n:find("maple") or n:find("pine")
end

-- Универсальный поиск
local function find_all(predicate)
    local res = {}
    for _, v in ipairs(WS:GetDescendants()) do
        if v:IsA("Model") or v:IsA("BasePart") then
            if predicate(v.Name) then table.insert(res, v) end
        end
    end
    return res
end

-- Нажатие кнопки "Auto Swing" (через интерфейс и через эмуляцию мыши)
local function press_auto_swing()
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return end
    for _, gui in ipairs(pg:GetDescendants()) do
        if gui:IsA("TextButton") or gui:IsA("ImageButton") then
            local txt = string.lower(gui.Text or "")
            local nm  = string.lower(gui.Name or "")
            if txt:find("auto swing") or nm:find("swing") then
                if gui.Visible and gui.AbsoluteSize.Magnitude > 0 then
                    -- Пытаемся кликнуть через firesignal (если поддерживается)
                    if firesignal then pcall(firesignal, gui.MouseButton1Click) end
                    -- Пытаемся кликнуть через VirtualInputManager (работает на мобилках)
                    local pos = gui.AbsolutePosition + (gui.AbsoluteSize / 2)
                    pcall(function()
                        VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 1)
                        task.wait(0.05)
                        VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 1)
                    end)
                    return
                end
            end
        end
    end
end

-- Подбор фруктов через ProximityPrompt
local function pickup_fruit(fruit)
    local r = get_root()
    if not r or not fruit then return end
    local pos = fruit:IsA("BasePart") and fruit.Position or (fruit:FindFirstChildWhichIsA("BasePart") and fruit:FindFirstChildWhichIsA("BasePart").Position)
    if not pos then return end

    local old_cf = r.CFrame
    r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
    task.wait(0.1)

    local prompt = fruit:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        if fireproximityprompt then pcall(fireproximityprompt, prompt) else
            prompt:InputHoldBegin(); task.wait(0.1); prompt:InputHoldEnd()
        end
    end

    task.wait(0.05)
    r.CFrame = old_cf
end

-- ESP
local function add_hl(obj, color)
    if hl_map[obj] and hl_map[obj].Parent then return end
    local h = Instance.new("Highlight")
    h.FillColor = color; h.OutlineColor = color; h.FillTransparency = 0.6
    h.Adornee = obj; h.Parent = CoreGui
    hl_map[obj] = h
end
local function clean_hl() for obj, h in pairs(hl_map) do if not obj or not obj.Parent then h:Destroy(); hl_map[obj] = nil end end end

-- Тумблер (Right Shift)
game:GetService("UserInputService").InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        running = not running
        print("[FINAL] " .. (running and "ON" or "OFF"))
    end
end)

-- Главный цикл
task.spawn(function()
    while true do
        task.wait(SETTINGS.Delay)
        if not running then continue end
        local r = get_root()
        if not r then continue end

        -- 1. Сбор фруктов
        if SETTINGS.AutoPickup then
            for _, f in ipairs(find_all(is_fruit)) do
                if (f.Position - r.Position).Magnitude < SETTINGS.PickupDist then
                    pickup_fruit(f)
                    task.wait(0.1)
                end
            end
        end

        -- 2. Жать Auto Swing
        if SETTINGS.AutoSwing then
            press_auto_swing()
        end

        -- 3. ESP
        if SETTINGS.ESP_Trees then
            for _, t in ipairs(find_all(is_tree)) do add_hl(t, Color3.fromRGB(0, 255, 100)) end
            clean_hl()
        end
        if SETTINGS.ESP_Fruits then
            for _, f in ipairs(find_all(is_fruit)) do add_hl(f, Color3.fromRGB(255, 220, 0)) end
            clean_hl()
        end
    end
end)

print("[FINAL] Загружен. Жму Auto Swing и собираю фрукты. RightShift - вкл/выкл.")
