-- ChopTree_REAL_v6.lua
-- Реальный скрипт для "Chop a Tree and Grow an Egg" (Place ID: 86473586185495)
-- Работает через интерфейс игры (Auto Swing) и подбор предметов.

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local WS = workspace
local LP = Players.LocalPlayer

-- ================= НАСТРОЙКИ =================
local SETTINGS = {
    auto_swing = true,      -- Автоматически нажимать кнопку "Auto Swing"
    auto_pickup = true,     -- Автоматически подбирать упавшие фрукты
    esp_trees = true,       -- Подсвечивать деревья
    esp_fruits = true,      -- Подсвечивать упавшие фрукты
    click_delay = 0.15,     -- Задержка между кликами (в секундах)
    pickup_radius = 60,     -- Радиус подбора фруктов
    key_toggle = Enum.KeyCode.RightShift,
}
-- ============================================

local running = true
local hl_trees, hl_fruits = {}, {}

-- ============ Вспомогательные функции ============
local function get_root()
    local char = LP.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function lower(s) return string.lower(s or "") end

-- Поиск упавших фруктов (исключаем деревья и декор)
local function is_fruit(name)
    local s = lower(name)
    if s:find("tree") or s:find("sign") or s:find("decor") then return false end
    return s:find("apple") or s:find("banana") or s:find("orange") or s:find("pear") or
           s:find("grape") or s:find("pepper") or s:find("watermelon") or s:find("fruit")
end

-- Поиск деревьев
local function is_tree(name)
    local s = lower(name)
    if s:find("decor") or s:find("sign") or s:find("billboard") then return false end
    return s:find("tree") or s:find("oak") or s:find("maple") or s:find("birch") or
           s:find("pine") or s:find("banana") or s:find("apple") or s:find("pepper")
end

-- Универсальный поиск объектов в Workspace
local function find_all(predicate)
    local results = {}
    for _, v in ipairs(WS:GetDescendants()) do
        if v:IsA("Model") or v:IsA("BasePart") then
            if predicate(v.Name) then
                table.insert(results, v)
            end
        end
    end
    return results
end

-- Взаимодействие: подбор фрукта (нажатие E)
local function pickup_fruit(fruit)
    local root = get_root()
    if not root or not fruit then return end
    local pos = fruit.Position
    if not pos then return end

    local old_cf = root.CFrame
    root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
    task.wait(0.1)

    local prompt = fruit:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        if fireproximityprompt then
            pcall(fireproximityprompt, prompt)
        else
            prompt:InputHoldBegin()
            task.wait(prompt.HoldDuration or 0.1)
            prompt:InputHoldEnd()
        end
    else
        local cd = fruit:FindFirstChildWhichIsA("ClickDetector", true)
        if cd then pcall(fireclickdetector, cd) end
    end

    task.wait(0.05)
    root.CFrame = old_cf
end

-- Поиск и нажатие кнопки "Auto Swing" в интерфейсе
local function press_auto_swing()
    local playerGui = LP:FindFirstChild("PlayerGui")
    if not playerGui then return end

    for _, gui in ipairs(playerGui:GetDescendants()) do
        if gui:IsA("TextButton") or gui:IsA("ImageButton") then
            local text = lower(gui.Text)
            local name = lower(gui.Name)

            if text:find("auto swing") or name:find("swing") then
                if gui.Visible and gui.AbsoluteSize.Magnitude > 0 then
                    if firesignal then
                        pcall(firesignal, gui.MouseButton1Click)
                    else
                        pcall(function() gui:Click() end)
                    end
                    return true
                end
            end
        end
    end
    return false
end

-- ============ ESP (Подсветка) ============
local function add_highlight(map, obj, color)
    if map[obj] and map[obj].Parent then return end
    local h = Instance.new("Highlight")
    h.FillColor = color
    h.OutlineColor = color
    h.FillTransparency = 0.6
    h.Adornee = obj
    h.Parent = CoreGui
    map[obj] = h
end

local function clean_highlights(map)
    for obj, h in pairs(map) do
        if not obj or not obj.Parent then
            h:Destroy()
            map[obj] = nil
        end
    end
end

-- ============ Управление (Toggle) ============
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == SETTINGS.key_toggle then
        running = not running
        print("[REAL v6] " .. (running and "ON" or "OFF"))
    end
end)

-- ============ Основной цикл ============
task.spawn(function()
    while true do
        task.wait(SETTINGS.click_delay)
        if not running then continue end

        local root = get_root()
        if not root then continue end

        -- 1. Подбор фруктов
        if SETTINGS.auto_pickup then
            for _, fruit in ipairs(find_all(is_fruit)) do
                if (fruit.Position - root.Position).Magnitude < SETTINGS.pickup_radius then
                    pickup_fruit(fruit)
                    break -- Обрабатываем по одному фрукту за цикл
                end
            end
        end

        -- 2. Нажатие Auto Swing
        if SETTINGS.auto_swing then
            press_auto_swing()
        end

        -- 3. ESP
        if SETTINGS.esp_trees then
            for _, tree in ipairs(find_all(is_tree)) do
                add_highlight(hl_trees, tree, Color3.fromRGB(0, 255, 100)) -- Зеленый
            end
            clean_highlights(hl_trees)
        end
        if SETTINGS.esp_fruits then
            for _, fruit in ipairs(find_all(is_fruit)) do
                add_highlight(hl_fruits, fruit, Color3.fromRGB(255, 220, 0)) -- Желтый
            end
            clean_highlights(hl_fruits)
        end
    end
end)

print("[REAL v6] Загружен. Авто-рубка + авто-подбор + ESP. RightShift — вкл/выкл.")
