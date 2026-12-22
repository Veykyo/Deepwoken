local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local LP = Players.LocalPlayer
local PG = LP:WaitForChild("PlayerGui")
local Accents = game:GetService("ReplicatedStorage"):WaitForChild("Assets"):WaitForChild("NameAccents")

local SAVE_FILE = "AccentNames.json"
local HttpService = game:GetService("HttpService")

local saved = { newName = "", newLB = "", slot = "", gradIndex = 7 }
if type(isfile) == "function" and type(readfile) == "function" and isfile(SAVE_FILE) then
	pcall(function()
		local decoded = HttpService:JSONDecode(readfile(SAVE_FILE))
		if type(decoded) == "table" then
			saved.newName = tostring(decoded.newName or "")
			saved.newLB = tostring(decoded.newLB or decoded.newName or "")
			saved.slot = tostring(decoded.slot or "")
			saved.gradIndex = tonumber(decoded.gradIndex) or 7
		end
	end)
end

local function persistNames()
	if type(writefile) == "function" then
		pcall(function()
			writefile(SAVE_FILE, HttpService:JSONEncode(saved))
		end)
	end
end

local grads = {"Ancient", "EloRank1", "EloRank10", "EloRank1000", "EloRank250", "EloRank50", "IronMax", "Regent", "WRank", "Custom"}
local idx = ((saved.gradIndex - 1) % #grads) + 1
local colors = {Color3.fromRGB(120, 0, 255), Color3.fromRGB(220, 240, 255), Color3.fromRGB(0, 180, 255)}

local charTargets = {}
local lbTargets = {}
local slotTargets = {}
local originalCharText = nil
local originalLBTexts = setmetatable({}, {__mode = "k"})
local originalSlotTexts = setmetatable({}, {__mode = "k"})
local lastAppliedName = saved.newName
local lastAppliedLB = saved.newLB
local lastAppliedSlot = saved.slot
local gradConn = nil

local function loopCol(t)
	local s = (t % 1) * #colors
	local i = math.floor(s) % #colors + 1
	return colors[i]:Lerp(colors[i % #colors + 1], s - math.floor(s))
end

local function collectTargets()
	table.clear(charTargets)
	table.clear(lbTargets)
	table.clear(slotTargets)

	local topbar = PG:FindFirstChild("TopbarGui")
	local infoFrame = topbar and topbar:FindFirstChild("Container") and topbar.Container:FindFirstChild("InfoFrame")
	if infoFrame then
		for _, v in ipairs(infoFrame:GetChildren()) do
			if v.Name == "CharacterInfo" then
				local charLbl = v:FindFirstChild("Character")
				if charLbl and charLbl:IsA("TextLabel") and charLbl.Text ~= "" then
					if not originalCharText then
						originalCharText = charLbl.Text
					end
					table.insert(charTargets, charLbl)
				end

				local slotLbl = v:FindFirstChild("Slot") or v:FindFirstChild("SlotName") or v:FindFirstChild("SlotLabel")
				if slotLbl and slotLbl:IsA("TextLabel") then
					if originalSlotTexts[slotLbl] == nil then
						originalSlotTexts[slotLbl] = slotLbl.Text
					end
					table.insert(slotTargets, slotLbl)
				end
			end
		end
	end

	local lb = PG:FindFirstChild("LeaderboardGui")
	local lbScroll = lb and lb:FindFirstChild("MainFrame") and lb.MainFrame:FindFirstChild("ScrollingFrame")
	if lbScroll then
		for _, v in ipairs(lbScroll:GetChildren()) do
			local inner = v:FindFirstChild("PlayerFrame")
			local pLbl = inner and inner:FindFirstChild("Player")
			if v.Name == "PlayerFrame" and pLbl and pLbl:IsA("TextLabel") then
				local txt = pLbl.Text
				local matchByCache = originalLBTexts[pLbl] ~= nil
				local matchByChar = originalCharText and txt:find(originalCharText, 1, true)
				local matchBySaved = saved.newLB ~= "" and txt:find(saved.newLB, 1, true)
				local matchByLastLB = lastAppliedLB ~= "" and txt:find(lastAppliedLB, 1, true)
				local matchByLastName = lastAppliedName ~= "" and txt:find(lastAppliedName, 1, true)
				local matchByPlayer = txt:find(LP.Name, 1, true) or txt:find(LP.DisplayName, 1, true)
				if matchByCache or matchByChar or matchBySaved or matchByLastLB or matchByLastName or matchByPlayer then
					if originalLBTexts[pLbl] == nil then
						originalLBTexts[pLbl] = txt
					end
					table.insert(lbTargets, pLbl)
				end

				if inner then
					local lbSlot = inner:FindFirstChild("Slot") or inner:FindFirstChild("SlotName")
					if lbSlot and lbSlot:IsA("TextLabel") and (matchByCache or matchByChar or matchBySaved or matchByLastLB or matchByLastName or matchByPlayer) then
						if originalSlotTexts[lbSlot] == nil then
							originalSlotTexts[lbSlot] = lbSlot.Text
						end
						table.insert(slotTargets, lbSlot)
					end
				end
			end
		end
	end
end

local function applyNames()
	collectTargets()

	local charText = saved.newName ~= "" and saved.newName or originalCharText
	if charText then
		for _, lbl in ipairs(charTargets) do
			lbl.Text = charText
			lbl:SetAttribute("CharacterName", charText)
			if saved.slot ~= "" then
				lbl:SetAttribute("Slot", saved.slot)
			elseif lastAppliedSlot ~= "" then
				lbl:SetAttribute("Slot", nil)
			end
		end
	end

	for _, lbl in ipairs(lbTargets) do
		local lbText = saved.newLB ~= "" and saved.newLB
			or (saved.newName ~= "" and saved.newName)
			or originalLBTexts[lbl]
			or LP.DisplayName
			or LP.Name
		if lbText then
			lbl.Text = lbText
			lbl:SetAttribute("CharacterName", lbText)
			if saved.slot ~= "" then
				lbl:SetAttribute("Slot", saved.slot)
			elseif lastAppliedSlot ~= "" then
				lbl:SetAttribute("Slot", nil)
			end
		end
	end

	for _, lbl in ipairs(slotTargets) do
		local slotText = saved.slot ~= "" and saved.slot or originalSlotTexts[lbl]
		if slotText then
			lbl.Text = slotText
		end
	end

	lastAppliedName = saved.newName
	lastAppliedLB = saved.newLB
	lastAppliedSlot = saved.slot
end

local function setGrad(name)
	if gradConn then gradConn:Disconnect(); gradConn = nil end

	local allTargets = {}
	for _, lbl in ipairs(charTargets) do table.insert(allTargets, lbl) end
	for _, lbl in ipairs(lbTargets) do table.insert(allTargets, lbl) end

	local custom = {}
	for _, lbl in ipairs(allTargets) do
		local old = lbl:FindFirstChildWhichIsA("UIGradient")
		if old then old:Destroy() end
		if name == "Custom" then
			table.insert(custom, Instance.new("UIGradient", lbl))
		elseif Accents:FindFirstChild(name) then
			Accents[name]:Clone().Parent = lbl
		end
	end

	if #custom > 0 then
		local t = 0
		gradConn = RS.RenderStepped:Connect(function(dt)
			t += dt * 0.45
			local seq = ColorSequence.new({
				ColorSequenceKeypoint.new(0, loopCol(-t)),
				ColorSequenceKeypoint.new(0.25, loopCol(0.25 - t)),
				ColorSequenceKeypoint.new(0.5, loopCol(0.5 - t)),
				ColorSequenceKeypoint.new(0.75, loopCol(0.75 - t)),
				ColorSequenceKeypoint.new(1, loopCol(1 - t))
			})
			for _, g in ipairs(custom) do
				if g.Parent then g.Color = seq end
			end
		end)
	end
end

applyNames()
setGrad(grads[idx])

if PG:FindFirstChild("AccentControlsGui") then PG.AccentControlsGui:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "AccentControlsGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = PG

local setBtn = Instance.new("TextButton")
setBtn.Size = UDim2.new(0, 118, 0, 30)
setBtn.Position = UDim2.new(0, 82, 1, -50)
setBtn.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
setBtn.BackgroundTransparency = 0.2
setBtn.TextColor3 = Color3.new(1, 1, 1)
setBtn.Font = Enum.Font.GothamBold
setBtn.TextSize = 12
setBtn.Text = "Set Names"
setBtn.Parent = gui
Instance.new("UICorner", setBtn).CornerRadius = UDim.new(0, 6)

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 270, 0, 234)
panel.Position = UDim2.new(0, 82, 1, -292)
panel.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)

local nameBox = Instance.new("TextBox")
nameBox.Size = UDim2.new(1, -20, 0, 32)
nameBox.Position = UDim2.new(0, 10, 0, 12)
nameBox.BackgroundColor3 = Color3.fromRGB(48, 48, 48)
nameBox.TextColor3 = Color3.new(1, 1, 1)
nameBox.PlaceholderText = "New Name (Topbar)"
nameBox.Text = saved.newName
nameBox.ClearTextOnFocus = false
nameBox.Font = Enum.Font.Gotham
nameBox.TextSize = 13
nameBox.Parent = panel
Instance.new("UICorner", nameBox).CornerRadius = UDim.new(0, 6)

local lbBox = Instance.new("TextBox")
lbBox.Size = UDim2.new(1, -20, 0, 32)
lbBox.Position = UDim2.new(0, 10, 0, 52)
lbBox.BackgroundColor3 = Color3.fromRGB(48, 48, 48)
lbBox.TextColor3 = Color3.new(1, 1, 1)
lbBox.PlaceholderText = "New Leaderboard Name (or same)"
lbBox.Text = saved.newLB
lbBox.ClearTextOnFocus = false
lbBox.Font = Enum.Font.Gotham
lbBox.TextSize = 13
lbBox.Parent = panel
Instance.new("UICorner", lbBox).CornerRadius = UDim.new(0, 6)

local gradBtn = Instance.new("TextButton")
gradBtn.Size = UDim2.new(1, -20, 0, 32)
gradBtn.Position = UDim2.new(0, 10, 0, 92)
gradBtn.BackgroundColor3 = Color3.fromRGB(52, 52, 62)
gradBtn.TextColor3 = Color3.new(1, 1, 1)
gradBtn.Font = Enum.Font.GothamBold
gradBtn.TextSize = 13
gradBtn.Text = "Grad: " .. grads[idx]
gradBtn.Parent = panel
Instance.new("UICorner", gradBtn).CornerRadius = UDim.new(0, 6)

local slotBox = Instance.new("TextBox")
slotBox.Size = UDim2.new(1, -20, 0, 32)
slotBox.Position = UDim2.new(0, 10, 0, 132)
slotBox.BackgroundColor3 = Color3.fromRGB(48, 48, 48)
slotBox.TextColor3 = Color3.new(1, 1, 1)
slotBox.PlaceholderText = "Slot (e.g. Slot 1)"
slotBox.Text = saved.slot
slotBox.ClearTextOnFocus = false
slotBox.Font = Enum.Font.Gotham
slotBox.TextSize = 13
slotBox.Parent = panel
Instance.new("UICorner", slotBox).CornerRadius = UDim.new(0, 6)

local applyBtn = Instance.new("TextButton")
applyBtn.Size = UDim2.new(0.5, -14, 0, 34)
applyBtn.Position = UDim2.new(0, 10, 1, -46)
applyBtn.BackgroundColor3 = Color3.fromRGB(0, 145, 220)
applyBtn.TextColor3 = Color3.new(1, 1, 1)
applyBtn.Font = Enum.Font.GothamBold
applyBtn.TextSize = 13
applyBtn.Text = "Apply"
applyBtn.Parent = panel
Instance.new("UICorner", applyBtn).CornerRadius = UDim.new(0, 6)

local clearBtn = Instance.new("TextButton")
clearBtn.Size = UDim2.new(0.5, -14, 0, 34)
clearBtn.Position = UDim2.new(0.5, 4, 1, -46)
clearBtn.BackgroundColor3 = Color3.fromRGB(90, 55, 55)
clearBtn.TextColor3 = Color3.new(1, 1, 1)
clearBtn.Font = Enum.Font.GothamBold
clearBtn.TextSize = 13
clearBtn.Text = "Reset"
clearBtn.Parent = panel
Instance.new("UICorner", clearBtn).CornerRadius = UDim.new(0, 6)

setBtn.MouseButton1Click:Connect(function()
	collectTargets()
	if nameBox.Text == "" and originalCharText then
		nameBox.PlaceholderText = "Current: " .. originalCharText
	end
	panel.Visible = not panel.Visible
end)

gradBtn.MouseButton1Click:Connect(function()
	idx = (idx % #grads) + 1
	saved.gradIndex = idx
	persistNames()
	applyNames()
	setGrad(grads[idx])
	gradBtn.Text = "Grad: " .. grads[idx]
end)

applyBtn.MouseButton1Click:Connect(function()
	saved.newName = nameBox.Text:match("^%s*(.-)%s*$") or ""
	saved.newLB = lbBox.Text:match("^%s*(.-)%s*$") or ""
	saved.slot = slotBox.Text:match("^%s*(.-)%s*$") or ""
	saved.gradIndex = idx
	persistNames()
	applyNames()
	setGrad(grads[idx])
	panel.Visible = false
end)

clearBtn.MouseButton1Click:Connect(function()
	saved.newName = ""
	saved.newLB = ""
	saved.slot = ""
	nameBox.Text = ""
	lbBox.Text = ""
	slotBox.Text = ""
	persistNames()
	applyNames()
	setGrad(grads[idx])
end)

LP.CharacterAdded:Connect(function()
	task.wait(1)
	applyNames()
	setGrad(grads[idx])
end)
