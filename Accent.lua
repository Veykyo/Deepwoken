-- To make it work change "YourSlotName" to whatever your current slot name is
-- "YourNewName" is what you set your new name as
-- Do the same for "YourLB" and "YourNewLB"
-- The "29X|Q2 " etc is the slot info if it wasn't obvious enough, you can change it



local RS = game:GetService("RunService")
local PG = game:GetService("Players").LocalPlayer.PlayerGui
local Accents = game:GetService("ReplicatedStorage").Assets.NameAccents

local oldChar, newChar, newSlot = "YourSlotName", "YourNewName", "29:X|Q2 [Lv.21]"
local oldLB, newLB = "YourLB", "YourNewLB"

local grads = {"Ancient", "EloRank1", "EloRank10", "EloRank1000", "EloRank250", "EloRank50", "IronMax", "Regent", "WRank", "Custom"}
local idx, targets, conn = 7, {}, nil
local colors = {Color3.fromRGB(120, 0, 255), Color3.fromRGB(220, 240, 255), Color3.fromRGB(0, 180, 255)}

local function loopCol(t)
    local s = (t % 1) * #colors
    local i = math.floor(s) % #colors + 1
    return colors[i]:Lerp(colors[i % #colors + 1], s - math.floor(s))
end

local function setGrad(name)
    if conn then conn:Disconnect() conn = nil end
    local custom = {}
    for _, lbl in ipairs(targets) do
        local old = lbl:FindFirstChildWhichIsA("UIGradient")
        if old then old:Destroy() end
        if name == "Custom" then
            local g = Instance.new("UIGradient", lbl)
            table.insert(custom, g)
        elseif Accents:FindFirstChild(name) then
            Accents[name]:Clone().Parent = lbl
        end
    end
    if #custom > 0 then
        local t = 0
        conn = RS.RenderStepped:Connect(function(dt)
            t += dt * 0.45
            local seq = ColorSequence.new({
                ColorSequenceKeypoint.new(0, loopCol(-t)), ColorSequenceKeypoint.new(0.25, loopCol(0.25 - t)),
                ColorSequenceKeypoint.new(0.5, loopCol(0.5 - t)), ColorSequenceKeypoint.new(0.75, loopCol(0.75 - t)),
                ColorSequenceKeypoint.new(1, loopCol(1 - t))
            })
            for _, g in ipairs(custom) do if g.Parent then g.Color = seq end end
        end)
    end
end

for _, v in ipairs(PG.TopbarGui.Container.InfoFrame:GetChildren()) do
    if v.Name == "CharacterInfo" and v.Character.Text == oldChar then
        table.insert(targets, v.Character)
        v.Character.Text = newChar
        v.Character:SetAttribute("CharacterName", newChar)
        local sg = v.Slot:FindFirstChildWhichIsA("UIGradient")
        if sg then sg:Destroy() end
        v.Slot.Text = newSlot
        v.Slot:SetAttribute("CharacterName", newSlot)
    end
end

for _, v in ipairs(PG.LeaderboardGui.MainFrame.ScrollingFrame:GetChildren()) do
    if v.Name == "PlayerFrame" and v.PlayerFrame.Player.Text == oldLB then
        local p = v.PlayerFrame.Player
        table.insert(targets, p)
        p.Text = newLB
        p:SetAttribute("CharacterName", newLB)
    end
end

setGrad(grads[idx])

if PG:FindFirstChild("GradientCycleGui") then PG.GradientCycleGui:Destroy() end
local gui = Instance.new("ScreenGui", PG)
gui.Name, gui.ResetOnSpawn = "GradientCycleGui", false

local btn = Instance.new("TextButton", gui)
btn.Size, btn.Position = UDim2.new(0, 140, 0, 28), UDim2.new(0, 12, 0, 80)
btn.BackgroundColor3, btn.BackgroundTransparency = Color3.fromRGB(25, 25, 25), 0.25
btn.BorderColor3, btn.TextColor3, btn.TextSize, btn.Font = Color3.fromRGB(100, 100, 100), Color3.new(1, 1, 1), 13, Enum.Font.Gotham
btn.Text = "Grad: " .. grads[idx]

btn.MouseButton1Click:Connect(function()
    if #targets == 0 then return end
    idx = (idx % #grads) + 1
    setGrad(grads[idx])
    btn.Text = "Grad: " .. grads[idx]
end)
