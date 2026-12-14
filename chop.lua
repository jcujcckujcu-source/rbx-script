-- ChopEgg_v4_Pickup.lua
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local WS = workspace
local LP = Players.LocalPlayer

local running = true
local hl_map = {}
local cooldown = 0.2 -- Скорость (не ставь 0.05, выкинет)

-- ============ Поиск всего, что можно подобрать ============
local function scan_pickups()
    local items = {}
    for _, v in ipairs(WS:GetDescendants()) do
        -- Ищем предметы с именем типа "Log", "Wood", "Fruit", "Grapes" и т.д.
        if v:IsA("BasePart") and (v.Name:lower():find("log") or 
                                  v.Name:lower():find("wood") or 
                                  v.Name:lower():find("fruit") or 
                                  v.Name:lower():find("grape") or 
                                  v.Name:lower():find("choco") or
                                  v.Name:lower():find("banana") or
                                  v.Name:lower():find("egg")) then
            table.insert(items, v)
        end
    end
    return items
end

-- ============ Поиск деревьев (по звуку / по типу) ============
-- В этой игре деревья - это модели с коллизией, на которые можно кликнуть
local function scan_trees()
    local trees = {}
    for _, v in ipairs(WS:GetDescendants()) do
        if v:IsA("Model") and (v.Name:lower():find("tree") or v.Name:lower():find("oak") or v.Name:lower():find("maple")) then
            table.insert(trees, v)
        end
    end
    return trees
end

-- ============ Логика клика ============
local function interact(obj)
    local r = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not r then return end
    
    local pos = obj:IsA("BasePart") and obj.Position or (obj:FindFirstChildWhichIsA("BasePart") and obj:FindFirstChildWhichIsA("BasePart").Position)
    if not pos then return end

    -- Телепорт
    local old = r.CFrame
    r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
    task.wait(0.1)
    
    -- Взаимодействие
    local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        if fireproximityprompt then pcall(fireproximityprompt, prompt)
        else
            prompt:InputHoldBegin(); task.wait(0.05); prompt:InputHoldEnd()
        end
    else
        local cd = obj:FindFirstChildWhichIsA("ClickDetector", true)
        if cd then pcall(fireclickdetector, cd) end
    end
    
    task.wait(0.05)
    r.CFrame = old
end

-- ============ ESP ============
local function add_hl(obj)
    if hl_map[obj] then return end
    local h = Instance.new("Highlight")
    h.FillColor = Color3.fromRGB(255, 255, 0)
    h.OutlineColor = Color3.fromRGB(255, 255, 0)
    h.FillTransparency = 0.5
    h.Adornee = obj
    h.Parent = CoreGui
    hl_map[obj] = h
end

-- ============ Main ============
task.spawn(function()
    while true do
        task.wait(0.5)
        local pickups = scan_pickups()
        local trees = scan_trees()
        
        -- Подсвечиваем всё, что можно подобрать
        for _, p in ipairs(pickups) do add_hl(p) end
        
        if running then
            local r = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if r then
                -- Сначала деревья (если они есть в поле зрения)
                for _, t in ipairs(trees) do
                    if (t:GetPivot().Position - r.Position).Magnitude < 150 then
                        interact(t)
                        task.wait(cooldown)
                        break
                    end
                end
                
                -- Потом сбор предметов (бревна, фрукты)
                for _, p in ipairs(pickups) do
                    if (p.Position - r.Position).Magnitude < 50 then
                        interact(p)
                        task.wait(0.1)
                    end
                end
            end
        end
    end
end)

game:GetService("UserInputService").InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        running = not running
        print("[v4] " .. (running and "ON" or "OFF"))
    end
end)
print("[v4] Загружен. Ищет бревна, фрукты и деревья. RightShift - вкл/выкл.")
