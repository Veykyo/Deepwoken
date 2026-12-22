local sharedEnv = (type(getgenv) == "function" and getgenv()) or _G
sharedEnv.__RobCatalogRunGeneration = (sharedEnv.__RobCatalogRunGeneration or 0) + 1
local thisRunGeneration = sharedEnv.__RobCatalogRunGeneration

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local AvatarEditorService = game:GetService("AvatarEditorService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local AssetService = game:GetService("AssetService")

local AutoSavedOutfit = nil
local isRestoringOutfit = false
local restoreGeneration = 0
local animationSlots
local bodyBundleAutoRestoreState = nil
local bodyBundleApplySelected = nil
local restoreSavedAnimationSlots = nil
local equippedLayeredItems = {}
local pendingDynamicHeadRestore = nil
sharedEnv.__RobCatalogSessionCustomMusicTracks = sharedEnv.__RobCatalogSessionCustomMusicTracks or {}

local SETTINGS_FILE = "RobCatalogSettings.json"
local OUTFITS_FILE = "RobCatalogOutfits.json"

local Settings = {
	AutoLoad = true
}

local SavedOutfits = {}

if isfile and isfile(SETTINGS_FILE) then
	pcall(function()
		Settings = HttpService:JSONDecode(readfile(SETTINGS_FILE))
	end)
end

if isfile and isfile(OUTFITS_FILE) then
	pcall(function()
		SavedOutfits = HttpService:JSONDecode(readfile(OUTFITS_FILE))
	end)
end

local FAVORITES_FILE = "RobCatalogFavorites.json"
local Favorites = {}
if isfile and isfile(FAVORITES_FILE) then
    pcall(function()
        local decoded = HttpService:JSONDecode(readfile(FAVORITES_FILE))
        if type(decoded) == "table" then Favorites = decoded end
    end)
end
local function SaveFavorites()
    if writefile then
        pcall(function() writefile(FAVORITES_FILE, HttpService:JSONEncode(Favorites)) end)
    end
end
local FAVORITE_ON_IMAGE = "rbxassetid://100050610003573"
local FAVORITE_OFF_IMAGE = "rbxassetid://105601623680776"

local function SaveSettings()
	if writefile then
		writefile(SETTINGS_FILE,HttpService:JSONEncode(Settings))
	end
end

local function SaveOutfits()
	if writefile then
		writefile(OUTFITS_FILE,HttpService:JSONEncode(SavedOutfits))
	end
end

local player = Players.LocalPlayer
local previousGui = player:FindFirstChildOfClass("PlayerGui") and player.PlayerGui:FindFirstChild("Rob's Catalog Avatar Creator")
if previousGui then previousGui:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "Rob's Catalog Avatar Creator"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player.PlayerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 580, 0, 340)
frame.Position = UDim2.new(0.5, -290, 0.5, -170)
frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
frame.BorderSizePixel = 0
frame.Active = true
frame.Visible = true
frame.Parent = gui
local DEFAULT_FRAME_SIZE = UDim2.new(0, 580, 0, 340)
local SPECIAL_TAB_ACTIVE = false

local corner = Instance.new("UICorner", frame)
corner.CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 44)
title.Position = UDim2.new(0, 0, 0, 0)
title.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
title.Text = "Rob's Catalog Avatar Creator"
title.Font = Enum.Font.GothamBold
title.TextSize = 20
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Parent = frame

local titleCorner = Instance.new("UICorner", title)
titleCorner.CornerRadius = UDim.new(0, 8)

local closeBtn = Instance.new("TextButton")
closeBtn.Text = "X"
closeBtn.Size = UDim2.new(0, 54, 1, 0)
closeBtn.Position = UDim2.new(1, -54, 0, 0)
closeBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 20
closeBtn.Parent = title

local closeCorner = Instance.new("UICorner", closeBtn)
closeCorner.CornerRadius = UDim.new(0, 6)

local searchBar = Instance.new("TextBox")
searchBar.Size = UDim2.new(0.55,0,0,30)
searchBar.Position = UDim2.new(0.15, 0, 0, 50)
searchBar.PlaceholderText = "Search catalog items..."
searchBar.Text = ""
searchBar.Visible = false
searchBar.TextColor3 = Color3.fromRGB(255, 255, 255)
searchBar.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
searchBar.Font = Enum.Font.Gotham
searchBar.TextSize = 14
searchBar.Parent = frame

local searchCorner = Instance.new("UICorner", searchBar)
searchCorner.CornerRadius = UDim.new(0, 6)

local clearSearchBtn = Instance.new("TextButton")
clearSearchBtn.Text = "✖"
clearSearchBtn.Visible = false
clearSearchBtn.Size = UDim2.new(0, 30, 0, 30)
clearSearchBtn.Position = UDim2.new(0.70, 4, 0, 50)
clearSearchBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
clearSearchBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
clearSearchBtn.Font = Enum.Font.GothamBold
clearSearchBtn.TextSize = 16
clearSearchBtn.Parent = frame

local clearSearchCorner = Instance.new("UICorner", clearSearchBtn)
clearSearchCorner.CornerRadius = UDim.new(0, 6)

local function makeDedicatedSearchBox(name, placeholder)
    local box = Instance.new("TextBox")
    box.Name = name
    box.Size = UDim2.new(0.55, 0, 0, 30)
    box.Position = UDim2.new(0.15, 0, 0, 50)
    box.PlaceholderText = placeholder
    box.Text = ""
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    box.Font = Enum.Font.Gotham
    box.TextSize = 14
    box.Visible = false
    box.Parent = frame
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
    local clear = Instance.new("TextButton")
    clear.Name = name .. "Clear"
    clear.Text = "✖"
    clear.Size = UDim2.new(0, 30, 0, 30)
    clear.Position = UDim2.new(0.70, 4, 0, 50)
    clear.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    clear.TextColor3 = Color3.fromRGB(255, 255, 255)
    clear.Font = Enum.Font.GothamBold
    clear.TextSize = 16
    clear.Visible = false
    clear.Parent = frame
    Instance.new("UICorner", clear).CornerRadius = UDim.new(0, 6)
    clear.MouseButton1Click:Connect(function() box.Text = "" end)
    return box, clear
end

local bodyBundleSearchBar, bodyBundleClearSearchBtn = makeDedicatedSearchBox("BodyBundleSearchBox", "Search body bundles...")
local dynamicHeadSearchBar, dynamicHeadClearSearchBtn = makeDedicatedSearchBox("DynamicHeadSearchBox", "Search dynamic heads...")
local layeredClothingSearchBar, layeredClothingClearSearchBtn = makeDedicatedSearchBox("LayeredClothingSearchBox", "Search layered clothing...")
local catalogSearchBar, catalogClearSearchBtn = makeDedicatedSearchBox("CatalogSearchBox", "Search catalog items...")

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(0.72,0,1,-132)
scroll.Position = UDim2.new(0.27,0,0,128)
scroll.BackgroundTransparency = 1
scroll.ScrollBarThickness = 6
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = frame

local welcomeUI = {}
welcomeUI.panel = Instance.new("Frame")
welcomeUI.panel.Name = "CatalogWelcomePanel"
welcomeUI.panel.Size = scroll.Size
welcomeUI.panel.Position = scroll.Position
welcomeUI.panel.BackgroundTransparency = 1
welcomeUI.panel.Visible = false
welcomeUI.panel.ZIndex = 5
welcomeUI.panel.Parent = frame
welcomeUI.title = Instance.new("TextLabel")
welcomeUI.title.Name = "WelcomeTitle"
welcomeUI.title.Size = UDim2.new(1, -24, 0, 64)
welcomeUI.title.Position = UDim2.new(0, 12, 0.5, -48)
welcomeUI.title.BackgroundTransparency = 1
welcomeUI.title.Text = "Welcome to Rob's Catalog Avatar Creator! (Inspired by Catalog Avatar Creator)"
welcomeUI.title.TextColor3 = Color3.new(1, 1, 1)
welcomeUI.title.Font = Enum.Font.GothamBold
welcomeUI.title.TextSize = 19
welcomeUI.title.TextWrapped = true
welcomeUI.title.TextXAlignment = Enum.TextXAlignment.Center
welcomeUI.title.TextYAlignment = Enum.TextYAlignment.Center
welcomeUI.title.ZIndex = 6
welcomeUI.title.Parent = welcomeUI.panel
welcomeUI.subtitle = Instance.new("TextLabel")
welcomeUI.subtitle.Name = "WelcomeSubtitle"
welcomeUI.subtitle.Size = UDim2.new(1, -24, 0, 32)
welcomeUI.subtitle.Position = UDim2.new(0, 12, 0.5, 20)
welcomeUI.subtitle.BackgroundTransparency = 1
welcomeUI.subtitle.Text = "Select a tab to customize your Avatar"
welcomeUI.subtitle.TextColor3 = Color3.fromRGB(195, 195, 195)
welcomeUI.subtitle.Font = Enum.Font.Gotham
welcomeUI.subtitle.TextSize = 15
welcomeUI.subtitle.TextWrapped = true
welcomeUI.subtitle.TextXAlignment = Enum.TextXAlignment.Center
welcomeUI.subtitle.ZIndex = 6
welcomeUI.subtitle.Parent = welcomeUI.panel

local emptyState = Instance.new("Frame")
emptyState.Name = "CatalogEmptyState"
emptyState.BackgroundTransparency = 1
emptyState.Size = UDim2.new(0, 240, 0, 220)
emptyState.AnchorPoint = Vector2.new(0.5, 0.5)
                                                                                     
emptyState.Position = UDim2.new(0.63, 0, 0.67, 0)
emptyState.Visible = false
emptyState.ZIndex = 15
emptyState.Parent = frame
local emptyImage = Instance.new("ImageLabel")
emptyImage.Size = UDim2.new(0, 142, 0, 142)
emptyImage.AnchorPoint = Vector2.new(0.5, 0)
emptyImage.Position = UDim2.new(0.5, 0, 0, 0)
emptyImage.BackgroundTransparency = 1
emptyImage.Image = "rbxassetid://17774470907"
emptyImage.ScaleType = Enum.ScaleType.Fit
emptyImage.ZIndex = 16
emptyImage.Parent = emptyState
local emptyText = Instance.new("TextLabel")
emptyText.Size = UDim2.new(1, -12, 0, 66)
emptyText.AnchorPoint = Vector2.new(0.5, 0)
emptyText.Position = UDim2.new(0.5, 0, 0, 148)
emptyText.BackgroundTransparency = 1
emptyText.Text = "Couldn't find accessory"
emptyText.TextWrapped = true
emptyText.TextColor3 = Color3.new(1, 1, 1)
emptyText.Font = Enum.Font.GothamBold
emptyText.TextSize = 15
emptyText.TextXAlignment = Enum.TextXAlignment.Center
emptyText.TextYAlignment = Enum.TextYAlignment.Top
emptyText.ZIndex = 16
emptyText.Parent = emptyState

local wearingFrame = Instance.new("Frame")
wearingFrame.Size = UDim2.new(0.24,0,1,-132)
wearingFrame.Position = UDim2.new(0.01,0,0,128)
wearingFrame.BackgroundColor3 = Color3.fromRGB(35,35,35)
wearingFrame.Parent = frame
wearingFrame.ClipsDescendants = true
Instance.new("UICorner",wearingFrame)

local currentAssetType
local currentIsLayeredClothingTab = false

local avatarAssetTypeByName = {}
pcall(function()
    for _, enumItem in ipairs(Enum.AvatarAssetType:GetEnumItems()) do
        avatarAssetTypeByName[enumItem.Name] = enumItem
    end
end)
local function getAvatarAssetType(name)
    return avatarAssetTypeByName[name]
end
local layeredClothingTypeNames = {
    "JacketAccessory", "SweaterAccessory", "PantsAccessory", "ShortsAccessory",
    "DressSkirtAccessory", "TShirtAccessory", "ShirtAccessory"
}
local layeredClothingAssetTypes = {}
for _, typeName in ipairs(layeredClothingTypeNames) do
    local enumType = getAvatarAssetType(typeName)
    if enumType then table.insert(layeredClothingAssetTypes, enumType) end
end
local function makeLayeredCategoryItems()
    local labels = {
        JacketAccessory="Jackets", SweaterAccessory="Sweaters", PantsAccessory="Pants",
        ShortsAccessory="Shorts", DressSkirtAccessory="Dress/Skirts",
        TShirtAccessory="T-Shirts", ShirtAccessory="Shirts"
    }
    local widths = {JacketAccessory=90, SweaterAccessory=95, PantsAccessory=80,
        ShortsAccessory=85, DressSkirtAccessory=115, TShirtAccessory=95, ShirtAccessory=80}
    local items = {}
    for _, typeName in ipairs(layeredClothingTypeNames) do
        local enumType = getAvatarAssetType(typeName)
        if enumType then table.insert(items, {labels[typeName], {_layered=enumType}, widths[typeName]}) end
    end
    return items
end
local function isLayeredClothingAssetType(assetType)
    for _, enumType in ipairs(layeredClothingAssetTypes) do
        if assetType == enumType then return true end
    end
    return false
end

local function getSearchBoxForTab(assetType)
    if assetType == "Anim Packs" then return searchBar end
    if currentIsLayeredClothingTab then return layeredClothingSearchBar end
    if assetType == "Body Bundles" then return bodyBundleSearchBar end
    if assetType == Enum.AvatarAssetType.DynamicHead then return dynamicHeadSearchBar end
    if typeof(assetType) == "EnumItem" then return catalogSearchBar end
    return nil
end

local function getSearchClearButtonForTab(assetType)
    if assetType == "Anim Packs" then return clearSearchBtn end
    if currentIsLayeredClothingTab then return layeredClothingClearSearchBtn end
    if assetType == "Body Bundles" then return bodyBundleClearSearchBtn end
    if assetType == Enum.AvatarAssetType.DynamicHead then return dynamicHeadClearSearchBtn end
    if typeof(assetType) == "EnumItem" then return catalogClearSearchBtn end
    return nil
end

local function updateSearchControls()
    local boxes = {searchBar, bodyBundleSearchBar, dynamicHeadSearchBar, layeredClothingSearchBar, catalogSearchBar}
    local clears = {clearSearchBtn, bodyBundleClearSearchBtn, dynamicHeadClearSearchBtn, layeredClothingClearSearchBtn, catalogClearSearchBtn}
    local activeBox = getSearchBoxForTab(currentAssetType)
    local activeClear = getSearchClearButtonForTab(currentAssetType)
    for _, box in ipairs(boxes) do box.Visible = box == activeBox end
    for _, clear in ipairs(clears) do clear.Visible = clear == activeClear end
    if activeBox then
        activeBox.PlaceholderText = currentIsLayeredClothingTab and "Search layered clothing..." or (currentAssetType == "Anim Packs" and "Search animation packs..." or (currentAssetType == "Body Bundles" and "Search body bundles..." or (currentAssetType == Enum.AvatarAssetType.DynamicHead and "Search dynamic heads..." or "Search catalog items...")))
        activeBox.ZIndex = 20
        activeBox.Position = UDim2.new(0.15, 0, 0, 50)
        activeBox.Size = UDim2.new(0.55, 0, 0, 30)
        activeBox.TextEditable = true
    end
    if activeClear then
        activeClear.ZIndex = 21
        activeClear.Position = UDim2.new(0.70, 4, 0, 50)
    end
end

local function isSearchableCatalogTab(assetType)
    return assetType == "Anim Packs"
        or currentIsLayeredClothingTab
        or assetType == "Body Bundles"
        or assetType == Enum.AvatarAssetType.DynamicHead
        or typeof(assetType) == "EnumItem"
end

local function getSearchPlaceholder(assetType)
    if assetType == "Anim Packs" then return "Search animation packs..." end
    if currentIsLayeredClothingTab then return "Search layered clothing..." end
    if assetType == "Body Bundles" then return "Search body bundles..." end
    if assetType == Enum.AvatarAssetType.DynamicHead then return "Search dynamic heads..." end
    return "Search catalog items..."
end

local function setSpecialTabLayout(enabled)
    SPECIAL_TAB_ACTIVE = enabled
    if scroll and scroll.Parent ~= frame then scroll.Parent = frame end
    if scroll then
        scroll.Visible = true
        scroll.ScrollingEnabled = true
        scroll.ScrollBarThickness = 6
        scroll.ScrollingDirection = Enum.ScrollingDirection.Y
    end
    local searchableTab = isSearchableCatalogTab(currentAssetType)
    updateSearchControls()
    if enabled then
        wearingFrame.Visible = false
        scroll.Position = UDim2.new(0, 8, 0, 128)
        scroll.Size = UDim2.new(1, -16, 1, -136)
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
    else
        frame.Size = DEFAULT_FRAME_SIZE
        frame.Position = UDim2.new(0.5, -290, 0.5, -170)
        updateSearchControls()
        searchBar.Position = UDim2.new(0.15, 0, 0, 50)
        searchBar.Size = UDim2.new(0.55, 0, 0, 30)
        clearSearchBtn.Position = UDim2.new(0.70, 4, 0, 50)
        wearingFrame.Visible = true
        scroll.Position = UDim2.new(0.27, 0, 0, 128)
        scroll.Size = UDim2.new(0.72, 0, 1, -132)
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    end
end

do
local wearingBackground = Instance.new("ImageLabel")
wearingBackground.Name = "WearingViewportBackground"
wearingBackground.Size = UDim2.new(1, -10, 0, 118)
wearingBackground.Position = UDim2.new(0, 5, 0, 5)
wearingBackground.BackgroundTransparency = 1
wearingBackground.Image = "rbxassetid://13227444067"
wearingBackground.ScaleType = Enum.ScaleType.Crop
wearingBackground.ZIndex = 1
wearingBackground.Parent = wearingFrame
Instance.new("UICorner", wearingBackground).CornerRadius = UDim.new(0, 6)
end

local wearingViewport = Instance.new("ViewportFrame")
wearingViewport.Name = "CurrentAvatarViewport"
wearingViewport.Size = UDim2.new(1,-10,0,118)
wearingViewport.Position = UDim2.new(0,5,0,5)
wearingViewport.BackgroundTransparency = 1
wearingViewport.ZIndex = 2
wearingViewport.Ambient = Color3.fromRGB(190,190,190)
wearingViewport.LightColor = Color3.fromRGB(255,255,255)
wearingViewport.Active = true
wearingViewport.Parent = wearingFrame
Instance.new("UICorner",wearingViewport).CornerRadius = UDim.new(0,6)
local wearingWorld = Instance.new("WorldModel")
wearingWorld.Parent = wearingViewport
local wearingCamera = Instance.new("Camera")
wearingCamera.FieldOfView = 35
wearingCamera.Parent = wearingViewport
wearingViewport.CurrentCamera = wearingCamera
local wearingCameraState = {yaw = 0, dragInput = nil, dragX = nil}
local wearingPreviewModel = nil
local wearingViewportRefreshGeneration = 0

local wearingTitle = Instance.new("TextLabel")
wearingTitle.Size = UDim2.new(1,0,0,24)
wearingTitle.Position = UDim2.new(0,0,0,126)
wearingTitle.BackgroundTransparency = 1
wearingTitle.Text = "Wearing"
wearingTitle.Font = Enum.Font.GothamBold
wearingTitle.TextSize = 16
wearingTitle.TextColor3 = Color3.new(1,1,1)
wearingTitle.Parent = wearingFrame

local wearingScroll = Instance.new("ScrollingFrame")
wearingScroll.Size = UDim2.new(1,-10,1,-158)
wearingScroll.Position = UDim2.new(0,5,0,152)
wearingScroll.BackgroundTransparency = 1
wearingScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
wearingScroll.ScrollBarThickness = 5
wearingScroll.Parent = wearingFrame

local function positionWearingCamera()
    if not wearingPreviewModel then return end
    local boxCFrame, boxSize = wearingPreviewModel:GetBoundingBox()
    local center = boxCFrame.Position + Vector3.new(0, boxSize.Y * 0.04, 0)
    local distance = math.max(boxSize.X, boxSize.Y, boxSize.Z) * 1.8
    local cameraOrbit = CFrame.Angles(0, math.rad(wearingCameraState.yaw), 0)
    local characterFacing = wearingPreviewModel:GetPivot().Rotation
    local cameraOffset = cameraOrbit:VectorToWorldSpace(Vector3.new(0, boxSize.Y * 0.02, distance))
    local cameraPosition = center + characterFacing:VectorToWorldSpace(cameraOffset)
    wearingCamera.CFrame = CFrame.lookAt(cameraPosition, center)
end

local function refreshWearingViewport()
    wearingViewportRefreshGeneration += 1
    local generation = wearingViewportRefreshGeneration
    task.defer(function()
        if generation ~= wearingViewportRefreshGeneration or not wearingViewport.Parent then return end
                                                                                    
        if not wearingFrame.Visible then return end
        if wearingPreviewModel then wearingPreviewModel:Destroy(); wearingPreviewModel = nil end
        wearingWorld:ClearAllChildren()
        local character = player.Character
        if not character then return end
        local oldArchivable = character.Archivable
        character.Archivable = true
        local okClone, clone = pcall(function() return character:Clone() end)
        character.Archivable = oldArchivable
        if not okClone or not clone then return end
        for _, descendant in ipairs(clone:GetDescendants()) do
            if descendant:IsA("Script") or descendant:IsA("LocalScript") or descendant:IsA("ModuleScript") then
                descendant:Destroy()
            elseif descendant:IsA("BasePart") then
                descendant.Anchored = true
                descendant.CanCollide = false
                descendant.CanTouch = false
                descendant.CanQuery = false
            end
        end
        local cloneHumanoid = clone:FindFirstChildOfClass("Humanoid")
        if cloneHumanoid then
            cloneHumanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

            local animator = cloneHumanoid:FindFirstChildOfClass("Animator")
            if animator then
                for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                    pcall(function() track:Stop(0) end)
                end
                animator:Destroy()
            end
            pcall(function() cloneHumanoid.AutoRotate = false end)
        end
        clone.Parent = wearingWorld
        wearingPreviewModel = clone
        positionWearingCamera()
    end)
end

wearingFrame:GetPropertyChangedSignal("Visible"):Connect(function()
    if wearingFrame.Visible then refreshWearingViewport() end
end)

wearingViewport.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        wearingCameraState.dragInput = input
        wearingCameraState.dragX = input.Position.X
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if wearingCameraState.dragInput and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local deltaX = input.Position.X - wearingCameraState.dragX
        wearingCameraState.dragX = input.Position.X
        wearingCameraState.yaw = (wearingCameraState.yaw - deltaX * 0.7) % 360
        positionWearingCamera()
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input == wearingCameraState.dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 then
        wearingCameraState.dragInput = nil
        wearingCameraState.dragX = nil
    end
end)

local wearingLayout = Instance.new("UIListLayout")
wearingLayout.Padding = UDim.new(0,5)
wearingLayout.Parent = wearingScroll

local bundleFrame = Instance.new("Frame")
bundleFrame.Size = UDim2.new(0,250,0,300)
bundleFrame.Position = UDim2.new(.5,-125,.5,-150)
bundleFrame.BackgroundColor3 = Color3.fromRGB(35,35,35)
bundleFrame.Visible = false
bundleFrame.Parent = gui
Instance.new("UICorner",bundleFrame)

local bundleClose = Instance.new("TextButton")
bundleClose.Size = UDim2.new(0,28,0,28)
bundleClose.Position = UDim2.new(1,-33,0,3)
bundleClose.BackgroundColor3 = Color3.fromRGB(180,60,60)
bundleClose.Text = "X"
bundleClose.TextColor3 = Color3.new(1,1,1)
bundleClose.Font = Enum.Font.GothamBold
bundleClose.TextSize = 16
bundleClose.Parent = bundleFrame

Instance.new("UICorner",bundleClose).CornerRadius = UDim.new(0,6)

bundleClose.MouseButton1Click:Connect(function()
	bundleFrame.Visible = false
end)

local bundleTitle = Instance.new("TextLabel")
bundleTitle.Size = UDim2.new(1,0,0,30)
bundleTitle.BackgroundTransparency = 1
bundleTitle.TextColor3 = Color3.new(1,1,1)
bundleTitle.Font = Enum.Font.GothamBold
bundleTitle.TextSize = 18
bundleTitle.Parent = bundleFrame

local bundleScroll = Instance.new("ScrollingFrame")
bundleScroll.Size = UDim2.new(1,-10,1,-40)
bundleScroll.Position = UDim2.new(0,5,0,35)
bundleScroll.BackgroundTransparency = 1
bundleScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
bundleScroll.ScrollBarThickness = 5
bundleScroll.Parent = bundleFrame

local bundleLayout = Instance.new("UIListLayout")
bundleLayout.Padding = UDim.new(0,5)
bundleLayout.Parent = bundleScroll

local categoryScroll = Instance.new("ScrollingFrame")
categoryScroll.Size = UDim2.new(0.98,0,0,36)
categoryScroll.Position = UDim2.new(0.01,0,0,86)
categoryScroll.BackgroundTransparency = 1
categoryScroll.ScrollBarThickness = 4
categoryScroll.ScrollingDirection = Enum.ScrollingDirection.X
categoryScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
categoryScroll.CanvasSize = UDim2.new()
categoryScroll.Parent = frame

local categoryLayout = Instance.new("UIListLayout")
categoryLayout.FillDirection = Enum.FillDirection.Horizontal
categoryLayout.Padding = UDim.new(0,6)
categoryLayout.Parent = categoryScroll

local layout = Instance.new("UIGridLayout")
layout.CellSize = UDim2.new(0,100,0,120)
layout.CellPadding = UDim2.new(0,5,0,5)
layout.Parent = scroll

local bodyFrame = Instance.new("Frame")
bodyFrame.Size = UDim2.new(0.72,0,1,-132)
bodyFrame.Position = UDim2.new(0.27,0,0,128)
bodyFrame.BackgroundTransparency = 1
bodyFrame.Visible = false
bodyFrame.Parent = frame

local bodyScroll = Instance.new("ScrollingFrame")
bodyScroll.Size = UDim2.new(1,0,1,-40)
bodyScroll.BackgroundTransparency = 1
bodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
bodyScroll.ScrollBarThickness = 6
bodyScroll.Parent = bodyFrame

local bodyGrid = Instance.new("UIGridLayout")
bodyGrid.CellSize = UDim2.new(0,50,0,50)
bodyGrid.CellPadding = UDim2.new(0,5,0,5)
bodyGrid.Parent = bodyScroll

local rgbBox = Instance.new("TextBox")
rgbBox.Size = UDim2.new(1,0,0,30)
rgbBox.Position = UDim2.new(0,0,1,-30)
rgbBox.PlaceholderText = "255,255,255"
rgbBox.BackgroundColor3 = Color3.fromRGB(45,45,45)
rgbBox.TextColor3 = Color3.new(1,1,1)
rgbBox.Font = Enum.Font.Gotham
rgbBox.TextSize = 16
rgbBox.Parent = bodyFrame

Instance.new("UICorner",rgbBox)

local catalogPages
local animPackCardIds = {}
local loadMore
local AutoSaveOutfit
local updateWearing
local currentQuery = ""
local catalogAdvancedFilters = {includeOffSale = false, creatorName = "", sortType = "Relevance"}
currentAssetType = Enum.AvatarAssetType.Shirt
local loading = false

local BundlesContainer = game:GetObjects(getcustomasset("RBundles.rbxmx"))[1]

local BodyColors = {
	Color3.fromRGB(255,205,148),
	Color3.fromRGB(255,220,177),
	Color3.fromRGB(255,235,205),
	Color3.fromRGB(242,215,180),
	Color3.fromRGB(224,172,105),
	Color3.fromRGB(198,134,66),
	Color3.fromRGB(161,110,74),
	Color3.fromRGB(120,82,45),
	Color3.fromRGB(90,60,40),
	Color3.fromRGB(60,40,30),

	Color3.fromRGB(255,255,255),
	Color3.fromRGB(220,220,220),
	Color3.fromRGB(170,170,170),
	Color3.fromRGB(100,100,100),
	Color3.fromRGB(0,0,0),

	Color3.fromRGB(255,0,0),
	Color3.fromRGB(255,128,128),
	Color3.fromRGB(255,128,0),
	Color3.fromRGB(255,255,0),
	Color3.fromRGB(128,255,0),
	Color3.fromRGB(0,255,0),
	Color3.fromRGB(0,255,128),
	Color3.fromRGB(0,255,255),
	Color3.fromRGB(0,170,255),
	Color3.fromRGB(0,0,255),
	Color3.fromRGB(128,0,255),
	Color3.fromRGB(255,0,255),
	Color3.fromRGB(255,0,128),

	Color3.fromRGB(139,69,19),
	Color3.fromRGB(210,180,140),
	Color3.fromRGB(128,64,0),
	Color3.fromRGB(64,32,0),

    Color3.fromRGB(242,243,243),
	 Color3.fromRGB(161,165,162),
 	Color3.fromRGB(249,233,153),
 	Color3.fromRGB(215,197,154),
 	Color3.fromRGB(194,218,184),
 	Color3.fromRGB(232,186,200),
 	Color3.fromRGB(128,187,219),
 	Color3.fromRGB(203,132,66),
 	Color3.fromRGB(204,142,105),
 	Color3.fromRGB(196,40,28),
 	Color3.fromRGB(196,112,160),
 	Color3.fromRGB(13,105,172),
 	Color3.fromRGB(245,205,48),
 	Color3.fromRGB(98,71,50),
 	Color3.fromRGB(27,42,53),
 	Color3.fromRGB(109,110,108),
 	Color3.fromRGB(40,127,71),
 	Color3.fromRGB(161,196,140),
 	Color3.fromRGB(243,207,155),
 	Color3.fromRGB(75,151,75),
 	Color3.fromRGB(160,95,53),
 	Color3.fromRGB(193,202,222),
 	Color3.fromRGB(236,236,236),
	 Color3.fromRGB(205,84,75),
	 Color3.fromRGB(193,223,240),
 	Color3.fromRGB(123,182,232),
 	Color3.fromRGB(247,241,141),
 	Color3.fromRGB(180,210,228),
 	Color3.fromRGB(217,133,108),
 	Color3.fromRGB(132,182,141),
	 Color3.fromRGB(248,241,132),
 	Color3.fromRGB(236,232,222),
	 Color3.fromRGB(238,196,182),
 	Color3.fromRGB(218,134,122),
 	Color3.fromRGB(110,153,202),
 	Color3.fromRGB(199,193,183),
 	Color3.fromRGB(107,50,124),
 	Color3.fromRGB(226,155,64),
 	Color3.fromRGB(218,133,65),
 	Color3.fromRGB(0,143,156),
 	Color3.fromRGB(104,92,67),
 	Color3.fromRGB(67,84,147),
	 Color3.fromRGB(191,183,177),
 	Color3.fromRGB(104,116,172),
 	Color3.fromRGB(229,173,200),
 	Color3.fromRGB(199,210,60),
 	Color3.fromRGB(85,165,175),
 	Color3.fromRGB(183,215,213),
 	Color3.fromRGB(164,189,71),
 	Color3.fromRGB(217,228,167),
 	Color3.fromRGB(231,172,88),
 	Color3.fromRGB(211,111,76), 
 	Color3.fromRGB(146,57,120),
	 Color3.fromRGB(234,184,146),
	 Color3.fromRGB(165,165,203),
 	Color3.fromRGB(220,188,129),
 	Color3.fromRGB(174,122,89),
 	Color3.fromRGB(156,163,168),
 	Color3.fromRGB(213,115,61),
 	Color3.fromRGB(216,221,86),
 	Color3.fromRGB(116,134,157),
 	Color3.fromRGB(135,124,144),
 	Color3.fromRGB(224,152,100),
 	Color3.fromRGB(149,138,115),
 	Color3.fromRGB(32,58,86),
}

local originalHeadMesh

task.spawn(function()
	local character = player.Character or player.CharacterAdded:Wait()
	local head = character:WaitForChild("Head")
	sharedEnv.__RobCatalogOriginalHeadPart = head:Clone()
	sharedEnv.__RobCatalogOriginalHeadPart.Name = "Head"

	local mesh = head:FindFirstChildOfClass("SpecialMesh")
	if mesh then
		originalHeadMesh = mesh:Clone()
	end
end)

sharedEnv.__RobCatalogReattachHeadAccessories = function(character, oldHead, newHead)
    for _, accessory in ipairs(character:GetChildren()) do
        if accessory:IsA("Accessory") then
            local handle = accessory:FindFirstChild("Handle")
            if handle and handle:IsA("BasePart") then
                local handleAttachment = handle:FindFirstChildWhichIsA("Attachment", true)
                local matchingAttachment
                if handleAttachment then
                    matchingAttachment = newHead:FindFirstChild(handleAttachment.Name, true)
                    if matchingAttachment and (not matchingAttachment:IsA("Attachment") or not matchingAttachment.Parent:IsA("BasePart")) then
                        matchingAttachment = nil
                    end
                end
                local wasOnOldHead = false
                for _, joint in ipairs(handle:GetChildren()) do
                    if (joint:IsA("Weld") or joint:IsA("WeldConstraint") or joint:IsA("Motor6D")) then
                        local part1 = joint:IsA("WeldConstraint") and joint.Part1 or joint.Part1
                        if part1 == oldHead then wasOnOldHead = true end
                    end
                end
                if matchingAttachment or wasOnOldHead then
                    local relative = oldHead.CFrame:ToObjectSpace(handle.CFrame)
                    for _, joint in ipairs(handle:GetChildren()) do
                        if joint:IsA("Weld") or joint:IsA("WeldConstraint") or joint:IsA("Motor6D") then
                            joint:Destroy()
                        end
                    end
                    local targetPart = matchingAttachment and matchingAttachment.Parent or newHead
                    if matchingAttachment and handleAttachment then
                        handle.CFrame = matchingAttachment.WorldCFrame * handleAttachment.CFrame:Inverse()
                    else
                        handle.CFrame = newHead.CFrame * relative
                    end
                    local weld = Instance.new("WeldConstraint")
                    weld.Name = "CatalogHeadAccessoryWeld"
                    weld.Part0 = handle
                    weld.Part1 = targetPart
                    weld.Parent = handle
                end
            end
        end
    end
end

sharedEnv.__RobCatalogRestoreStandardHead = function(character)
    local oldHead = character and character:FindFirstChild("Head")
    local torso = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
    if not oldHead or not torso or not sharedEnv.__RobCatalogOriginalHeadPart then return false end
    local newHead = sharedEnv.__RobCatalogOriginalHeadPart:Clone()
    newHead.Name = "Head"
    newHead.Anchored = false
    newHead.CanCollide = false
    newHead.CanTouch = false
    newHead.Massless = true
    newHead:SetAttribute("CatalogId", nil)
    newHead:SetAttribute("DisplayName", nil)
    newHead:SetAttribute("DynamicHeadBundleId", nil)
    local oldNeck = character:FindFirstChild("Neck", true)
    local torsoAttachment = torso:FindFirstChild("NeckRigAttachment")
    local headAttachment = newHead:FindFirstChild("NeckRigAttachment")
    local neckC0 = oldNeck and oldNeck:IsA("Motor6D") and oldNeck.C0 or CFrame.new(0, 1, 0)
    local neckC1 = oldNeck and oldNeck:IsA("Motor6D") and oldNeck.C1 or CFrame.new(0, -0.5, 0)
    if torsoAttachment and torsoAttachment:IsA("Attachment") then neckC0 = torsoAttachment.CFrame end
    if headAttachment and headAttachment:IsA("Attachment") then neckC1 = headAttachment.CFrame end
    newHead.CFrame = torso.CFrame * neckC0 * neckC1:Inverse()
    newHead.Parent = character
    local newNeck = Instance.new("Motor6D")
    newNeck.Name = "Neck"
    newNeck.Part0 = torso
    newNeck.Part1 = newHead
    newNeck.C0 = neckC0
    newNeck.C1 = neckC1
    newNeck.Parent = torso
    sharedEnv.__RobCatalogReattachHeadAccessories(character, oldHead, newHead)
    if oldNeck and oldNeck ~= newNeck then oldNeck:Destroy() end
    oldHead:Destroy()
    return true
end

local function tryOn(item, targetCharacter)
    if sharedEnv.__RobCatalogRunGeneration ~= thisRunGeneration then return end
	local character = targetCharacter or player.Character or player.CharacterAdded:Wait()
	local typeName = tostring(item.AssetType):match("([^%.]+)$") or tostring(item.AssetType)
    local originalTypeName = typeName

	for _, child in ipairs(character:GetChildren()) do
		if child:GetAttribute("CatalogId") == item.Id then
			return
		end
	end

	local head = character:FindFirstChild("Head")
	if head then
		local mesh = head:FindFirstChildOfClass("SpecialMesh")
		if mesh and mesh:GetAttribute("DisplayName") == item.Name then
			return
		end
	end

    if typeName == "DynamicHead" then
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then return end
        local bundleId = tonumber(item.BundleId or item.bundleId)
        if not bundleId then return end
        local loaded, donorOrError = pcall(function()
            local details = AssetService:GetBundleDetailsAsync(bundleId)
            local outfitId
            for _, detailItem in ipairs(details.Items or {}) do
                if detailItem.Type == "UserOutfit" then outfitId = detailItem.Id; break end
            end
            if not outfitId then error("Source bundle has no UserOutfit") end
            local description = Players:GetHumanoidDescriptionFromOutfitIdAsync(outfitId)
            local donor = Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
            description:Destroy()
            return donor
        end)
        if not loaded or not donorOrError then return end
        local donor = donorOrError
        local donorHead = donor:FindFirstChild("Head")
        local oldHead = character:FindFirstChild("Head")
        local torso = character:FindFirstChild("UpperTorso")
        if not donorHead or not donorHead:IsA("BasePart") or not oldHead or not oldHead:IsA("BasePart") or not torso or not torso:IsA("BasePart") then
            donor:Destroy()
            return
        end
        local newHead = donorHead:Clone()
        donor:Destroy()
        if not sharedEnv.__RobCatalogOriginalHeadPart then
            sharedEnv.__RobCatalogOriginalHeadPart = oldHead:Clone()
            sharedEnv.__RobCatalogOriginalHeadPart.Name = "Head"
        end
        local originalHeadColor = oldHead.Color
        newHead.Name = "Head"
        newHead.Anchored = false
        newHead.CanCollide = false
        newHead.CanTouch = false
        newHead.Massless = true
        newHead.Color = originalHeadColor
        newHead:SetAttribute("CatalogId", tonumber(item.Id) or item.Id)
        newHead:SetAttribute("DisplayName", tostring(item.Name or "Dynamic Head"))
        newHead:SetAttribute("DynamicHeadBundleId", bundleId)
        local oldNeck = character:FindFirstChild("Neck", true)
        local torsoAttachment = torso:FindFirstChild("NeckRigAttachment")
        local headAttachment = newHead:FindFirstChild("NeckRigAttachment")
        local neckC0 = oldNeck and oldNeck:IsA("Motor6D") and oldNeck.C0 or CFrame.new(0, 1, 0)
        local neckC1 = oldNeck and oldNeck:IsA("Motor6D") and oldNeck.C1 or CFrame.new(0, -0.5, 0)
        if torsoAttachment and torsoAttachment:IsA("Attachment") then neckC0 = torsoAttachment.CFrame end
        if headAttachment and headAttachment:IsA("Attachment") then neckC1 = headAttachment.CFrame end
        newHead.CFrame = torso.CFrame * neckC0 * neckC1:Inverse()
        newHead.Parent = character
        local newNeck = Instance.new("Motor6D")
        newNeck.Name = "Neck"
        newNeck.Part0 = torso
        newNeck.Part1 = newHead
        newNeck.C0 = neckC0
        newNeck.C1 = neckC1
        newNeck.Parent = torso
        sharedEnv.__RobCatalogReattachHeadAccessories(character, oldHead, newHead)
        if oldNeck and oldNeck ~= newNeck then oldNeck:Destroy() end
        oldHead:Destroy()
        if updateWearing then updateWearing() end
        if AutoSaveOutfit then AutoSaveOutfit() end
        return
    end

    if typeName:sub(1, 8) == "Layered_" then
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
            return
        end
        typeName = typeName:sub(9)
    end

	local ok, asset = pcall(function()
		return game:GetObjects("rbxassetid://" .. tostring(item.Id))[1]
	end)
	if not ok or not asset then return end
    if sharedEnv.__RobCatalogRunGeneration ~= thisRunGeneration then asset:Destroy(); return end
	if targetCharacter and (player.Character ~= character or not character.Parent) then
		asset:Destroy()
		return
	end

	local function replaceClass(className)
		for _, child in ipairs(character:GetChildren()) do
			if child:IsA(className) then child:Destroy() end
		end
	end

	if typeName == "Shirt" then
		local shirt = asset:IsA("Shirt") and asset or asset:FindFirstChildWhichIsA("Shirt", true)
		if shirt then
			replaceClass("Shirt")
			if shirt ~= asset then asset:Destroy() end
			shirt:SetAttribute("DisplayName", item.Name)
			shirt:SetAttribute("CatalogId", item.Id)
			shirt.Parent = character
		else
			asset:Destroy()
			return
		end
	elseif typeName == "Pants" then
		local pants = asset:IsA("Pants") and asset or asset:FindFirstChildWhichIsA("Pants", true)
		if pants then
			replaceClass("Pants")
			if pants ~= asset then asset:Destroy() end
			pants:SetAttribute("DisplayName", item.Name)
			pants:SetAttribute("CatalogId", item.Id)
			pants.Parent = character
		else
			asset:Destroy()
			return
		end
	elseif typeName == "TShirt" then
		local graphic = asset:IsA("ShirtGraphic") and asset or asset:FindFirstChildWhichIsA("ShirtGraphic", true)
		if graphic then
			replaceClass("ShirtGraphic")
			if graphic ~= asset then asset:Destroy() end
			graphic:SetAttribute("DisplayName", item.Name)
			graphic:SetAttribute("CatalogId", item.Id)
			graphic.Parent = character
		else
			asset:Destroy()
			return
		end
	elseif typeName == "Face" then
		if head then
			local oldFace = head:FindFirstChild("face")
			if oldFace then oldFace:Destroy() end
			local decal = Instance.new("Decal")
			decal.Name = "face"
			decal.Texture = "rbxassetid://" .. tostring(item.Id)
			decal:SetAttribute("CatalogId", item.Id)
			decal:SetAttribute("DisplayName", item.Name)
			decal.Parent = head
		end
		asset:Destroy()
	else
		local accessory = asset:IsA("Accessory") and asset or asset:FindFirstChildWhichIsA("Accessory", true)
		if not accessory then
			asset:SetAttribute("CatalogId", item.Id)
			asset:SetAttribute("DisplayName", item.Name)
			asset.Parent = character
			if updateWearing then updateWearing() end
			if AutoSaveOutfit then AutoSaveOutfit() end
			return
		end
		if accessory ~= asset then
			accessory.Parent = nil
			asset:Destroy()
		end

		accessory:SetAttribute("CatalogId", item.Id)
		accessory:SetAttribute("DisplayName", item.Name)
        accessory:SetAttribute("CatalogAssetType", originalTypeName)
        if originalTypeName:sub(1, 8) == "Layered_" then
            local layeredAssetTypeName = originalTypeName:sub(9)
            pcall(function()
                local avatarAssetType = getAvatarAssetType(layeredAssetTypeName)
                if avatarAssetType then
                    local accessoryType = AvatarEditorService:GetAccessoryType(avatarAssetType)
                    if accessoryType and accessoryType ~= Enum.AccessoryType.Unknown then
                        accessory.AccessoryType = accessoryType
                    end
                end
            end)
        end
		accessory.Parent = character

		local handle = accessory:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			local accessoryAttachment = handle:FindFirstChildWhichIsA("Attachment")
			local characterAttachment
			if accessoryAttachment then
				for _, descendant in ipairs(character:GetDescendants()) do
					if descendant:IsA("Attachment")
						and descendant.Name == accessoryAttachment.Name
						and descendant ~= accessoryAttachment
						and descendant.Parent and descendant.Parent:IsA("BasePart")
						and descendant.Parent ~= handle then
						characterAttachment = descendant
						break
					end
				end
			end

			for _, child in ipairs(handle:GetChildren()) do
				if child:IsA("Weld") or child:IsA("WeldConstraint") or child:IsA("Motor6D") then
					child:Destroy()
				end
			end

			if accessoryAttachment and characterAttachment and characterAttachment:IsA("Attachment") and characterAttachment.Parent:IsA("BasePart") then
				handle.CFrame = characterAttachment.WorldCFrame * accessoryAttachment.CFrame:Inverse()
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = handle
				weld.Part1 = characterAttachment.Parent
				weld.Parent = handle
		else
				local fallbackHead = character:FindFirstChild("Head")
				if fallbackHead then
					handle.CFrame = fallbackHead.CFrame
					local weld = Instance.new("WeldConstraint")
					weld.Part0 = handle
					weld.Part1 = fallbackHead
					weld.Parent = handle
				end
			end
			handle.Anchored = false
			handle.CanCollide = false
		end
	end

	if updateWearing then updateWearing() end
	if AutoSaveOutfit then AutoSaveOutfit() end
end

local function equipBundleMesh(mesh)

	local character = player.Character or player.CharacterAdded:Wait()

	if mesh:IsA("CharacterMesh") then

		for _,v in ipairs(character:GetChildren()) do
			if v:IsA("CharacterMesh") and v.BodyPart == mesh.BodyPart then
				v:Destroy()
			end
		end

   local clone = mesh:Clone()
clone:SetAttribute("DisplayName", mesh.Name)
clone:SetAttribute("BundleName", mesh.Parent.Name)
clone.Parent = character

   updateWearing()
   AutoSaveOutfit()

	elseif mesh:IsA("SpecialMesh") then

		local head = character:FindFirstChild("Head")

		if head then

			local old = head:FindFirstChildOfClass("SpecialMesh")

			if old then
				old:Destroy()
			end

    local clone = mesh:Clone()
clone:SetAttribute("DisplayName", mesh.Name)
clone:SetAttribute("BundleName", mesh.Parent.Name)
clone.Parent = head

    updateWearing()
    AutoSaveOutfit()

		end
	end

updateWearing()
AutoSaveOutfit()

end

updateWearing = function()

    refreshWearingViewport()
	local character = player.Character
	if not character then
		return
	end

	for _,v in ipairs(wearingScroll:GetChildren()) do
		if v:IsA("Frame") then
			v:Destroy()
		end
	end

	local function addRow(instance,name)

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1,-5,0,32)
		row.BackgroundColor3 = Color3.fromRGB(45,45,45)
		row.Parent = wearingScroll

		Instance.new("UICorner",row)

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(.65,0,1,0)
		label.BackgroundTransparency = 1
		label.Text = name
		label.TextScaled = true
		label.TextColor3 = Color3.new(1,1,1)
		label.Parent = row

		local remove = Instance.new("TextButton")
		remove.Size = UDim2.new(.35,-5,.8,0)
		remove.Position = UDim2.new(.65,2,.1,0)
		remove.Text = "Take Off"
		remove.Font = Enum.Font.GothamBold
		remove.TextScaled = true
		remove.BackgroundColor3 = Color3.fromRGB(170,60,60)
		remove.TextColor3 = Color3.new(1,1,1)
		remove.Parent = row

		Instance.new("UICorner",remove)

		remove.MouseButton1Click:Connect(function()

			if instance:IsA("Accessory") then

				instance:Destroy()

			elseif instance:IsA("Shirt") then

				instance:Destroy()

			elseif instance:IsA("Pants") then

				instance:Destroy()

			elseif instance:IsA("ShirtGraphic") then

				instance:Destroy()

			elseif instance:IsA("CharacterMesh") then

				instance:Destroy()

            elseif instance:IsA("BasePart") and instance.Name == "Head" and instance:GetAttribute("DynamicHeadBundleId") then

                sharedEnv.__RobCatalogRestoreStandardHead(character)

			elseif instance:IsA("SpecialMesh") and instance ~= originalHeadMesh then

				local head = character:FindFirstChild("Head")

				if head then

					instance:Destroy()

					if originalHeadMesh then
						originalHeadMesh:Clone().Parent = head
					end

				end

			end

			updateWearing()
     AutoSaveOutfit()

		end)

	end

	for _,v in ipairs(character:GetChildren()) do

		if v:IsA("Accessory") then
			addRow(v, v:GetAttribute("DisplayName") or v.Name)

		elseif v:IsA("Shirt") then
			addRow(v, v:GetAttribute("DisplayName") or v.Name)

		elseif v:IsA("Pants") then
			addRow(v, v:GetAttribute("DisplayName") or v.Name)

		elseif v:IsA("ShirtGraphic") then
			addRow(v, v:GetAttribute("DisplayName") or v.Name)

		elseif v:IsA("CharacterMesh") then
			addRow(v, v:GetAttribute("DisplayName") or v.Name)

		end

	end

	local head = character:FindFirstChild("Head")

	if head then
        if head:GetAttribute("DynamicHeadBundleId") then
            addRow(head, head:GetAttribute("DisplayName") or "Dynamic Head")
        end

		local mesh = head:FindFirstChildOfClass("SpecialMesh")

		if mesh and (not originalHeadMesh or mesh.MeshId ~= originalHeadMesh.MeshId) then
    addRow(mesh, mesh:GetAttribute("DisplayName") or "Head")
end

	end

end

local function getOriginalAvatarItemKey(item)
	if not item or item:GetAttribute("CatalogId") ~= nil or item:GetAttribute("CatalogManaged") == true then
		return nil
	end
	if item:IsA("Accessory") then
		local handle = item:FindFirstChild("Handle")
		local meshId, textureId = "", ""
		if handle then
			local mesh = handle:FindFirstChildOfClass("SpecialMesh")
			if mesh then meshId, textureId = mesh.MeshId, mesh.TextureId end
			local meshPart = handle:FindFirstChildOfClass("MeshPart")
			if meshPart then meshId, textureId = meshPart.MeshId, meshPart.TextureID end
		end
		local accessoryType = ""
		pcall(function() accessoryType = tostring(item.AccessoryType) end)
		return table.concat({"Accessory", item.Name, accessoryType, meshId, textureId}, "|")
	elseif item:IsA("Shirt") then
		return "Shirt|" .. tostring(item.ShirtTemplate)
	elseif item:IsA("Pants") then
		return "Pants|" .. tostring(item.PantsTemplate)
	elseif item:IsA("ShirtGraphic") then
		return "ShirtGraphic|" .. tostring(item.Graphic)
	elseif item:IsA("CharacterMesh") then
		local bodyPart = ""
		pcall(function() bodyPart = tostring(item.BodyPart) end)
		return table.concat({"CharacterMesh", item.Name, bodyPart, tostring(item.MeshId), tostring(item.BaseTextureId), tostring(item.OverlayTextureId)}, "|")
	end
	return nil
end

local function GetCurrentOutfit()

	local character = player.Character
	if not character then
		return nil
	end

	local data = {
		Accessories = {},
		Clothes = {},
		Meshes = {},
		BodyColors = {},
        OriginalAvatarItems = {},
        LayeredItems = {},
        Face = nil,
        RigType = (character:FindFirstChildOfClass("Humanoid") and character:FindFirstChildOfClass("Humanoid").RigType == Enum.HumanoidRigType.R15) and "R15" or "R6"
	}
    for _, layeredItem in pairs(equippedLayeredItems) do
        table.insert(data.LayeredItems, layeredItem)
    end

	for _,v in ipairs(character:GetChildren()) do
        local originalKey = getOriginalAvatarItemKey(v)
        if originalKey then table.insert(data.OriginalAvatarItems, originalKey) end

		if v:IsA("Accessory") then
            table.insert(data.Accessories, {
                Id = tonumber(v:GetAttribute("CatalogId")),
                Name = v:GetAttribute("DisplayName"),
                AssetType = v:GetAttribute("CatalogAssetType"),
                StudioModified = v:GetAttribute("AccessoryStudioModified") == true,
                StudioScale = tonumber(v:GetAttribute("AccessoryStudioScale")) or 1,
                StudioPosition = v:GetAttribute("AccessoryStudioPosition"),
                StudioRotation = v:GetAttribute("AccessoryStudioRotation"),
                StudioColorEnabled = v:GetAttribute("AccessoryStudioColorEnabled") == true,
                StudioColor = v:GetAttribute("AccessoryStudioColor")
            })

		elseif v:IsA("Shirt") then

			data.Clothes.Shirt = tonumber(v:GetAttribute("CatalogId"))

		elseif v:IsA("Pants") then

			data.Clothes.Pants = tonumber(v:GetAttribute("CatalogId"))

		elseif v:IsA("ShirtGraphic") then

			data.Clothes.TShirt = tonumber(v:GetAttribute("CatalogId"))

		elseif v:IsA("CharacterMesh") then

			table.insert(data.Meshes,{
    Bundle = v:GetAttribute("BundleName"),
    Name = v.Name,
    BodyPart = v.BodyPart.Name
})

		end

	end

	for _,part in ipairs(character:GetChildren()) do

		if part:IsA("BasePart") then
			data.BodyColors[part.Name] = {
				part.Color.R,
				part.Color.G,
				part.Color.B
			}
		end

	end

    data.AnimationSlots = {}
    local animateForSave = character:FindFirstChild("Animate")
    if animateForSave then
        for _, folder in ipairs(animateForSave:GetChildren()) do
            if folder:GetAttribute("RobCatalogManagedAnimation") == true then
                local clips = {}
                for _, child in ipairs(folder:GetChildren()) do
                    if child:IsA("Animation") and child.AnimationId ~= "" then
                        table.insert(clips, {Name=child.Name, AnimationId=child.AnimationId})
                    end
                end
                if #clips > 0 then data.AnimationSlots[folder.Name] = clips end
            end
        end
    end
    if bodyBundleAutoRestoreState then
        data.BodyBundleState = {
            Id = bodyBundleAutoRestoreState.Id,
            Selected = bodyBundleAutoRestoreState.Selected,
            HipHeight = bodyBundleAutoRestoreState.HipHeight
        }
    end

    local head=character:FindFirstChild("Head")
    if head then
        local faceDecal = head:FindFirstChild("face")
        if faceDecal and faceDecal:IsA("Decal") and faceDecal:GetAttribute("CatalogId") then
            data.Face = {Id=tonumber(faceDecal:GetAttribute("CatalogId")), Name=tostring(faceDecal:GetAttribute("DisplayName") or "Face")}
        end
    end
    if head and head:GetAttribute("CatalogId") and head:GetAttribute("DynamicHeadBundleId") then
        data.DynamicHead = {
            Id = tonumber(head:GetAttribute("CatalogId")),
            Name = tostring(head:GetAttribute("DisplayName") or "Dynamic Head"),
            BundleId = tonumber(head:GetAttribute("DynamicHeadBundleId"))
        }
    end

	if head then
		local mesh=head:FindFirstChildOfClass("SpecialMesh")

		if mesh and mesh~=originalHeadMesh then
			data.HeadMesh = {
	MeshId = mesh.MeshId,
	TextureId = mesh.TextureId,
	Scale = {mesh.Scale.X,mesh.Scale.Y,mesh.Scale.Z},
	Offset = {mesh.Offset.X,mesh.Offset.Y,mesh.Offset.Z},
	VertexColor = {
		mesh.VertexColor.X,
		mesh.VertexColor.Y,
		mesh.VertexColor.Z
	}
}
		end
	end

	return data

end

AutoSaveOutfit = function()
    if sharedEnv.__RobCatalogRunGeneration ~= thisRunGeneration then return end
	if Settings.AutoLoad and not isRestoringOutfit then
		AutoSavedOutfit = GetCurrentOutfit()
	end
end

local function restoreAccessoryStudioTransform(accessory, saved)
    if not accessory or not accessory.Parent or not saved then return end
    local scale = math.clamp(tonumber(saved.StudioScale) or 1, 0.05, 10)
    local position, rotation, color = {0,0,0}, {0,0,0}, {255,255,255}
    pcall(function() position = HttpService:JSONDecode(saved.StudioPosition or "[0,0,0]") end)
    pcall(function() rotation = HttpService:JSONDecode(saved.StudioRotation or "[0,0,0]") end)
    pcall(function() color = HttpService:JSONDecode(saved.StudioColor or "[255,255,255]") end)
    local handle = accessory:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then return end

    for _, descendant in ipairs(accessory:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Size = descendant.Size * scale
            if saved.StudioColorEnabled then
                descendant.Color = Color3.fromRGB(tonumber(color[1]) or 255, tonumber(color[2]) or 255, tonumber(color[3]) or 255)
            end
        elseif descendant:IsA("SpecialMesh") then
            descendant.Scale = descendant.Scale * scale
            if saved.StudioColorEnabled then
                descendant.VertexColor = Vector3.new((tonumber(color[1]) or 255)/255, (tonumber(color[2]) or 255)/255, (tonumber(color[3]) or 255)/255)
            end
        end
    end

    local attachment = handle:FindFirstChildWhichIsA("Attachment", true)
    local bodyAttachment, bodyPart
    if attachment and player.Character then
        for _, descendant in ipairs(player.Character:GetDescendants()) do
            if descendant:IsA("Attachment") and descendant.Name == attachment.Name
                and descendant.Parent and descendant.Parent:IsA("BasePart") and descendant.Parent ~= handle then
                bodyAttachment, bodyPart = descendant, descendant.Parent
                break
            end
        end
    end
    if bodyAttachment and bodyPart then
        local offset = CFrame.new((tonumber(position[1]) or 0)/100, (tonumber(position[2]) or 0)/100, (tonumber(position[3]) or 0)/100)
            * CFrame.Angles(math.rad(tonumber(rotation[1]) or 0), math.rad(tonumber(rotation[2]) or 0), math.rad(tonumber(rotation[3]) or 0))
        handle.CFrame = bodyAttachment.WorldCFrame * offset * attachment.CFrame:Inverse()
        for _, joint in ipairs(handle:GetChildren()) do
            if joint:IsA("Weld") or joint:IsA("WeldConstraint") or joint:IsA("Motor6D") then joint:Destroy() end
        end
        local weld = Instance.new("WeldConstraint")
        weld.Name = "AccessoryStudioRestoredWeld"
        weld.Part0 = handle
        weld.Part1 = bodyPart
        weld.Parent = handle
    end
    accessory:SetAttribute("AccessoryStudioModified", true)
    accessory:SetAttribute("AccessoryStudioScale", scale)
    accessory:SetAttribute("AccessoryStudioPosition", HttpService:JSONEncode(position))
    accessory:SetAttribute("AccessoryStudioRotation", HttpService:JSONEncode(rotation))
    accessory:SetAttribute("AccessoryStudioColorEnabled", saved.StudioColorEnabled == true)
    accessory:SetAttribute("AccessoryStudioColor", HttpService:JSONEncode(color))
end

local function LoadSavedOutfit(data)
    if sharedEnv.__RobCatalogRunGeneration ~= thisRunGeneration then return end
    if type(data) ~= "table" then return end
    local currentCharacter = player.Character
    local currentHumanoid = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
    local savedNeedsR15 = data.RigType == "R15" or data.DynamicHead ~= nil or data.BodyBundleState ~= nil or (type(data.LayeredItems) == "table" and #data.LayeredItems > 0)
    if savedNeedsR15 and currentHumanoid and currentHumanoid.RigType ~= Enum.HumanoidRigType.R15 then
        pendingDynamicHeadRestore = nil
        return
    end
    restoreGeneration += 1
    local thisRestoreGeneration = restoreGeneration
    data.Accessories = data.Accessories or {}
    data.Clothes = data.Clothes or {}
    data.Meshes = data.Meshes or {}

	local character = player.Character or player.CharacterAdded:Wait()
    isRestoringOutfit = true

for _,v in ipairs(character:GetChildren()) do
    if (v:IsA("Accessory") or v:IsA("Shirt") or v:IsA("Pants") or v:IsA("ShirtGraphic") or v:IsA("CharacterMesh"))
        and (v:GetAttribute("CatalogId") ~= nil or v:GetAttribute("CatalogManaged") == true) then
        v:Destroy()
    end
end

    if type(data.OriginalAvatarItems) == "table" then
        local desiredCounts = {}
        for _, key in ipairs(data.OriginalAvatarItems) do desiredCounts[key] = (desiredCounts[key] or 0) + 1 end
        for _, item in ipairs(character:GetChildren()) do
            if item:IsA("Accessory") or item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic") or item:IsA("CharacterMesh") then
                if item:GetAttribute("CatalogId") == nil and item:GetAttribute("CatalogManaged") ~= true then
                    local key = getOriginalAvatarItemKey(item)
                    if key then
                        if (desiredCounts[key] or 0) > 0 then
                            desiredCounts[key] -= 1
                        else
                            item:Destroy()
                        end
                    end
                end
            end
        end
    end

local head = character:FindFirstChild("Head")
if head then
	local mesh = head:FindFirstChildOfClass("SpecialMesh")
	if mesh then
		mesh:Destroy()
	end

	if originalHeadMesh then
		originalHeadMesh:Clone().Parent = head
	end
end

    if data.DynamicHead and data.DynamicHead.Id and data.DynamicHead.BundleId then
        if sharedEnv.__RobCatalogRunGeneration ~= thisRunGeneration or thisRestoreGeneration ~= restoreGeneration or player.Character ~= character then
            if thisRestoreGeneration == restoreGeneration then isRestoringOutfit = false end
            return
        end
        if data.BodyBundleState and data.BodyBundleState.Id then
            pendingDynamicHeadRestore = data.DynamicHead
        else
            pendingDynamicHeadRestore = nil
            tryOn({Id=data.DynamicHead.Id, Name=data.DynamicHead.Name or "Dynamic Head", BundleId=data.DynamicHead.BundleId, AssetType="DynamicHead"}, character)
        end
    else
        pendingDynamicHeadRestore = nil
    end
    if data.Face and data.Face.Id then
        tryOn({Id=data.Face.Id, Name=data.Face.Name or "Face", AssetType="Face"}, character)
    end

	if data.Clothes.Shirt then
        if sharedEnv.__RobCatalogRunGeneration ~= thisRunGeneration or thisRestoreGeneration ~= restoreGeneration or player.Character ~= character then
            if thisRestoreGeneration == restoreGeneration then isRestoringOutfit = false end
            return
        end
		tryOn({
			Id = data.Clothes.Shirt,
			Name = "Shirt",
			AssetType = "Shirt"
		}, character)
	end

	if data.Clothes.Pants then
        if sharedEnv.__RobCatalogRunGeneration ~= thisRunGeneration or thisRestoreGeneration ~= restoreGeneration or player.Character ~= character then
            if thisRestoreGeneration == restoreGeneration then isRestoringOutfit = false end
            return
        end
		tryOn({
			Id = data.Clothes.Pants,
			Name = "Pants",
			AssetType = "Pants"
		}, character)
	end

	if data.Clothes.TShirt then
        if sharedEnv.__RobCatalogRunGeneration ~= thisRunGeneration or thisRestoreGeneration ~= restoreGeneration or player.Character ~= character then
            if thisRestoreGeneration == restoreGeneration then isRestoringOutfit = false end
            return
        end
		tryOn({
			Id = data.Clothes.TShirt,
			Name = "T-Shirt",
			AssetType = "TShirt"
		}, character)
	end

	for _,acc in ipairs(data.Accessories) do
        if sharedEnv.__RobCatalogRunGeneration ~= thisRunGeneration or thisRestoreGeneration ~= restoreGeneration or player.Character ~= character then
            isRestoringOutfit = false
            return
        end
        if acc.Id then
            tryOn({
                Id = acc.Id,
                Name = acc.Name,
                AssetType = acc.AssetType or "Hat"
            }, character)
            if acc.StudioModified then
                for _, restoredAccessory in ipairs(character:GetChildren()) do
                    if restoredAccessory:IsA("Accessory") and tonumber(restoredAccessory:GetAttribute("CatalogId")) == tonumber(acc.Id) then
                        pcall(function() restoreAccessoryStudioTransform(restoredAccessory, acc) end)
                        break
                    end
                end
            end
        end
    end

    equippedLayeredItems = {}
    for _, layeredItem in ipairs(data.LayeredItems or {}) do
        if sharedEnv.__RobCatalogRunGeneration ~= thisRunGeneration or thisRestoreGeneration ~= restoreGeneration or player.Character ~= character then
            isRestoringOutfit = false
            return
        end
        tryOn({Id=layeredItem.Id, Name=layeredItem.Name, AssetType=layeredItem.AssetType}, character)
    end

	if data.BodyColors then
		for partName,color in pairs(data.BodyColors) do

			local part = character:FindFirstChild(partName)

			if part then
				part.Color = Color3.new(color[1],color[2],color[3])
			end

		end
	end

	if data.Meshes then
    for _,meshInfo in ipairs(data.Meshes) do

        local folder = BundlesContainer:FindFirstChild(meshInfo.Bundle)

        if folder then
            for _,mesh in ipairs(folder:GetChildren()) do
                if mesh:IsA("CharacterMesh")
                and mesh.Name == meshInfo.Name
                and mesh.BodyPart.Name == meshInfo.BodyPart then
                    equipBundleMesh(mesh)
                    break
                end
            end
        end

    end
end

	if data.HeadMesh then
	local head = character:FindFirstChild("Head")

	if head then
		local old = head:FindFirstChildOfClass("SpecialMesh")
		if old then
			old:Destroy()
		end

		local mesh = Instance.new("SpecialMesh")
		mesh.MeshId = data.HeadMesh.MeshId
		mesh.TextureId = data.HeadMesh.TextureId
		mesh.Scale = Vector3.new(unpack(data.HeadMesh.Scale))
		mesh.Offset = Vector3.new(unpack(data.HeadMesh.Offset))
		mesh.VertexColor = Vector3.new(unpack(data.HeadMesh.VertexColor))
		mesh.Parent = head
	end
end

if sharedEnv.__RobCatalogRunGeneration == thisRunGeneration and thisRestoreGeneration == restoreGeneration then
    isRestoringOutfit = false
    updateWearing()
    AutoSaveOutfit()
end

end

local function openBundle(folder)

	bundleFrame.Visible = true
	bundleTitle.Text = folder.Name

	for _,v in ipairs(bundleScroll:GetChildren()) do
		if v:IsA("TextButton") then
			v:Destroy()
		end
	end

	for _,mesh in ipairs(folder:GetChildren()) do

		local button = Instance.new("TextButton")
		button.Size = UDim2.new(1,-5,0,35)
		button.BackgroundColor3 = Color3.fromRGB(45,45,45)
		button.TextColor3 = Color3.new(1,1,1)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 16
		button.Text = mesh.Name
		button.Parent = bundleScroll

		Instance.new("UICorner",button)

		button.MouseButton1Click:Connect(function()
			equipBundleMesh(mesh)
		end)

	end

end

local function attachAccessoryToPreview(character, accessory)
	local handle = accessory:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		accessory:Destroy()
		return false
	end

	handle.Anchored = true
	handle.CanCollide = false
	accessory.Parent = character

	local accessoryAttachment
	for _, d in ipairs(handle:GetDescendants()) do
		if d:IsA("Attachment") then accessoryAttachment = d; break end
	end
	if accessoryAttachment then
		local bodyPart, bodyAttachment
		for _, d in ipairs(character:GetDescendants()) do
			if d:IsA("Attachment") and d.Name == accessoryAttachment.Name
				and d.Parent and d.Parent:IsA("BasePart") and d.Parent ~= handle then
				bodyPart, bodyAttachment = d.Parent, d
				break
			end
		end
		if bodyPart and bodyAttachment then
			for _, d in ipairs(handle:GetChildren()) do
				if d:IsA("Weld") or d:IsA("WeldConstraint") or d:IsA("Motor6D") then d:Destroy() end
			end
			handle.CFrame = bodyPart.CFrame * bodyAttachment.CFrame * accessoryAttachment.CFrame:Inverse()
			local weld = Instance.new("Weld")
			weld.Name = "PreviewAccessoryWeld"
			weld.Part0 = bodyPart
			weld.Part1 = handle
			weld.C0 = bodyAttachment.CFrame
			weld.C1 = accessoryAttachment.CFrame
			weld.Parent = handle
			return true, bodyPart, bodyAttachment, accessoryAttachment, weld
		end
	end

	local head = character:FindFirstChild("Head")
	if head then
		handle.CFrame = head.CFrame
		local weld = Instance.new("Weld")
		weld.Name = "PreviewAccessoryWeld"
		weld.Part0 = head
		weld.Part1 = handle
		weld.C0 = CFrame.new()
		weld.C1 = CFrame.new()
		weld.Parent = handle
		return true, head, nil, nil, weld
	end
	return false
end

local function applyItemToPreview(previewCharacter, item)
	local ok, asset = pcall(function()
		return game:GetObjects("rbxassetid://" .. tostring(item.Id))[1]
	end)
	if not ok or not asset then return end

	local humanoid = previewCharacter:FindFirstChildOfClass("Humanoid")
	if asset:IsA("Accessory") then
		attachAccessoryToPreview(previewCharacter, asset)
	elseif asset:IsA("Shirt") then
		local old = previewCharacter:FindFirstChildOfClass("Shirt")
		if old then old:Destroy() end
		asset.Parent = previewCharacter
	elseif asset:IsA("Pants") then
		local old = previewCharacter:FindFirstChildOfClass("Pants")
		if old then old:Destroy() end
		asset.Parent = previewCharacter
	elseif asset:IsA("ShirtGraphic") then
		local old = previewCharacter:FindFirstChildOfClass("ShirtGraphic")
		if old then old:Destroy() end
		asset.Parent = previewCharacter
	elseif asset:IsA("Model") then
		local accessory = asset:FindFirstChildWhichIsA("Accessory", true)
		if accessory and humanoid then
			accessory.Parent = nil
			asset:Destroy()
			attachAccessoryToPreview(previewCharacter, accessory)
		else
			asset.Parent = previewCharacter
		end
	else
		asset.Parent = previewCharacter
	end
end

local function favoriteKey(item)
    return tostring(item and (item.Id or item.id) or "")
end

local function isFavorited(item)
    local key = favoriteKey(item)
    return key ~= "" and Favorites[key] ~= nil
end

local function refreshFavoritesTab()
    if currentAssetType == "Favorites" and loadMore and not loading then
        loadMore(true)
    end
end

local function toggleFavorite(item)
    local key = favoriteKey(item)
    if key == "" then return end
    if Favorites[key] then
        Favorites[key] = nil
    else
        local rawAssetType = item.AssetType or currentAssetType
        local assetTypeName = tostring(rawAssetType):match("([^%.]+)$") or tostring(rawAssetType or "")
        Favorites[key] = {Id = tonumber(key) or key, Name = tostring(item.Name or ("Asset " .. key)), AssetType = assetTypeName}
    end
    SaveFavorites()
    refreshFavoritesTab()
end

local activeCatalogPreviewClear = nil
local function addItem(item)
	local previewSequence = 0
    if currentIsLayeredClothingTab then
        local rawType = tostring(item.AssetType or ""):match("([^%.]+)$") or tostring(item.AssetType or "")
        if rawType == "" and tonumber(item.AssetTypeId) then
            for _, enumItem in ipairs(Enum.AvatarAssetType:GetEnumItems()) do
                if enumItem.Value == tonumber(item.AssetTypeId) then rawType = enumItem.Name; break end
            end
        end
        if rawType ~= "" then item.AssetType = "Layered_" .. rawType end
    end
	local button = Instance.new("ImageButton")
	button.Size = UDim2.new(0,100,0,120)
	button.BackgroundColor3 = Color3.fromRGB(45,45,45)
	button.Parent = scroll
	local imgCorner = Instance.new("UICorner", button)
	imgCorner.CornerRadius = UDim.new(0,8)

	local image = Instance.new("ImageLabel")
	image.Name = "CatalogThumbnail"
	image.Size = UDim2.new(1,-10,0,90)
	image.Position = UDim2.new(0,5,0,5)
	image.BackgroundTransparency = 1
	image.Image = "rbxthumb://type=Asset&id="..item.Id.."&w=150&h=150"
	image.ScaleType = Enum.ScaleType.Fit
	image.Parent = button
	local imageCorner = Instance.new("UICorner", image)
	imageCorner.CornerRadius = UDim.new(0,8)

	local text = Instance.new("TextLabel")
	text.Name = "name"
	text.Size = UDim2.new(1,-4,0,20)
	text.Position = UDim2.new(0,2,1,-22)
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.TextColor3 = Color3.new(1,1,1)
	text.Text = item.Name
	text.Parent = button
	local textCorner = Instance.new("UICorner", text)
	textCorner.CornerRadius = UDim.new(0,6)

    local favoriteButton = Instance.new("ImageButton")
    favoriteButton.Name = "FavoriteButton"
    favoriteButton.Size = UDim2.new(0,22,0,22)
    favoriteButton.Position = UDim2.new(1,-26,0,4)
    favoriteButton.BackgroundTransparency = 1
    favoriteButton.Image = isFavorited(item) and FAVORITE_ON_IMAGE or FAVORITE_OFF_IMAGE
    favoriteButton.ScaleType = Enum.ScaleType.Fit
    favoriteButton.ZIndex = 5
    favoriteButton.Parent = button
    favoriteButton.MouseButton1Click:Connect(function()
        toggleFavorite(item)
        if favoriteButton.Parent then
            favoriteButton.Image = isFavorited(item) and FAVORITE_ON_IMAGE or FAVORITE_OFF_IMAGE
        end
    end)

	local activeViewport
	local activeWorld
	local activeCamera
	local rotationConnection
	local tryBtn

	local function clearCardPreview()
		if rotationConnection then rotationConnection:Disconnect(); rotationConnection = nil end
		if activeViewport then activeViewport:Destroy(); activeViewport = nil end
		if activeWorld then activeWorld:Destroy(); activeWorld = nil end
		if activeCamera then activeCamera:Destroy(); activeCamera = nil end
		image.Visible = true
		if tryBtn then tryBtn:Destroy(); tryBtn = nil end
	end

	local function clearActivePreview()
        previewSequence += 1
        clearCardPreview()
    end

	local function showCardPreview(sequence)
		if sequence ~= previewSequence or not button.Parent then return end
		activeViewport = Instance.new("ViewportFrame")
		activeViewport.Name = "ItemAvatarPreview"
		activeViewport.Size = UDim2.new(1,-10,0,90)
		activeViewport.Position = UDim2.new(0,5,0,5)
		activeViewport.BackgroundTransparency = 1
		activeViewport.Ambient = Color3.fromRGB(200,200,200)
		activeViewport.LightColor = Color3.fromRGB(255,255,255)
		activeViewport.Parent = button
		image.Visible = false

		activeWorld = Instance.new("WorldModel")
		activeWorld.Parent = activeViewport
		activeCamera = Instance.new("Camera")
		activeCamera.FieldOfView = 35
		activeCamera.Parent = activeViewport
		activeViewport.CurrentCamera = activeCamera

		local character = player.Character
		if not character then
			character = player.CharacterAdded:Wait()
		end
		if sequence ~= previewSequence or not button.Parent then return end
		local wasArchivable = character.Archivable
		character.Archivable = true
		local clone = character:Clone()
		character.Archivable = wasArchivable
		if not clone then return end
		for _, descendant in ipairs(clone:GetDescendants()) do
			if descendant:IsA("Script") or descendant:IsA("LocalScript") or descendant:IsA("Animator") then
				descendant:Destroy()
			elseif descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanCollide = false
				descendant.LocalTransparencyModifier = 0
			end
		end
		local humanoid = clone:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end
		clone.Parent = activeWorld
		local root = clone:FindFirstChild("HumanoidRootPart")
		clone:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(180), 0))
		local boxCFrame, boxSize = clone:GetBoundingBox()
		clone:PivotTo(CFrame.new(-boxCFrame.Position) * clone:GetPivot())
		applyItemToPreview(clone, item)

		boxCFrame, boxSize = clone:GetBoundingBox()
		clone:PivotTo(CFrame.new(-boxCFrame.Position) * clone:GetPivot())
		boxCFrame, boxSize = clone:GetBoundingBox()
		local focus = Vector3.new(0, boxSize.Y * 0.03, 0)
		local viewportHeight = math.max(activeViewport.AbsoluteSize.Y, 90)
		local viewportWidth = math.max(activeViewport.AbsoluteSize.X, 90)
		local aspect = viewportWidth / viewportHeight
		local verticalFov = math.rad(activeCamera.FieldOfView)
		local horizontalFov = 2 * math.atan(math.tan(verticalFov / 2) * aspect)
		local distanceForHeight = (boxSize.Y * 0.62) / math.tan(verticalFov / 2)
		local distanceForWidth = (boxSize.X * 0.62) / math.tan(horizontalFov / 2)
		local distance = math.max(distanceForHeight, distanceForWidth, boxSize.Z * 1.5, 3.5)
		activeCamera.CFrame = CFrame.lookAt(focus + Vector3.new(0, boxSize.Y * 0.015, -distance), focus)

		local basePivot = clone:GetPivot()
		local angle = 0
		rotationConnection = RunService.RenderStepped:Connect(function(dt)
			if sequence ~= previewSequence or not clone.Parent or not activeViewport or not activeViewport.Parent then
				if rotationConnection then rotationConnection:Disconnect(); rotationConnection = nil end
				return
			end
			angle += dt * 0.7
			clone:PivotTo(CFrame.new(focus) * CFrame.Angles(0, angle, 0) * CFrame.new(-focus) * basePivot)
		end)
	end

	button.MouseButton1Click:Connect(function()
        if activeCatalogPreviewClear then activeCatalogPreviewClear() end
		previewSequence += 1
		local mySequence = previewSequence
		clearCardPreview()
        activeCatalogPreviewClear = clearActivePreview

		tryBtn = Instance.new("TextButton")
		tryBtn.Size = UDim2.new(1,0,0,25)
		tryBtn.Position = UDim2.new(0,0,0,95)
		tryBtn.BackgroundColor3 = Color3.fromRGB(0,170,255)
		tryBtn.TextColor3 = Color3.new(1,1,1)
		tryBtn.Font = Enum.Font.GothamBold
		tryBtn.TextSize = 14
		tryBtn.Text = "Try On"
		tryBtn.Parent = button
		Instance.new("UICorner",tryBtn).CornerRadius = UDim.new(0,6)

		tryBtn.MouseButton1Click:Connect(function()
			tryOn(item)
		end)

		task.spawn(showCardPreview, mySequence)
		task.delay(5,function()
			if mySequence == previewSequence and button.Parent then
				clearCardPreview()
                if activeCatalogPreviewClear == clearActivePreview then activeCatalogPreviewClear = nil end
			end
		end)
	end)
end

local function clearCategoryButtons()
	for _, child in ipairs(categoryScroll:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
end

local animPackButtons = {}
local animPacksIsR15 = false

local bodyBundleModal
local bodyBundleModalBlocker
local bodyBundleWorld
local bodyBundlePreview
local bodyBundleDonor
local bodyBundleHipHeight = 2
local bodyBundleSelected = {
    Head = true, Torso = true, ["Left Arm"] = true,
    ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true
}
local bodyBundleGroups = {
    Head = {"Head"},
    Torso = {"UpperTorso", "LowerTorso"},
    ["Left Arm"] = {"LeftUpperArm", "LeftLowerArm", "LeftHand"},
    ["Right Arm"] = {"RightUpperArm", "RightLowerArm", "RightHand"},
    ["Left Leg"] = {"LeftUpperLeg", "LeftLowerLeg", "LeftFoot"},
    ["Right Leg"] = {"RightUpperLeg", "RightLowerLeg", "RightFoot"}
}
local bodyBundlePartNames = {
    "Head", "UpperTorso", "LowerTorso",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot"
}

local function closeBodyBundleTab()
    if bodyBundleModal then bodyBundleModal:Destroy() end
    if bodyBundleModalBlocker then bodyBundleModalBlocker:Destroy() end
    if bodyBundleDonor then bodyBundleDonor:Destroy() end
    bodyBundleModal, bodyBundleModalBlocker, bodyBundleWorld, bodyBundlePreview, bodyBundleDonor = nil, nil, nil, nil, nil
end

local function bodyBundleR15Character()
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    return char and hum and hum.RigType == Enum.HumanoidRigType.R15, char, hum
end

local function bodyBundleMapTree(source, target, map)
    if not source or not target then return end
    map[source] = target
    for _, child in ipairs(source:GetChildren()) do
        local other = target:FindFirstChild(child.Name)
        if other and other.ClassName == child.ClassName then
            bodyBundleMapTree(child, other, map)
        end
    end
end

local function bodyBundleRemapConstraintReferences(root, referenceMap)
    for _, instance in ipairs(root:GetDescendants()) do
        if instance:IsA("Constraint") then
            pcall(function()
                if instance.Attachment0 and referenceMap[instance.Attachment0] then
                    instance.Attachment0 = referenceMap[instance.Attachment0]
                end
                if instance.Attachment1 and referenceMap[instance.Attachment1] then
                    instance.Attachment1 = referenceMap[instance.Attachment1]
                end
            end)
        end

        if instance:IsA("JointInstance") or instance:IsA("WeldConstraint") or instance:IsA("NoCollisionConstraint") then
            pcall(function()
                if instance.Part0 and referenceMap[instance.Part0] then instance.Part0 = referenceMap[instance.Part0] end
                if instance.Part1 and referenceMap[instance.Part1] then instance.Part1 = referenceMap[instance.Part1] end
            end)
        end
    end
end

local function bodyBundleMakeButton(parent, text, position, size, color)
    local b = Instance.new("TextButton")
    b.Position = position; b.Size = size
    b.BackgroundColor3 = color or Color3.fromRGB(55,55,55)
    b.TextColor3 = Color3.new(1,1,1); b.Font = Enum.Font.GothamBold
    b.TextSize = 12; b.Text = text; b.Parent = parent
    Instance.new("UICorner", b).CornerRadius = UDim.new(0,5)
    return b
end

local function openBodyBundlesTab(entry, silentRestore)
    closeBodyBundleTab()
    local isR15 = bodyBundleR15Character()
    if not silentRestore then
        local blocker = Instance.new("TextButton")
        blocker.Name = "BodyBundlesModalBlocker"
        blocker.Text = ""
        blocker.AutoButtonColor = false
        blocker.BackgroundTransparency = 1
        blocker.BorderSizePixel = 0
        blocker.Size = UDim2.fromScale(1, 1)
        blocker.Position = UDim2.fromScale(0, 0)
        blocker.Active = true
        blocker.Selectable = false
        blocker.ZIndex = 89
        blocker.Parent = gui
        bodyBundleModalBlocker = blocker
    end
    local modal = Instance.new("Frame")
    modal.Name = "BodyBundlesWindow"
    modal.Size = UDim2.new(0, 540, 0, 380)
    modal.Position = UDim2.new(0.5,-270,0.5,-190)
    modal.BackgroundColor3 = Color3.fromRGB(30,30,30)
    modal.BorderSizePixel = 0; modal.ZIndex = 90; modal.Parent = gui
    modal.Visible = not silentRestore
    bodyBundleModal = modal
    Instance.new("UICorner", modal).CornerRadius = UDim.new(0,9)

    local heading = Instance.new("TextLabel")
    heading.Size = UDim2.new(1,-50,0,34); heading.Position = UDim2.new(0,12,0,4)
    heading.BackgroundTransparency = 1; heading.Text = "Body Bundles · R15"
    heading.TextColor3 = Color3.new(1,1,1); heading.Font = Enum.Font.GothamBold
    heading.TextSize = 18; heading.TextXAlignment = Enum.TextXAlignment.Left
    heading.ZIndex = 91; heading.Parent = modal
    local close = bodyBundleMakeButton(modal,"X",UDim2.new(1,-44,0,5),UDim2.new(0,38,0,32),Color3.fromRGB(150,55,55))
    close.ZIndex = 92; close.MouseButton1Click:Connect(closeBodyBundleTab)

    local viewport = Instance.new("ViewportFrame")
    viewport.Size = UDim2.new(0,238,0,320); viewport.Position = UDim2.new(0,12,0,48)
    viewport.BackgroundColor3 = Color3.fromRGB(18,18,18); viewport.Ambient = Color3.fromRGB(190,190,190)
    viewport.LightColor = Color3.new(1,1,1); viewport.ZIndex = 91; viewport.Parent = modal
    Instance.new("UICorner", viewport).CornerRadius = UDim.new(0,7)
    local world = Instance.new("WorldModel"); world.Parent = viewport; bodyBundleWorld = world
    local camera = Instance.new("Camera"); camera.FieldOfView = 35; camera.Parent = viewport; viewport.CurrentCamera = camera
    camera.CFrame = CFrame.lookAt(Vector3.new(0,3,11),Vector3.new(0,2,0))

    local right = Instance.new("Frame")
    right.Size = UDim2.new(1,-270,1,-48); right.Position = UDim2.new(0,258,0,48)
    right.BackgroundTransparency = 1; right.ZIndex = 91; right.Parent = modal
    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1,0,0,36); status.Position = UDim2.new(0,0,1,-36)
    status.BackgroundTransparency = 1; status.TextColor3 = Color3.fromRGB(210,210,210)
    status.TextWrapped = true; status.Font = Enum.Font.Gotham; status.TextSize = 11
    status.Text = isR15 and "Select a bundle from the catalog to preview it." or "Body Bundles requires an R15 character."
    status.ZIndex = 92; status.Parent = right

    local selectedBundleId = tonumber(entry and (entry.Id or entry.id or entry.BundleId or entry.bundleId))
    local previewBasePivot = nil
    local previewBaseHipHeight = 2
    local previewFloorY = nil
    local function frameBodyPreview()
        local preview = bodyBundlePreview
        if not preview or not preview.Parent then return end
        local boxCF, boxSize = preview:GetBoundingBox()
        local centerY = boxCF.Position.Y
        local lowY = centerY - boxSize.Y / 2
        local highY = centerY + boxSize.Y / 2
        if previewFloorY then lowY = math.min(lowY, previewFloorY - 0.05) end
        local combinedSize = Vector3.new(math.max(boxSize.X, 3.5), math.max(highY - lowY, 1), math.max(boxSize.Z, 3.5))
        local combinedCenter = Vector3.new(boxCF.Position.X, (highY + lowY) / 2, boxCF.Position.Z)
        local viewSize = viewport.AbsoluteSize
        local aspect = math.max(viewSize.X / math.max(viewSize.Y, 1), 0.1)
        local verticalFov = math.rad(camera.FieldOfView)
        local horizontalFov = 2 * math.atan(math.tan(verticalFov / 2) * aspect)
        local distanceY = (combinedSize.Y * 0.58) / math.tan(verticalFov / 2)
        local distanceX = (combinedSize.X * 0.58) / math.tan(horizontalFov / 2)
        local distance = math.max(distanceY, distanceX, combinedSize.Z * 1.2, 4)
        camera.CFrame = CFrame.lookAt(combinedCenter + Vector3.new(0, 0, distance), combinedCenter)
        camera.Focus = CFrame.new(combinedCenter)
    end
    local bundleNameLabel = Instance.new("TextLabel")
    bundleNameLabel.Size = UDim2.new(0.65,-4,0,30); bundleNameLabel.Position = UDim2.new(0,0,0,0)
    bundleNameLabel.BackgroundColor3 = Color3.fromRGB(48,48,48); bundleNameLabel.TextColor3 = Color3.new(1,1,1)
    bundleNameLabel.Text = tostring(entry and entry.Name or "Choose a bundle from the catalog")
    bundleNameLabel.TextTruncate = Enum.TextTruncate.AtEnd
    bundleNameLabel.Font = Enum.Font.Gotham; bundleNameLabel.TextSize = 12
    bundleNameLabel.ZIndex = 92; bundleNameLabel.Parent = right; Instance.new("UICorner",bundleNameLabel).CornerRadius=UDim.new(0,5)
    local load = bodyBundleMakeButton(right,"Reload Preview",UDim2.new(0.67,4,0,0),UDim2.new(0.33,-4,0,30),Color3.fromRGB(0,130,205)); load.ZIndex=92

    local partTitle = Instance.new("TextLabel")
    partTitle.Size = UDim2.new(1,0,0,22); partTitle.Position = UDim2.new(0,0,0,42)
    partTitle.BackgroundTransparency = 1; partTitle.Text = "Body parts to apply"
    partTitle.TextColor3 = Color3.new(1,1,1); partTitle.Font = Enum.Font.GothamBold
    partTitle.TextSize = 13; partTitle.TextXAlignment = Enum.TextXAlignment.Left
    partTitle.ZIndex = 92; partTitle.Parent = right

    local partButtons = {}
    local names = {"Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg"}
    for i,name in ipairs(names) do
        local col = (i-1)%2; local row = math.floor((i-1)/2)
        local b = bodyBundleMakeButton(right,name,UDim2.new(col*0.5, col==0 and 0 or 4,0,68+row*34),UDim2.new(0.5,-4,0,29))
        b.ZIndex=92; partButtons[name]=b
        b.MouseButton1Click:Connect(function()
            bodyBundleSelected[name] = not bodyBundleSelected[name]
            b.BackgroundColor3 = bodyBundleSelected[name] and Color3.fromRGB(0,125,90) or Color3.fromRGB(55,55,55)
        end)
        b.BackgroundColor3 = bodyBundleSelected[name] and Color3.fromRGB(0,125,90) or Color3.fromRGB(55,55,55)
    end
    local allButton = bodyBundleMakeButton(right,"Select All",UDim2.new(0,0,0,174),UDim2.new(0.48,-3,0,27),Color3.fromRGB(65,85,115)); allButton.ZIndex=92
    local noneButton = bodyBundleMakeButton(right,"Select None",UDim2.new(0.52,3,0,174),UDim2.new(0.48,-3,0,27),Color3.fromRGB(75,65,65)); noneButton.ZIndex=92
    local function refreshPartButtons()
        for name,b in pairs(partButtons) do b.BackgroundColor3 = bodyBundleSelected[name] and Color3.fromRGB(0,125,90) or Color3.fromRGB(55,55,55) end
    end
    allButton.MouseButton1Click:Connect(function() for _,n in ipairs(names) do bodyBundleSelected[n]=true end refreshPartButtons() end)
    noneButton.MouseButton1Click:Connect(function() for _,n in ipairs(names) do bodyBundleSelected[n]=false end refreshPartButtons() end)

    local hipLabel = Instance.new("TextLabel")
    hipLabel.Size = UDim2.new(1,0,0,22); hipLabel.Position = UDim2.new(0,0,0,211)
    hipLabel.BackgroundTransparency = 1; hipLabel.TextColor3 = Color3.new(1,1,1)
    hipLabel.Font = Enum.Font.GothamBold; hipLabel.TextSize = 13
    hipLabel.TextXAlignment = Enum.TextXAlignment.Left; hipLabel.Text = "HipHeight: 2.00"
    hipLabel.ZIndex=92; hipLabel.Parent=right
    local slider = Instance.new("Frame")
    slider.Size=UDim2.new(1,0,0,8); slider.Position=UDim2.new(0,0,0,239)
    slider.BackgroundColor3=Color3.fromRGB(70,70,70); slider.ZIndex=92; slider.Parent=right
    Instance.new("UICorner",slider).CornerRadius=UDim.new(1,0)
    local fill=Instance.new("Frame"); fill.Size=UDim2.new(bodyBundleHipHeight/10,0,1,0); fill.BackgroundColor3=Color3.fromRGB(0,160,220); fill.ZIndex=93; fill.Parent=slider
    Instance.new("UICorner",fill).CornerRadius=UDim.new(1,0)
    local knob=Instance.new("Frame"); knob.Size=UDim2.new(0,16,0,16); knob.AnchorPoint=Vector2.new(0.5,0.5)
    knob.Position=UDim2.new(bodyBundleHipHeight/10,0,0.5,0); knob.BackgroundColor3=Color3.new(1,1,1); knob.ZIndex=94; knob.Parent=slider
    Instance.new("UICorner",knob).CornerRadius=UDim.new(1,0)
    local draggingSlider=false
    local function setHip(v)
        bodyBundleHipHeight=math.clamp(v,0,10)
        local scale=bodyBundleHipHeight/10
        fill.Size=UDim2.new(scale,0,1,0); knob.Position=UDim2.new(scale,0,0.5,0)
        hipLabel.Text=string.format("HipHeight: %.2f",bodyBundleHipHeight)
        local char=bodyBundlePreview; local hum=char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.HipHeight = bodyBundleHipHeight
            if previewBasePivot then
                local offset = bodyBundleHipHeight - previewBaseHipHeight
                char:PivotTo(previewBasePivot + Vector3.new(0, offset, 0))
            end
            frameBodyPreview()
        end
    end
    slider.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then draggingSlider=true; local x=math.clamp((input.Position.X-slider.AbsolutePosition.X)/slider.AbsoluteSize.X,0,1); setHip(x*10) end end)
    UserInputService.InputChanged:Connect(function(input) if draggingSlider and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then local x=math.clamp((input.Position.X-slider.AbsolutePosition.X)/slider.AbsoluteSize.X,0,1); setHip(x*10) end end)
    UserInputService.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then draggingSlider=false end end)

    local apply = bodyBundleMakeButton(right,"Apply Selected",UDim2.new(0,0,0,263),UDim2.new(1,0,0,34),Color3.fromRGB(0,145,95)); apply.ZIndex=92

    local function clearPreview()
        if bodyBundleWorld then bodyBundleWorld:ClearAllChildren() end
        bodyBundlePreview=nil
        previewBasePivot=nil
        previewFloorY=nil
    end

    local applySelected
    local function loadBundle(bundleId)
        if not isR15 then status.Text="R15 is required. Switch to R15 and respawn."; return end
        bundleId=tonumber(bundleId or selectedBundleId)
        if not bundleId then status.Text="Select a body bundle from the catalog first."; return end
        status.Text="Loading bundle and building preview..."
        task.spawn(function()
            local ok, result = pcall(function()
                local details=AssetService:GetBundleDetailsAsync(bundleId)
                local outfitId
                for _,item in ipairs(details.Items or {}) do if item.Type=="UserOutfit" then outfitId=item.Id break end end
                if not outfitId then error("This bundle has no UserOutfit.") end
                local desc=Players:GetHumanoidDescriptionFromOutfitIdAsync(outfitId)
                local donor=Players:CreateHumanoidModelFromDescriptionAsync(desc,Enum.HumanoidRigType.R15)
                desc:Destroy()
                for _,n in ipairs(bodyBundlePartNames) do if not donor:FindFirstChild(n) then donor:Destroy(); error("Missing R15 part: "..n) end end
                return donor
            end)
            if not bodyBundleModal or not bodyBundleModal.Parent then if ok then result:Destroy() end return end
            if not ok then status.Text="Load failed: "..tostring(result); return end
            if bodyBundleDonor then bodyBundleDonor:Destroy() end
            result.Archivable=true
            for _,descendant in ipairs(result:GetDescendants()) do
                pcall(function() descendant.Archivable=true end)
            end
            bodyBundleDonor=result
            clearPreview()
            local char=player.Character
            local originalColors={}
            if char then for _,n in ipairs(bodyBundlePartNames) do local p=char:FindFirstChild(n); if p and p:IsA("BasePart") then originalColors[n]=p.Color end end end
            local preview=result:Clone()
            if not preview then error("Could not clone the generated R15 preview rig.") end
            preview.Name="BodyBundlePreview"
            preview.Parent=world
            preview:PivotTo(CFrame.new(0,4,0)*CFrame.Angles(0,math.rad(180),0))
            local boxCF,boxSize=preview:GetBoundingBox()
            local bottomY=boxCF.Position.Y-boxSize.Y/2
            local floor=Instance.new("Part"); floor.Name="PreviewFloorTrap"; floor.Size=Vector3.new(12,1,12); floor.CFrame=CFrame.new(0,bottomY-0.5,0); floor.Transparency=1; floor.Anchored=true; floor.CanCollide=true; floor.CanTouch=false; floor.Parent=world
            local wallHeight=math.max(10,boxSize.Y+4)
            local wall1=Instance.new("Part"); wall1.Name="PreviewWallTrap"; wall1.Size=Vector3.new(1,wallHeight,12); wall1.CFrame=CFrame.new(-6,bottomY+boxSize.Y/2,0); wall1.Transparency=1; wall1.Anchored=true; wall1.CanCollide=true; wall1.CanTouch=false; wall1.Parent=world
            local wall2=wall1:Clone(); wall2.CFrame=CFrame.new(6,bottomY+boxSize.Y/2,0); wall2.Parent=world
            local wall3=Instance.new("Part"); wall3.Name="PreviewBackWallTrap"; wall3.Size=Vector3.new(12,wallHeight,1); wall3.CFrame=CFrame.new(0,bottomY+boxSize.Y/2,-6); wall3.Transparency=1; wall3.Anchored=true; wall3.CanCollide=true; wall3.CanTouch=false; wall3.Parent=world
            local wall4=wall3:Clone(); wall4.Name="PreviewFrontWallTrap"; wall4.CFrame=CFrame.new(0,bottomY+boxSize.Y/2,6); wall4.Parent=world
            local ph=preview:FindFirstChildOfClass("Humanoid")
            if ph then
                ph.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
                previewBaseHipHeight = ph.HipHeight
            else
                previewBaseHipHeight = 2
            end
            previewBasePivot = preview:GetPivot()
            previewFloorY = bottomY
            for _,d in ipairs(preview:GetDescendants()) do
                if d:IsA("Script") or d:IsA("LocalScript") then d:Destroy()
                elseif d:IsA("BasePart") then d.Anchored=false; d.CanCollide=true; d.CanTouch=false; d.CanQuery=false; d.LocalTransparencyModifier=0 end
            end
            bodyBundlePreview=preview
            camera.FieldOfView = 38
            setHip(bodyBundleHipHeight)
            frameBodyPreview()
            status.Text="Preview loaded from catalog. Adjust HipHeight until the feet rest on the floor."
            if silentRestore and bodyBundleAutoRestoreState and tonumber(bodyBundleAutoRestoreState.Id) == tonumber(bundleId) then
                local restoreState = bodyBundleAutoRestoreState
                bodyBundleAutoRestoreState = nil
                task.defer(function()
                    if bodyBundleApplySelected and bodyBundleModal and bodyBundleModal.Parent then
                        bodyBundleApplySelected()
                        if pendingDynamicHeadRestore and player.Character then
                            local savedHead = pendingDynamicHeadRestore
                            pendingDynamicHeadRestore = nil
                            tryOn({Id=savedHead.Id, Name=savedHead.Name or "Dynamic Head", BundleId=savedHead.BundleId, AssetType="DynamicHead"}, player.Character)
                        end
                        task.delay(0.25, closeBodyBundleTab)
                    end
                end)
            end
        end)
    end
    load.MouseButton1Click:Connect(function() loadBundle(selectedBundleId) end)
    if selectedBundleId then task.defer(function() loadBundle(selectedBundleId) end) end

    applySelected = function()
        local liveChar = player.Character
        local liveHum = liveChar and liveChar:FindFirstChildOfClass("Humanoid")
        local liveRoot = liveChar and liveChar:FindFirstChild("HumanoidRootPart")
        if not liveChar or not liveHum or liveHum.RigType ~= Enum.HumanoidRigType.R15 or not liveRoot then
            status.Text = "Applying requires an R15 character."
            return
        end
        if not bodyBundleDonor then
            status.Text = "Bundle rig is not loaded yet. Select a bundle and wait for its preview."
            return
        end

        local selectedNames = {}
        for group, enabled in pairs(bodyBundleSelected) do
            if enabled then
                for _, partName in ipairs(bodyBundleGroups[group]) do
                    table.insert(selectedNames, partName)
                end
            end
        end
        if #selectedNames == 0 then status.Text = "Select at least one body part."; return end
        status.Text = "Applying selected body parts..."

        local backup
        local clones = {}
        local oldRequiresNeck, oldPlatformStand, oldRootAnchored
        local ok, err = pcall(function()
            local oldColors, targets = {}, {}
            local donorMap, oldToNew = {}, {}
            local selectedSet = {}
            for _, name in ipairs(selectedNames) do selectedSet[name] = true end

            for _, name in ipairs(bodyBundlePartNames) do
                local target = liveChar:FindFirstChild(name)
                local source = bodyBundleDonor:FindFirstChild(name)
                if selectedSet[name] then
                    if not target or not target:IsA("BasePart") or not source or not source:IsA("BasePart") then
                        error("Missing selected live or bundle body part: " .. name)
                    end
                    targets[name] = target
                    oldColors[name] = target.Color
                elseif target and target:IsA("BasePart") and source and source:IsA("BasePart") then
                                                                                   
                    targets[name] = target
                end
            end

            for _, name in ipairs(bodyBundlePartNames) do
                local source, target = bodyBundleDonor:FindFirstChild(name), targets[name]
                if selectedSet[name] then
                    local clone = source:Clone()
                    if not clone then error("Could not clone body part: " .. name) end
                    clone.CFrame = liveRoot.CFrame * bodyBundleDonor.HumanoidRootPart.CFrame:Inverse() * source.CFrame
                    clone.Color = oldColors[name]
                    clone.Anchored = true
                    clones[name] = clone
                    bodyBundleMapTree(source, clone, donorMap)
                    bodyBundleMapTree(target, clone, oldToNew)
                elseif source and target then
                    bodyBundleMapTree(source, target, donorMap)
                end
            end

            donorMap[bodyBundleDonor.HumanoidRootPart] = liveRoot
            for _, attachment in ipairs(bodyBundleDonor.HumanoidRootPart:GetChildren()) do
                if attachment:IsA("Attachment") then
                    local existing = liveRoot:FindFirstChild(attachment.Name)
                    if existing and existing:IsA("Attachment") then
                        donorMap[attachment] = existing
                    else
                        local copied = attachment:Clone()
                        copied.Parent = liveRoot
                        donorMap[attachment] = copied
                    end
                end
            end

            for _, name in ipairs(selectedNames) do
                bodyBundleRemapConstraintReferences(clones[name], donorMap)
            end
            backup = Instance.new("Folder")
            backup.Name = "_BodyBundleBackup"
            backup.Parent = liveChar
            oldRequiresNeck = liveHum.RequiresNeck
            oldPlatformStand = liveHum.PlatformStand
            oldRootAnchored = liveRoot.Anchored
            liveHum.RequiresNeck = false
            liveHum.PlatformStand = true
            liveRoot.Anchored = true

            for _, name in ipairs(selectedNames) do
                targets[name].Name = "_OLD_" .. name
                targets[name].Parent = backup
            end
            for _, name in ipairs(selectedNames) do
                clones[name].Parent = liveChar
                clones[name].Name = name
            end
            bodyBundleRemapConstraintReferences(liveChar, oldToNew)

            liveHum.HipHeight = bodyBundleHipHeight
            for _, name in ipairs(selectedNames) do clones[name].Anchored = false end
            task.wait(0.2)
            liveRoot.AssemblyLinearVelocity = Vector3.zero
            liveRoot.AssemblyAngularVelocity = Vector3.zero
            backup:Destroy()
            backup = nil
            liveRoot.Anchored = oldRootAnchored
            liveHum.PlatformStand = oldPlatformStand
            liveHum.RequiresNeck = oldRequiresNeck
            bodyBundleAutoRestoreState = {
                Id = selectedBundleId,
                Selected = table.clone(bodyBundleSelected),
                HipHeight = bodyBundleHipHeight
            }
            updateWearing()
            if AutoSaveOutfit then AutoSaveOutfit() end
        end)

        if not ok then
            for _, clone in pairs(clones) do
                if clone and clone.Parent then clone:Destroy() end
            end
            if backup and backup.Parent then
                for _, child in ipairs(backup:GetChildren()) do
                    local originalName = child.Name:gsub("^_OLD_", "")
                    child.Name = originalName
                    child.Parent = liveChar
                end
                backup:Destroy()
            end
            if liveRoot and oldRootAnchored ~= nil then liveRoot.Anchored = oldRootAnchored end
            if liveHum and oldPlatformStand ~= nil then liveHum.PlatformStand = oldPlatformStand end
            if liveHum and oldRequiresNeck ~= nil then liveHum.RequiresNeck = oldRequiresNeck end
            status.Text = "Apply failed: " .. tostring(err)
        else
            status.Text = "Selected body parts applied locally. Original skin colors preserved."
        end
    end
    bodyBundleApplySelected = applySelected
    apply.Activated:Connect(function()
        status.Text = "Applying selected body parts..."
        task.spawn(applySelected)
    end)
end

sharedEnv.__RobCatalogIsCurrentCharacterR15 = function()
    local character = player.Character
    local humanoid = character and (character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5))
    return humanoid ~= nil and humanoid.RigType == Enum.HumanoidRigType.R15
end

local addCategoryButton

addCategoryButton = function(text, assetType, width)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(0,width or 90,1,0)
	button.BackgroundColor3 = Color3.fromRGB(45,45,45)
	button.TextColor3 = Color3.new(1,1,1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.Text = text
	button.Parent = categoryScroll
	Instance.new("UICorner", button).CornerRadius = UDim.new(0,6)
	if assetType == "Anim Packs" then
		table.insert(animPackButtons, button)
		button.Text = animPacksIsR15 and "Anim Packs" or "Anim Packs ⚠"
		button.BackgroundColor3 = animPacksIsR15 and Color3.fromRGB(45,45,45) or Color3.fromRGB(75,55,45)
	end

	button.MouseButton1Click:Connect(function()
		if assetType == "Body Bundles" then
            currentIsLayeredClothingTab = false
            currentAssetType="Body Bundles"
            currentQuery=bodyBundleSearchBar.Text
            updateSearchControls()
            loadMore(true)
		elseif assetType == "Anim Packs" then
            currentIsLayeredClothingTab = false
			currentAssetType = "Anim Packs"
            currentQuery = ""
            searchBar.Text = ""
            updateSearchControls()
			loadMore(true)
        elseif assetType == Enum.AvatarAssetType.DynamicHead then
            currentIsLayeredClothingTab = false
            currentAssetType = Enum.AvatarAssetType.DynamicHead
            currentQuery = dynamicHeadSearchBar.Text
            updateSearchControls()
            loadMore(true)
        elseif type(assetType) == "table" and assetType._layered then
            currentAssetType = assetType._layered
            currentIsLayeredClothingTab = true
            currentQuery = layeredClothingSearchBar.Text
            updateSearchControls()
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not hum or hum.RigType ~= Enum.HumanoidRigType.R15 then
                clearItems()
                emptyText.Text = "Layered Clothing is R15 only. Switch to R15 and respawn."
                emptyState.Visible = true
                return
            end
            loadMore(true)
        elseif type(assetType) == "table" and assetType._group then
            currentAssetType = nil
            currentIsLayeredClothingTab = false
            updateSearchControls()
            if sharedEnv.__RobCatalogShowWelcome then sharedEnv.__RobCatalogShowWelcome() end
			clearCategoryButtons()
			addCategoryButton("‹ Back", {_back = true}, 75)
			for _, category in ipairs(assetType.items) do
				addCategoryButton(category[1], category[2], category[3] or 90)
			end
		elseif type(assetType) == "table" and assetType._back then
            currentAssetType = nil
            currentIsLayeredClothingTab = false
            updateSearchControls()
            if sharedEnv.__RobCatalogShowWelcome then sharedEnv.__RobCatalogShowWelcome() end
			clearCategoryButtons()
			addCategoryButton("Accessories", {_group = true, items = {
				{"Hats", Enum.AvatarAssetType.Hat}, {"Hair", Enum.AvatarAssetType.HairAccessory},
				{"Face", Enum.AvatarAssetType.FaceAccessory}, {"Neck", Enum.AvatarAssetType.NeckAccessory},
				{"Shoulder", Enum.AvatarAssetType.ShoulderAccessory}, {"Front", Enum.AvatarAssetType.FrontAccessory},
				{"Back", Enum.AvatarAssetType.BackAccessory}, {"Waist", Enum.AvatarAssetType.WaistAccessory}
			}}, 105)
			addCategoryButton("Clothing", {_group = true, items = {
				{"Shirts", Enum.AvatarAssetType.Shirt}, {"Pants", Enum.AvatarAssetType.Pants},
				{"T-Shirts", Enum.AvatarAssetType.TShirt}
			}}, 100)
            if not sharedEnv.__RobCatalogIsCurrentCharacterR15() then addCategoryButton("Bundles", "Bundles", 85) end
			addCategoryButton("Body", "Body", 70)
			addCategoryButton("Outfits", "Outfits", 85)
            addCategoryButton("Favorites", "Favorites", 90)
			addCategoryButton("Settings", "Settings", 85)
            addCategoryButton("Music Player", "Music Player", 112)
            addCategoryButton("Accessory Studio", "Accessory Studio", 125)
            if sharedEnv.__RobCatalogIsCurrentCharacterR15() then
                addCategoryButton("Anim Packs", "Anim Packs", 100)
                addCategoryButton("Body Bundles", "Body Bundles", 112)
                addCategoryButton("Dynamic Heads", Enum.AvatarAssetType.DynamicHead, 120)
                addCategoryButton("Layered Clothing", {_group = true, items = makeLayeredCategoryItems()}, 132)
            end
        else
            currentAssetType = assetType
            currentIsLayeredClothingTab = false
            updateSearchControls()
            loadMore(true)
        end
	end)
end

local function buildMainCategories()
	clearCategoryButtons()
	addCategoryButton("Accessories", {_group = true, items = {
		{"Hats", Enum.AvatarAssetType.Hat}, {"Hair", Enum.AvatarAssetType.HairAccessory},
		{"Face", Enum.AvatarAssetType.FaceAccessory}, {"Neck", Enum.AvatarAssetType.NeckAccessory},
		{"Shoulder", Enum.AvatarAssetType.ShoulderAccessory}, {"Front", Enum.AvatarAssetType.FrontAccessory},
		{"Back", Enum.AvatarAssetType.BackAccessory}, {"Waist", Enum.AvatarAssetType.WaistAccessory}
	}}, 105)
	addCategoryButton("Clothing", {_group = true, items = {
		{"Shirts", Enum.AvatarAssetType.Shirt}, {"Pants", Enum.AvatarAssetType.Pants},
		{"T-Shirts", Enum.AvatarAssetType.TShirt}
	}}, 100)
    if not sharedEnv.__RobCatalogIsCurrentCharacterR15() then addCategoryButton("Bundles", "Bundles", 85) end
	addCategoryButton("Body", "Body", 70)
	addCategoryButton("Outfits", "Outfits", 85)
	addCategoryButton("Favorites", "Favorites", 90)
	addCategoryButton("Settings", "Settings", 85)
            addCategoryButton("Music Player", "Music Player", 112)
            addCategoryButton("Accessory Studio", "Accessory Studio", 125)
    if sharedEnv.__RobCatalogIsCurrentCharacterR15() then
        addCategoryButton("Anim Packs", "Anim Packs", 100)
        addCategoryButton("Body Bundles", "Body Bundles", 112)
        addCategoryButton("Dynamic Heads", Enum.AvatarAssetType.DynamicHead, 120)
        addCategoryButton("Layered Clothing", {_group = true, items = makeLayeredCategoryItems()}, 132)
    end
end

local function searchableTabForEmptyState() return currentAssetType == "Accessories" or currentAssetType == "Clothing" or currentAssetType == "Anim Packs" or currentAssetType == "Body Bundles" or currentAssetType == Enum.AvatarAssetType.DynamicHead or currentIsLayeredClothingTab or typeof(currentAssetType) == "EnumItem" end

local function updateSearch()
	scroll.CanvasSize = UDim2.new(0,0,0,0)
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		scroll.CanvasSize = UDim2.new(0,0,0,layout.AbsoluteContentSize.Y)
	end)

    local visibleCards = 0
	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("ImageButton") then
			local name = child:FindFirstChild("name") or child:FindFirstChild("TextLabel")
			local matches = true
			local activeSearch = getSearchBoxForTab(currentAssetType)
			if name and activeSearch and name.Text:lower():find(activeSearch.Text:lower(), 1, true) == nil then matches = false end
			child.Visible = matches
            if matches then visibleCards += 1 end
		end
	end
    emptyState.Position = UDim2.new(wearingFrame.Visible and 0.63 or 0.5, 0, 0.67, 0)
    emptyState.Visible = searchableTabForEmptyState and searchableTabForEmptyState() and visibleCards == 0 and not loading
    emptyText.Text = currentAssetType == "Anim Packs" and "Couldn't find animation pack" or (currentAssetType == "Body Bundles" and "Couldn't find body bundle" or (currentAssetType == Enum.AvatarAssetType.DynamicHead and "Couldn't find dynamic head" or "Couldn't find accessory or clothing"))
end

local function clearItems()
    emptyState.Visible = false
    if activeCatalogPreviewClear then activeCatalogPreviewClear(); activeCatalogPreviewClear = nil end
	for _,v in ipairs(scroll:GetChildren()) do
		if v:IsA("GuiObject") and not v:IsA("UIGridLayout") then
			v:Destroy()
		end
	end

	scroll.CanvasPosition = Vector2.zero
end

local SelectedBodyPart = "All"

local Parts = {
	"All",
	"Head",
	"Torso",
	"Left Arm",
	"Right Arm",
	"Left Leg",
	"Right Leg"
}

local partSelector = Instance.new("TextButton")
partSelector.Size = UDim2.new(0,120,0,30)
partSelector.Position = UDim2.new(1,-130,0,50)
partSelector.BackgroundColor3 = Color3.fromRGB(45,45,45)
partSelector.Text = "All"
partSelector.TextColor3 = Color3.new(1,1,1)
partSelector.Parent = frame

Instance.new("UICorner",partSelector)

partSelector.Visible = false

sharedEnv.__RobCatalogShowWelcome = function()
    clearItems()
    scroll.Visible = false
    welcomeUI.panel.Visible = true
    emptyState.Visible = false
    bodyFrame.Visible = false
    partSelector.Visible = false
end

local index = 1

local accessoryStudioProfiles = setmetatable({}, {__mode = "k"})

partSelector.MouseButton1Click:Connect(function()
	index += 1
	if index > #Parts then
		index = 1
	end

	SelectedBodyPart = Parts[index]
	partSelector.Text = Parts[index]
end)

animationSlots = {
    {key="idle", label="Idle", assetType=51, folder="idle"},
    {key="walk", label="Walk", assetType=55, folder="walk"},
    {key="run", label="Run", assetType=53, folder="run"},
    {key="jump", label="Jump", assetType=52, folder="jump"},
    {key="fall", label="Fall", assetType=50, folder="fall"},
    {key="climb", label="Climb", assetType=48, folder="climb"},
    {key="swim", label="Swim", assetType=54, folder="swim"},
}
local function getAnimationSlot(item)
    local t = item and item.AssetType
    if type(t) == "table" then t = t.Id or t.id or t.Name end
    local n = tonumber(t)
    if not n and item and item.Type == "Asset" then n = tonumber(item.AssetTypeId) end
    if n then
        for _, slot in ipairs(animationSlots) do if slot.assetType == n then return slot end end
    end
    local name = string.lower(tostring((item and item.Name) or t or ""))
    for _, slot in ipairs(animationSlots) do if name:find(slot.label:lower(), 1, true) then return slot end end
    return nil
end

local animationModal, animationModalWorld, animationModalRig, animationModalAnimator
local animationModalTrack
local activeAnimationBundle, activeAnimationItems = nil, {}
local function stopAnimationPreview()
    if animationModalTrack then pcall(function() animationModalTrack:Stop(0.1) end); animationModalTrack = nil end
end
local function destroyAnimationModal()
    stopAnimationPreview()
    if animationModal then animationModal:Destroy(); animationModal = nil end
    animationModalWorld, animationModalRig, animationModalAnimator = nil, nil, nil
end
local function animationAssetId(item)
    return tostring(item and (item.Id or item.id) or "")
end

local function resolveAnimationClips(item, slot)
    local clips = {}
    local assetId = animationAssetId(item)
    if not assetId:match("^%d+$") then return clips end
    local propertyByKey = {
        idle = "IdleAnimation", walk = "WalkAnimation", run = "RunAnimation",
        jump = "JumpAnimation", fall = "FallAnimation", climb = "ClimbAnimation", swim = "SwimAnimation",
    }
    local prop = propertyByKey[slot.key]
    if prop then
        pcall(function()
            local description = Instance.new("HumanoidDescription")
            description[prop] = tonumber(assetId)
            local dummy = game:GetService("Players"):CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
            local animate = dummy:FindFirstChild("Animate")
            local folderNames = {slot.folder}
            if slot.key == "swim" then folderNames = {"swim", "swimidle"} end
            if animate then
                for _, folderName in ipairs(folderNames) do
                    local folder = animate:FindFirstChild(folderName)
                    if folder then
                        for _, child in ipairs(folder:GetChildren()) do
                            if child:IsA("Animation") and child.AnimationId ~= "" then
                                clips[#clips+1] = {Name=child.Name, AnimationId=child.AnimationId}
                            end
                        end
                    end
                end
            end
            dummy:Destroy()
        end)
    end
    if #clips == 0 then
        pcall(function()
            local objects = game:GetObjects("rbxassetid://" .. assetId)
            for _, object in ipairs(objects or {}) do
                if object:IsA("Animation") and object.AnimationId ~= "" then
                    clips[#clips+1] = {Name=object.Name, AnimationId=object.AnimationId}
                end
                for _, child in ipairs(object:GetDescendants()) do
                    if child:IsA("Animation") and child.AnimationId ~= "" then
                        clips[#clips+1] = {Name=child.Name, AnimationId=child.AnimationId}
                    end
                end
                object:Destroy()
            end
        end)
    end
    return clips
end

local function applyAnimationSlots(slotMap)
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum or hum.RigType ~= Enum.HumanoidRigType.R15 then return false, "R15 is required" end
    local animate = char:FindFirstChild("Animate") or char:WaitForChild("Animate", 4)
    if not animate then return false, "Animate script was not found" end
    for _, track in ipairs(hum:GetPlayingAnimationTracks()) do pcall(function() track:AdjustWeight(0, 0); track:Stop(0) end) end
    animate.Disabled = true
    for key, item in pairs(slotMap) do
        local slot
        for _, candidate in ipairs(animationSlots) do if candidate.key == key then slot = candidate; break end end
        local folders = {}
        if slot then
            local primary = animate:FindFirstChild(slot.folder)
            if primary then folders[#folders+1] = primary end
            if key == "swim" then
                local swimIdle = animate:FindFirstChild("swimidle")
                if swimIdle then folders[#folders+1] = swimIdle end
            end
        end
        local clips = item.ResolvedAnimations or {}
        if #clips == 0 then
            local fallbackId = animationAssetId(item)
            if fallbackId:match("^%d+$") then clips = {{Name="Animation1", AnimationId="rbxassetid://" .. fallbackId}} end
        end
        if #folders > 0 and #clips > 0 then
            for _, folder in ipairs(folders) do
                for _, child in ipairs(folder:GetChildren()) do if child:IsA("Animation") then child:Destroy() end end
                for i, clip in ipairs(clips) do
                    local a = Instance.new("Animation")
                    a.Name = clip.Name or ("Animation" .. i)
                    a.AnimationId = clip.AnimationId
                    a.Parent = folder
                end
                folder:SetAttribute("RobCatalogManagedAnimation", true)
            end
        end
    end
    task.wait(0.1)
    if animate.Parent then animate.Disabled = false end
    return true
end

restoreSavedAnimationSlots = function(data)
    local character = player.Character
    local animate = character and character:FindFirstChild("Animate")
    if not animate or type(data) ~= "table" then return end
    local slotByFolder = {}
    for _, slot in ipairs(animationSlots or {}) do slotByFolder[slot.folder] = slot end
    local slotMap = {}
    for folderName, clips in pairs(data) do
        local slot = slotByFolder[folderName]
        if slot and type(clips) == "table" and #clips > 0 then
            slotMap[slot.key] = {Id=0, Name="Saved Animation", ResolvedAnimations=clips}
        end
    end
    if next(slotMap) then
        local ok, err = applyAnimationSlots(slotMap)
    end
end

local function openAnimationBundle(entry)
    if not animPacksIsR15 then return end
    entry.Id = tonumber(entry.Id or entry.id) or entry.Id
    destroyAnimationModal()
    activeAnimationBundle = entry
    table.clear(activeAnimationItems)
    local modal = Instance.new("Frame")
    modal.Name = "AnimationBundleWindow"
    modal.Size = UDim2.new(0, 620, 0, 390)
    modal.Position = UDim2.new(0.5, -310, 0.5, -195)
    modal.BackgroundColor3 = Color3.fromRGB(30,30,30)
    modal.BorderSizePixel = 0
    modal.ZIndex = 80
    modal.Parent = gui
    animationModal = modal
    Instance.new("UICorner", modal).CornerRadius = UDim.new(0, 10)
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1,-50,0,36); title.Position = UDim2.new(0,12,0,4)
    title.BackgroundTransparency = 1; title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = Color3.new(1,1,1); title.Font = Enum.Font.GothamBold; title.TextSize = 18
    title.Text = entry.Name or "Animation Pack"; title.ZIndex = 81; title.Parent = modal
    local close = Instance.new("TextButton")
    close.Size = UDim2.new(0,32,0,30); close.Position = UDim2.new(1,-38,0,6)
    close.Text = "X"; close.Font = Enum.Font.GothamBold; close.TextSize = 16
    close.TextColor3 = Color3.new(1,1,1); close.BackgroundColor3 = Color3.fromRGB(150,60,60); close.ZIndex = 81; close.Parent = modal
    Instance.new("UICorner", close).CornerRadius = UDim.new(0,6)
    close.MouseButton1Click:Connect(destroyAnimationModal)
    local viewport = Instance.new("ViewportFrame")
    viewport.Size = UDim2.new(0,270,0,300); viewport.Position = UDim2.new(0,12,0,44)
    viewport.BackgroundColor3 = Color3.fromRGB(22,22,22); viewport.Ambient = Color3.fromRGB(200,200,200)
    viewport.LightColor = Color3.new(1,1,1); viewport.ZIndex = 81; viewport.Parent = modal
    Instance.new("UICorner", viewport).CornerRadius = UDim.new(0,8)
    local world = Instance.new("WorldModel"); world.Parent = viewport; animationModalWorld = world
    local camera = Instance.new("Camera"); camera.FieldOfView = 35; camera.Parent = viewport; viewport.CurrentCamera = camera
    local char = player.Character
    if char then
        local wasArchivable = char.Archivable; char.Archivable = true
        local ok, clone = pcall(function() return char:Clone() end)
        char.Archivable = wasArchivable
        if ok and clone then
            for _, d in ipairs(clone:GetDescendants()) do
                if d:IsA("LuaSourceContainer") or d:IsA("Tool") or d:IsA("Sound") then d:Destroy() end
            end
            local hum = clone:FindFirstChildOfClass("Humanoid")
            local root = clone:FindFirstChild("HumanoidRootPart")
            if hum and root then
                local animate = clone:FindFirstChild("Animate"); if animate then animate:Destroy() end
                for _, tr in ipairs(hum:GetPlayingAnimationTracks()) do pcall(function() tr:Stop(0) end) end
                animationModalRig = clone; clone.Parent = world
                clone:PivotTo(CFrame.new(0,0,0) * CFrame.Angles(0, math.pi, 0))
                root.Anchored = true
                pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end)
                animationModalAnimator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
                camera.CFrame = CFrame.lookAt(Vector3.new(0,3.2,12), Vector3.new(0,1.8,0))
            else clone:Destroy() end
        end
    end
    local slotsPanel = Instance.new("ScrollingFrame")
    slotsPanel.Size = UDim2.new(1,-302,0,245); slotsPanel.Position = UDim2.new(0,292,0,44)
    slotsPanel.BackgroundTransparency = 1; slotsPanel.BorderSizePixel = 0; slotsPanel.ScrollBarThickness = 5
    slotsPanel.ScrollingDirection = Enum.ScrollingDirection.Y; slotsPanel.CanvasSize = UDim2.new(0,0,0,0)
    slotsPanel.AutomaticCanvasSize = Enum.AutomaticSize.Y; slotsPanel.ZIndex = 81; slotsPanel.Parent = modal
    local list = Instance.new("UIListLayout"); list.Padding = UDim.new(0,5); list.Parent = slotsPanel
    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1,-302,0,28); status.Position = UDim2.new(0,292,0,292)
    status.BackgroundTransparency = 1; status.Text = "Loading animation slots..."; status.TextWrapped = true
    status.TextColor3 = Color3.fromRGB(200,200,200); status.Font = Enum.Font.Gotham; status.TextSize = 12
    status.ZIndex = 81; status.Parent = modal
    local applyOne = Instance.new("TextButton")
    applyOne.Size = UDim2.new(0,135,0,34); applyOne.Position = UDim2.new(0,292,1,-44)
    applyOne.Text = "Apply Selected"; applyOne.Font = Enum.Font.GothamBold; applyOne.TextSize = 13
    applyOne.TextColor3 = Color3.new(1,1,1); applyOne.BackgroundColor3 = Color3.fromRGB(0,135,210); applyOne.ZIndex = 81; applyOne.Parent = modal
    Instance.new("UICorner", applyOne).CornerRadius = UDim.new(0,6)
    local applyAll = Instance.new("TextButton")
    applyAll.Size = UDim2.new(0,135,0,34); applyAll.Position = UDim2.new(0,437,1,-44)
    applyAll.Text = "Apply All"; applyAll.Font = Enum.Font.GothamBold; applyAll.TextSize = 13
    applyAll.TextColor3 = Color3.new(1,1,1); applyAll.BackgroundColor3 = Color3.fromRGB(0,160,100); applyAll.ZIndex = 81; applyAll.Parent = modal
    Instance.new("UICorner", applyAll).CornerRadius = UDim.new(0,6)
    local selectedKey
    local slotMap = {}
    local function previewSlot(key, item)
        selectedKey = key; stopAnimationPreview()
        local clips = item.ResolvedAnimations or {}
        local clip = clips[1]
        if not clip or not clip.AnimationId or clip.AnimationId == "" or not animationModalAnimator then
            status.Text = "Could not resolve a playable animation for this slot."; return
        end
        local animation = Instance.new("Animation"); animation.AnimationId = clip.AnimationId
        local ok, track = pcall(function() return animationModalAnimator:LoadAnimation(animation) end)
        if ok and track then
            animationModalTrack = track
            track.Looped = true
            local played, playErr = pcall(function() track:Play(0.15) end)
            status.Text = played and ("Previewing " .. key .. " · " .. clip.AnimationId) or ("Preview failed: " .. tostring(playErr))
        else status.Text = "Preview failed to load the resolved animation. Check that the clip is accessible." end
    end
    task.spawn(function()
        local ok, details = pcall(function() return AssetService:GetBundleDetailsAsync(entry.Id) end)
        if not modal.Parent then return end
        if not ok or type(details) ~= "table" or type(details.Items) ~= "table" then status.Text = "Couldn't load this animation bundle."; return end
        for _, item in ipairs(details.Items) do
            local slot = getAnimationSlot(item)
            if slot and item.Id then
                local clips = resolveAnimationClips(item, slot)
                if #clips > 0 then
                    item.ResolvedAnimations = clips
                    slotMap[slot.key] = item
                end
            end
        end
        for _, slot in ipairs(animationSlots) do
            local item = slotMap[slot.key]
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(1,-8,0,30); b.BackgroundColor3 = item and Color3.fromRGB(55,55,55) or Color3.fromRGB(38,38,38)
            b.TextColor3 = item and Color3.new(1,1,1) or Color3.fromRGB(110,110,110)
            b.Font = Enum.Font.GothamBold; b.TextSize = 13
            b.Text = item and (slot.label .. "  ·  " .. tostring(item.Name or item.Id)) or (slot.label .. "  ·  Not included")
            b.TextXAlignment = Enum.TextXAlignment.Left; b.ZIndex = 82; b.Parent = slotsPanel
            Instance.new("UICorner", b).CornerRadius = UDim.new(0,5)
            if item then b.MouseButton1Click:Connect(function() previewSlot(slot.key, item) end) end
        end
        status.Text = "Choose a slot to preview it, then apply one or all animations."
        if next(slotMap) then
            for _, slot in ipairs(animationSlots) do if slotMap[slot.key] then previewSlot(slot.key, slotMap[slot.key]); break end end
        end
    end)
    applyOne.MouseButton1Click:Connect(function()
        if not selectedKey or not slotMap[selectedKey] then status.Text = "Select an included animation first."; return end
        local ok, err = applyAnimationSlots({[selectedKey] = slotMap[selectedKey]})
        if ok then AutoSaveOutfit() end
        status.Text = ok and ("Applied " .. selectedKey .. " animation.") or tostring(err)
    end)
    applyAll.MouseButton1Click:Connect(function()
        if not next(slotMap) then status.Text = "No animations are available to apply."; return end
        local ok, err = applyAnimationSlots(slotMap)
        if ok then AutoSaveOutfit() end
        status.Text = ok and "Applied all animations included in this bundle." or tostring(err)
    end)
end

local bodyBundleCardIds={}
local function addBodyBundleCard(item)
    local bundleId=tonumber(item.Id or item.id or item.BundleId or item.bundleId)
    if not bundleId or bundleId<=0 or bodyBundleCardIds[bundleId] then return end
    bodyBundleCardIds[bundleId]=true
    local button=Instance.new("ImageButton")
    button.Size=UDim2.new(0,100,0,120); button.BackgroundColor3=Color3.fromRGB(45,45,45); button.Parent=scroll
    Instance.new("UICorner",button).CornerRadius=UDim.new(0,8)
    local image=Instance.new("ImageLabel")
    image.Size=UDim2.new(1,-10,0,78); image.Position=UDim2.new(0,5,0,5); image.BackgroundTransparency=1
    image.ScaleType=Enum.ScaleType.Fit; image.Image="rbxthumb://type=BundleThumbnail&id="..tostring(bundleId).."&w=150&h=150"; image.Parent=button
    local label=Instance.new("TextLabel")
    label.Size=UDim2.new(1,-4,0,18); label.Position=UDim2.new(0,2,0,84); label.BackgroundTransparency=1
    label.TextColor3=Color3.new(1,1,1); label.Font=Enum.Font.GothamBold; label.TextSize=10; label.TextWrapped=true
    label.Text=tostring(item.Name or "Body Bundle"); label.Parent=button
    button.MouseButton1Click:Connect(function()
        openBodyBundlesTab(item)
    end)
end

local dynamicHeadCardIds = {}
local function addDynamicHeadCard(item)
    local assetId = tonumber(item.Id or item.id)
    if not assetId or assetId <= 0 or dynamicHeadCardIds[assetId] then return end
    dynamicHeadCardIds[assetId] = true
    local card = Instance.new("ImageButton")
    card.Size = UDim2.new(0,100,0,120)
    card.BackgroundColor3 = Color3.fromRGB(45,45,45)
    card.Parent = scroll
    Instance.new("UICorner", card).CornerRadius = UDim.new(0,8)
    local image = Instance.new("ImageLabel")
    image.Size = UDim2.new(1,-10,0,70)
    image.Position = UDim2.new(0,5,0,5)
    image.BackgroundTransparency = 1
    image.ScaleType = Enum.ScaleType.Fit
    image.Image = "rbxthumb://type=Asset&id=" .. tostring(assetId) .. "&w=150&h=150"
    image.Parent = card
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1,-4,0,20)
    label.Position = UDim2.new(0,2,0,76)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.new(1,1,1)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 10
    label.TextWrapped = true
    label.Text = tostring(item.Name or "Dynamic Head")
    label.Parent = card
    card.MouseButton1Click:Connect(function()
        tryOn({Id=assetId, BundleId=tonumber(item.BundleId), Name=tostring(item.Name or "Dynamic Head"), AssetType="DynamicHead"})
    end)
end

local function addDynamicHeadsFromBundlePage(items)
    local before = 0
    for _ in pairs(dynamicHeadCardIds) do before += 1 end
    local function inspectParts(parts, fallbackName, sourceBundleId)
        for _, part in ipairs(parts or {}) do
            local typeName = tostring(part.AssetType or part.assetType or "")
            if typeName == "DynamicHead" or typeName:match("DynamicHead$") then
                addDynamicHeadCard({Id=part.Id or part.id, BundleId=sourceBundleId,
                    Name=part.Name or (fallbackName .. " Head"), AssetType=getAvatarAssetType("DynamicHead")})
            end
        end
    end
    for _, bundle in ipairs(items or {}) do
        local sourceBundleId = tonumber(bundle.Id or bundle.id)
        if type(bundle.BundledItems) == "table" and #bundle.BundledItems > 0 then
            inspectParts(bundle.BundledItems, tostring(bundle.Name or "Bundle"), sourceBundleId)
        else
            local bundleId = tonumber(bundle.Id or bundle.id)
            if bundleId then
                local ok, details = pcall(function() return AssetService:GetBundleDetailsAsync(bundleId) end)
                if ok and type(details) == "table" and type(details.Items) == "table" then
                    inspectParts(details.Items, tostring(bundle.Name or "Bundle"), sourceBundleId)
                end
            end
        end
    end
    local after = 0
    for _ in pairs(dynamicHeadCardIds) do after += 1 end
    return after - before
end

local function addAnimationBundleCard(item)
    local bundleId = tonumber(item.Id or item.id or item.BundleId or item.bundleId)
    if not bundleId or bundleId <= 0 or animPackCardIds[bundleId] then return end
    animPackCardIds[bundleId] = true
    local button = Instance.new("ImageButton")
    button.Size = UDim2.new(0,100,0,120); button.BackgroundColor3 = Color3.fromRGB(45,45,45)
    button.Parent = scroll; Instance.new("UICorner", button).CornerRadius = UDim.new(0,8)
    local image = Instance.new("ImageLabel")
    image.Size = UDim2.new(1,-10,0,88); image.Position = UDim2.new(0,5,0,5)
    image.BackgroundTransparency = 1; image.ScaleType = Enum.ScaleType.Fit
    local thumbUrl = "rbxthumb://type=BundleThumbnail&id=" .. tostring(bundleId) .. "&w=150&h=150"
    image.Image = thumbUrl
    image.ImageTransparency = 0
    image:SetAttribute("BundleId", bundleId)
    image.Parent = button
    local ContentProvider = game:GetService("ContentProvider")
    task.spawn(function()
        for attempt = 1, 4 do
            if not image.Parent then return end
            pcall(function() ContentProvider:PreloadAsync({image}) end)
            if image.IsLoaded then return end
            task.wait(attempt * 0.75)
            if image.Parent then image.Image = thumbUrl end
        end
    end)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1,-4,0,24); label.Position = UDim2.new(0,2,1,-27)
    label.BackgroundTransparency = 1; label.TextColor3 = Color3.new(1,1,1); label.Font = Enum.Font.GothamBold
    label.TextSize = 11; label.TextWrapped = true; label.Text = tostring(item.Name or "Animation Pack"); label.Parent = button
    button.MouseButton1Click:Connect(function() openAnimationBundle(item) end)
end

local function updateAnimPackRig(character)
    task.spawn(function()
        task.wait(1)
        local hum = character and character:FindFirstChildOfClass("Humanoid")
        animPacksIsR15 = hum ~= nil and hum.RigType == Enum.HumanoidRigType.R15
        for _, b in ipairs(animPackButtons) do
            if b.Parent then
                b.Text = animPacksIsR15 and "Anim Packs" or "Anim Packs ⚠"
                b.BackgroundColor3 = animPacksIsR15 and Color3.fromRGB(45,45,45) or Color3.fromRGB(75,55,45)
            end
        end
    end)
end
if player.Character then updateAnimPackRig(player.Character) end

loadMore = function(reset)
	if loading then
		return
	end

	loading = true
    welcomeUI.panel.Visible = false
    scroll.Visible = true

    if currentAssetType == "Body Bundles" then
        if reset then
            clearItems()
            catalogPages = nil
            bodyBundleCardIds = {}
            layout.Parent = scroll
            layout.CellSize = UDim2.new(0,100,0,120)
            layout.CellPadding = UDim2.new(0,5,0,5)
            scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
            scroll.ScrollingEnabled = true
            if not bodyBundleR15Character() then
                local warning = Instance.new("TextLabel")
                warning.Size = UDim2.new(1,-24,0,90)
                warning.Position = UDim2.new(0,12,0,20)
                warning.BackgroundColor3 = Color3.fromRGB(65,45,40)
                warning.TextColor3 = Color3.new(1,1,1)
                warning.Font = Enum.Font.GothamBold
                warning.TextSize = 15
                warning.TextWrapped = true
                warning.Text = "Body Bundles require an R15 character. Switch to R15 and respawn."
                warning.Parent = scroll
                loading = false
                return
            end
            local params = CatalogSearchParams.new()
            params.SearchKeyword = (currentQuery or ""):gsub("^%s+",""):gsub("%s+$","")
            params.BundleTypes = {Enum.BundleType.BodyParts}
            pcall(function() params.Limit = 30 end)
            pcall(function() params.IncludeOffSale = catalogAdvancedFilters.includeOffSale end)
            if catalogAdvancedFilters.creatorName ~= "" then
                pcall(function() params.CreatorName = catalogAdvancedFilters.creatorName end)
                pcall(function() params.CreatorType = Enum.CreatorType.User end)
            end
            local sortNames = {Relevance="Relevance", BestSelling="BestSelling", Popular="MostPopular", ["Recently Published"]="RecentlyCreated"}
            pcall(function() params.SortType = Enum.CatalogSortType[sortNames[catalogAdvancedFilters.sortType] or "Relevance"] end)
            local ok, pages = pcall(function() return AvatarEditorService:SearchCatalogAsync(params) end)
            if not ok then
                emptyText.Text = "Body Bundle search failed: " .. tostring(pages)
                emptyState.Visible = true
            else
                catalogPages = pages
                local pageOk, items = pcall(function() return pages:GetCurrentPage() end)
                if pageOk and type(items) == "table" then
                    for _, item in ipairs(items) do addBodyBundleCard(item) end
                    if #items == 0 then
                        emptyText.Text = "No body bundles matched this search."
                        emptyState.Visible = true
                    end
                else
                    emptyText.Text = "Could not read body bundle results: " .. tostring(items)
                    emptyState.Visible = true
                end
            end
        else
            if catalogPages then
                local finished = false
                pcall(function() finished = catalogPages.IsFinished end)
                if not finished then
                    local advanced, advanceErr = pcall(function() catalogPages:AdvanceToNextPageAsync() end)
                    if advanced then
                        local pageOk, items = pcall(function() return catalogPages:GetCurrentPage() end)
                        if pageOk and type(items) == "table" then
                            for _, item in ipairs(items) do addBodyBundleCard(item) end
                        else
                        end
                    else
                    end
                end
            end
        end
        scroll.CanvasSize = UDim2.new(0,0,0,layout.AbsoluteContentSize.Y)
        loading = false
        return
    end

    if currentAssetType == Enum.AvatarAssetType.DynamicHead then
        if reset then
            clearItems()
            catalogPages = nil
            dynamicHeadCardIds = {}
            layout.Parent = scroll
            layout.CellSize = UDim2.new(0,100,0,120)
            layout.CellPadding = UDim2.new(0,5,0,5)
            scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
            scroll.ScrollingEnabled = true
            local params = CatalogSearchParams.new()
            params.SearchKeyword = (currentQuery or ""):gsub("^%s+",""):gsub("%s+$","")
            params.BundleTypes = {Enum.BundleType.BodyParts}
            pcall(function() params.Limit = 30 end)
            pcall(function() params.IncludeOffSale = catalogAdvancedFilters.includeOffSale end)
            if catalogAdvancedFilters.creatorName ~= "" then
                pcall(function() params.CreatorName = catalogAdvancedFilters.creatorName end)
                pcall(function() params.CreatorType = Enum.CreatorType.User end)
            end
            local ok, pages = pcall(function() return AvatarEditorService:SearchCatalogAsync(params) end)
            if not ok then
                emptyText.Text = "Dynamic Head search failed: " .. tostring(pages)
                emptyState.Visible = true
            else
                catalogPages = pages
                for scan = 1, 12 do
                    local pageOk, items = pcall(function() return catalogPages:GetCurrentPage() end)
                    if not pageOk or type(items) ~= "table" then
                        break
                    end
                    addDynamicHeadsFromBundlePage(items)
                    local count = 0
                    for _ in pairs(dynamicHeadCardIds) do count += 1 end
                    local finished = false
                    pcall(function() finished = catalogPages.IsFinished end)
                    if count >= 24 or finished then break end
                    local advanced = pcall(function() catalogPages:AdvanceToNextPageAsync() end)
                    if not advanced then break end
                end
                local count = 0
                for _ in pairs(dynamicHeadCardIds) do count += 1 end
                if count == 0 then
                    local fallbackParams = CatalogSearchParams.new()
                    fallbackParams.SearchKeyword = (currentQuery or ""):gsub("^%s+",""):gsub("%s+$","")
                    pcall(function() fallbackParams.Limit = 30 end)
                    local fallbackOk, fallbackPages = pcall(function() return AvatarEditorService:SearchCatalogAsync(fallbackParams) end)
                    if fallbackOk then
                        for scan = 1, 8 do
                            local pageOk, pageItems = pcall(function() return fallbackPages:GetCurrentPage() end)
                            if not pageOk or type(pageItems) ~= "table" then break end
                            for _, result in ipairs(pageItems) do
                                local assetTypeName = tostring(result.AssetType or "")
                                if (assetTypeName == "DynamicHead" or assetTypeName:match("DynamicHead$")) and tonumber(result.BundleId or result.bundleId) then
                                    addDynamicHeadCard(result)
                                end
                            end
                            count = 0
                            for _ in pairs(dynamicHeadCardIds) do count += 1 end
                            local finished = false
                            pcall(function() finished = fallbackPages.IsFinished end)
                            if count >= 24 or finished then break end
                            local advanced = pcall(function() fallbackPages:AdvanceToNextPageAsync() end)
                            if not advanced then break end
                        end
                    else
                    end
                end
                count = 0
                for _ in pairs(dynamicHeadCardIds) do count += 1 end
                if count == 0 then
                    emptyText.Text = "Roblox returned no DynamicHead assets in the searched catalog pages."
                    emptyState.Visible = true
                end
            end
        else
            if catalogPages then
                local finished = false
                pcall(function() finished = catalogPages.IsFinished end)
                if not finished then
                    for scan = 1, 8 do
                        local advanced = pcall(function() catalogPages:AdvanceToNextPageAsync() end)
                        if not advanced then break end
                        local pageOk, items = pcall(function() return catalogPages:GetCurrentPage() end)
                        if not pageOk or type(items) ~= "table" then break end
                        local added = addDynamicHeadsFromBundlePage(items)
                        local isFinished = false
                        pcall(function() isFinished = catalogPages.IsFinished end)
                        if added > 0 or isFinished then break end
                    end
                end
            end
        end
        scroll.CanvasSize = UDim2.new(0,0,0,layout.AbsoluteContentSize.Y)
        local count = 0
        for _ in pairs(dynamicHeadCardIds) do count += 1 end
        loading = false
        emptyState.Visible = count == 0
        if count == 0 then emptyText.Text = "Roblox returned no DynamicHead assets in the searched catalog pages." end
        return
    end

    if currentAssetType == "Anim Packs" and not reset then
        if catalogPages then
            local advanced = pcall(function() catalogPages:AdvanceToNextPageAsync() end)
            if advanced then
                local got, items = pcall(function() return catalogPages:GetCurrentPage() end)
                if got and type(items) == "table" then
                    for _, item in ipairs(items) do addAnimationBundleCard(item) end
                end
            end
        end
        scroll.CanvasSize = UDim2.new(0,0,0,layout.AbsoluteContentSize.Y)
        loading = false
        return
    end
	if reset then
        if currentAssetType == "Anim Packs" then
            animPackCardIds = {}
        end
		clearItems()

   local isSpecialTab = currentAssetType == "Music Player" or currentAssetType == "Accessory Studio" or currentAssetType == "Anim Packs"
   setSpecialTabLayout(isSpecialTab)
   scroll.Visible = true
   bodyFrame.Visible = false
   partSelector.Visible = false

   updateSearchControls()

   if currentAssetType == "Anim Packs" then
      if scroll.Parent ~= frame then scroll.Parent = frame end
      scroll.Visible = true
      scroll.ScrollingEnabled = true
      scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
      updateSearchControls()
      searchBar.PlaceholderText = "Search animation packs..."
      searchBar.Position = UDim2.new(0.15, 0, 0, 50)
      searchBar.Size = UDim2.new(0.55, 0, 0, 30)
      clearSearchBtn.Position = UDim2.new(0.70, 2, 0, 50)
      searchBar.ZIndex = 20
      clearSearchBtn.ZIndex = 21
      searchBar.TextEditable = true
      if not animPacksIsR15 then
         clearItems()
         layout.Parent = nil
         local warning = Instance.new("TextLabel")
         warning.Size = UDim2.new(1,-24,0,90); warning.Position = UDim2.new(0,12,0,20)
         warning.BackgroundColor3 = Color3.fromRGB(65,45,40); warning.TextColor3 = Color3.new(1,1,1)
         warning.Font = Enum.Font.GothamBold; warning.TextSize = 18; warning.TextWrapped = true
         warning.Text = "Animation Packs require an R15 character. Switch your avatar to R15 and respawn; this tab checks again after every respawn."
         warning.Parent = scroll; scroll.CanvasSize = UDim2.new(0,0,0,125)
         loading = false; return
      end
      layout.Parent = scroll
      scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
      scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y)
      scroll.ScrollingEnabled = true
      scroll.ScrollingDirection = Enum.ScrollingDirection.Y
      layout.CellSize = UDim2.new(0,100,0,120)
      layout.CellPadding = UDim2.new(0,5,0,5)
      local params = CatalogSearchParams.new()
      params.SearchKeyword = (currentQuery or ""):gsub("^%s+", ""):gsub("%s+$", "")
      pcall(function() params.BundleTypes = {Enum.BundleType.Animations} end)
      pcall(function() params.IncludeOffSale = catalogAdvancedFilters.includeOffSale end)
      if catalogAdvancedFilters.creatorName ~= "" then
          pcall(function() params.CreatorName = catalogAdvancedFilters.creatorName end)
          pcall(function() params.CreatorType = Enum.CreatorType.User end)
      end
      local sortNames = {Relevance = "Relevance", BestSelling = "BestSelling", Popular = "MostPopular", ["Recently Published"] = "RecentlyCreated"}
      local sortName = sortNames[catalogAdvancedFilters.sortType] or "Relevance"
      pcall(function() params.SortType = Enum.CatalogSortType[sortName] end)
      pcall(function() params.Limit = 30 end)
      local ok, pages = pcall(function() return AvatarEditorService:SearchCatalog(params) end)
      catalogPages = ok and pages or nil
      if catalogPages then
         local got, items = pcall(function() return catalogPages:GetCurrentPage() end)
         if got and type(items) == "table" then for _, item in ipairs(items) do addAnimationBundleCard(item) end end
      end
      scroll.CanvasSize = UDim2.new(0,0,0,layout.AbsoluteContentSize.Y)
      loading = false
      if searchableTabForEmptyState() then updateSearch() end
      return
   end

   if currentAssetType == "Music Player" then
      layout.Parent = nil
      scroll.Visible = true
      bodyFrame.Visible = false
      partSelector.Visible = false
      local contentWidth = math.max(frame.AbsoluteSize.X - 16, 320)
      local contentHeight = math.max(frame.AbsoluteSize.Y - 136, 180)
      local SoundService = game:GetService("SoundService")
      local musicSound = SoundService:FindFirstChild("RobCatalogRelaxingMusic")
      if not musicSound then
         musicSound = Instance.new("Sound")
         musicSound.Name = "RobCatalogRelaxingMusic"
         musicSound.Volume = 0.25
         musicSound.Looped = false
         musicSound.Parent = SoundService
      end
      musicSound.Looped = false

      local defaultTracks = {"9047105533", "9047104336", "9047105108", "9047104571", "9047104411", "9047105584", "9047105702", "9047104752"}
      local tracks = {}
      for _, trackId in ipairs(defaultTracks) do
         table.insert(tracks, {label = trackId, soundId = "rbxassetid://" .. trackId, isDefault = true})
      end
      for _, customTrack in ipairs(sharedEnv.__RobCatalogSessionCustomMusicTracks) do
         table.insert(tracks, customTrack)
      end
      local trackIndex = 1
      local currentTrackLabel = "Choose a track or add an ID / MP3 file"
      local pitchEffect = musicSound:FindFirstChild("RobCatalogPitchShift")
      if not pitchEffect then
         pitchEffect = Instance.new("PitchShiftSoundEffect")
         pitchEffect.Name = "RobCatalogPitchShift"
         pitchEffect.Octave = 1
         pitchEffect.Parent = musicSound
      end

      local musicPanel = Instance.new("Frame")
      musicPanel.Name = "MusicPlayerPanel"
      musicPanel.Size = UDim2.new(0, contentWidth - 8, 0, math.max(contentHeight - 8, 510))
      musicPanel.BackgroundColor3 = Color3.fromRGB(35,35,35)
      musicPanel.Position = UDim2.new(0, 4, 0, 4)
      musicPanel.Parent = scroll
      Instance.new("UICorner", musicPanel).CornerRadius = UDim.new(0,8)
      scroll.CanvasSize = UDim2.new(0, contentWidth, 0, math.max(contentHeight, 518))

      local disk = Instance.new("ImageLabel")
      disk.Name = "MusicDisk"
      disk.Size = UDim2.new(0, 104, 0, 104)
      disk.Position = UDim2.new(0.5, -52, 0, 10)
      disk.BackgroundTransparency = 1
      disk.Image = "rbxassetid://82906987144433"
      disk.ScaleType = Enum.ScaleType.Fit
      disk.Parent = musicPanel

      local heading = Instance.new("TextLabel")
      heading.Size = UDim2.new(1,-24,0,26)
      heading.Position = UDim2.new(0,12,0,118)
      heading.BackgroundTransparency = 1
      heading.Text = "Music Player"
      heading.TextColor3 = Color3.new(1,1,1)
      heading.Font = Enum.Font.GothamBold
      heading.TextSize = 20
      heading.Parent = musicPanel

      local trackLabel = Instance.new("TextLabel")
      trackLabel.Size = UDim2.new(1,-24,0,24)
      trackLabel.Position = UDim2.new(0,12,0,145)
      trackLabel.BackgroundTransparency = 1
      trackLabel.TextColor3 = Color3.fromRGB(210,210,210)
      trackLabel.Font = Enum.Font.Gotham
      trackLabel.TextSize = 13
      trackLabel.TextTruncate = Enum.TextTruncate.AtEnd
      trackLabel.Text = currentTrackLabel
      trackLabel.Parent = musicPanel

      local function makeMusicButton(label, xScale, widthScale)
         local b = Instance.new("TextButton")
         b.Size = UDim2.new(widthScale, -8, 0, 34)
         b.Position = UDim2.new(xScale, 4, 0, 174)
         b.BackgroundColor3 = Color3.fromRGB(0,145,220)
         b.TextColor3 = Color3.new(1,1,1)
         b.Font = Enum.Font.GothamBold
         b.TextSize = 13
         b.Text = label
         b.Parent = musicPanel
         Instance.new("UICorner",b).CornerRadius = UDim.new(0,6)
         return b
      end
      local previousButton = makeMusicButton("Previous", 0, 1/3)
      local pauseButton = makeMusicButton(musicSound.IsPlaying and "Pause" or "Play", 1/3, 1/3)
      local nextButton = makeMusicButton("Next", 2/3, 1/3)

      local addSongBox = Instance.new("TextBox")
      addSongBox.Name = "AddSongInput"
      addSongBox.Size = UDim2.new(1, -104, 0, 32)
      addSongBox.Position = UDim2.new(0, 10, 0, 218)
      addSongBox.BackgroundColor3 = Color3.fromRGB(48,48,48)
      addSongBox.TextColor3 = Color3.new(1,1,1)
      addSongBox.PlaceholderColor3 = Color3.fromRGB(170,170,170)
      addSongBox.PlaceholderText = "Song ID or Song.mp3"
      addSongBox.ClearTextOnFocus = false
      addSongBox.Font = Enum.Font.Gotham
      addSongBox.TextSize = 13
      addSongBox.Text = ""
      addSongBox.Parent = musicPanel
      Instance.new("UICorner", addSongBox).CornerRadius = UDim.new(0,6)

      local addSongButton = Instance.new("TextButton")
      addSongButton.Size = UDim2.new(0,82,0,32)
      addSongButton.Position = UDim2.new(1,-92,0,218)
      addSongButton.BackgroundColor3 = Color3.fromRGB(45,135,85)
      addSongButton.TextColor3 = Color3.new(1,1,1)
      addSongButton.Font = Enum.Font.GothamBold
      addSongButton.TextSize = 13
      addSongButton.Text = "Add"
      addSongButton.Parent = musicPanel
      Instance.new("UICorner", addSongButton).CornerRadius = UDim.new(0,6)

      local function makeControlLabel(text, y)
         local label = Instance.new("TextLabel")
         label.Size = UDim2.new(0,92,0,20)
         label.Position = UDim2.new(0,12,0,y)
         label.BackgroundTransparency = 1
         label.Text = text
         label.TextColor3 = Color3.fromRGB(220,220,220)
         label.Font = Enum.Font.Gotham
         label.TextSize = 12
         label.TextXAlignment = Enum.TextXAlignment.Left
         label.Parent = musicPanel
         return label
      end
      local function makeTrackBar(y, initialRatio)
         local bar = Instance.new("TextButton")
         bar.Size = UDim2.new(1,-202,0,14)
         bar.Position = UDim2.new(0,104,0,y+3)
         bar.BackgroundColor3 = Color3.fromRGB(65,65,65)
         bar.Text = ""
         bar.AutoButtonColor = false
         bar.Parent = musicPanel
         Instance.new("UICorner",bar).CornerRadius = UDim.new(1,0)
         local fill = Instance.new("Frame")
         fill.Size = UDim2.new(math.clamp(initialRatio or 0,0,1),0,1,0)
         fill.BackgroundColor3 = Color3.fromRGB(0,165,235)
         fill.BorderSizePixel = 0
         fill.Parent = bar
         Instance.new("UICorner",fill).CornerRadius = UDim.new(1,0)
         return bar, fill
      end

      makeControlLabel("Position", 258)
      local seekBar, seekFill = makeTrackBar(258, 0)
      local seekValue = Instance.new("TextLabel")
      seekValue.Size = UDim2.new(0,96,0,18)
      seekValue.Position = UDim2.new(0,12,0,278)
      seekValue.BackgroundTransparency = 1
      seekValue.Text = "0:00 / 0:00"
      seekValue.TextColor3 = Color3.fromRGB(175,175,175)
      seekValue.Font = Enum.Font.Gotham
      seekValue.TextSize = 11
      seekValue.TextXAlignment = Enum.TextXAlignment.Left
      seekValue.Parent = musicPanel

      makeControlLabel("Speed", 302)
      local speedBar, speedFill = makeTrackBar(302, 1/3)
      local function makeNumericBox(name, y, initialText, placeholder)
         local box = Instance.new("TextBox")
         box.Name = name
         box.Size = UDim2.new(0,72,0,24)
         box.Position = UDim2.new(1,-82,0,y-2)
         box.BackgroundColor3 = Color3.fromRGB(48,48,48)
         box.TextColor3 = Color3.fromRGB(240,240,240)
         box.PlaceholderColor3 = Color3.fromRGB(155,155,155)
         box.PlaceholderText = placeholder or "Value"
         box.ClearTextOnFocus = false
         box.Font = Enum.Font.Gotham
         box.TextSize = 12
         box.Text = initialText
         box.Parent = musicPanel
         Instance.new("UICorner",box).CornerRadius = UDim.new(0,5)
         return box
      end
      local speedBox = makeNumericBox("SpeedValue", 302, "1.00", "0.5-2")

      makeControlLabel("Pitch", 334)
      local pitchBar, pitchFill = makeTrackBar(334, 1/3)
      local pitchBox = makeNumericBox("PitchValue", 334, "1.00", "0.5-2")
      local seekBox = makeNumericBox("PositionValue", 258, "0", "Seconds")
      makeControlLabel("Volume", 370)
      local volumeBar, volumeFill = makeTrackBar(370, math.clamp(musicSound.Volume / 10, 0, 1))
      local volumeBox = makeNumericBox("VolumeValue", 370, string.format("%.1f", musicSound.Volume), "0-10")
      local autoNextEnabled = sharedEnv.__RobCatalogAutoNext == true
      musicSound.Looped = not autoNextEnabled
      local autoNextButton = Instance.new("TextButton")
      autoNextButton.Name = "AutoNextToggle"
      autoNextButton.Size = UDim2.new(1,-24,0,28)
      autoNextButton.Position = UDim2.new(0,12,0,402)
      autoNextButton.BackgroundColor3 = autoNextEnabled and Color3.fromRGB(45,135,85) or Color3.fromRGB(65,65,65)
      autoNextButton.TextColor3 = Color3.new(1,1,1)
      autoNextButton.Font = Enum.Font.GothamBold
      autoNextButton.TextSize = 12
      autoNextButton.Text = autoNextEnabled and "Auto Next: ON" or "Auto Next: OFF"
      autoNextButton.Parent = musicPanel
      Instance.new("UICorner",autoNextButton).CornerRadius = UDim.new(0,6)
      local visualizerFrame = Instance.new("Frame")
      visualizerFrame.Name = "LoudnessVisualizer"
      visualizerFrame.Size = UDim2.new(1,-24,0,62)
      visualizerFrame.Position = UDim2.new(0,12,0,440)
      visualizerFrame.BackgroundColor3 = Color3.fromRGB(28,28,28)
      visualizerFrame.BorderSizePixel = 0
      visualizerFrame.Parent = musicPanel
      Instance.new("UICorner",visualizerFrame).CornerRadius = UDim.new(0,6)
      local visualizerBars = {}
      for barIndex = 1, 24 do
         local visualBar = Instance.new("Frame")
         visualBar.Name = "LoudnessBar" .. barIndex
         visualBar.AnchorPoint = Vector2.new(0,1)
         visualBar.Size = UDim2.new(1/24,-3,0,3)
         visualBar.Position = UDim2.new((barIndex-1)/24,2,1,-4)
         visualBar.BackgroundColor3 = Color3.fromRGB(0,165,235)
         visualBar.BorderSizePixel = 0
         visualBar.Parent = visualizerFrame
         Instance.new("UICorner",visualBar).CornerRadius = UDim.new(1,0)
         table.insert(visualizerBars, visualBar)
      end

      local function formatTime(seconds)
         seconds = math.max(0, math.floor(seconds or 0))
         return string.format("%d:%02d", math.floor(seconds/60), seconds%60)
      end
      local function setSliderValue(bar, fill, value, minValue, maxValue, setter)
         value = math.clamp(value, minValue, maxValue)
         local ratio = (value - minValue) / (maxValue - minValue)
         fill.Size = UDim2.new(ratio,0,1,0)
         setter(value)
         return value, ratio
      end
      local function setSpeed(value)
         value = setSliderValue(speedBar, speedFill, value, 0.5, 2, function(v) musicSound.PlaybackSpeed = v end)
         speedBox.Text = string.format("%.2f", value)
      end
      local function setPitch(value)
         value = setSliderValue(pitchBar, pitchFill, value, 0.5, 2, function(v) pitchEffect.Octave = v end)
         pitchBox.Text = string.format("%.2f", value)
      end
      local function setVolume(value)
         value = setSliderValue(volumeBar, volumeFill, value, 0, 10, function(v) musicSound.Volume = v end)
         volumeBox.Text = string.format("%.1f", value)
      end
      local function setPosition(value)
         local length = musicSound.TimeLength
         if length <= 0 then return end
         value = math.clamp(value, 0, length)
         musicSound.TimePosition = value
         seekBox.Text = string.format("%.1f", value)
      end
      local function connectNumericBox(box, setter, minimum, maximum)
         box.FocusLost:Connect(function()
            local value = tonumber(box.Text)
            if value then setter(math.clamp(value, minimum, maximum)) end
         end)
      end
      connectNumericBox(speedBox, setSpeed, 0.5, 2)
      connectNumericBox(pitchBox, setPitch, 0.5, 2)
      connectNumericBox(volumeBox, setVolume, 0, 10)
      seekBox.FocusLost:Connect(function()
         local value = tonumber(seekBox.Text)
         if value and musicSound.TimeLength > 0 then
            setPosition(math.clamp(value, 0, musicSound.TimeLength))
         else
            seekBox.Text = string.format("%.1f", musicSound.TimePosition)
         end
      end)
      autoNextButton.MouseButton1Click:Connect(function()
         autoNextEnabled = not autoNextEnabled
         sharedEnv.__RobCatalogAutoNext = autoNextEnabled
         autoNextButton.Text = autoNextEnabled and "Auto Next: ON" or "Auto Next: OFF"
         autoNextButton.BackgroundColor3 = autoNextEnabled and Color3.fromRGB(45,135,85) or Color3.fromRGB(65,65,65)
         musicSound.Looped = not autoNextEnabled
      end)
      local function setTrack(idx)
         if #tracks == 0 then return end
         trackIndex = ((idx - 1) % #tracks) + 1
         local selected = tracks[trackIndex]
         musicSound.Looped = not autoNextEnabled
         musicSound:Stop()
         musicSound.SoundId = selected.soundId
         musicSound.TimePosition = 0
         currentTrackLabel = selected.label
         trackLabel.Text = currentTrackLabel
         pauseButton.Text = "Pause"
         pcall(function() musicSound:Play() end)
      end
      local function addCustomTrack()
         local raw = (addSongBox.Text or ""):gsub("^%s+",""):gsub("%s+$","")
         if raw == "" then return end
         local numericId = raw:match("^(%d+)$") or raw:match("rbxassetid://(%d+)$")
         local newTrack
         if numericId then
            newTrack = {label = "ID: " .. numericId, soundId = "rbxassetid://" .. numericId, isDefault = false}
         else
            local filename = raw:gsub('^"(.*)"$', "%1"):gsub("^'", ""):gsub("'$", "")
            filename = filename:gsub("\\", "/")
            if not filename:lower():match("%.mp3$") then filename = filename .. ".mp3" end
            local exists = false
            if type(isfile) == "function" then
               local okFile, result = pcall(isfile, filename)
               exists = okFile and result == true
            end
            if not exists or type(getcustomasset) ~= "function" then return end
            local okAsset, assetUri = pcall(getcustomasset, filename)
            if not okAsset or type(assetUri) ~= "string" or assetUri == "" then return end
            newTrack = {label = filename, soundId = assetUri, isDefault = false}
         end
         table.insert(sharedEnv.__RobCatalogSessionCustomMusicTracks, newTrack)
         table.insert(tracks, newTrack)
         addSongBox.Text = ""
         setTrack(#tracks)
      end
      previousButton.MouseButton1Click:Connect(function() setTrack(trackIndex - 1) end)
      nextButton.MouseButton1Click:Connect(function() setTrack(trackIndex + 1) end)
      pauseButton.MouseButton1Click:Connect(function()
         if musicSound.IsPlaying then
            musicSound:Pause()
            pauseButton.Text = "Play"
         elseif musicSound.SoundId == "" then
            setTrack(trackIndex)
         else
            pcall(function() musicSound:Resume() end)
            pauseButton.Text = "Pause"
         end
      end)
      addSongButton.MouseButton1Click:Connect(addCustomTrack)
      addSongBox.FocusLost:Connect(function(enterPressed)
         if enterPressed then addCustomTrack() end
      end)

      local musicInputConnections = {}
      musicPanel.Destroying:Connect(function()
         for _, connection in ipairs(musicInputConnections) do
            pcall(function() connection:Disconnect() end)
         end
      end)
      local function updateBarFromInput(bar, callback, minValue, maxValue)
         local dragging = false
         local function updateAt(x)
            local ratio = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X,1), 0, 1)
            callback(minValue + (maxValue-minValue)*ratio, ratio)
         end
         bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
               dragging = true
               updateAt(input.Position.X)
            end
         end)
         table.insert(musicInputConnections, UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
               updateAt(input.Position.X)
            end
         end))
         table.insert(musicInputConnections, UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
               dragging = false
            end
         end))
      end
      updateBarFromInput(seekBar, function(_, ratio)
         if musicSound.TimeLength > 0 then setPosition(ratio * musicSound.TimeLength) end
      end, 0, 1)
      updateBarFromInput(speedBar, function(value)
         setSpeed(value)
      end, 0.5, 2)
      updateBarFromInput(pitchBar, function(value)
         setPitch(value)
      end, 0.5, 2)
      updateBarFromInput(volumeBar, function(value)
         setVolume(value)
      end, 0, 10)

      setSpeed(musicSound.PlaybackSpeed)
      setPitch(pitchEffect.Octave)
      setVolume(musicSound.Volume)
      if musicSound.SoundId ~= "" then
         for i, track in ipairs(tracks) do
            if musicSound.SoundId == track.soundId then trackIndex = i; currentTrackLabel = track.label; break end
         end
         trackLabel.Text = currentTrackLabel
      end
      pauseButton.Text = musicSound.IsPlaying and "Pause" or "Play"

      local function advanceToNextTrack()
         if not autoNextEnabled or not musicPanel.Parent or musicPanel:GetAttribute("AutoAdvanceInProgress") then return end
         musicPanel:SetAttribute("AutoAdvanceInProgress", true)
         setTrack(trackIndex + 1)
         task.delay(1, function()
            musicPanel:SetAttribute("AutoAdvanceInProgress", false)
         end)
      end
      local musicEndedConnection = musicSound.Ended:Connect(function()
         if autoNextEnabled then
            advanceToNextTrack()
         else
            pauseButton.Text = "Play"
         end
      end)
      table.insert(musicInputConnections, musicEndedConnection)
      local musicUiConnection
      musicUiConnection = RunService.RenderStepped:Connect(function(dt)
         if not musicPanel.Parent then
            if musicUiConnection then musicUiConnection:Disconnect() end
            return
         end
         if musicSound.IsPlaying then
            disk.Rotation = (disk.Rotation + dt * 120 * math.max(musicSound.PlaybackSpeed,0.05)) % 360
         end
         local length = musicSound.TimeLength
         local position = musicSound.TimePosition
         if length > 0 then
            seekFill.Size = UDim2.new(math.clamp(position/length,0,1),0,1,0)
         else
            seekFill.Size = UDim2.new(0,0,1,0)
         end
         seekValue.Text = formatTime(position) .. " / " .. formatTime(length)
         if not seekBox:IsFocused() then seekBox.Text = string.format("%.1f", position) end
         local loudness = musicSound.IsPlaying and musicSound.PlaybackLoudness or 0
         local loudnessRatio = math.clamp(loudness / 1000, 0, 1)
         for barIndex, visualBar in ipairs(visualizerBars) do
            local wave = math.abs(math.sin((barIndex * 0.72) + os.clock() * 5))
            local height = 3 + (loudnessRatio * (12 + wave * 38))
            visualBar.Size = UDim2.new(1/24,-3,0,math.clamp(height,3,56))
         end
         if not musicSound.IsPlaying and musicSound.SoundId ~= "" and musicSound.TimeLength > 0 and musicSound.TimePosition >= musicSound.TimeLength - 0.15 then
            if autoNextEnabled then
               advanceToNextTrack()
            else
               pauseButton.Text = "Play"
            end
         end
      end)
      loading = false
      return
   end

   if currentAssetType == "Accessory Studio" then
      layout.Parent = nil
      scroll.Visible = true
      bodyFrame.Visible = false
      partSelector.Visible = false
      local contentWidth = math.max(frame.AbsoluteSize.X - 16, 320)
      scroll.CanvasSize = UDim2.new(0, contentWidth, 0, 550)
      local character = player.Character
      local accessories = {}
      if character then
         for _, child in ipairs(character:GetChildren()) do
            if child:IsA("Accessory") then table.insert(accessories, child) end
         end
      end
      local panel = Instance.new("Frame")
      panel.Name = "AccessoryStudioPanel"
      panel.Size = UDim2.new(0,contentWidth-8,0,540)
      panel.Position = UDim2.new(0,4,0,4)
      panel.BackgroundColor3 = Color3.fromRGB(35,35,35)
      panel.Parent = scroll
      Instance.new("UICorner",panel).CornerRadius = UDim.new(0,8)
      local heading = Instance.new("TextLabel")
      heading.Size = UDim2.new(1,-16,0,30)
      heading.Position = UDim2.new(0,8,0,5)
      heading.BackgroundTransparency = 1
      heading.Text = "Accessory Studio"
      heading.TextColor3 = Color3.new(1,1,1)
      heading.Font = Enum.Font.GothamBold
      heading.TextSize = 19
      heading.Parent = panel
      local viewport = Instance.new("ViewportFrame")
      viewport.Size = UDim2.new(0.43,-16,0,280)
      viewport.Position = UDim2.new(0,8,0,42)
      viewport.BackgroundColor3 = Color3.fromRGB(25,25,25)
      viewport.Ambient = Color3.fromRGB(200,200,200)
      viewport.LightColor = Color3.new(1,1,1)
      viewport.Parent = panel
      Instance.new("UICorner",viewport).CornerRadius = UDim.new(0,6)
      local world = Instance.new("WorldModel")
      world.Parent = viewport
      local camera = Instance.new("Camera")
      camera.FieldOfView = 35
      camera.Parent = viewport
      viewport.CurrentCamera = camera
      local selectedAccessory, previewClone, previewCharacter, originalState, activeProfile
      local previewWeld, previewWeldBase, previewBodyPart, previewBodyAttachment, previewAccessoryAttachment
      local sliderControls = {}
      local colorValues, colorEnabled, scaleValue = {255,255,255}, false, 1
      local positionValues, rotationValues = {0,0,0}, {0,0,0}
      local function captureAccessoryState(acc)
         local state = {parts={}, meshes={}, weld=nil}
         local handle = acc:FindFirstChild("Handle")
         if handle then
            for _,d in ipairs(acc:GetDescendants()) do
               if d:IsA("BasePart") then state.parts[d] = {Size=d.Size, Color=d.Color, Transparency=d.Transparency} end
               if d:IsA("SpecialMesh") then state.meshes[d] = {Scale=d.Scale, VertexColor=d.VertexColor} end
               if (d:IsA("Weld") or d:IsA("Motor6D")) and (d.Part1 == handle or d.Part0 == handle) then
                  state.weld = {instance=d, C0=d.C0, C1=d.C1}; break
               end
            end
         end
         return state
      end
      local function offsetCFrame()
         return CFrame.new(positionValues[1]/100, positionValues[2]/100, positionValues[3]/100)
            * CFrame.Angles(math.rad(rotationValues[1]), math.rad(rotationValues[2]), math.rad(rotationValues[3]))
      end
      local function setAccessoryAppearance(acc, baseState, factor, color)
         if not acc or not baseState then return end
         local basePartsByName, baseMeshesByName = {}, {}
         for part,values in pairs(baseState.parts) do basePartsByName[part.Name] = values end
         for mesh,values in pairs(baseState.meshes) do baseMeshesByName[mesh.Name] = values end
         for _,d in ipairs(acc:GetDescendants()) do
            if d:IsA("BasePart") then
               local values = basePartsByName[d.Name]
               if values then d.Size = values.Size * factor; d.Color = color or values.Color end
            elseif d:IsA("SpecialMesh") then
               local values = baseMeshesByName[d.Name]
               if values then d.Scale = values.Scale * factor; d.VertexColor = color and Vector3.new(color.R,color.G,color.B) or values.VertexColor end
            end
         end
      end
      local function applyAccessoryChanges()
         if not selectedAccessory or not selectedAccessory.Parent or not originalState then return end
         local color = colorEnabled and Color3.fromRGB(colorValues[1], colorValues[2], colorValues[3]) or nil
         setAccessoryAppearance(selectedAccessory, originalState, scaleValue, color)
         local weldState = originalState.weld
         if weldState and weldState.instance and weldState.instance.Parent then
            weldState.instance.C0 = weldState.C0 * offsetCFrame()
         end
         local liveHandle = selectedAccessory:FindFirstChild("Handle")
         if liveHandle and liveHandle:IsA("BasePart") then
            local accAttachment = liveHandle:FindFirstChildWhichIsA("Attachment", true)
            local bodyPart, bodyAttachment
            if accAttachment then
               local liveCharacter = player.Character
               if liveCharacter then
                  for _,desc in ipairs(liveCharacter:GetDescendants()) do
                     if desc:IsA("Attachment") and desc.Name == accAttachment.Name and desc.Parent and desc.Parent:IsA("BasePart") and desc.Parent ~= liveHandle then
                        bodyPart, bodyAttachment = desc.Parent, desc
                        break
                     end
                  end
               end
            end
            if bodyPart and bodyAttachment then
               local liveWeld = liveHandle:FindFirstChild("AccessoryStudioOffsetWeld")
               if not liveWeld then
                  for _,joint in ipairs(liveHandle:GetChildren()) do
                     if joint:IsA("WeldConstraint") then joint:Destroy() end
                  end
                  liveWeld = Instance.new("Weld")
                  liveWeld.Name = "AccessoryStudioOffsetWeld"
                  liveWeld.Part0 = bodyPart
                  liveWeld.Part1 = liveHandle
                  liveWeld.C1 = accAttachment.CFrame
                  liveWeld.Parent = liveHandle
               end
               liveWeld.Part0 = bodyPart
               liveWeld.Part1 = liveHandle
               liveWeld.C0 = bodyAttachment.CFrame * offsetCFrame()
               liveWeld.C1 = accAttachment.CFrame
            else
               local baseCF = liveHandle:GetAttribute("AccessoryStudioBaseCFrame")
               if not baseCF then
               end
            end
         end
         if previewClone and previewClone.Parent then
            local basePartsByName, baseMeshesByName = {}, {}
            for part,values in pairs(originalState.parts) do basePartsByName[part.Name] = values end
            for mesh,values in pairs(originalState.meshes) do baseMeshesByName[mesh.Name] = values end
            for _,d in ipairs(previewClone:GetDescendants()) do
               if d:IsA("BasePart") then
                  local values = basePartsByName[d.Name]
                  if values then d.Size = values.Size * scaleValue; d.Color = color or values.Color end
               elseif d:IsA("SpecialMesh") then
                  local values = baseMeshesByName[d.Name]
                  if values then d.Scale = values.Scale * scaleValue; d.VertexColor = color and Vector3.new(color.R,color.G,color.B) or values.VertexColor end
               end
            end
            if previewWeld and previewWeld.Parent and previewWeldBase then
               previewWeld.C0 = previewWeldBase.C0 * offsetCFrame()
               local handle = previewClone:FindFirstChild("Handle")
               if handle and previewBodyPart then
                  local baseAttachmentFrame = previewBodyAttachment and previewBodyAttachment.CFrame or previewWeldBase.C0
                  local accessoryAttachmentFrame = previewAccessoryAttachment and previewAccessoryAttachment.CFrame or previewWeldBase.C1
                  handle.CFrame = previewBodyPart.CFrame * baseAttachmentFrame * offsetCFrame() * accessoryAttachmentFrame:Inverse()
               end
            end
         end
         if activeProfile then
            activeProfile.scale = scaleValue
            activeProfile.position = {positionValues[1],positionValues[2],positionValues[3]}
            activeProfile.rotation = {rotationValues[1],rotationValues[2],rotationValues[3]}
            activeProfile.colorEnabled = colorEnabled
            activeProfile.color = {colorValues[1],colorValues[2],colorValues[3]}
            pcall(function()
                selectedAccessory:SetAttribute("AccessoryStudioModified", true)
                selectedAccessory:SetAttribute("AccessoryStudioScale", scaleValue)
                selectedAccessory:SetAttribute("AccessoryStudioPosition", HttpService:JSONEncode(positionValues))
                selectedAccessory:SetAttribute("AccessoryStudioRotation", HttpService:JSONEncode(rotationValues))
                selectedAccessory:SetAttribute("AccessoryStudioColorEnabled", colorEnabled)
                selectedAccessory:SetAttribute("AccessoryStudioColor", HttpService:JSONEncode(colorValues))
            end)
            if AutoSaveOutfit then AutoSaveOutfit() end
         end
      end
      local function updatePreview()
         for _,child in ipairs(world:GetChildren()) do child:Destroy() end
         previewClone, previewCharacter, previewWeld, previewWeldBase, previewBodyPart, previewBodyAttachment, previewAccessoryAttachment = nil, nil, nil, nil, nil, nil, nil
         local liveCharacter = player.Character
         if not liveCharacter then return end
         local archivableFlags = {}
         archivableFlags[liveCharacter] = liveCharacter.Archivable
         liveCharacter.Archivable = true
         for _,obj in ipairs(liveCharacter:GetDescendants()) do
            archivableFlags[obj] = obj.Archivable
            obj.Archivable = true
         end
         local ok, rig = pcall(function() return liveCharacter:Clone() end)
         for obj,wasArchivable in pairs(archivableFlags) do
            if obj and obj.Parent then obj.Archivable = wasArchivable end
         end
         if not ok or not rig then return end
         for _,d in ipairs(rig:GetDescendants()) do
            if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Animator") then
               d:Destroy()
            elseif d:IsA("BasePart") then
               d.Anchored = true
               d.CanCollide = false
            end
         end
         for _,child in ipairs(rig:GetChildren()) do
            if child:IsA("Accessory") then child:Destroy() end
         end
         rig.Name = "StudioCharacterPreview"
         rig.Parent = world
         previewCharacter = rig
         rig:PivotTo(CFrame.new(0,0,0))
         if selectedAccessory then
            local accClone
            local catalogId = selectedAccessory:GetAttribute("CatalogId")
            if catalogId then
               local okAsset, loadedAsset = pcall(function()
                  return game:GetObjects("rbxassetid://" .. tostring(catalogId))[1]
               end)
               if okAsset and loadedAsset then
                  if loadedAsset:IsA("Accessory") then
                     accClone = loadedAsset
                  else
                     local nestedAccessory = loadedAsset:FindFirstChildWhichIsA("Accessory", true)
                     if nestedAccessory then
                        nestedAccessory.Parent = nil
                        loadedAsset:Destroy()
                        accClone = nestedAccessory
                     else
                        loadedAsset:Destroy()
                     end
                  end
               end
            end
            if not accClone then
               local accessoryArchivable = {}
               accessoryArchivable[selectedAccessory] = selectedAccessory.Archivable
               selectedAccessory.Archivable = true
               for _,obj in ipairs(selectedAccessory:GetDescendants()) do
                  accessoryArchivable[obj] = obj.Archivable
                  obj.Archivable = true
               end
               local okAcc, clonedAccessory = pcall(function() return selectedAccessory:Clone() end)
               for obj,wasArchivable in pairs(accessoryArchivable) do
                  if obj and obj.Parent then obj.Archivable = wasArchivable end
               end
               if okAcc then accClone = clonedAccessory end
            end
            if accClone then
               local attached, bodyPart, bodyAttachment, accessoryAttachment, createdWeld = attachAccessoryToPreview(rig, accClone)
               if attached then
                  previewClone = accClone
                  previewBodyPart, previewBodyAttachment, previewAccessoryAttachment = bodyPart, bodyAttachment, accessoryAttachment
                  previewWeld = createdWeld
                  if createdWeld then previewWeldBase = {C0=createdWeld.C0, C1=createdWeld.C1} end
                  for _,d in ipairs(accClone:GetDescendants()) do
                     if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false end
                  end
                  local previewColor = colorEnabled and Color3.fromRGB(colorValues[1],colorValues[2],colorValues[3]) or nil
                  setAccessoryAppearance(accClone, originalState, scaleValue, previewColor)
               end
            end
         end
         local boxCFrame, boxSize = rig:GetBoundingBox()
         local focus = boxCFrame.Position + Vector3.new(0, boxSize.Y * 0.08, 0)
         local distance = math.max(boxSize.Magnitude * 1.35, 4)
         camera.CFrame = CFrame.lookAt(focus + Vector3.new(0, boxSize.Y * 0.05, -distance), focus)
         applyAccessoryChanges()
      end
      local choose = Instance.new("TextButton")
      choose.Size = UDim2.new(0.43,-16,0,36)
      choose.Position = UDim2.new(0,8,0,330)
      choose.BackgroundColor3 = Color3.fromRGB(50,50,50)
      choose.TextColor3 = Color3.new(1,1,1)
      choose.Font = Enum.Font.Gotham
      choose.TextSize = 13
      choose.Text = #accessories > 0 and accessories[1].Name or "Equip an accessory first"
      choose.Parent = panel
      Instance.new("UICorner",choose).CornerRadius = UDim.new(0,6)
      local dropdown = Instance.new("ScrollingFrame")
      dropdown.Size = UDim2.new(0.43,-16,0,100)
      dropdown.Position = UDim2.new(0,8,0,368)
      dropdown.BackgroundColor3 = Color3.fromRGB(42,42,42)
      dropdown.Visible = false
      dropdown.ZIndex = 5
      dropdown.ScrollBarThickness = 4
      dropdown.AutomaticCanvasSize = Enum.AutomaticSize.Y
      dropdown.CanvasSize = UDim2.new()
      dropdown.Parent = panel
      Instance.new("UICorner",dropdown).CornerRadius = UDim.new(0,6)
      local dropLayout = Instance.new("UIListLayout")
      dropLayout.Padding = UDim.new(0,2)
      dropLayout.Parent = dropdown
      local function selectAccessory(acc)
         selectedAccessory = acc
         activeProfile = accessoryStudioProfiles[acc]
         if not activeProfile then
            local baseState = captureAccessoryState(acc)
            local baseColor = Color3.new(1,1,1)
            local baseHandle = acc:FindFirstChild("Handle")
            if baseHandle and baseState.parts[baseHandle] then baseColor = baseState.parts[baseHandle].Color end
            local savedScale = tonumber(acc:GetAttribute("AccessoryStudioScale")) or 1
            local savedPosition, savedRotation, savedColor = {0,0,0}, {0,0,0}, {255,255,255}
            pcall(function() savedPosition = HttpService:JSONDecode(acc:GetAttribute("AccessoryStudioPosition") or "[0,0,0]") end)
            pcall(function() savedRotation = HttpService:JSONDecode(acc:GetAttribute("AccessoryStudioRotation") or "[0,0,0]") end)
            pcall(function() savedColor = HttpService:JSONDecode(acc:GetAttribute("AccessoryStudioColor") or "[255,255,255]") end)
            if acc:GetAttribute("AccessoryStudioModified") then
               savedScale = math.clamp(savedScale, 0.05, 10)
               if savedScale ~= 0 then
                  for _, values in pairs(baseState.parts) do values.Size = values.Size / savedScale end
                  for _, values in pairs(baseState.meshes) do values.Scale = values.Scale / savedScale end
               end
               activeProfile = {baseState=baseState, scale=savedScale,
                  position={tonumber(savedPosition[1]) or 0,tonumber(savedPosition[2]) or 0,tonumber(savedPosition[3]) or 0},
                  rotation={tonumber(savedRotation[1]) or 0,tonumber(savedRotation[2]) or 0,tonumber(savedRotation[3]) or 0},
                  colorEnabled=acc:GetAttribute("AccessoryStudioColorEnabled") == true,
                  color={tonumber(savedColor[1]) or 255,tonumber(savedColor[2]) or 255,tonumber(savedColor[3]) or 255}}
            else
               activeProfile = {baseState=baseState, scale=1, position={0,0,0}, rotation={0,0,0}, colorEnabled=false,
                  color={math.floor(baseColor.R*255+0.5),math.floor(baseColor.G*255+0.5),math.floor(baseColor.B*255+0.5)}}
            end
            accessoryStudioProfiles[acc] = activeProfile
         end
         originalState = activeProfile.baseState
         scaleValue = activeProfile.scale or 1
         positionValues = {activeProfile.position[1],activeProfile.position[2],activeProfile.position[3]}
         rotationValues = {activeProfile.rotation[1],activeProfile.rotation[2],activeProfile.rotation[3]}
         colorEnabled = activeProfile.colorEnabled or false
         if activeProfile.color then
            colorValues = {activeProfile.color[1],activeProfile.color[2],activeProfile.color[3]}
         else
            local baseHandle = acc:FindFirstChild("Handle")
            local baseColor = baseHandle and originalState.parts[baseHandle] and originalState.parts[baseHandle].Color or Color3.new(1,1,1)
            colorValues = {math.floor(baseColor.R*255+0.5),math.floor(baseColor.G*255+0.5),math.floor(baseColor.B*255+0.5)}
         end
         choose.Text = acc and (acc:GetAttribute("DisplayName") or acc.Name) or "Choose accessory"
         dropdown.Visible = false
         updatePreview()
         for _,sliderData in ipairs(sliderControls) do sliderData.refresh() end
      end
      local function rebuildAccessoryOptions()
         for _,child in ipairs(dropdown:GetChildren()) do
            if child:IsA("GuiObject") then child:Destroy() end
         end
         table.clear(accessories)
         local liveCharacter = player.Character
         if liveCharacter then
            for _,child in ipairs(liveCharacter:GetChildren()) do
               if child:IsA("Accessory") then table.insert(accessories, child) end
            end
         end
         choose.Text = #accessories > 0 and (selectedAccessory and selectedAccessory.Parent and (selectedAccessory:GetAttribute("DisplayName") or selectedAccessory.Name) or (accessories[1]:GetAttribute("DisplayName") or accessories[1].Name)) or "Equip an accessory first"
         for _,acc in ipairs(accessories) do
            local displayName = acc:GetAttribute("DisplayName")
            local catalogId = acc:GetAttribute("CatalogId")
            if (not displayName or displayName == "") and catalogId then
               local okInfo, info = pcall(function()
                  return game:GetService("MarketplaceService"):GetProductInfo(tonumber(catalogId))
               end)
               if okInfo and info and info.Name then
                  displayName = info.Name
                  pcall(function() acc:SetAttribute("DisplayName", displayName) end)
               end
            end
            local opt = Instance.new("TextButton")
            opt.Size = UDim2.new(1,-4,0,28)
            opt.BackgroundColor3 = Color3.fromRGB(55,55,55)
            opt.TextColor3 = Color3.new(1,1,1)
            opt.Font = Enum.Font.Gotham
            opt.TextSize = 12
            opt.Text = displayName or acc.Name
            opt.ZIndex = 6
            opt.Parent = dropdown
            opt.MouseButton1Click:Connect(function() selectAccessory(acc) end)
         end
      end
      rebuildAccessoryOptions()
      dropdown.ZIndex = 5
      choose.MouseButton1Click:Connect(function()
         rebuildAccessoryOptions()
         dropdown.Visible = not dropdown.Visible
      end)
      local function addSlider(labelText, y, minVal, maxVal, initial, onChanged, suffix)
         local label = Instance.new("TextLabel")
         label.Size = UDim2.new(0.34,-10,0,18)
         label.Position = UDim2.new(0.46,8,0,y)
         label.BackgroundTransparency = 1
         label.TextColor3 = Color3.new(1,1,1)
         label.Font = Enum.Font.Gotham
         label.TextSize = 12
         label.TextXAlignment = Enum.TextXAlignment.Left
         label.Text = labelText .. ": " .. tostring(initial) .. (suffix or "")
         label.Parent = panel
         local slider = Instance.new("TextButton")
         slider.Size = UDim2.new(0.34,-10,0,12)
         slider.Position = UDim2.new(0.46,8,0,y+18)
         slider.BackgroundColor3 = Color3.fromRGB(60,60,60)
         slider.Text = ""
         slider.Parent = panel
         Instance.new("UICorner",slider).CornerRadius = UDim.new(1,0)
         local valueBox = Instance.new("TextBox")
         valueBox.Size = UDim2.new(0.16,-6,0,24)
         valueBox.Position = UDim2.new(0.81,0,0,y+12)
         valueBox.BackgroundColor3 = Color3.fromRGB(48,48,48)
         valueBox.BorderSizePixel = 0
         valueBox.TextColor3 = Color3.new(1,1,1)
         valueBox.Font = Enum.Font.Gotham
         valueBox.TextSize = 12
         valueBox.ClearTextOnFocus = false
         valueBox.Text = tostring(initial)
         valueBox.Parent = panel
         Instance.new("UICorner",valueBox).CornerRadius = UDim.new(0,4)
         local fill = Instance.new("Frame")
         fill.BackgroundColor3 = Color3.fromRGB(0,170,255)
         fill.Size = UDim2.new((initial-minVal)/(maxVal-minVal),0,1,0)
         fill.Parent = slider
         Instance.new("UICorner",fill).CornerRadius = UDim.new(1,0)
         local function setValue(value, fireCallback)
            value = math.clamp(value,minVal,maxVal)
            if suffix == "x" then value = math.floor(value*10+0.5)/10 else value = math.floor(value+0.5) end
            label.Text = labelText
            valueBox.Text = tostring(value)
            fill.Size = UDim2.new((value-minVal)/(maxVal-minVal),0,1,0)
            if fireCallback then onChanged(value) end
         end
         valueBox.FocusLost:Connect(function()
            local parsed = tonumber(valueBox.Text)
            if parsed then
               setValue(parsed,true)
            else
               local current = tonumber((valueBox.Text or ""):match("^%s*([%+%-]?[%d%.]+)"))
               if current then setValue(current,true) else
                  local value = initial
                  if labelText == "Size" then value=scaleValue
                  elseif labelText == "Position X" then value=positionValues[1]
                  elseif labelText == "Position Y" then value=positionValues[2]
                  elseif labelText == "Position Z" then value=positionValues[3]
                  elseif labelText == "Rotation X" then value=rotationValues[1]
                  elseif labelText == "Rotation Y" then value=rotationValues[2]
                  elseif labelText == "Rotation Z" then value=rotationValues[3]
                  elseif labelText == "Red" then value=colorValues[1]
                  elseif labelText == "Green" then value=colorValues[2]
                  elseif labelText == "Blue" then value=colorValues[3] end
                  setValue(value,false)
               end
            end
         end)
         local dragging = false
         local function fromX(x)
            local alpha = math.clamp((x-slider.AbsolutePosition.X)/math.max(slider.AbsoluteSize.X,1),0,1)
            setValue(minVal+(maxVal-minVal)*alpha,true)
         end
         slider.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging=true; fromX(input.Position.X) end
         end)
         UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then fromX(input.Position.X) end
         end)
         UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging=false end
         end)
         table.insert(sliderControls,{refresh=function()
            local value = initial
            if labelText == "Size" then value=scaleValue
            elseif labelText == "Position X" then value=positionValues[1]
            elseif labelText == "Position Y" then value=positionValues[2]
            elseif labelText == "Position Z" then value=positionValues[3]
            elseif labelText == "Rotation X" then value=rotationValues[1]
            elseif labelText == "Rotation Y" then value=rotationValues[2]
            elseif labelText == "Rotation Z" then value=rotationValues[3]
            elseif labelText == "Red" then value=colorValues[1]
            elseif labelText == "Green" then value=colorValues[2]
            elseif labelText == "Blue" then value=colorValues[3] end
            setValue(value,false)
         end})
      end
      addSlider("Size", 42, 0.5, 2, 1, function(v) scaleValue=v; applyAccessoryChanges() end, "x")
      addSlider("Position X", 84, -180, 180, 0, function(v) positionValues[1]=v; applyAccessoryChanges() end, "")
      addSlider("Position Y", 126, -180, 180, 0, function(v) positionValues[2]=v; applyAccessoryChanges() end, "")
      addSlider("Position Z", 168, -180, 180, 0, function(v) positionValues[3]=v; applyAccessoryChanges() end, "")
      addSlider("Rotation X", 210, -180, 180, 0, function(v) rotationValues[1]=v; applyAccessoryChanges() end, "")
      addSlider("Rotation Y", 252, -180, 180, 0, function(v) rotationValues[2]=v; applyAccessoryChanges() end, "")
      addSlider("Rotation Z", 294, -180, 180, 0, function(v) rotationValues[3]=v; applyAccessoryChanges() end, "")
      addSlider("Red", 336, 0, 255, 255, function(v) colorValues[1]=v; colorEnabled=true; applyAccessoryChanges() end, "")
      addSlider("Green", 378, 0, 255, 255, function(v) colorValues[2]=v; colorEnabled=true; applyAccessoryChanges() end, "")
      addSlider("Blue", 420, 0, 255, 255, function(v) colorValues[3]=v; colorEnabled=true; applyAccessoryChanges() end, "")
      local reset = Instance.new("TextButton")
      reset.Size=UDim2.new(0.53,-16,0,32)
      reset.Position=UDim2.new(0.46,8,0,462)
      reset.BackgroundColor3=Color3.fromRGB(170,75,65)
      reset.Text="Reset Settings"
      reset.TextColor3=Color3.new(1,1,1)
      reset.Font=Enum.Font.GothamBold
      reset.TextSize=12
      reset.Parent=panel
      Instance.new("UICorner",reset).CornerRadius=UDim.new(0,6)
      reset.MouseButton1Click:Connect(function()
         if not selectedAccessory or not originalState then return end
         scaleValue = 1
         positionValues = {0,0,0}
         rotationValues = {0,0,0}
         local baseHandle = selectedAccessory:FindFirstChild("Handle")
         local baseColor = baseHandle and originalState.parts[baseHandle] and originalState.parts[baseHandle].Color or Color3.new(1,1,1)
         colorValues = {math.floor(baseColor.R*255+0.5),math.floor(baseColor.G*255+0.5),math.floor(baseColor.B*255+0.5)}
         colorEnabled = false
         for part,values in pairs(originalState.parts) do
            if part and part.Parent then part.Size=values.Size; part.Color=values.Color; part.Transparency=values.Transparency end
         end
         for mesh,values in pairs(originalState.meshes) do
            if mesh and mesh.Parent then mesh.Scale=values.Scale; mesh.VertexColor=values.VertexColor end
         end
         if originalState.weld and originalState.weld.instance and originalState.weld.instance.Parent then
            originalState.weld.instance.C0=originalState.weld.C0
            originalState.weld.instance.C1=originalState.weld.C1
         end
         if activeProfile then
            activeProfile.scale=1; activeProfile.position={0,0,0}; activeProfile.rotation={0,0,0}
            activeProfile.colorEnabled=false; activeProfile.color={colorValues[1],colorValues[2],colorValues[3]}
         end
         updatePreview()
         for _,sliderData in ipairs(sliderControls) do sliderData.refresh() end
      end)
      local refresh = Instance.new("TextButton")
      refresh.Size=UDim2.new(0.53,-16,0,30)
      refresh.Position=UDim2.new(0.46,8,0,498)
      refresh.BackgroundColor3=Color3.fromRGB(0,145,220)
      refresh.Text="Refresh Accessories"
      refresh.TextColor3=Color3.new(1,1,1)
      refresh.Font=Enum.Font.GothamBold
      refresh.TextSize=12
      refresh.Parent=panel
      Instance.new("UICorner",refresh).CornerRadius=UDim.new(0,6)
      refresh.MouseButton1Click:Connect(function() loadMore(true) end)
      if #accessories > 0 then selectAccessory(accessories[1]) end
      loading = false
      return
   end

   layout.Parent = scroll
   scroll.Visible = true

   if currentAssetType == "Body" then

scroll.Visible = false
bodyFrame.Visible = true
partSelector.Visible = true

for _,v in ipairs(bodyScroll:GetChildren()) do
	if v:IsA("TextButton") then
		v:Destroy()
	end
end

local function Apply(color)

	local character = player.Character
	if not character then
		return
	end

	local Groups = {
		["Head"] = {"Head"},
		["Torso"] = {"UpperTorso","LowerTorso"},
		["Left Arm"] = {"LeftUpperArm","LeftLowerArm","LeftHand"},
		["Right Arm"] = {"RightUpperArm","RightLowerArm","RightHand"},
		["Left Leg"] = {"LeftUpperLeg","LeftLowerLeg","LeftFoot"},
		["Right Leg"] = {"RightUpperLeg","RightLowerLeg","RightFoot"},
	}

	if character:FindFirstChild("UpperTorso") then

		if SelectedBodyPart == "All" then

			for _,parts in pairs(Groups) do
				for _,name in ipairs(parts) do
					local p = character:FindFirstChild(name)
					if p then
						p.Color = color
					end
				end
			end

		else

			for _,name in ipairs(Groups[SelectedBodyPart] or {}) do
				local p = character:FindFirstChild(name)
				if p then
					p.Color = color
				end
			end

		end

	else

		if SelectedBodyPart == "All" then

			for _,name in ipairs({
				"Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg"
			}) do
				local p = character:FindFirstChild(name)
				if p then
					p.Color = color
				end
			end

		else

			local p = character:FindFirstChild(SelectedBodyPart)
			if p then
				p.Color = color
			end

		end

	end

	local bodyColorsInstance = character:FindFirstChildOfClass("BodyColors")
	if bodyColorsInstance then
		local bodyColorProperties = {
			["Head"] = "HeadColor3", ["Torso"] = "TorsoColor3",
			["Left Arm"] = "LeftArmColor3", ["Right Arm"] = "RightArmColor3",
			["Left Leg"] = "LeftLegColor3", ["Right Leg"] = "RightLegColor3",
		}
		local r15Properties = {
			["Head"] = "HeadColor3", ["UpperTorso"] = "TorsoColor3", ["LowerTorso"] = "TorsoColor3",
			["LeftUpperArm"] = "LeftArmColor3", ["LeftLowerArm"] = "LeftArmColor3", ["LeftHand"] = "LeftArmColor3",
			["RightUpperArm"] = "RightArmColor3", ["RightLowerArm"] = "RightArmColor3", ["RightHand"] = "RightArmColor3",
			["LeftUpperLeg"] = "LeftLegColor3", ["LeftLowerLeg"] = "LeftLegColor3", ["LeftFoot"] = "LeftLegColor3",
			["RightUpperLeg"] = "RightLegColor3", ["RightLowerLeg"] = "RightLegColor3", ["RightFoot"] = "RightLegColor3",
		}
		if SelectedBodyPart == "All" then
			for _, prop in pairs(bodyColorProperties) do bodyColorsInstance[prop] = color end
		else
			local legacyProp = bodyColorProperties[SelectedBodyPart]
			if legacyProp then bodyColorsInstance[legacyProp] = color end
			for partName, prop in pairs(r15Properties) do
				if (SelectedBodyPart == "Torso" and (partName == "UpperTorso" or partName == "LowerTorso"))
					or (SelectedBodyPart == "Left Arm" and partName:find("Left"))
					or (SelectedBodyPart == "Right Arm" and partName:find("Right") and (partName:find("Arm") or partName == "RightHand"))
					or (SelectedBodyPart == "Left Leg" and partName:find("Left") and (partName:find("Leg") or partName == "LeftFoot"))
					or (SelectedBodyPart == "Right Leg" and partName:find("Right") and (partName:find("Leg") or partName == "RightFoot"))
					or (SelectedBodyPart == "Head" and partName == "Head") then
					bodyColorsInstance[prop] = color
				end
			end
		end
	end
	AutoSaveOutfit()
end

for _,color in ipairs(BodyColors) do

	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0,50,0,50)
	b.BackgroundColor3 = color
	b.Text = ""
	b.Parent = bodyScroll

	Instance.new("UICorner",b)

	b.MouseButton1Click:Connect(function()
		Apply(color)
	end)

end

loading = false
return

rgbBox.FocusLost:Connect(function(enter)

	local r,g,b = rgbBox.Text:match("^%s*(%d+)%s*[,;]%s*(%d+)%s*[,;]%s*(%d+)%s*$")

	if r then
		r = math.clamp(tonumber(r),0,255)
		g = math.clamp(tonumber(g),0,255)
		b = math.clamp(tonumber(b),0,255)

		local color = Color3.fromRGB(r,g,b)

		local character = player.Character

		if SelectedBodyPart == "All" then

			for _,name in ipairs({
				"Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg"
			}) do
				local part = character:FindFirstChild(name)
				if part then
					part.Color = color
				end
			end

		else

			local part = character:FindFirstChild(SelectedBodyPart)
			if part then
				part.Color = color
			end

		end

        local bc = character:FindFirstChildOfClass("BodyColors")
        if bc then
            local props = {
                Head = "HeadColor3", Torso = "TorsoColor3",
                ["Left Arm"] = "LeftArmColor3", ["Right Arm"] = "RightArmColor3",
                ["Left Leg"] = "LeftLegColor3", ["Right Leg"] = "RightLegColor3",
            }
            if SelectedBodyPart == "All" then
                for _, prop in pairs(props) do bc[prop] = color end
            elseif props[SelectedBodyPart] then
                bc[props[SelectedBodyPart]] = color
            end
        end
        AutoSaveOutfit()

	end

end)

end

if currentAssetType == "Outfits" then

	clearItems()
	scroll.CanvasPosition = Vector2.zero

	local save = Instance.new("TextButton")
	save.Size = UDim2.new(1,-12,0,40)
	save.BackgroundColor3 = Color3.fromRGB(45,45,45)
	save.Text = "Save Current Outfit"
	save.TextColor3 = Color3.new(1,1,1)
	save.Font = Enum.Font.GothamBold
	save.TextSize = 16
	save.Parent = scroll

	Instance.new("UICorner",save)

	save.MouseButton1Click:Connect(function()

		table.insert(SavedOutfits,{
			Name = "Outfit "..#SavedOutfits + 1,
			Data = GetCurrentOutfit()
		})

		SaveOutfits()
		loadMore(true)

	end)

	for i,outfit in ipairs(SavedOutfits) do

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1,-12,0,96)
		row.BackgroundColor3 = Color3.fromRGB(45,45,45)
		row.Parent = scroll
		Instance.new("UICorner",row)

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(.6,0,1,0)
		label.BackgroundTransparency = 1
		label.Text = outfit.Name
		label.TextColor3 = Color3.new(1,1,1)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 15
		label.Parent = row

row.Size = UDim2.new(1,-12,0,96)

label.Size = UDim2.new(1,-10,0,24)
label.Position = UDim2.new(0,5,0,2)
label.TextXAlignment = Enum.TextXAlignment.Center
label.TextWrapped = true
label.TextScaled = true

local equip = Instance.new("TextButton")
equip.Size = UDim2.new(.30,-5,0,28)
equip.Position = UDim2.new(0.02,0,0,32)
equip.BackgroundColor3 = Color3.fromRGB(0,170,255)
equip.Text = "Equip"
equip.TextColor3 = Color3.new(1,1,1)
equip.Font = Enum.Font.GothamBold
equip.TextSize = 14
equip.TextScaled = true
equip.TextWrapped = true
equip.Parent = row
Instance.new("UICorner",equip)

local delete = Instance.new("TextButton")
delete.Size = UDim2.new(.30,-5,0,28)
delete.Position = UDim2.new(.68,0,0,32)
delete.BackgroundColor3 = Color3.fromRGB(170,60,60)
delete.Text = "Delete"
delete.TextColor3 = Color3.new(1,1,1)
delete.Font = Enum.Font.GothamBold
delete.TextSize = 14
delete.TextScaled = true
delete.TextWrapped = true
delete.Parent = row
Instance.new("UICorner",delete)

        local renameBox = Instance.new("TextBox")
        renameBox.Size = UDim2.new(.60,-5,0,28)
        renameBox.Position = UDim2.new(.02,0,0,64)
        renameBox.BackgroundColor3 = Color3.fromRGB(55,55,55)
        renameBox.TextColor3 = Color3.new(1,1,1)
        renameBox.PlaceholderText = "New outfit name"
        renameBox.Text = outfit.Name
        renameBox.ClearTextOnFocus = false
        renameBox.Font = Enum.Font.Gotham
        renameBox.TextSize = 12
        renameBox.TextScaled = true
        renameBox.TextWrapped = true
        renameBox.Parent = row
        Instance.new("UICorner",renameBox)
        local renameButton = Instance.new("TextButton")
        renameButton.Size = UDim2.new(.34,-5,0,28)
        renameButton.Position = UDim2.new(.64,0,0,64)
        renameButton.BackgroundColor3 = Color3.fromRGB(70,100,150)
        renameButton.TextColor3 = Color3.new(1,1,1)
        renameButton.Text = "Rename"
        renameButton.Font = Enum.Font.GothamBold
        renameButton.TextSize = 12
        renameButton.TextScaled = true
        renameButton.TextWrapped = true
        renameButton.Parent = row
        Instance.new("UICorner",renameButton)
        renameButton.MouseButton1Click:Connect(function()
            local newName = renameBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
            if newName ~= "" then
                outfit.Name = newName
                SaveOutfits()
                label.Text = newName
                renameBox.Text = newName
            end
        end)

		equip.MouseButton1Click:Connect(function()
            local data = outfit.Data
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local requiresR15 = type(data) == "table" and (data.RigType == "R15" or data.DynamicHead ~= nil or data.BodyBundleState ~= nil or (type(data.LayeredItems) == "table" and #data.LayeredItems > 0))
            if requiresR15 and (not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15) then
                return
            end
			LoadSavedOutfit(data)
            if data and data.AnimationSlots and restoreSavedAnimationSlots then
                task.delay(0.5, function() restoreSavedAnimationSlots(data.AnimationSlots) end)
            end
            if data and data.BodyBundleState and data.BodyBundleState.Id then
                task.delay(0.8, function()
                    if player.Character ~= character then return end
                    bodyBundleAutoRestoreState = data.BodyBundleState
                    for group, enabled in pairs(data.BodyBundleState.Selected or {}) do
                        bodyBundleSelected[group] = enabled == true
                    end
                    bodyBundleHipHeight = tonumber(data.BodyBundleState.HipHeight) or bodyBundleHipHeight
                    openBodyBundlesTab({Id=data.BodyBundleState.Id, Name="Restoring saved body bundle"}, true)
                end)
            end
		end)

		delete.MouseButton1Click:Connect(function()
			table.remove(SavedOutfits,i)
			SaveOutfits()
			loadMore(true)
		end)

	end

	loading = false
	return
end

if currentAssetType == "Anim Packs" then
    if not animPacksIsR15 then loading = false; return end
    if catalogPages then pcall(function() catalogPages:AdvanceToNextPageAsync() end) end
    if catalogPages then
        local ok, items = pcall(function() return catalogPages:GetCurrentPage() end)
        if ok and type(items) == "table" then for _, item in ipairs(items) do addAnimationBundleCard(item) end end
        scroll.CanvasSize = UDim2.new(0,0,0,layout.AbsoluteContentSize.Y)
    end
    loading = false
    return
end

if currentAssetType == "Settings" then

	clearItems()
    layout.Parent = nil
	scroll.CanvasPosition = Vector2.zero

	local container = Instance.new("Frame")
	container.Size = UDim2.new(1,0,0,55)
	container.BackgroundTransparency = 1
	container.Parent = scroll

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0,160,0,35)
	label.Position = UDim2.new(0,10,0,5)
	label.BackgroundTransparency = 1
	label.Text = "Auto Char Load"
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.TextColor3 = Color3.new(1,1,1)
	label.Parent = container

	local toggle = Instance.new("TextButton")
	toggle.Size = UDim2.new(0,32,0,32)
	toggle.Position = UDim2.new(0,180,0,7)
	toggle.BackgroundColor3 = Color3.fromRGB(45,45,45)
	toggle.Text = Settings.AutoLoad and "✓" or ""
	toggle.TextColor3 = Color3.fromRGB(0,255,0)
	toggle.Font = Enum.Font.GothamBold
	toggle.TextSize = 22
	toggle.Parent = container

	Instance.new("UICorner",toggle)

	toggle.MouseButton1Click:Connect(function()

		Settings.AutoLoad = not Settings.AutoLoad

		toggle.Text = Settings.AutoLoad and "✓" or ""

		SaveSettings()

	end)

	scroll.CanvasSize = UDim2.new(0,0,0,55)

	loading = false
	return
end

  if currentAssetType == "Favorites" then
    layout.Parent = scroll
    layout.CellSize = UDim2.new(0,100,0,120)
    layout.CellPadding = UDim2.new(0,5,0,5)
    local keys = {}
    for key in pairs(Favorites) do table.insert(keys, key) end
    table.sort(keys, function(a,b) return tostring(a) < tostring(b) end)
    for _, key in ipairs(keys) do
        local saved = Favorites[key]
        if type(saved) == "table" and tonumber(saved.Id or key) then
            local typeName = tostring(saved.AssetType or "")
            local enumType = Enum.AvatarAssetType[typeName]
            addItem({Id = tonumber(saved.Id or key), Name = tostring(saved.Name or ("Asset " .. key)), AssetType = enumType or Enum.AvatarAssetType.Hat})
        end
    end
    scroll.CanvasSize = UDim2.new(0,0,0,layout.AbsoluteContentSize.Y)
    loading = false
    return
  end

  if currentAssetType == "Bundles" then

	clearItems()

for _,folder in ipairs(BundlesContainer:GetChildren()) do

		local fakeItem = {
			Name = folder.Name,
			Id = 0,
			Folder = folder
		}

		local button = Instance.new("ImageButton")
button.Size = UDim2.new(0,100,0,120)
button.BackgroundColor3 = Color3.fromRGB(45,45,45)
button.Parent = scroll

Instance.new("UICorner",button).CornerRadius = UDim.new(0,8)

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1,0,1,0)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Text = folder.Name
		label.TextColor3 = Color3.new(1,1,1)
		label.Parent = button

		button.MouseButton1Click:Connect(function()
			openBundle(folder)
		end)

	end

	loading = false
	return

end

        if currentIsLayeredClothingTab then
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
                clearItems()
                emptyText.Text = "Layered Clothing requires an R15 character. Switch to R15 and respawn."
                emptyState.Visible = true
                loading = false
                return
            end
            local params = CatalogSearchParams.new()
            params.SearchKeyword = (currentQuery or ""):gsub("^%s+", ""):gsub("%s+$", "")
            params.AssetTypes = {currentAssetType}
            pcall(function() params.Limit = 30 end)
            pcall(function() params.IncludeOffSale = catalogAdvancedFilters.includeOffSale end)
            pcall(function() params.SortType = Enum.CatalogSortType.Relevance end)
            local ok, pages = pcall(function() return AvatarEditorService:SearchCatalogAsync(params) end)
            if not ok then
                emptyText.Text = "Layered Clothing search failed: " .. tostring(pages)
                emptyState.Visible = true
                loading = false
                return
            end
            catalogPages = pages
        elseif currentAssetType == Enum.AvatarAssetType.DynamicHead then
            local params = CatalogSearchParams.new()
            params.SearchKeyword = (currentQuery or ""):gsub("^%s+", ""):gsub("%s+$", "")
            params.AssetTypes = {Enum.AvatarAssetType.DynamicHead}
            pcall(function() params.Limit = 30 end)
            local sortNames = {Relevance = "Relevance", BestSelling = "BestSelling", Popular = "MostPopular", ["Recently Published"] = "RecentlyCreated"}
            local sortName = sortNames[catalogAdvancedFilters.sortType] or "Relevance"
            pcall(function() params.SortType = Enum.CatalogSortType[sortName] end)
            pcall(function() params.IncludeOffSale = catalogAdvancedFilters.includeOffSale end)
            if catalogAdvancedFilters.creatorName ~= "" then
                pcall(function() params.CreatorName = catalogAdvancedFilters.creatorName end)
                pcall(function() params.CreatorType = Enum.CreatorType.User end)
            end
            local searchOk, pagesOrError = pcall(function() return AvatarEditorService:SearchCatalog(params) end)
            if not searchOk then
                searchOk, pagesOrError = pcall(function() return AvatarEditorService:SearchCatalogAsync(params) end)
            end
            if not searchOk then
                emptyText.Text = "Dynamic Head search failed: " .. tostring(pagesOrError)
                emptyState.Visible = true
                loading = false
                return
            end
            catalogPages = pagesOrError
            local pageOk, pageItems = pcall(function() return catalogPages:GetCurrentPage() end)
            if not pageOk then
                emptyText.Text = "Could not read Dynamic Head results: " .. tostring(pageItems)
                emptyState.Visible = true
                loading = false
                return
            end
            if type(pageItems) == "table" and #pageItems == 0 then
                emptyText.Text = "The catalog returned no Dynamic Head assets for this search."
                emptyState.Visible = true
            end
        else
            local params = CatalogSearchParams.new()
            params.SearchKeyword = currentQuery
            params.AssetTypes = {currentAssetType}
        local sortNames = {Relevance = "Relevance", BestSelling = "BestSelling", Popular = "MostPopular", ["Recently Published"] = "RecentlyCreated"}
        local sortName = sortNames[catalogAdvancedFilters.sortType] or "Relevance"
        pcall(function() params.SortType = Enum.CatalogSortType[sortName] end)
		local typeText = tostring(currentAssetType)
		local filterable = typeText:find("Accessory") or typeText:find("Hat") or typeText:find("Hair") or typeText:find("Shirt") or typeText:find("Pants") or typeText:find("TShirt") or typeText:find("Jacket") or typeText:find("Sweater") or typeText:find("Shorts") or typeText:find("Dress") or typeText:find("Shoe") or typeText:find("DynamicHead")
		if filterable then
			pcall(function() params.IncludeOffSale = catalogAdvancedFilters.includeOffSale end)
			if catalogAdvancedFilters.creatorName ~= "" then
				pcall(function() params.CreatorName = catalogAdvancedFilters.creatorName end)
				pcall(function() params.CreatorType = Enum.CreatorType.User end)
			end
		end
		catalogPages = AvatarEditorService:SearchCatalog(params)
        end
	else
		if catalogPages then
			pcall(function()
				catalogPages:AdvanceToNextPageAsync()
			end)
		end
	end

	if not catalogPages then
		loading = false
		return
	end

	local items = catalogPages:GetCurrentPage()

	for _, item in ipairs(items) do
		addItem(item)
	end

	scroll.CanvasSize = UDim2.new(0,0,0,layout.AbsoluteContentSize.Y)

	loading = false
    if searchableTabForEmptyState() then updateSearch() end
end

local startupSoundService = game:GetService("SoundService")
local startupMusic = startupSoundService:FindFirstChild("RobCatalogRelaxingMusic")
if not startupMusic then
	startupMusic = Instance.new("Sound")
	startupMusic.Name = "RobCatalogRelaxingMusic"
	startupMusic.Volume = 0.25
	startupMusic.Parent = startupSoundService
end
local startupTracks = {"9047105533", "9047104336", "9047105108", "9047104571", "9047104411", "9047105584", "9047105702", "9047104752"}
startupMusic.SoundId = "rbxassetid://" .. startupTracks[math.random(1, #startupTracks)]
startupMusic.Looped = true
pcall(function() startupMusic:Play() end)

currentQuery = ""
loadMore(true)
updateWearing()
AutoSaveOutfit()

buildMainCategories()
if sharedEnv.__RobCatalogShowWelcome then sharedEnv.__RobCatalogShowWelcome() end

scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
	if currentAssetType == "Music Player" or currentAssetType == "Accessory Studio" then
		return
	end
	if not isSearchableCatalogTab(currentAssetType) then
		return
	end
	if loading then
		return
	end

	if scroll.CanvasPosition.Y >= scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y - 150 then
		loadMore(false)
	end
end)

local searchThread = 0

local function connectTabSearch(box, tabType, layeredOnly)
    box:GetPropertyChangedSignal("Text"):Connect(function()
        local function isActive()
            return currentAssetType == tabType and (not layeredOnly or currentIsLayeredClothingTab)
        end
        if not isActive() then return end
        searchThread += 1
        local id = searchThread
        task.wait(0.4)
        if id ~= searchThread or not isActive() then return end
        currentQuery = box.Text
        loadMore(true)
    end)
end

connectTabSearch(searchBar, "Anim Packs")
connectTabSearch(bodyBundleSearchBar, "Body Bundles")
connectTabSearch(dynamicHeadSearchBar, Enum.AvatarAssetType.DynamicHead)
for _, layeredType in ipairs(layeredClothingAssetTypes) do connectTabSearch(layeredClothingSearchBar, layeredType, true) end
for _, enumItem in ipairs(Enum.AvatarAssetType:GetEnumItems()) do
    if enumItem ~= Enum.AvatarAssetType.DynamicHead and not isLayeredClothingAssetType(enumItem) then
        connectTabSearch(catalogSearchBar, enumItem)
    end
end

clearSearchBtn.MouseButton1Click:Connect(function() searchBar.Text = "" end)
catalogClearSearchBtn.MouseButton1Click:Connect(function() catalogSearchBar.Text = "" end)

local filterButton = Instance.new("ImageButton")
filterButton.Name = "CatalogAdvancedFilterButton"
filterButton.Size = UDim2.new(0,28,0,28)
filterButton.Position = UDim2.new(1,-36,0,51)
filterButton.BackgroundColor3 = Color3.fromRGB(45,45,45)
filterButton.Image = "rbxassetid://7964618035"
filterButton.ScaleType = Enum.ScaleType.Fit
filterButton.Visible = false
filterButton.Parent = frame
Instance.new("UICorner",filterButton).CornerRadius = UDim.new(0,6)
local filterWindow = Instance.new("Frame")
filterWindow.Name = "CatalogAdvancedFilterWindow"
filterWindow.Size = UDim2.new(0,260,0,202)
filterWindow.Position = UDim2.new(0.5,-130,0.5,-78)
filterWindow.BackgroundColor3 = Color3.fromRGB(32,32,32)
filterWindow.Visible = false
filterWindow.ZIndex = 30
filterWindow.Parent = frame
Instance.new("UICorner",filterWindow).CornerRadius = UDim.new(0,8)
local filterTitle = Instance.new("TextLabel")
filterTitle.Size = UDim2.new(1,-36,0,28)
filterTitle.Position = UDim2.new(0,8,0,4)
filterTitle.BackgroundTransparency = 1
filterTitle.Text = "Catalog Filters"
filterTitle.TextColor3 = Color3.new(1,1,1)
filterTitle.Font = Enum.Font.GothamBold
filterTitle.TextSize = 14
filterTitle.TextXAlignment = Enum.TextXAlignment.Left
filterTitle.ZIndex = 31
filterTitle.Parent = filterWindow
local filterClose = Instance.new("TextButton")
filterClose.Size = UDim2.new(0,24,0,24)
filterClose.Position = UDim2.new(1,-28,0,4)
filterClose.Text = "×"
filterClose.TextColor3 = Color3.new(1,1,1)
filterClose.BackgroundColor3 = Color3.fromRGB(65,65,65)
filterClose.ZIndex = 31
filterClose.Parent = filterWindow
local offSaleToggle = Instance.new("TextButton")
offSaleToggle.Size = UDim2.new(1,-16,0,28)
offSaleToggle.Position = UDim2.new(0,8,0,36)
offSaleToggle.BackgroundColor3 = Color3.fromRGB(48,48,48)
offSaleToggle.TextColor3 = Color3.new(1,1,1)
offSaleToggle.Font = Enum.Font.Gotham
offSaleToggle.TextSize = 12
offSaleToggle.ZIndex = 31
offSaleToggle.Parent = filterWindow
local creatorBox = Instance.new("TextBox")
creatorBox.Size = UDim2.new(1,-16,0,28)
creatorBox.Position = UDim2.new(0,8,0,68)
creatorBox.BackgroundColor3 = Color3.fromRGB(48,48,48)
creatorBox.TextColor3 = Color3.new(1,1,1)
creatorBox.PlaceholderText = "Creator name (e.g. Roblox)"
creatorBox.Text = catalogAdvancedFilters.creatorName
creatorBox.Font = Enum.Font.Gotham
creatorBox.TextSize = 12
creatorBox.ClearTextOnFocus = false
creatorBox.ZIndex = 31
creatorBox.Parent = filterWindow
local sortButton = Instance.new("TextButton")
sortButton.Name = "CatalogSortTypeButton"
sortButton.Size = UDim2.new(1,-16,0,28)
sortButton.Position = UDim2.new(0,8,0,100)
sortButton.BackgroundColor3 = Color3.fromRGB(48,48,48)
sortButton.TextColor3 = Color3.new(1,1,1)
sortButton.Font = Enum.Font.Gotham
sortButton.TextSize = 12
sortButton.ZIndex = 31
sortButton.Parent = filterWindow
local sortOptions = {"Relevance", "BestSelling", "Popular", "Recently Published"}
local function updateSortButton()
    sortButton.Text = "Sort: " .. tostring(catalogAdvancedFilters.sortType or "Relevance")
end
updateSortButton()
sortButton.MouseButton1Click:Connect(function()
    local current = table.find(sortOptions, catalogAdvancedFilters.sortType) or 1
    catalogAdvancedFilters.sortType = sortOptions[(current % #sortOptions) + 1]
    updateSortButton()
end)
local applyFilterButton = Instance.new("TextButton")
applyFilterButton.Size = UDim2.new(1,-16,0,28)
applyFilterButton.Position = UDim2.new(0,8,0,146)
applyFilterButton.BackgroundColor3 = Color3.fromRGB(65,95,150)
applyFilterButton.TextColor3 = Color3.new(1,1,1)
applyFilterButton.Text = "Apply"
applyFilterButton.Font = Enum.Font.GothamBold
applyFilterButton.TextSize = 12
applyFilterButton.ZIndex = 31
applyFilterButton.Parent = filterWindow
local function refreshFilterVisibility()
 local typeText = tostring(currentAssetType)
 local filterable = typeText:find("Accessory") or typeText:find("Hat") or typeText:find("Hair") or typeText:find("Shirt") or typeText:find("Pants") or typeText:find("TShirt") or typeText:find("Jacket") or typeText:find("Sweater") or typeText:find("Shorts") or typeText:find("Dress") or typeText:find("Shoe") or typeText:find("DynamicHead")
 filterButton.Visible = filterable ~= nil or currentAssetType == "Anim Packs" or currentAssetType == "Body Bundles" or currentIsLayeredClothingTab
 if not filterButton.Visible then filterWindow.Visible = false end
 offSaleToggle.Text = "Include Offsale: " .. (catalogAdvancedFilters.includeOffSale and "ON" or "OFF")
end
filterButton.MouseButton1Click:Connect(function()
 refreshFilterVisibility()
 filterWindow.Visible = not filterWindow.Visible
 if filterWindow.Visible and currentAssetType == "Anim Packs" and creatorBox.Text == "" then
  creatorBox.PlaceholderText = "Creator (type Roblox for Roblox packs)"
 else
  creatorBox.PlaceholderText = "Creator name (e.g. Roblox)"
 end
end)
filterClose.MouseButton1Click:Connect(function() filterWindow.Visible = false end)
offSaleToggle.MouseButton1Click:Connect(function()
 catalogAdvancedFilters.includeOffSale = not catalogAdvancedFilters.includeOffSale
 refreshFilterVisibility()
end)
applyFilterButton.MouseButton1Click:Connect(function()
 catalogAdvancedFilters.creatorName = creatorBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
 filterWindow.Visible = false
 loadMore(true)
end)
task.spawn(function()
 while frame.Parent do
  refreshFilterVisibility()
  task.wait(0.25)
 end
end)

local uiSoundService = game:GetService("SoundService")
local hoverUiSound = uiSoundService:FindFirstChild("RobCatalogHoverSound") or Instance.new("Sound")
hoverUiSound.Name = "RobCatalogHoverSound"
hoverUiSound.SoundId = "rbxassetid://876939830"
hoverUiSound.Volume = 0.35
hoverUiSound.Parent = uiSoundService
local clickUiSound = uiSoundService:FindFirstChild("RobCatalogClickSound") or Instance.new("Sound")
clickUiSound.Name = "RobCatalogClickSound"
clickUiSound.SoundId = "rbxassetid://6042054037"
clickUiSound.Volume = 0.45
clickUiSound.Parent = uiSoundService
local function bindButtonSounds(obj)
    if not obj:IsA("GuiButton") or obj:GetAttribute("RobCatalogSoundsBound") then return end
    obj:SetAttribute("RobCatalogSoundsBound", true)
    obj.MouseEnter:Connect(function()
        pcall(function() hoverUiSound:Stop(); hoverUiSound:Play() end)
    end)
    obj.Activated:Connect(function()
        pcall(function() clickUiSound:Stop(); clickUiSound:Play() end)
    end)
end
for _, obj in ipairs(gui:GetDescendants()) do bindButtonSounds(obj) end
gui.DescendantAdded:Connect(bindButtonSounds)

local dragging, dragInput, dragStart, startPos
local function update(input)
	local delta = input.Position - dragStart
	frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
end

frame.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 and frame.Visible then
		dragging = true
		dragStart = input.Position
		startPos = frame.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

frame.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		dragInput = input
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input == dragInput and dragging then
		update(input)
	end
end)

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Size = UDim2.new(0,50,0,50)
minimizeBtn.Position = UDim2.new(0,20,1,-70)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(30,30,30)
minimizeBtn.Text = "Rob"
minimizeBtn.TextColor3 = Color3.fromRGB(255,255,255)
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.TextSize = 18
minimizeBtn.Visible = false
minimizeBtn.Parent = gui

local minimizeCorner = Instance.new("UICorner", minimizeBtn)
minimizeCorner.CornerRadius = UDim.new(1,0)

minimizeBtn.MouseEnter:Connect(function()
	minimizeBtn.BackgroundColor3 = Color3.fromRGB(45,45,45)
end)

minimizeBtn.MouseLeave:Connect(function()
	minimizeBtn.BackgroundColor3 = Color3.fromRGB(30,30,30)
end)

minimizeBtn.MouseButton1Click:Connect(function()
	minimized = false
	frame.Visible = true
	minimizeBtn.Visible = false
end)

local minimized = false
closeBtn.MouseButton1Click:Connect(function()
	minimized = true
	frame.Visible = false
  minimizeBtn.Visible = true
end)

local draggingMin, dragInputMin, dragStartMin, startPosMin
local function updateMin(input)
	local delta = input.Position - dragStartMin
	minimizeBtn.Position = UDim2.new(startPosMin.X.Scale, startPosMin.X.Offset + delta.X, startPosMin.Y.Scale, startPosMin.Y.Offset + delta.Y)
end

minimizeBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		draggingMin = true
		dragStartMin = input.Position
		startPosMin = minimizeBtn.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				draggingMin = false
			end
		end)
	end
end)

player.CharacterAdded:Connect(function(character)
    if sharedEnv.__RobCatalogRunGeneration ~= thisRunGeneration then return end
    restoreGeneration += 1
    isRestoringOutfit = false

	updateAnimPackRig(character)
	character:WaitForChild("Humanoid")
    currentAssetType = nil
    currentIsLayeredClothingTab = false
    updateSearchControls()
    buildMainCategories()

	task.wait(0.7)
    if player.Character ~= character then return end

	local head = character:FindFirstChild("Head")

	if head then
        if sharedEnv.__RobCatalogOriginalHeadPart then sharedEnv.__RobCatalogOriginalHeadPart:Destroy() end
        sharedEnv.__RobCatalogOriginalHeadPart = head:Clone()
        sharedEnv.__RobCatalogOriginalHeadPart.Name = "Head"
		local mesh = head:FindFirstChildOfClass("SpecialMesh")
        originalHeadMesh = mesh and mesh:Clone() or nil
	end

	updateWearing()

if Settings.AutoLoad and AutoSavedOutfit then
    local saved = AutoSavedOutfit
    LoadSavedOutfit(saved)
    task.delay(1.1, function()
        if sharedEnv.__RobCatalogRunGeneration ~= thisRunGeneration or player.Character ~= character then return end
        local liveHumanoid = character:FindFirstChildOfClass("Humanoid")
        local savedRequiresR15 = saved.RigType == "R15" or saved.DynamicHead ~= nil or saved.BodyBundleState ~= nil or (type(saved.LayeredItems) == "table" and #saved.LayeredItems > 0)
        if savedRequiresR15 and (not liveHumanoid or liveHumanoid.RigType ~= Enum.HumanoidRigType.R15) then return end
        if saved.AnimationSlots and restoreSavedAnimationSlots then
            restoreSavedAnimationSlots(saved.AnimationSlots)
        end
        if saved.BodyBundleState and saved.BodyBundleState.Id then
            bodyBundleAutoRestoreState = saved.BodyBundleState
            for group, enabled in pairs(saved.BodyBundleState.Selected or {}) do
                bodyBundleSelected[group] = enabled == true
            end
            bodyBundleHipHeight = tonumber(saved.BodyBundleState.HipHeight) or bodyBundleHipHeight
            openBodyBundlesTab({Id=saved.BodyBundleState.Id, Name="Restoring saved body bundle"}, true)
        end
    end)
end

end)

minimizeBtn.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		dragInputMin = input
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input == dragInputMin and draggingMin then
		updateMin(input)
	end
end)
