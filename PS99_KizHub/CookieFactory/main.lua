-- Luau | PS99_KizHub/CookieFactory/main.lua | Roblox Client | PlaceId 118004288206075
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")

local lp = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local CookieRarity = require(Modules:WaitForChild("CookieRarity"))
local General = require(Modules:WaitForChild("General"))

if _G.__CookieFactoryController and _G.__CookieFactoryController.Destroy then
	pcall(function()
		_G.__CookieFactoryController:Destroy()
	end)
end

local Controller = {
	Destroyed = false,
	Connections = {},
	Enabled = {
		InstantSell = true,
		AutoPickPlace = true,
		AutoDough = true,
		AutoWork = true,
		AutoBuyUpgrades = true,
		AutoTouchPads = true,
		AutoExpand = true,
		AutoRebirth = false,
		ClaimOffline = true,
		AntiAFK = true,
	},
	OrigCustomerInvoke = nil,
}
_G.__CookieFactoryController = Controller

local function getBase()
	local bases = workspace:FindFirstChild("Bases")
	return bases and bases:FindFirstChild(lp.Name) or nil
end

local function getFactory()
	local base = getBase()
	return base and base:FindFirstChild("Factory") or nil
end

local function getCharacterParts()
	local char = lp.Character
	if not char then
		return nil, nil, nil
	end
	return char, char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
end

local function getMoney()
	local stats = lp:FindFirstChild("stats")
	local money = stats and stats:FindFirstChild("Money")
	return money and money.Value or 0
end

local function getCookiesSold()
	local stats = lp:FindFirstChild("stats")
	local sold = stats and stats:FindFirstChild("CookiesSold")
	return sold and sold.Value or 0
end

local function getInvestors()
	local stats = lp:FindFirstChild("stats")
	local inv = stats and stats:FindFirstChild("Investors")
	return inv and inv.Value or 0
end

local function getPromptWorldPosition(prompt)
	local p = prompt and prompt.Parent
	if not p then
		return nil
	end
	if p:IsA("BasePart") then
		return p.Position
	elseif p:IsA("Attachment") then
		return p.WorldPosition
	elseif p:IsA("Model") then
		return p:GetPivot().Position
	end
	return nil
end

local promptBusy = false

local function triggerPrompt(prompt)
	if promptBusy or not (prompt and prompt.Parent and prompt.Enabled) then
		return false
	end
	if type(fireproximityprompt) ~= "function" then
		return false
	end
	promptBusy = true
	local ok = pcall(function()
		local _, _, hrp = getCharacterParts()
		local targetPos = getPromptWorldPosition(prompt)
		if hrp and targetPos then
			local maxDist = math.max(4, (prompt.MaxActivationDistance or 10) - 2)
			if (hrp.Position - targetPos).Magnitude > maxDist then
				hrp.CFrame = CFrame.new(targetPos + Vector3.new(0, 3, 0))
				task.wait(0.08)
			end
		end
		fireproximityprompt(prompt)
	end)
	promptBusy = false
	return ok
end

local function touchPart(hrp, part)
	if not (hrp and part and part:IsA("BasePart") and part.Parent) then
		return false
	end
	if type(firetouchinterest) == "function" then
		pcall(firetouchinterest, hrp, part, 0)
		task.wait(0.02)
		pcall(firetouchinterest, hrp, part, 1)
		return true
	end
	return false
end

local function findTaggedTool(tag)
	local char = lp.Character
	if char then
		for _, child in ipairs(char:GetChildren()) do
			if child:IsA("Tool") and CollectionService:HasTag(child, tag) then
				return child, true
			end
		end
	end
	local backpack = lp:FindFirstChild("Backpack")
	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do
			if child:IsA("Tool") and CollectionService:HasTag(child, tag) then
				return child, false
			end
		end
	end
	return nil, false
end

local function equipTool(tool)
	local _, hum = getCharacterParts()
	if not (hum and tool and tool.Parent) then
		return false
	end
	if tool.Parent ~= lp.Character then
		pcall(function()
			hum:EquipTool(tool)
		end)
		task.wait(0.05)
	end
	return tool.Parent == lp.Character
end

-- 1. Instant Customer Sell
local CustomerRemote = Remotes:WaitForChild("Customer")
local function installCustomerHandler()
	if not Controller.OrigCustomerInvoke and type(getcallbackvalue) == "function" then
		local ok, cb = pcall(getcallbackvalue, CustomerRemote, "OnClientInvoke")
		if ok and type(cb) == "function" then
			Controller.OrigCustomerInvoke = cb
		end
	end

	CustomerRemote.OnClientInvoke = function(stack, speed, rushMulti, amount, vipMulti)
		if Controller.Destroyed or not Controller.Enabled.InstantSell then
			if Controller.OrigCustomerInvoke then
				return Controller.OrigCustomerInvoke(stack, speed, rushMulti, amount, vipMulti)
			end
			return true
		end
		if not (stack and stack.Parent) then
			return false
		end
		local attrAmt = stack:GetAttribute("Amount")
		if not attrAmt or attrAmt <= 0 then
			return false
		end
		local rawCount = typeof(amount) == "boolean" and (amount and 2 or 1) or amount
		local count = math.max(1, tonumber(rawCount) or 1)
		for i = 0, math.min(count, attrAmt) - 1 do
			local part = stack:FindFirstChild(tostring(attrAmt - i))
			if part then
				part:Destroy()
			end
		end
		return true
	end
end

-- 2. Auto PickUp & Place on Table
local PlacedRemote = Remotes:WaitForChild("Placed")
local function placeEquippedCookies(factory)
	local tableFolder = factory:FindFirstChild("Table")
	local tableModel = tableFolder and tableFolder:FindFirstChild("TableModel")
	local top = tableModel and tableModel:FindFirstChild("Top")
	if not top then
		return false
	end

	local cookieTool = findTaggedTool("Cookies")
	if not cookieTool then
		return false
	end
	if not equipTool(cookieTool) then
		return false
	end

	local rarityMap = {}
	local count = 0
	for _, child in ipairs(cookieTool:GetChildren()) do
		local idx = tonumber(child.Name)
		if idx then
			rarityMap[idx] = CookieRarity.Get(child) or false
			count += 1
		end
	end
	if count == 0 then
		task.wait(0.15)
		for _, child in ipairs(cookieTool:GetChildren()) do
			local idx = tonumber(child.Name)
			if idx then
				rarityMap[idx] = CookieRarity.Get(child) or false
				count += 1
			end
		end
	end

	local offsetX = (math.random() - 0.5) * math.max(1, top.Size.X * 0.6)
	local offsetZ = (math.random() - 0.5) * math.max(1, top.Size.Z * 0.6)
	local hitPos = (top.CFrame * CFrame.new(offsetX, top.Size.Y * 0.5, offsetZ)).Position
	PlacedRemote:FireServer(top, hitPos, rarityMap)
	return true
end

local lastPickByArea = {}

local function stepPickAndPlace()
	local factory = getFactory()
	if not factory then
		return
	end
	if findTaggedTool("Cookies") then
		placeEquippedCookies(factory)
		return
	end
	local char = lp.Character
	if char and char:GetAttribute("Working") then
		return
	end
	local areas = factory:FindFirstChild("Areas")
	if not areas then
		return
	end
	local now = os.clock()
	local bestPrompt = nil
	local bestAreaName = nil
	local bestValue = -1

	for _, area in ipairs(areas:GetChildren()) do
		local conveyor = area:FindFirstChild("Conveyor")
		local finished = conveyor and conveyor:FindFirstChild("Finished")
		local holder = finished and finished:FindFirstChild("StackHolder")
		local stack = holder and holder:FindFirstChild("Stack")
		if stack then
			local amt = stack:GetAttribute("Amount") or 0
			local limit = conveyor:GetAttribute("CookieLimit")
			local isFull = type(limit) == "number" and limit > 0 and amt >= limit
			if isFull and (now - (lastPickByArea[area.Name] or 0)) >= 0.5 then
				local prompt = finished:FindFirstChildOfClass("ProximityPrompt")
				if prompt and prompt.Enabled then
					local val = tonumber(stack:GetAttribute("Money")) or amt
					if val > bestValue then
						bestValue = val
						bestPrompt = prompt
						bestAreaName = area.Name
					end
				end
			end
		end
	end

	if bestPrompt and triggerPrompt(bestPrompt) then
		lastPickByArea[bestAreaName] = os.clock()
		task.wait(0.15)
		if findTaggedTool("Cookies") then
			placeEquippedCookies(factory)
		end
	end
end

-- 3. Auto Dough Restock
local function stepAutoDough()
	local factory = getFactory()
	local areas = factory and factory:FindFirstChild("Areas")
	if not areas then
		return
	end
	for _, area in ipairs(areas:GetChildren()) do
		local conveyor = area:FindFirstChild("Conveyor")
		local bowl = conveyor and conveyor:FindFirstChild("Bowl")
		if bowl then
			local fullness = bowl:GetAttribute("Fullness") or 0
			local limit = bowl:GetAttribute("DoughLimit") or 1
			if fullness < limit then
				local doughTool = findTaggedTool("Dough")
				if not doughTool then
					local takeDough = conveyor:FindFirstChild("TakeDough")
					local takePrompt = takeDough and takeDough:FindFirstChildOfClass("ProximityPrompt")
					if takePrompt and triggerPrompt(takePrompt) then
						task.wait(0.12)
						doughTool = findTaggedTool("Dough")
					end
				end
				if doughTool and equipTool(doughTool) then
					local bbPart = bowl:FindFirstChild("BillboardPart")
					local addPrompt = bbPart and bbPart:FindFirstChildOfClass("ProximityPrompt")
					if addPrompt then
						triggerPrompt(addPrompt)
						task.wait(0.08)
					end
				end
				return
			end
		end
	end
end

-- 4. Auto Work Manual Conveyor Stages (1-4)
local function stepAutoWork()
	local char = lp.Character
	if not char or char:GetAttribute("Working") then
		return
	end
	local factory = getFactory()
	local areas = factory and factory:FindFirstChild("Areas")
	if not areas then
		return
	end
	for _, area in ipairs(areas:GetChildren()) do
		local conveyor = area:FindFirstChild("Conveyor")
		local stages = conveyor and conveyor:FindFirstChild("Stages")
		if stages then
			for _, idx in ipairs({ "4", "3", "2", "1" }) do
				local stage = stages:FindFirstChild(idx)
				if stage and not stage:GetAttribute("Auto") and not stage:GetAttribute("Working") and not stage:GetAttribute("Done") then
					local cookie = stage:FindFirstChild("Cookie")
					if cookie and not cookie:GetAttribute("Moving") then
						local prompt = stage:FindFirstChildOfClass("ProximityPrompt")
						if prompt and triggerPrompt(prompt) then
							return
						end
					end
				end
			end
		end
	end
end

-- 5. Auto Buy Affordable Money Upgrades (skips Robux buttons)
local BuyRemote = Remotes:WaitForChild("Buy")
local function stepAutoBuyUpgrades()
	local money = getMoney()
	if money <= 0 then
		return
	end
	local candidates = {}
	for _, btn in ipairs(CollectionService:GetTagged("Button")) do
		if btn.Parent and btn.Parent.Name == "Money" and btn:FindFirstAncestor(lp.Name) then
			if not btn:GetAttribute("Max") then
				local cost = btn:GetAttribute("Cost")
				if type(cost) == "number" and cost > 0 and cost <= money then
					candidates[#candidates + 1] = { btn = btn, cost = cost }
				end
			end
		end
	end
	table.sort(candidates, function(a, b)
		return a.cost < b.cost
	end)
	for _, item in ipairs(candidates) do
		if Controller.Destroyed or not Controller.Enabled.AutoBuyUpgrades then
			break
		end
		if getMoney() < item.cost then
			break
		end
		pcall(function()
			BuyRemote:InvokeServer(item.btn)
		end)
		task.wait(0.06)
	end
end

-- 6. Auto Buy Touch Pads (Money-only PurchaseButtons; skips Robux/BillboardButton pads)
local ROBUX_GLYPH = "\238\128\130" -- U+E002 Roblox Robux icon

local function isRobuxPad(model, part)
	if not model then
		return true
	end
	local lowerName = string.lower(model.Name)
	if string.find(lowerName, "robux", 1, true)
		or string.find(lowerName, "gamepass", 1, true)
		or string.find(lowerName, "product", 1, true)
		or string.find(lowerName, "billboard", 1, true)
		or string.find(lowerName, "vip", 1, true)
	then
		return true
	end
	for _, target in ipairs({ model, part }) do
		if target then
			if target:GetAttribute("Robux") ~= nil
				or target:GetAttribute("RobuxCost") ~= nil
				or target:GetAttribute("GamepassId") ~= nil
				or target:GetAttribute("Gamepass") ~= nil
				or target:GetAttribute("ProductId") ~= nil
				or target:GetAttribute("DevProductId") ~= nil
			then
				return true
			end
		end
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d.Name == "Price" then
			return true
		end
		if d:IsA("TextLabel") then
			local txt = d.Text or ""
			if string.find(txt, ROBUX_GLYPH, 1, true)
				or string.find(txt, "R$", 1, true)
				or string.find(string.lower(txt), "robux", 1, true)
			then
				return true
			end
		end
	end
	return false
end

local function stepAutoTouchPads()
	local _, _, hrp = getCharacterParts()
	local factory = getFactory()
	if not (hrp and factory) then
		return
	end
	local areas = factory:FindFirstChild("Areas")
	if not areas then
		return
	end
	for _, area in ipairs(areas:GetChildren()) do
		local pb = area:FindFirstChild("PurchaseButtons")
		if pb then
			for _, desc in ipairs(pb:GetDescendants()) do
				if desc:IsA("TouchTransmitter") and desc.Parent and desc.Parent:IsA("BasePart") then
					local part = desc.Parent
					local model = part.Parent
					if part.CanTouch and part.Transparency < 1 and model and not isRobuxPad(model, part) then
						if not (model:GetAttribute("Bought") or model:GetAttribute("Owned")) then
							local cost = model:GetAttribute("Cost")
							if type(cost) ~= "number" then
								cost = part:GetAttribute("Cost")
							end
							if type(cost) == "number" and cost <= getMoney() then
								touchPart(hrp, part)
								task.wait(0.05)
							end
						end
					end
				end
			end
		end
	end
end

-- 7. Auto Expand Areas
local ExpandRemote = Remotes:WaitForChild("Expand")
local ExpandFinishedRemote = Remotes:WaitForChild("ExpandFinished")
local expandingLock = false

local function stepAutoExpand()
	if expandingLock then
		return
	end
	local money = getMoney()
	local areasFolder = ReplicatedStorage:FindFirstChild("Areas")
	for _, sign in ipairs(CollectionService:GetTagged("ExpandSign")) do
		if sign.Parent and sign:FindFirstAncestor(lp.Name) then
			local sg = sign:FindFirstChild("SurfaceGui")
			if sg and sg.Enabled then
				local cost = sign:GetAttribute("Cost")
				if type(cost) == "number" and cost <= money then
					local areaParent = sign.Parent and sign.Parent.Parent and sign.Parent.Parent.Parent and sign.Parent.Parent.Parent.Parent
					local signNum = tonumber(sign.Parent.Name)
					if not signNum or not areaParent or areaParent:FindFirstChild(tostring(signNum - 1)) then
						expandingLock = true
						local ok, success, areaName = pcall(function()
							return ExpandRemote:InvokeServer(sign)
						end)
						if ok and success and areaName then
							pcall(function()
								sg.Enabled = false
								local exclaim = sign:FindFirstChild("Exclaim")
								if exclaim then
									exclaim.Enabled = false
								end
								local areaTemplate = areasFolder and areasFolder:FindFirstChild(areaName)
								local structure = areaTemplate and areaTemplate:FindFirstChild("Structure")
								if structure then
									for _, desc in ipairs(structure:GetDescendants()) do
										if desc:IsA("BasePart") then
											ExpandFinishedRemote:FireServer(areaName, desc.Name, desc.CFrame)
										end
									end
								end
								ExpandFinishedRemote:FireServer(areaName, "Finished")
							end)
						end
						expandingLock = false
						return
					end
				end
			end
		end
	end
end

-- 8. Auto Rebirth (default OFF)
local RebirthRemote = Remotes:WaitForChild("Rebirth")
local function stepAutoRebirth()
	local ok, result = pcall(function()
		return RebirthRemote:InvokeServer()
	end)
	if ok and result then
		local factory = getFactory()
		local tableFolder = factory and factory:FindFirstChild("Table")
		if tableFolder then
			local ac = tableFolder:FindFirstChild("ActiveCustomers")
			if ac then
				for _, c in ipairs(ac:GetChildren()) do
					c:Destroy()
				end
			end
			local ic = tableFolder:FindFirstChild("InactiveCookies")
			if ic then
				for _, c in ipairs(ic:GetChildren()) do
					c:Destroy()
				end
			end
		end
	end
end

-- 9. Claim Offline Cash
local function claimOfflineCashOnce()
	if not Controller.Enabled.ClaimOffline then
		return
	end
	pcall(function()
		local getOff = Remotes:FindFirstChild("GetOfflineCash")
		local claimOff = Remotes:FindFirstChild("ClaimOfflineCash")
		if getOff and claimOff then
			local mins, cash = getOff:InvokeServer()
			if mins and cash and cash > 0 then
				claimOff:FireServer("Claim")
			end
		end
	end)
end

-- 10. Anti-AFK
local function installAntiAFK()
	local conn = lp.Idled:Connect(function()
		if Controller.Destroyed or not Controller.Enabled.AntiAFK then
			return
		end
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end)
	Controller.Connections[#Controller.Connections + 1] = conn
end

-- 11. Destroy / Cleanup
function Controller:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true

	for i = #self.Connections, 1, -1 do
		local conn = self.Connections[i]
		if conn then
			pcall(function()
				conn:Disconnect()
			end)
		end
		self.Connections[i] = nil
	end

	if self.OrigCustomerInvoke then
		pcall(function()
			CustomerRemote.OnClientInvoke = self.OrigCustomerInvoke
		end)
	end

	if self.Gui then
		pcall(function()
			self.Gui:Destroy()
		end)
		self.Gui = nil
	end

	if _G.__CookieFactoryController == self then
		_G.__CookieFactoryController = nil
	end

	print("[CookieFactoryTester] Destroyed cleanly.")
end

-- 12. Draggable Control UI
local function fmtNum(n)
	local ok, res = pcall(General.FormatNumber, n or 0)
	if ok and res ~= nil then
		return tostring(res)
	end
	return tostring(n or 0)
end

local function getGuiParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then
			return hui
		end
	end
	local ok, cg = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and cg then
		return cg
	end
	return lp:WaitForChild("PlayerGui")
end

local function buildGui()
	local parent = getGuiParent()
	local existing = parent:FindFirstChild("CookieFactoryTester")
	if existing then
		pcall(function()
			existing:Destroy()
		end)
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "CookieFactoryTester"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent
	Controller.Gui = gui

	local main = Instance.new("Frame")
	main.Name = "Main"
	main.Size = UDim2.fromOffset(265, 426)
	main.Position = UDim2.new(0, 24, 0.5, -213)
	main.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
	main.BorderSizePixel = 0
	main.Active = true
	main.Parent = gui

	local mainCorner = Instance.new("UICorner")
	mainCorner.CornerRadius = UDim.new(0, 8)
	mainCorner.Parent = main

	local mainStroke = Instance.new("UIStroke")
	mainStroke.Color = Color3.fromRGB(58, 64, 80)
	mainStroke.Thickness = 1
	mainStroke.Parent = main

	-- Title Bar
	local titleBar = Instance.new("Frame")
	titleBar.Name = "TitleBar"
	titleBar.Size = UDim2.new(1, 0, 0, 34)
	titleBar.BackgroundColor3 = Color3.fromRGB(30, 34, 44)
	titleBar.BorderSizePixel = 0
	titleBar.Active = true
	titleBar.Parent = main

	local titleCorner = Instance.new("UICorner")
	titleCorner.CornerRadius = UDim.new(0, 8)
	titleCorner.Parent = titleBar

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.Size = UDim2.new(1, -44, 1, 0)
	titleLabel.Position = UDim2.fromOffset(10, 0)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 13
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextColor3 = Color3.fromRGB(238, 242, 250)
	titleLabel.Text = "Cookie Factory [RCtrl]"
	titleLabel.Parent = titleBar

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "Close"
	closeBtn.Size = UDim2.fromOffset(26, 24)
	closeBtn.Position = UDim2.new(1, -31, 0.5, -12)
	closeBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 65)
	closeBtn.BorderSizePixel = 0
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 13
	closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeBtn.Text = "X"
	closeBtn.AutoButtonColor = true
	closeBtn.Parent = titleBar

	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 5)
	closeCorner.Parent = closeBtn

	Controller.Connections[#Controller.Connections + 1] = closeBtn.MouseButton1Click:Connect(function()
		Controller:Destroy()
	end)

	-- Dragging
	local dragging = false
	local dragStart = nil
	local startPos = nil

	Controller.Connections[#Controller.Connections + 1] = titleBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = main.Position
		end
	end)

	Controller.Connections[#Controller.Connections + 1] = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			main.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)

	Controller.Connections[#Controller.Connections + 1] = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	-- RightControl toggle visibility
	Controller.Connections[#Controller.Connections + 1] = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or Controller.Destroyed then
			return
		end
		if input.KeyCode == Enum.KeyCode.RightControl then
			main.Visible = not main.Visible
		end
	end)

	-- Live Stats HUD
	local statsFrame = Instance.new("Frame")
	statsFrame.Name = "Stats"
	statsFrame.Size = UDim2.new(1, -16, 0, 62)
	statsFrame.Position = UDim2.fromOffset(8, 42)
	statsFrame.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
	statsFrame.BorderSizePixel = 0
	statsFrame.Parent = main

	local statsCorner = Instance.new("UICorner")
	statsCorner.CornerRadius = UDim.new(0, 6)
	statsCorner.Parent = statsFrame

	local statsPad = Instance.new("UIPadding")
	statsPad.PaddingLeft = UDim.new(0, 8)
	statsPad.PaddingRight = UDim.new(0, 8)
	statsPad.PaddingTop = UDim.new(0, 5)
	statsPad.PaddingBottom = UDim.new(0, 5)
	statsPad.Parent = statsFrame

	local statsLayout = Instance.new("UIListLayout")
	statsLayout.FillDirection = Enum.FillDirection.Vertical
	statsLayout.Padding = UDim.new(0, 2)
	statsLayout.Parent = statsFrame

	local function makeStatLabel(name, color)
		local lbl = Instance.new("TextLabel")
		lbl.Name = name
		lbl.Size = UDim2.new(1, 0, 0, 16)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextColor3 = color
		lbl.Text = name .. ": ..."
		lbl.Parent = statsFrame
		return lbl
	end

	local moneyLbl = makeStatLabel("Money", Color3.fromRGB(115, 235, 145))
	local soldLbl = makeStatLabel("CookiesSold", Color3.fromRGB(245, 208, 120))
	local invLbl = makeStatLabel("Investors", Color3.fromRGB(130, 195, 255))

	local function refreshStats()
		moneyLbl.Text = "Money: $" .. fmtNum(getMoney())
		soldLbl.Text = "Cookies Sold: " .. fmtNum(getCookiesSold())
		invLbl.Text = "Investors: " .. fmtNum(getInvestors())
	end
	refreshStats()

	task.spawn(function()
		while not Controller.Destroyed and gui.Parent do
			pcall(refreshStats)
			task.wait(0.5)
		end
	end)

	-- Feature Toggles
	local listFrame = Instance.new("ScrollingFrame")
	listFrame.Name = "Toggles"
	listFrame.Size = UDim2.new(1, -16, 1, -120)
	listFrame.Position = UDim2.fromOffset(8, 112)
	listFrame.BackgroundTransparency = 1
	listFrame.BorderSizePixel = 0
	listFrame.ScrollBarThickness = 4
	listFrame.CanvasSize = UDim2.fromOffset(0, 0)
	listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listFrame.Parent = main

	local listLayout = Instance.new("UIListLayout")
	listLayout.FillDirection = Enum.FillDirection.Vertical
	listLayout.Padding = UDim.new(0, 5)
	listLayout.Parent = listFrame

	local features = {
		{ key = "InstantSell", label = "Instant Sell" },
		{ key = "AutoPickPlace", label = "Auto Pick & Place" },
		{ key = "AutoDough", label = "Auto Dough" },
		{ key = "AutoWork", label = "Auto Work Stages" },
		{ key = "AutoBuyUpgrades", label = "Auto Buy Upgrades" },
		{ key = "AutoTouchPads", label = "Auto Touch Pads" },
		{ key = "AutoExpand", label = "Auto Expand Areas" },
		{ key = "AutoRebirth", label = "Auto Rebirth" },
		{ key = "ClaimOffline", label = "Claim Offline Cash" },
		{ key = "AntiAFK", label = "Anti-AFK" },
	}

	for _, feat in ipairs(features) do
		local btn = Instance.new("TextButton")
		btn.Name = feat.key
		btn.Size = UDim2.new(1, -4, 0, 26)
		btn.BackgroundColor3 = Color3.fromRGB(34, 38, 48)
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = true
		btn.Text = ""
		btn.Parent = listFrame

		local btnCorner = Instance.new("UICorner")
		btnCorner.CornerRadius = UDim.new(0, 5)
		btnCorner.Parent = btn

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Size = UDim2.new(1, -54, 1, 0)
		nameLbl.Position = UDim2.fromOffset(8, 0)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.GothamMedium
		nameLbl.TextSize = 12
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextColor3 = Color3.fromRGB(230, 234, 244)
		nameLbl.Text = feat.label
		nameLbl.Parent = btn

		local badge = Instance.new("TextLabel")
		badge.Size = UDim2.fromOffset(40, 18)
		badge.Position = UDim2.new(1, -46, 0.5, -9)
		badge.BorderSizePixel = 0
		badge.Font = Enum.Font.GothamBold
		badge.TextSize = 11
		badge.TextColor3 = Color3.fromRGB(255, 255, 255)
		badge.Parent = btn

		local badgeCorner = Instance.new("UICorner")
		badgeCorner.CornerRadius = UDim.new(0, 4)
		badgeCorner.Parent = badge

		local function syncVisual()
			local on = Controller.Enabled[feat.key] == true
			badge.Text = on and "ON" or "OFF"
			badge.BackgroundColor3 = on and Color3.fromRGB(48, 168, 92) or Color3.fromRGB(165, 58, 66)
		end
		syncVisual()

		Controller.Connections[#Controller.Connections + 1] = btn.MouseButton1Click:Connect(function()
			Controller.Enabled[feat.key] = not Controller.Enabled[feat.key]
			syncVisual()
		end)
	end
end

-- 13. Feature Loops
local function spawnLoop(key, interval, fn)
	task.spawn(function()
		while not Controller.Destroyed do
			if Controller.Enabled[key] then
				local ok, err = pcall(fn)
				if not ok then
					warn("[CookieFactoryTester][" .. key .. "] " .. tostring(err))
				end
			end
			task.wait(interval)
		end
	end)
end

local function startLoops()
	spawnLoop("AutoPickPlace", 0.25, stepPickAndPlace)
	spawnLoop("AutoDough", 0.35, stepAutoDough)
	spawnLoop("AutoWork", 0.25, stepAutoWork)
	spawnLoop("AutoBuyUpgrades", 0.75, stepAutoBuyUpgrades)
	spawnLoop("AutoTouchPads", 0.75, stepAutoTouchPads)
	spawnLoop("AutoExpand", 1.0, stepAutoExpand)
	spawnLoop("AutoRebirth", 2.0, stepAutoRebirth)
end

-- 14. Startup
installCustomerHandler()
installAntiAFK()
buildGui()
task.spawn(claimOfflineCashOnce)
startLoops()

print(string.format(
	"[CookieFactoryTester] Started | Money=$%s | CookiesSold=%s | Investors=%s",
	fmtNum(getMoney()),
	fmtNum(getCookiesSold()),
	fmtNum(getInvestors())
))
