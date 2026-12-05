-- br-esp.lua — ESP + Aim + Drawing-меню
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LP = Players.LocalPlayer

if not Drawing then warn("[br] Drawing API отсутствует"); return end

local S = {
    esp = true, maxDist = 5000,
    boxColor = Color3.fromRGB(255,60,60), nameColor = Color3.fromRGB(240,240,245),
    distColor = Color3.fromRGB(255,210,80), healthColor = Color3.fromRGB(80,230,120),
    showBox = true, showName = true, showDist = true, showHealth = true,
    aim = false, fov = 150, smooth = 0.35, targetPart = "Head",
    teamCheck = false, visibleCheck = false,
}

local D = function(c,p) local d = Drawing.new(c); for k,v in pairs(p) do d[k]=v end; return d end
local dr = {}

local function setup(plr)
    if dr[plr] then return end
    dr[plr] = {
        box = D("Square",{Thickness=1.5,Filled=false,Color=S.boxColor,Visible=false}),
        name = D("Text",{Size=14,Center=true,Outline=true,Color=S.nameColor,Visible=false}),
        dist = D("Text",{Size=12,Center=true,Outline=true,Color=S.distColor,Visible=false}),
        hb = D("Square",{Thickness=1,Filled=true,Color=S.healthColor,Visible=false}),
        hbg = D("Square",{Thickness=1,Filled=true,Color=Color3.fromRGB(20,20,24),Visible=false}),
    }
end
local function remove(plr) if dr[plr] then for _,d in pairs(dr[plr]) do d:Remove() end dr[plr]=nil end end

local function getChar(plr)
    local ch = plr.Character; if not ch then return nil end
    local hrp = ch:FindFirstChild("HumanoidRootPart")
    local head = ch:FindFirstChild("Head")
    local hum = ch:FindFirstChildOfClass("Humanoid")
    if not hrp or not head or not hum or hum.Health <= 0 then return nil end
    return ch, hrp, head, hum
end

local function updateESP()
    for plr, d in pairs(dr) do
        local ch, hrp, head, hum = getChar(plr)
        local skip = not ch or plr == LP or not S.esp
        if not skip and S.teamCheck and plr.Team == LP.Team then skip = true end
        if skip then for _,v in pairs(d) do v.Visible=false end
        else
            local hp, on = Camera:WorldToViewportPoint(head.Position)
            local dist = (Camera.CFrame.Position - head.Position).Magnitude
            if not on or dist > S.maxDist then for _,v in pairs(d) do v.Visible=false end
            else
                local tl,o1 = Camera:WorldToViewportPoint(head.Position + Vector3.new(0,0.5,0))
                local br,o2 = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0,2.5,0))
                if o1 and o2 then
                    local x,y = tl.X, tl.Y
                    local w,h = br.X-tl.X, br.Y-tl.Y
                    d.box.Position = Vector2.new(x-w/2,y); d.box.Size = Vector2.new(w,h)
                    d.box.Color = S.boxColor; d.box.Visible = S.showBox
                    d.name.Position = Vector2.new(x,y-16); d.name.Text = plr.Name
                    d.name.Color = S.nameColor; d.name.Visible = S.showName
                    d.dist.Position = Vector2.new(x,y+h+2)
                    d.dist.Text = string.format("%d m", math.floor(dist/3.571))
                    d.dist.Color = S.distColor; d.dist.Visible = S.showDist
                    if S.showHealth then
                        local pct = math.clamp(hum.Health/hum.MaxHealth,0,1)
                        d.hbg.Position = Vector2.new(x+w/2+3,y); d.hbg.Size = Vector2.new(3,h); d.hbg.Visible = true
                        d.hb.Position = Vector2.new(x+w/2+3,y+h*(1-pct)); d.hb.Size = Vector2.new(3,h*pct)
                        d.hb.Color = S.healthColor; d.hb.Visible = true
                    else d.hbg.Visible=false; d.hb.Visible=false end
                end
            end
        end
    end
end

local function getTarget()
    local closest, best = nil, S.fov
    local center = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and (not S.teamCheck or plr.Team ~= LP.Team) then
            local ch, hrp, head, hum = getChar(plr)
            local part = ch and (ch:FindFirstChild(S.targetPart) or head)
            if part then
                local vis = true
                if S.visibleCheck then
                    local p = RaycastParams.new()
                    p.FilterType = Enum.RaycastFilterType.Exclude
                    p.FilterDescendantsInstances = {LP.Character, Camera}
                    local hit = workspace:Raycast(Camera.CFrame.Position, part.Position - Camera.CFrame.Position, p)
                    vis = hit and hit.Instance:IsDescendantOf(ch)
                end
                if vis then
                    local sp, on = Camera:WorldToViewportPoint(part.Position)
                    if on then
                        local dd = (Vector2.new(sp.X,sp.Y) - center).Magnitude
                        if dd < best then best = dd; closest = part end
                    end
                end
            end
        end
    end
    return closest
end

local function updateAim()
    if not S.aim then return end
    local t = getTarget()
    if t then
        local cf = CFrame.new(Camera.CFrame.Position, t.Position)
        Camera.CFrame = Camera.CFrame:Lerp(cf, (1-S.smooth)*0.15)
    end
end

-- Drawing-меню
local open, pos = true, Vector2.new(20,80)
local bg = D("Square",{Size=Vector2.new(240,360),Color=Color3.fromRGB(22,22,28),Filled=true,Visible=true})
local title = D("Text",{Text="br",Size=16,Color=Color3.fromRGB(240,240,245),Outline=true,Visible=true})
local hint = D("Text",{Text="[INS] toggle",Size=11,Color=Color3.fromRGB(140,140,150),Outline=true,Visible=true})
local btns = {}
local function addBtn(name, get, set)
    local t = D("Text",{Text=name,Size=13,Color=Color3.fromRGB(200,200,210),Outline=true,Visible=true})
    table.insert(btns, {t=t,get=get,set=set,name=name})
end
addBtn("ESP", function() return S.esp end, function() S.esp = not S.esp end)
addBtn("Box", function() return S.showBox end, function() S.showBox = not S.showBox end)
addBtn("Name", function() return S.showName end, function() S.showName = not S.showName end)
addBtn("Distance", function() return S.showDist end, function() S.showDist = not S.showDist end)
addBtn("Health", function() return S.showHealth end, function() S.showHealth = not S.showHealth end)
addBtn("Aim", function() return S.aim end, function() S.aim = not S.aim end)
addBtn("TeamCheck", function() return S.teamCheck end, function() S.teamCheck = not S.teamCheck end)
local function layout()
    bg.Position=pos; bg.Visible=open
    title.Position=pos+Vector2.new(10,6); title.Visible=open
    hint.Position=pos+Vector2.new(10,340); hint.Visible=open
    local y = pos.Y+34
    for _,b in ipairs(btns) do
        b.t.Position = Vector2.new(pos.X+12, y)
        b.t.Text = string.format("[%s] %s", b.get() and "x" or " ", b.name)
        b.t.Visible = open
        b.zone = Rect.new(pos.X, y-2, 220, 20)
        y = y + 26
    end
end
layout()
UIS.InputBegan:Connect(function(i,g)
    if g then return end
    if i.KeyCode == Enum.KeyCode.Insert then open = not open; layout() end
    if i.UserInputType == Enum.UserInputType.MouseButton1 and open then
        local mp = UIS:GetMouseLocation()
        for _,b in ipairs(btns) do if b.zone and b.zone:Contains(mp) then b.set(); layout() end end
    end
end)

for _,p in ipairs(Players:GetPlayers()) do if p ~= LP then setup(p) end end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(remove)
RunService.RenderStepped:Connect(function() updateESP(); updateAim() end)
print("[br] loaded")
