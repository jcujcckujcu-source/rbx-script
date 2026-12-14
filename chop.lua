-- ChopTreeGrowEgg.lua
-- target: Roblox place 86473586185495 (Chop a Tree and Grow an Egg)
-- executor: Synapse X / Delta / Fluxus / Solara (uses Highlight, ProximityPrompt API)

local Players           = game:GetService("Players")
local UserInputService  = game:GetService("UserInputService")
local CoreGui           = game:GetService("CoreGui")
local WS                = workspace
local LP                = Players.LocalPlayer

-- ============ config ============
local CFG = {
    auto_chop   = true,
    auto_grow   = true,
    esp_trees   = true,
    esp_eggs    = true,
    radius      = 400,             -- studs, поиск цели
    throttle    = 0.20,            -- сек между ударами
    key_toggle  = Enum.KeyCode.RightShift,
}

local running  = true
local last_chop, last_grow = 0, 0

-- ============ utils ============
local function root()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function name_match(s, set)
    s = (s or ""):lower()
    for _, kw in ipairs(set) do
        if s:find(kw, 1, true) then return true end
    end
    return false
end

local TREE_KW = {"tree", "wood", "log", "chop", "trunk", "timber"}
local EGG_KW  = {"egg", "grow", "nest", "hatch", "incubat"}

-- ============ scan ============
local function collect_prompts()
    local trees, eggs = {}, {}
    for _, d in ipairs(WS:GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Enabled and d.Parent then
            local p = d.Parent
            local part = p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart", true)
            if part then
                local blob = tostring(part.Name) .. " " ..
                             tostring(d.ObjectText) .. " " ..
                             tostring(d.ActionText)
                if name_match(blob, TREE_KW) then
                    table.insert(trees, {prompt = d, part = part})
                elseif name_match(blob, EGG_KW) then
                    table.insert(eggs,  {prompt = d, part = part})
                end
            end
        end
    end
    return trees, eggs
end

-- ============ fire ============
local fireprox = (getgenv and getgenv().fireproximityprompt) or fireproximityprompt

local function fire(entry)
    local r = root()
    if not r or not entry.prompt.Parent or not entry.part then return end
    local old = r.CFrame
    r.CFrame = CFrame.new(entry.part.Position + Vector3.new(0, 3, 0))
    task.wait(0.08)                                  -- даём серверу увидеть телепорт
    if fireprox then
        pcall(fireprox, entry.prompt)
    else
        pcall(function()
            entry.prompt:InputHoldBegin()
            task.wait(entry.prompt.HoldDuration or 0)
            entry.prompt:InputHoldEnd()
        end)
    end
    task.wait(0.06)
    r.CFrame = old
end

local function nearest(list, maxd)
    local r = root()
    if not r then return nil end
    local best, bestd = nil, maxd
    for _, e in ipairs(list) do
        if e.part and e.part.Parent then
            local d = (e.part.Position - r.Position).Magnitude
            if d < bestd then bestd, best = d, e end
        end
    end
    return best
end

-- ============ ESP via Highlight ============
local tree_hl, egg_hl = {}, {}

local function ensure_hl(map, part, color)
    if map[part] and map[part].Parent then return map[part] end
    local h = Instance.new("Highlight")
    h.FillColor          = color
    h.FillTransparency   = 0.55
    h.OutlineColor       = color
    h.OutlineTransparency = 0
    h.Adornee            = part
    h.Parent             = CoreGui
    map[part] = h
    return h
end

local function clean_dead(map)
    for p, h in pairs(map) do
        if not p.Parent then h:Destroy(); map[p] = nil end
    end
end

local function update_esp(trees, eggs)
    if CFG.esp_trees then
        for _, e in ipairs(trees) do ensure_hl(tree_hl, e.part, Color3.fromRGB(0, 255, 100)) end
        clean_dead(tree_hl)
    else
        for _, h in pairs(tree_hl) do h:Destroy() end
        tree_hl = {}
    end
    if CFG.esp_eggs then
        for _, e in ipairs(eggs) do ensure_hl(egg_hl, e.part, Color3.fromRGB(255, 220, 0)) end
        clean_dead(egg_hl)
    else
        for _, h in pairs(egg_hl) do h:Destroy() end
        egg_hl = {}
    end
end

-- ============ input ============
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == CFG.key_toggle then
        running = not running
        print("[ChopEgg] " .. (running and "ON" or "OFF"))
    end
end)

-- ============ loop ============
task.spawn(function()
    while true do
        task.wait(0.5)
        local trees, eggs = collect_prompts()
        update_esp(trees, eggs)

        if running then
            local now = os.clock()
            if CFG.auto_chop and now - last_chop > CFG.throttle then
                local t = nearest(trees, CFG.radius)
                if t then fire(t); last_chop = now end
            end
            if CFG.auto_grow and now - last_grow > CFG.throttle * 3 then
                local e = nearest(eggs, CFG.radius)
                if e then fire(e); last_grow = now end
            end
        end
    end
end)

print("[ChopEgg] loaded. RightShift toggles. Edit CFG at top.")
