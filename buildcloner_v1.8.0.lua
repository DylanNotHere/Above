-- buildcloner_v1.8.0: * Remove a Block: take every block of one type out of the copy (Restore Original Copy brings it all back).
--                     * The side bar is draggable (drag its header). Its position is remembered between sessions.
--                     * Side bar polish: smooth progress bar, animated mode colour, gradient border, a speed / placed line,
--                       and the header shows the percentage when the panel is collapsed.
-- buildcloner_v1.7.0: * FASTER: the pause between the temporary bridge blocks and the burst is gone.
--                       - bridges are planned for ALL floating pieces in one search and placed together, level by level
--                         (before: one piece at a time, a full re-scan of the whole build after every bridge block)
--                       - the searches use numbers instead of text keys (many times faster on a phone)
--                       - the hologram no longer re-plans the whole clone every second while you build (it did, and that
--                         froze the build for a moment each time); big calculations are now split into small slices
--                     * SIDE BAR: status, progress bar, copy info, selection and materials in one panel on the right,
--                       with a collapse button. It replaces the two text labels at the top (which fought each other).
-- buildcloner_v1.6.1: the tool that breaks blocks is the Pickaxe (CFG.BreakTool = "Pickaxe"), not the Axe.
-- buildcloner_v1.6.0: * Auto-scaffold is always on (the toggle is gone).
--                     * Anything that breaks blocks (Destroy, Undo, removing the bridges) equips your pickaxe first
--                       (RequestEquipSlot "Pickaxe").
--                     * "Change a Block": pick a block type in your copy, then pick what to build instead
--                       (for example WhiteClayBlock -> a wool block). It changes the copy itself, so saving, exporting
--                       and the hologram all use the new block.
-- buildcloner_v1.5.1: * Auto-scaffold handles builds with MANY floating pieces (a tree's leaves can be 100+ separate pieces):
--                       up to 400 bridges instead of 25, and the temporary blocks are kept until the very end and removed
--                       all at once (later bridges reuse earlier ones, so they stay 1-2 blocks long).
--                     * Fences are drawn in the hologram as thin posts.
-- buildcloner_v1.5.0: * Auto-scaffold: parts of a build that touch nothing (floating pieces, diagonal trails) are reached by a
--                       temporary bridge of grass blocks, built, and then the bridge is removed again.
--                     * Nudge X / Y / Z sliders shift the clone from where you stand (the hologram moves too).
--                     * Mirror flips the clone left-to-right.
--                     * Undo Last Build removes what the last build placed (press twice to confirm).
--                     * The status line shows how many parts are floating.
-- buildcloner_v1.4.2: * Water blocks are ignored: never copied, never built, even if a saved copy or string lists them.
--                     * Farmsoil is built as GrassBlock (this replaces the earlier wrong guess for that block).
-- buildcloner_v1.4.1 (fix: v1.4.0 wouldn't run. Two lines started with a bare ";", which Luau rejects, so the whole script failed to compile.)
-- buildcloner_v1.4.0
-- v1.4.0: * Copy from ANY island: with Pick Corners on, tap a block on any island (yours or someone else's, as long as
--           it's loaded near you). The selection and the copy use that island's own grid.
--         * Clones export as one text string ("VC1:...") to your clipboard, and import from a text box or the clipboard.
--           The last copy still auto-saves to a file too.
--         * Burst place: nearby blocks are fired together (batch size slider), then checked. The batch size shrinks by
--           itself if the server drops placements and grows back when it doesn't.
--         * Destroy Selected Area: breaks every block in your selection (press twice to confirm). Hold your pickaxe.
-- buildcloner_v1.3.0
-- v1.3.0: * Menu reorganised in the order you use it: 1 Select, 2 Copy, 3 Preview, 4 Build.
--         * "Corner A / B = my position" uses the cell your body is in, so it works in mid-air (it used to snap to the
--           block below you).
--         * Machines (drills, chests, workbenches, furnaces, ...) are copied and built like blocks. They aren't in
--           BuildConfig.Blocks, which used to stop the build; now they're built as machines. If a machine won't go in
--           through RequestPlace it tries the game's other place-style remotes (and prints which one worked).
-- buildcloner_v1.2.0
-- v1.2.0: * "Materials needed" dropdown: every item the clone needs, how many, and how many you have.
--         * Live status line: what is left to build, what's blocked, what you're short of, then progress + time left.
--         * When Build Clone starts, the hologram stays exactly where the build is (it follows you again when it's done).
--         * No dirt item exists, so DirtBlock (and Farmsoil) are built from GrassBlock.
--         * Corners can also be set from your own position: "Corner A / B = my position" (next to tapping two blocks).
--         * Building waits for you if you die and carries on after you respawn.
-- buildcloner_v1.1.0
-- v1.1.0: * Corner picking rewritten for mobile. It listens for real taps on the WORLD only
--           (UserInputService.TouchTapInWorld), so tapping the menu, the jump button or dragging the camera can
--           no longer set or change a corner. Drag-select is gone: tap block A, then tap block B.
--         * Block names and shapes now come from the game's own BuildConfig.Blocks (read at runtime, nothing hard-coded).
--         * The hologram draws slabs as half-height and stairs as two steps; everything else is a full cube.
-- 1. Pick Corners ON, tap block A then block B. A green box marks A, a red one marks B, a cyan box is the selection.
--    A third tap starts a new selection.
-- 2. Copy Selection records every block in the box (position, block id, colour, and a rotation value if it has one).
-- 3. Hologram ON: a see-through copy follows you, snapped to the grid, standing on the ground where you are.
--    Red parts = something else is already in that spot. Rotate 90 turns it.
-- 4. Build Clone builds it at the hologram's spot. It checks the block ids, the block limit and your materials first,
--    places one block at a time next to something that already exists, and tells you what it couldn't place.
-- The last copy is saved to a file (vanta_clone.json) so Load Saved Copy brings it back next time.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/gen2"))()
local function dual(t)
	local o = {}
	for k, v in pairs(t) do o[k] = v; o[k:sub(1, 1):upper() .. k:sub(2)] = v end
	return o
end
local function notify(t, c)
	pcall(function() Rayfield:Notify(dual({ title = t, content = c, duration = 6 })) end)
end

local Window = Rayfield:CreateWindow(dual({ name = "VANTA | Build Cloner", loadingTitle = "VANTA", loadingSubtitle = "Copy and build" }))
local Tab = Window:CreateTab(dual({ name = "Cloner" }))

local CFG = {
	BlockLimit = 20500,
	PlaceDelay = 0.04,       -- starting pause after each block; it slows itself down if placements get dropped
	MaxDelay = 1.0,
	MaxRetries = 3,
	CheckTimeout = 2.5,
	StandHeight = 4,         -- you teleport this far above the block you build from
	MaxBoxes = 2500,         -- hologram parts (blocks are merged into boxes to keep it light)
	HoloTransparency = 0.55,
	MaxMisses = 8,           -- stop after this many blocks in a row that wouldn't go in
	SaveFile = "vanta_clone.json",
	StringFile = "vanta_clone_string.txt",
	Burst = 10,              -- blocks fired together per step (slider); shrinks by itself if placements get dropped
	BurstRadius = 3,         -- cells: blocks in one batch are within this distance of each other
	BurstGap = 0.02,         -- seconds between the requests in a batch
	DestroyRounds = 6,       -- swing rounds per batch before it moves on
	MaxCopyDim = 400,        -- biggest clone (per side) an imported string may have
	MaxImportBlocks = 80000,
	Scaffold = true,         -- bridge to floating parts with temporary blocks (a toggle in the menu)
	ScaffoldBlock = "GrassBlock",
	ScaffoldMargin = 20,     -- how far around the build the bridge may wander (cells)
	MaxScaffoldPath = 40,    -- the longest bridge it will build (blocks)
	MaxBridgeRounds = 60,    -- rounds of bridging (each round bridges every floating piece it can reach)
	AutoEquip = true,        -- equip a tool before breaking blocks
	BreakTool = "Pickaxe",    -- the slot name RequestEquipSlot gets
}

local KEY = "^(-?%d+),(-?%d+),(-?%d+)$"
local DIRS = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }
local FIXED_NORMAL = Vector3.new(-1, 0, 0)
local ROT_WORDS = { "rot", "orient", "facing", "direction" }
-- which way a stair's high side points for rotation 0, 1, 2, 3 (each +1 is a quarter turn, same turn as Rotate 90)
local FACING = { { 0, -1 }, { -1, 0 }, { 0, 1 }, { 1, 0 } }

-- Blocks that are never copied or built (matched by name, any case). Add a word here to ignore more.
local IGNORED = { "water" }
local function isIgnored(id)
	local lower = tostring(id):lower()
	for _, word in ipairs(IGNORED) do
		if lower:find(word, 1, true) then return true end
	end
	return false
end

-- Items that can't be placed as themselves are built from another block instead (matched by name, any case):
-- there is no dirt item, and Farmsoil is just ploughed ground, so both become GrassBlock.
local SUBSTITUTE_BY_NAME = { dirtblock = "GrassBlock", farmsoil = "GrassBlock" }

-- ===== the game's own block table: exact names and shapes, read at runtime =====
local BuildConfig
pcall(function()
	BuildConfig = require(RS:WaitForChild("Shared", 5):WaitForChild("Config", 5):WaitForChild("BuildConfig", 5))
end)
local BlockTable = (type(BuildConfig) == "table" and type(BuildConfig.Blocks) == "table") and BuildConfig.Blocks or nil
if not BlockTable then
	warn("[Cloner] couldn't read BuildConfig.Blocks: every block will look like a cube and block ids can't be checked")
end

local shapeCache = {}
local function shapeOf(id) -- "block", "slab", "stairs", ... (lower case, straight from BuildConfig)
	local cached = shapeCache[id]
	if cached then return cached end
	local shape = "block"
	local entry = BlockTable and BlockTable[id]
	if type(entry) == "table" then
		local v = entry.shape or entry.Shape
		if type(v) == "string" and v ~= "" then shape = v:lower() end
	end
	shapeCache[id] = shape
	return shape
end

if BlockTable then
	local counts = {}
	for _, entry in pairs(BlockTable) do
		local v = type(entry) == "table" and (entry.shape or entry.Shape)
		v = (type(v) == "string" and v ~= "") and v or "(none)"
		counts[v] = (counts[v] or 0) + 1
	end
	local list = {}
	for name, n in pairs(counts) do list[#list + 1] = ("%s x%d"):format(name, n) end
	table.sort(list)
	print("[Cloner] shapes in BuildConfig: " .. table.concat(list, ", "))
end

-- other place-style remotes (machines might use their own). Found at runtime; only tried if RequestPlace fails for a machine.
local AltPlace = {}
do
	local remotes = RS:WaitForChild("Remotes")
	local names = {}
	for _, r in ipairs(remotes:GetChildren()) do
		if r.Name:lower():find("place", 1, true) then names[#names + 1] = r.Name .. " (" .. r.ClassName .. ")" end
		if r:IsA("RemoteEvent") and r.Name ~= "RequestPlace" and r.Name:lower():find("place", 1, true) then
			AltPlace[#AltPlace + 1] = r
		end
	end
	table.sort(names)
	print("[Cloner] place-style remotes: " .. (#names > 0 and table.concat(names, ", ") or "none"))
end

local subCache = {}
local function substitutesFor(id)
	local cached = subCache[id]
	if cached then return cached end
	local list = {}
	local lower = id:lower()
	for pattern, target in pairs(SUBSTITUTE_BY_NAME) do
		if lower:find(pattern, 1, true) and lower ~= target:lower() then
			if not BlockTable or BlockTable[target] then list[#list + 1] = target end
		end
	end
	subCache[id] = list
	return list
end

-- a rotation value is a number (0 to 3, or degrees): to a quarter-turn index and back to the same kind of number
local function quarterOf(raw)
	if raw == nil then return 0 end
	if raw > 3 then return math.floor(raw / 90 + 0.5) % 4 end
	return math.floor(raw + 0.5) % 4
end
local function rawFrom(raw, quarter)
	if raw ~= nil and raw > 3 then return quarter * 90 end
	return quarter
end

local function fmt(x, y, z) return string.format("%d,%d,%d", x, y, z) end
local function round(n) return math.floor(n + 0.5) end

-- ===== your island's blocks =====
local function getRoot()
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if h and r and h.Health > 0 then return r end
end

-- splits long calculations into small slices so the game never freezes (only yields where it is allowed to)
local function newSlicer()
	local t = os.clock()
	return function()
		if os.clock() - t > 0.008 and coroutine.isyieldable() then
			task.wait()
			t = os.clock()
		end
	end
end

-- ===== the side bar: one place for status, progress, the copy and the materials =====
local Sidebar = {
	status = { text = "", visible = false },
	selection = { text = "", visible = false },
	progress = nil,       -- { frac, text } while something is running
	materials = {},       -- { { name, need, have } } (top 6)
	collapsed = false,
	modeFn = function() return "READY", Color3.fromRGB(135, 141, 158) end,
	cloneFn = function() return nil end,
}

-- the rest of the script writes to "labels" (.Text / .Visible); these stand in for them and feed the side bar
function Sidebar.proxy(store)
	return setmetatable({}, {
		__newindex = function(_, k, v)
			if k == "Text" then store.text = tostring(v)
			elseif k == "Visible" then store.visible = v and true or false end
		end,
		__index = function(_, k)
			if k == "Text" then return store.text end
			if k == "Visible" then return store.visible end
		end,
	})
end
function Sidebar.setProgress(frac, text, sub) Sidebar.progress = { frac = math.clamp(frac, 0, 1), text = text or "", sub = sub } end
function Sidebar.clearProgress() Sidebar.progress = nil end
function Sidebar.setMaterials(rows) Sidebar.materials = rows or {} end

do
	local TweenService = game:GetService("TweenService")
	local C = {
		BG = Color3.fromRGB(13, 14, 19),
		CARD = Color3.fromRGB(24, 26, 35),
		TRACK = Color3.fromRGB(40, 43, 58),
		TEXT = Color3.fromRGB(236, 238, 246),
		DIM = Color3.fromRGB(135, 141, 158),
		ACCENT = Color3.fromRGB(88, 166, 255),
		GOOD = Color3.fromRGB(86, 224, 140),
		BAD = Color3.fromRGB(255, 99, 99),
	}

	local gui = Instance.new("ScreenGui")
	gui.Name = "VantaClonerSidebar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 997
	gui.IgnoreGuiInset = true
	pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
	if not gui.Parent then gui.Parent = player:WaitForChild("PlayerGui") end

	local function corner(inst, r)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, r)
		c.Parent = inst
	end

	local function newLabel(parent, text, size, color, font, order)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, 0, size + 4)
		l.Font = font or Enum.Font.Gotham
		l.TextSize = size
		l.TextColor3 = color
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextYAlignment = Enum.TextYAlignment.Top
		l.TextWrapped = true
		l.Text = text
		l.LayoutOrder = order or 1
		l.Parent = parent
		return l
	end

	local function paddingOf(inst, top, bottom, left, right)
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, top), UDim.new(0, bottom)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, left), UDim.new(0, right)
		pad.Parent = inst
	end

	local function listOf(inst, gap)
		local l = Instance.new("UIListLayout")
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, gap)
		l.Parent = inst
	end

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.AnchorPoint = Vector2.new(1, 0)
	root.Position = UDim2.new(1, -8, 0, 66)
	root.Size = UDim2.new(0, 236, 0, 0)
	root.AutomaticSize = Enum.AutomaticSize.Y
	root.BackgroundColor3 = C.BG
	root.BackgroundTransparency = 0.06
	root.BorderSizePixel = 0
	root.Parent = gui
	corner(root, 14)
	paddingOf(root, 10, 10, 10, 10)
	listOf(root, 8)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Transparency = 0.45
	stroke.Thickness = 1.5
	stroke.Parent = root
	local strokeGradient = Instance.new("UIGradient")
	strokeGradient.Color = ColorSequence.new(C.ACCENT, Color3.fromRGB(176, 140, 255))
	strokeGradient.Rotation = 45
	strokeGradient.Parent = stroke

	-- header: colour dot, title, mode pill, collapse button
	local header = Instance.new("Frame")
	header.LayoutOrder = 1
	header.Size = UDim2.new(1, 0, 0, 24)
	header.BackgroundTransparency = 1
	header.Parent = root

	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, 8, 0, 8)
	dot.Position = UDim2.new(0, 0, 0.5, -4)
	dot.BackgroundColor3 = C.DIM
	dot.BorderSizePixel = 0
	dot.Parent = header
	corner(dot, 4)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.new(0, 16, 0, 0)
	title.Size = UDim2.new(0, 90, 1, 0)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 12
	title.TextColor3 = C.TEXT
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "BUILD CLONER"
	title.Parent = header

	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(1, -28, 0.5, 0)
	pill.Size = UDim2.new(0, 70, 0, 18)
	pill.BackgroundColor3 = C.DIM
	pill.BorderSizePixel = 0
	pill.Parent = header
	corner(pill, 9)
	local pillLabel = Instance.new("TextLabel")
	pillLabel.BackgroundTransparency = 1
	pillLabel.Size = UDim2.new(1, 0, 1, 0)
	pillLabel.Font = Enum.Font.GothamBold
	pillLabel.TextSize = 10
	pillLabel.TextColor3 = Color3.fromRGB(12, 13, 18)
	pillLabel.Text = "READY"
	pillLabel.Parent = pill

	local toggle = Instance.new("TextButton")
	toggle.AnchorPoint = Vector2.new(1, 0.5)
	toggle.Position = UDim2.new(1, 0, 0.5, 0)
	toggle.Size = UDim2.new(0, 22, 0, 22)
	toggle.BackgroundColor3 = C.CARD
	toggle.BorderSizePixel = 0
	toggle.Font = Enum.Font.GothamBold
	toggle.TextSize = 14
	toggle.TextColor3 = C.TEXT
	toggle.Text = "-"
	toggle.Parent = header
	corner(toggle, 6)

	-- the body (hidden when collapsed)
	local body = Instance.new("Frame")
	body.LayoutOrder = 2
	body.Size = UDim2.new(1, 0, 0, 0)
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.BackgroundTransparency = 1
	body.Parent = root
	listOf(body, 8)

	local function card(order, caption)
		local f = Instance.new("Frame")
		f.LayoutOrder = order
		f.Size = UDim2.new(1, 0, 0, 0)
		f.AutomaticSize = Enum.AutomaticSize.Y
		f.BackgroundColor3 = C.CARD
		f.BorderSizePixel = 0
		f.Parent = body
		corner(f, 10)
		paddingOf(f, 7, 8, 9, 9)
		listOf(f, 4)
		newLabel(f, caption, 10, C.DIM, Enum.Font.GothamBold, 1)
		return f
	end

	-- status
	local statusCard = card(1, "STATUS")
	local statusLabel = newLabel(statusCard, "Ready", 13, C.TEXT, Enum.Font.GothamMedium, 2)
	statusLabel.Size = UDim2.new(1, 0, 0, 0)
	statusLabel.AutomaticSize = Enum.AutomaticSize.Y

	-- progress bar
	local progCard = card(2, "PROGRESS")
	progCard.Visible = false
	local track = Instance.new("Frame")
	track.LayoutOrder = 2
	track.Size = UDim2.new(1, 0, 0, 8)
	track.BackgroundColor3 = C.TRACK
	track.BorderSizePixel = 0
	track.Parent = progCard
	corner(track, 4)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = C.ACCENT
	fill.BorderSizePixel = 0
	fill.Parent = track
	corner(fill, 4)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(C.ACCENT, C.GOOD)
	gradient.Parent = fill
	local progLabel = newLabel(progCard, "", 12, C.TEXT, Enum.Font.GothamMedium, 3)
	local progSub = newLabel(progCard, "", 11, C.DIM, Enum.Font.Gotham, 4)
	progSub.Visible = false

	-- the copy
	local copyCard = card(3, "COPY")
	copyCard.Visible = false
	local copyLabel = newLabel(copyCard, "", 12, C.TEXT, Enum.Font.Gotham, 2)
	copyLabel.Size = UDim2.new(1, 0, 0, 0)
	copyLabel.AutomaticSize = Enum.AutomaticSize.Y

	-- the selection
	local selCard = card(4, "SELECTION")
	selCard.Visible = false
	local selLabel = newLabel(selCard, "", 12, C.TEXT, Enum.Font.Gotham, 2)
	selLabel.Size = UDim2.new(1, 0, 0, 0)
	selLabel.AutomaticSize = Enum.AutomaticSize.Y

	-- materials: 6 fixed rows (so nothing jumps around)
	local matCard = card(5, "MATERIALS")
	matCard.Visible = false
	local matRows = {}
	for i = 1, 6 do
		local row = Instance.new("Frame")
		row.LayoutOrder = i + 1
		row.Size = UDim2.new(1, 0, 0, 18)
		row.BackgroundTransparency = 1
		row.Visible = false
		row.Parent = matCard
		local name = newLabel(row, "", 12, C.TEXT, Enum.Font.Gotham, 1)
		name.Size = UDim2.new(0.62, 0, 1, 0)
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.TextWrapped = false
		local right = newLabel(row, "", 12, C.DIM, Enum.Font.GothamMedium, 2)
		right.Position = UDim2.new(0.62, 0, 0, 0)
		right.Size = UDim2.new(0.38, 0, 1, 0)
		right.TextXAlignment = Enum.TextXAlignment.Right
		right.TextWrapped = false
		matRows[i] = { frame = row, name = name, right = right }
	end

	toggle.MouseButton1Click:Connect(function()
		Sidebar.collapsed = not Sidebar.collapsed
		body.Visible = not Sidebar.collapsed
		toggle.Text = Sidebar.collapsed and "+" or "-"
		root.Size = UDim2.new(0, Sidebar.collapsed and 168 or 236, 0, 0)
	end)

	-- drag the panel by its header; the spot is remembered between sessions
	local POS_FILE = "vanta_cloner_ui.json"
	local HttpService = game:GetService("HttpService")
	local function clampPos(x, y)
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
		return math.clamp(x, 0, math.max(vp.X - root.AbsoluteSize.X, 0)), math.clamp(y, 0, math.max(vp.Y - 40, 0))
	end
	local function toLeftAnchor()
		if root.AnchorPoint.X ~= 0 then
			local abs = root.AbsolutePosition
			root.AnchorPoint = Vector2.new(0, 0)
			root.Position = UDim2.fromOffset(abs.X, abs.Y)
		end
	end
	pcall(function()
		if isfile and isfile(POS_FILE) then
			local d = HttpService:JSONDecode(readfile(POS_FILE))
			if type(d) == "table" and d.x and d.y then
				task.defer(function()
					root.AnchorPoint = Vector2.new(0, 0)
					local x, y = clampPos(d.x, d.y)
					root.Position = UDim2.fromOffset(x, y)
				end)
			end
		end
	end)
	local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			toLeftAnchor()
			dragging, dragStart, startPos = true, input.Position, root.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					pcall(function()
						if writefile then
							writefile(POS_FILE, HttpService:JSONEncode({ x = root.AbsolutePosition.X, y = root.AbsolutePosition.Y }))
						end
					end)
				end
			end)
		end
	end)
	header.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and input == dragInput then
			local delta = input.Position - dragStart
			local x, y = clampPos(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
			root.Position = UDim2.fromOffset(x, y)
		end
	end)

	-- draws the current state. Only touches a property when its value changed, so nothing flickers.
	local cache = {}
	local function setProp(obj, prop, value, key)
		if cache[key] ~= value then
			cache[key] = value
			obj[prop] = value
		end
	end

	function Sidebar.render()
		local mode, mcolor = Sidebar.modeFn()
		setProp(pillLabel, "Text", mode, "mode")
		if cache.mcolor ~= mcolor then
			cache.mcolor = mcolor
			TweenService:Create(pill, TweenInfo.new(0.25), { BackgroundColor3 = mcolor }):Play()
			TweenService:Create(dot, TweenInfo.new(0.25), { BackgroundColor3 = mcolor }):Play()
		end
		local pr0 = Sidebar.progress
		setProp(title, "Text", (Sidebar.collapsed and pr0) and ("%d%%"):format(math.floor(pr0.frac * 100)) or "BUILD CLONER", "title")
		if Sidebar.collapsed then return end

		local st = Sidebar.status
		setProp(statusLabel, "Text", (st.visible and st.text ~= "") and st.text or "Ready", "status")

		local pr = Sidebar.progress
		setProp(progCard, "Visible", pr ~= nil, "progVisible")
		if pr then
			local w = math.floor(pr.frac * 500) / 500
			if cache.frac ~= w then
				cache.frac = w
				TweenService:Create(fill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(w, 0, 1, 0) }):Play()
			end
			setProp(progLabel, "Text", pr.text, "progText")
			setProp(progSub, "Text", pr.sub or "", "progSub")
			setProp(progSub, "Visible", (pr.sub or "") ~= "", "progSubV")
		end

		local ctext = Sidebar.cloneFn()
		setProp(copyCard, "Visible", ctext ~= nil, "copyVisible")
		if ctext then setProp(copyLabel, "Text", ctext, "copyText") end

		local sel = Sidebar.selection
		local showSel = sel.visible and sel.text ~= ""
		setProp(selCard, "Visible", showSel, "selVisible")
		if showSel then setProp(selLabel, "Text", sel.text, "selText") end

		local mats = Sidebar.materials
		setProp(matCard, "Visible", #mats > 0, "matVisible")
		for i = 1, 6 do
			local m, row = mats[i], matRows[i]
			setProp(row.frame, "Visible", m ~= nil, "mv" .. i)
			if m then
				setProp(row.name, "Text", m.name, "mn" .. i)
				local right, color
				if m.have == nil then
					right, color = "x" .. m.need, C.DIM
				else
					right = ("%d / %d"):format(m.have, m.need)
					color = (m.have >= m.need) and C.GOOD or C.BAD
				end
				setProp(row.right, "Text", right, "mr" .. i)
				if cache["mc" .. i] ~= color then
					cache["mc" .. i] = color
					row.right.TextColor3 = color
				end
			end
		end
	end
end

task.spawn(function()
	while true do
		pcall(Sidebar.render)
		task.wait(0.15)
	end
end)

local blocksFolder
local occupied, blockKey, trackConns = {}, {}, {}
local inventory

do
	local inv = RS:WaitForChild("Remotes"):FindFirstChild("InventoryChanged")
	if inv then
		inv.OnClientEvent:Connect(function(items)
			if type(items) == "table" then inventory = items end
		end)
	end
end

-- the island's blocks again, as numbers: big searches use this because number keys are far faster than text keys
local occNum = {}
local NK_OFF, NK_R = 4096, 8192
local function nkey(x, y, z)
	return (x + NK_OFF) + NK_R * ((y + NK_OFF) + NK_R * (z + NK_OFF))
end
local NK_D = { 1, -1, NK_R, -NK_R, NK_R * NK_R, -NK_R * NK_R } -- the 6 neighbours, same order as DIRS
local function nunkey(k)
	local x = k % NK_R
	k = (k - x) / NK_R
	local y = k % NK_R
	local z = (k - y) / NK_R
	return x - NK_OFF, y - NK_OFF, z - NK_OFF
end
local function setOccNum(key, on)
	local x, y, z = key:match(KEY)
	if x then occNum[nkey(tonumber(x), tonumber(y), tonumber(z))] = on or nil end
end

-- the side bar's materials list: what's needed (and what you have), the ones you're short of first
local function sidebarMaterials(need)
	local rows = {}
	for id, n in pairs(need) do
		if n > 0 then
			local have = nil
			if inventory and not (BlockTable ~= nil and BlockTable[id] == nil and inventory[id] == nil) then
				have = inventory[id] or 0
			end
			rows[#rows + 1] = { name = id, need = n, have = have, short = (have ~= nil and have < n) }
		end
	end
	table.sort(rows, function(a, b)
		if a.short ~= b.short then return a.short end
		if a.need ~= b.need then return a.need > b.need end
		return a.name < b.name
	end)
	local out = {}
	for i = 1, math.min(#rows, 6) do out[i] = rows[i] end
	Sidebar.setMaterials(out)
end

local function register(b)
	local k = b:GetAttribute("CellKey")
	if k then
		occupied[k] = b; blockKey[b] = k
		setOccNum(k, true)
		return
	end
	local conn
	conn = b:GetAttributeChangedSignal("CellKey"):Connect(function()
		local kk = b:GetAttribute("CellKey")
		if kk then occupied[kk] = b; blockKey[b] = kk; setOccNum(kk, true); conn:Disconnect() end
	end)
	task.delay(3, function() if conn.Connected then conn:Disconnect() end end)
end
local function unregister(b)
	local k = blockKey[b]
	if k then
		if occupied[k] == b then occupied[k] = nil; setOccNum(k, false) end
		blockKey[b] = nil
	end
end

-- the Blocks folder of the island you're on (works on co-op islands too), tracked live
local function ensureBlocks()
	if blocksFolder and blocksFolder.Parent then return blocksFolder end

	local root = getRoot()
	local best, bestDist, fallback
	for _, island in ipairs(workspace:GetChildren()) do
		if island.Name:match("^Island_") then
			local blocks = island:FindFirstChild("Blocks")
			if blocks then
				fallback = fallback or blocks
				if island.Name:find(tostring(player.UserId), 1, true) then fallback = blocks end
				if root then
					local kids = blocks:GetChildren()
					local step = math.max(1, math.floor(#kids / 12))
					for i = 1, #kids, step do
						local k = kids[i]
						if k:IsA("BasePart") then
							local d = (k.Position - root.Position).Magnitude
							if not bestDist or d < bestDist then best, bestDist = blocks, d end
						end
					end
				end
			end
		end
	end

	for _, c in ipairs(trackConns) do c:Disconnect() end
	trackConns = {}
	occupied, blockKey = {}, {}
	occNum = {}

	blocksFolder = best or fallback
	if blocksFolder then
		for _, b in ipairs(blocksFolder:GetChildren()) do register(b) end
		table.insert(trackConns, blocksFolder.ChildAdded:Connect(register))
		table.insert(trackConns, blocksFolder.ChildRemoved:Connect(unregister))
	end
	return blocksFolder
end

local function cellOf(b)
	local k = blockKey[b] or b:GetAttribute("CellKey")
	if not k then return end
	local x, y, z = k:match(KEY)
	return tonumber(x), tonumber(y), tonumber(z)
end

local function posOf(b)
	if b:IsA("BasePart") then return b.Position end
	if b:IsA("Model") then return b:GetPivot().Position end
end

-- ===== grid: cell <-> world =====
local Grid -- { x, y, z, pos, vx, vy, vz }

-- the grid of one island's Blocks folder: where cell (x, y, z) sits in the world
local function buildGrid(folder, occ, nearPos)
	local kids = folder:GetChildren()
	local step = math.max(1, math.floor(#kids / 400))

	local ref, bd, refKey
	for i = 1, #kids, step do
		local k = kids[i]
		local key = k:GetAttribute("CellKey")
		if k:IsA("BasePart") and type(key) == "string" and key:match(KEY) then
			local d = nearPos and (k.Position - nearPos).Magnitude or 0
			if not bd or d < bd then ref, bd, refKey = k, d, key end
		end
	end
	if not ref then return nil end

	local sx, sy, sz = refKey:match(KEY)
	local rx, ry, rz = tonumber(sx), tonumber(sy), tonumber(sz)
	local p, s = ref.Position, ref.Size
	local vx, vy, vz
	for _, d in ipairs({ 1, -1 }) do
		local nb = occ[fmt(rx + d, ry, rz)]
		if nb and not vx and posOf(nb) then vx = (posOf(nb) - p) * d end
		nb = occ[fmt(rx, ry + d, rz)]
		if nb and not vy and posOf(nb) then vy = (posOf(nb) - p) * d end
		nb = occ[fmt(rx, ry, rz + d)]
		if nb and not vz and posOf(nb) then vz = (posOf(nb) - p) * d end
	end
	local g = {
		x = rx, y = ry, z = rz, pos = p,
		vx = vx or Vector3.new(s.X, 0, 0),
		vy = vy or Vector3.new(0, s.Y, 0),
		vz = vz or Vector3.new(0, 0, s.Z),
	}
	g.step = Vector3.new(
		math.abs(g.vx.X) + math.abs(g.vy.X) + math.abs(g.vz.X),
		math.abs(g.vx.Y) + math.abs(g.vy.Y) + math.abs(g.vz.Y),
		math.abs(g.vx.Z) + math.abs(g.vy.Z) + math.abs(g.vz.Z))
	return g
end

-- your island's grid (the one you are standing on)
local function calibrate()
	if not ensureBlocks() then return false end
	local root = getRoot()
	local g = buildGrid(blocksFolder, occupied, root and root.Position)
	if not g then return false end
	Grid = g
	return true
end

local function cellToWorld(x, y, z, g)
	g = g or Grid
	return g.pos + g.vx * (x - g.x) + g.vy * (y - g.y) + g.vz * (z - g.z)
end

local function worldToCell(p, g)
	g = g or Grid
	local d = p - g.pos
	return g.x + round(d:Dot(g.vx) / g.vx:Dot(g.vx)),
		g.y + round(d:Dot(g.vy) / g.vy:Dot(g.vy)),
		g.z + round(d:Dot(g.vz) / g.vz:Dot(g.vz))
end

-- ===== the copy =====
local Clone      -- { blocks = { {x,y,z,id,rot} }, w, h, d, counts = {id=n}, colors = {id=Color3} }
local RotStep = 0
local Mirrored = false                 -- flipped left-to-right
local Nudge = { x = 0, y = 0, z = 0 }  -- cells to shift the clone from where you stand
local LastBuild = {}                   -- keys of the blocks the last build placed (for Undo)

-- a block's rotation after mirror + turns (stairs face the other way when mirrored)
local MIRROR_Q = { [0] = 0, [1] = 3, [2] = 2, [3] = 1 }
local function finalQuarter(raw)
	local q = quarterOf(raw)
	if Mirrored then q = MIRROR_Q[q] end
	return (q + RotStep) % 4
end
local onCloneChanged = function() end -- set further down (refreshes the materials list)
local refreshHolo = function() end    -- set further down (redraws the hologram)
local buildingFlag = function() return false end -- set below: true while a build runs

local function colorOf(inst)
	if inst:IsA("BasePart") then return inst.Color end
	local p = inst:FindFirstChildWhichIsA("BasePart", true)
	return p and p.Color or Color3.fromRGB(150, 150, 160)
end

-- a numeric rotation-like attribute, if the block has one
local function rotationOf(inst)
	for name, value in pairs(inst:GetAttributes()) do
		if type(value) == "number" then
			local lname = name:lower()
			for _, w in ipairs(ROT_WORDS) do
				if lname:find(w, 1, true) then return value end
			end
		end
	end
	return nil
end

local function attrDump(inst)
	local parts = {}
	for k, v in pairs(inst:GetAttributes()) do parts[#parts + 1] = k .. "=" .. tostring(v) end
	table.sort(parts)
	return table.concat(parts, ", ")
end

local function finishClone(blocks, colors)
	local minx, miny, minz = math.huge, math.huge, math.huge
	local maxx, maxy, maxz = -math.huge, -math.huge, -math.huge
	for _, b in ipairs(blocks) do
		minx, miny, minz = math.min(minx, b.x), math.min(miny, b.y), math.min(minz, b.z)
		maxx, maxy, maxz = math.max(maxx, b.x), math.max(maxy, b.y), math.max(maxz, b.z)
	end
	local counts = {}
	for _, b in ipairs(blocks) do
		b.x, b.y, b.z = b.x - minx, b.y - miny, b.z - minz
		counts[b.id] = (counts[b.id] or 0) + 1
	end
	Clone = { blocks = blocks, w = maxx - minx + 1, h = maxy - miny + 1, d = maxz - minz + 1, counts = counts, colors = colors }
	local ob, oc = {}, {}
	for i, b in ipairs(blocks) do ob[i] = { x = b.x, y = b.y, z = b.z, id = b.id, rot = b.rot } end
	for id, c in pairs(colors) do oc[id] = c end
	Clone.original = { blocks = ob, colors = oc }
	RotStep = 0
end

local function saveClone()
	if not (Clone and writefile) then return end
	pcall(function()
		local arr = {}
		for i, b in ipairs(Clone.blocks) do arr[i] = { b.x, b.y, b.z, b.id, b.rot or -1 } end
		local cols = {}
		for id, c in pairs(Clone.colors) do cols[id] = { c.R, c.G, c.B } end
		writefile(CFG.SaveFile, HttpService:JSONEncode({ blocks = arr, colors = cols }))
	end)
end

local function loadClone()
	if not (readfile and isfile and isfile(CFG.SaveFile)) then return false end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(CFG.SaveFile)) end)
	if not ok or type(data) ~= "table" or type(data.blocks) ~= "table" then return false end
	local blocks, colors = {}, {}
	for i, a in ipairs(data.blocks) do
		if not isIgnored(a[4]) then
			blocks[#blocks + 1] = { x = a[1], y = a[2], z = a[3], id = a[4], rot = (a[5] and a[5] >= 0) and a[5] or nil }
		end
	end
	for id, c in pairs(data.colors or {}) do colors[id] = Color3.new(c[1], c[2], c[3]) end
	if #blocks == 0 then return false end
	finishClone(blocks, colors)
	return true
end

-- the colour of a block id: from the copy, else from any block with that id on your island
local idColor = {}
local function colorForId(id)
	if Clone and Clone.colors[id] then return Clone.colors[id] end
	if idColor[id] then return idColor[id] end
	for _, inst in pairs(occupied) do
		if inst:GetAttribute("BlockId") == id then
			local c = colorOf(inst)
			idColor[id] = c
			return c
		end
	end
	return nil
end

-- change every block of one type in the copy into another type
local function replaceBlockId(old, new)
	if not Clone or old == new then return end
	local n = 0
	for _, b in ipairs(Clone.blocks) do
		if b.id == old then
			b.id = new
			n += 1
		end
	end
	if n == 0 then return end
	Clone.counts[new] = (Clone.counts[new] or 0) + (Clone.counts[old] or 0)
	Clone.counts[old] = nil
	Clone.colors[new] = Clone.colors[new] or colorForId(new) or Clone.colors[old]
	Clone.colors[old] = nil
	saveClone()
	refreshHolo()
	onCloneChanged()
	notify("Changed", ("%s is now %s (%d blocks)"):format(old, new, n))
	print(("[Cloner] changed %s to %s (%d blocks)"):format(old, new, n))
end

-- shrink the copy back to the smallest box around its blocks
local function refitClone()
	local minx, miny, minz = math.huge, math.huge, math.huge
	local maxx, maxy, maxz = -math.huge, -math.huge, -math.huge
	for _, b in ipairs(Clone.blocks) do
		minx, miny, minz = math.min(minx, b.x), math.min(miny, b.y), math.min(minz, b.z)
		maxx, maxy, maxz = math.max(maxx, b.x), math.max(maxy, b.y), math.max(maxz, b.z)
	end
	local counts = {}
	for _, b in ipairs(Clone.blocks) do
		b.x, b.y, b.z = b.x - minx, b.y - miny, b.z - minz
		counts[b.id] = (counts[b.id] or 0) + 1
	end
	Clone.counts = counts
	Clone.w, Clone.h, Clone.d = maxx - minx + 1, maxy - miny + 1, maxz - minz + 1
end

-- take every block of one type out of the copy
local function removeBlockId(id)
	if not Clone then return end
	local kept, n = {}, 0
	for _, b in ipairs(Clone.blocks) do
		if b.id == id then n += 1 else kept[#kept + 1] = b end
	end
	if n == 0 then return end
	if #kept == 0 then notify("Cloner", "That's every block in the copy. Keep at least one type."); return end
	Clone.blocks = kept
	Clone.colors[id] = nil
	refitClone()
	saveClone()
	refreshHolo()
	onCloneChanged()
	notify("Removed", ("%s (%d blocks) is out of the copy"):format(id, n))
	print(("[Cloner] removed %s (%d blocks)"):format(id, n))
end

-- undo every removal and change: back to the copy exactly as you made it
local function restoreOriginal()
	if not (Clone and Clone.original) then notify("Cloner", "Nothing to restore."); return end
	local blocks, colors = {}, {}
	for i, b in ipairs(Clone.original.blocks) do blocks[i] = { x = b.x, y = b.y, z = b.z, id = b.id, rot = b.rot } end
	for id, c in pairs(Clone.original.colors) do colors[id] = c end
	Clone.blocks, Clone.colors = blocks, colors
	refitClone()
	saveClone()
	refreshHolo()
	onCloneChanged()
	notify("Restored", "The copy is back to how you copied it.")
end

-- ===== the clone as one text string (share it, paste it back) =====
-- VC1:W:H:D:<palette>:<colours>:<data>
--   palette = "id" or "id@rotation", comma separated. colours = one hex colour per palette entry.
--   data    = layers (bottom to top) split by "/", rows (z) split by ";", runs along x split by ",":
--             "<palette number>x<count>" or "_x<count>" for empty.
local function encodeClone()
	if not Clone then return nil end
	local w, h, d = Clone.w, Clone.h, Clone.d
	local palette, index, colors, grid = {}, {}, {}, {}

	for _, b in ipairs(Clone.blocks) do
		local key = b.id .. (b.rot ~= nil and ("@" .. tostring(b.rot)) or "")
		local pi = index[key]
		if not pi then
			pi = #palette + 1
			index[key] = pi
			palette[pi] = key
			local c = Clone.colors[b.id] or Color3.fromRGB(160, 160, 175)
			colors[pi] = string.format("%02x%02x%02x", round(c.R * 255), round(c.G * 255), round(c.B * 255))
		end
		local gy = grid[b.y]
		if not gy then gy = {}; grid[b.y] = gy end
		local gz = gy[b.z]
		if not gz then gz = {}; gy[b.z] = gz end
		gz[b.x] = pi
	end

	local layers = {}
	for y = 0, h - 1 do
		local rows = {}
		for z = 0, d - 1 do
			local gz = grid[y] and grid[y][z]
			local row, x = {}, 0
			while x < w do
				local v = gz and gz[x] or 0
				local n = 1
				while x + n < w and (gz and gz[x + n] or 0) == v do n += 1 end
				row[#row + 1] = (v == 0 and "_" or tostring(v)) .. "x" .. n
				x += n
			end
			rows[#rows + 1] = table.concat(row, ",")
		end
		layers[#layers + 1] = table.concat(rows, ";")
	end

	return table.concat({ "VC1", w, h, d, table.concat(palette, ","), table.concat(colors, ","), table.concat(layers, "/") }, ":")
end

local function decodeClone(str)
	str = tostring(str or ""):gsub("%s+", "")
	local parts = {}
	for piece in str:gmatch("[^:]+") do parts[#parts + 1] = piece end
	if parts[1] ~= "VC1" or #parts < 7 then return nil, "that isn't a clone string (it should start with VC1:)" end

	local w, h, d = tonumber(parts[2]), tonumber(parts[3]), tonumber(parts[4])
	if not (w and h and d) or w < 1 or h < 1 or d < 1 or w > CFG.MaxCopyDim or h > CFG.MaxCopyDim or d > CFG.MaxCopyDim then
		return nil, "the size in the string isn't valid"
	end

	local palette, hexes = {}, {}
	for key in parts[5]:gmatch("[^,]+") do palette[#palette + 1] = key end
	for hex in parts[6]:gmatch("[^,]+") do hexes[#hexes + 1] = hex end

	local blocks, colors = {}, {}
	local y = 0
	for layer in (parts[7] .. "/"):gmatch("([^/]*)/") do
		local z = 0
		for row in (layer .. ";"):gmatch("([^;]*);") do
			if row ~= "" then
				local x = 0
				for token in row:gmatch("[^,]+") do
					local v, n = token:match("^(.-)x(%d+)$")
					n = tonumber(n)
					if not v or not n then return nil, "the block data is damaged" end
					if v ~= "_" then
						local pi = tonumber(v)
						local key = pi and palette[pi]
						if not key then return nil, "the block data is damaged" end
						local id, rot = key:match("^(.-)@(.+)$")
						if not id then id = key end
						rot = rot and tonumber(rot) or nil
						if not colors[id] and hexes[pi] and #hexes[pi] == 6 then
							colors[id] = Color3.fromRGB(
								tonumber(hexes[pi]:sub(1, 2), 16) or 160,
								tonumber(hexes[pi]:sub(3, 4), 16) or 160,
								tonumber(hexes[pi]:sub(5, 6), 16) or 175)
						end
						if not isIgnored(id) then
							for i = 0, n - 1 do
								blocks[#blocks + 1] = { x = x + i, y = y, z = z, id = id, rot = rot }
								if #blocks > CFG.MaxImportBlocks then return nil, "too many blocks in that string" end
							end
						end
					end
					x += n
				end
				z += 1
			end
		end
		y += 1
	end

	if #blocks == 0 then return nil, "the string has no blocks" end
	return blocks, colors
end

-- ===== selection (tap blocks on ANY island, or use your own position) =====
local SelA, SelB -- { x =, y =, z = }
local SelSrc     -- the island the selection is on: { folder, occ, grid, own }
local picking = false
local tapConn, mouseDownConn, mouseUpConn
local mouseStart, lastTapAt = nil, 0

local selFolder = Instance.new("Folder")
selFolder.Name = "VantaClonerSel"
selFolder.Parent = workspace

local selBox = Instance.new("Part")
selBox.Anchored, selBox.CanCollide, selBox.CanQuery, selBox.CanTouch, selBox.CastShadow = true, false, false, false, false
selBox.Material = Enum.Material.Neon
selBox.Color = Color3.fromRGB(70, 200, 255)
selBox.Transparency = 1
selBox.Parent = selFolder
local selOutline = Instance.new("SelectionBox")
selOutline.Adornee = selBox
selOutline.Color3 = Color3.fromRGB(120, 230, 255)
selOutline.LineThickness = 0.06
selOutline.SurfaceTransparency = 1
selOutline.Visible = false
selOutline.Parent = selBox

-- a marker on each corner cell so you can see exactly where it is
local function makeMarker(color)
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Parent = selFolder
	local box = Instance.new("SelectionBox")
	box.Adornee = part
	box.Color3 = color
	box.LineThickness = 0.12
	box.SurfaceColor3 = color
	box.SurfaceTransparency = 0.55
	box.Visible = false
	box.Parent = part
	return { part = part, box = box }
end
local markerA = makeMarker(Color3.fromRGB(80, 255, 120))
local markerB = makeMarker(Color3.fromRGB(255, 90, 90))

local function srcGrid()
	if not SelSrc then return Grid end
	return SelSrc.own and Grid or SelSrc.grid
end

local function placeMarker(marker, cell)
	local g = srcGrid()
	if cell and g then
		marker.part.CFrame = CFrame.new(cellToWorld(cell.x, cell.y, cell.z, g))
		marker.part.Size = g.step
		marker.box.Visible = true
	else
		marker.box.Visible = false
	end
end

-- the selection line lives in the side bar
local pickLabel = Sidebar.proxy(Sidebar.selection)

local function region()
	if not SelA then return end
	local B = SelB or SelA
	return math.min(SelA.x, B.x), math.min(SelA.y, B.y), math.min(SelA.z, B.z),
		math.max(SelA.x, B.x), math.max(SelA.y, B.y), math.max(SelA.z, B.z)
end

local function showSelection()
	local x0, y0, z0, x1, y1, z1 = region()
	local g = srcGrid()
	if not x0 or not g then
		selOutline.Visible = false
		return
	end
	local pa, pb = cellToWorld(x0, y0, z0, g), cellToWorld(x1, y1, z1, g)
	selBox.CFrame = CFrame.new((pa + pb) / 2)
	selBox.Size = Vector3.new(math.abs(pa.X - pb.X), math.abs(pa.Y - pb.Y), math.abs(pa.Z - pb.Z)) + g.step
	selBox.Transparency = 0.82
	selOutline.Visible = true
end

local function updatePickLabel()
	if not (picking or SelA) then
		pickLabel.Visible = false
		return
	end
	local where = ""
	if SelSrc and not SelSrc.own then
		where = " on " .. ((SelSrc.folder.Parent and SelSrc.folder.Parent.Name) or "another island")
	end
	local x0, y0, z0, x1, y1, z1 = region()
	if not x0 then
		pickLabel.Text = "Tap block A on any island (or Corner A = my position)"
	elseif not SelB then
		pickLabel.Text = "A is set" .. where .. ". Now tap block B (or Corner B = my position)"
	else
		pickLabel.Text = ("%d x %d x %d selected%s. Press Copy Selection"):format(x1 - x0 + 1, y1 - y0 + 1, z1 - z0 + 1, where)
	end
	pickLabel.Visible = true
end

local function refreshSelection()
	placeMarker(markerA, SelA)
	placeMarker(markerB, SelB)
	showSelection()
	updatePickLabel()
end

local function clearSelection()
	SelA, SelB, SelSrc = nil, nil, nil
	selOutline.Visible = false
	selBox.Transparency = 1
	refreshSelection()
end

-- the blocks of every island, and a snapshot of one island
local function allBlockFolders()
	local list = {}
	for _, island in ipairs(workspace:GetChildren()) do
		if island.Name:match("^Island_") then
			local b = island:FindFirstChild("Blocks")
			if b then list[#list + 1] = b end
		end
	end
	return list
end

local function scanSource(folder)
	local occ = {}
	for _, b in ipairs(folder:GetChildren()) do
		local k = b:GetAttribute("CellKey")
		if type(k) == "string" then occ[k] = b end
	end
	return occ
end

local function ownSource()
	return { folder = blocksFolder, occ = occupied, own = true }
end

local function sourceFor(folder)
	if folder == blocksFolder then return ownSource() end
	local occ = scanSource(folder)
	local root = getRoot()
	return { folder = folder, occ = occ, grid = buildGrid(folder, occ, root and root.Position), own = false }
end

-- returns the block you tapped and the island (Blocks folder) it belongs to
local function blockAt(screenPos)
	local cam = workspace.CurrentCamera
	local folders = allBlockFolders()
	if not cam or #folders == 0 then return end
	local isFolder = {}
	for _, f in ipairs(folders) do isFolder[f] = true end

	local ray = cam:ViewportPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = folders
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 800, params)
	local inst = hit and hit.Instance
	while inst and not isFolder[inst.Parent] do inst = inst.Parent end
	if inst and isFolder[inst.Parent] and type(inst:GetAttribute("CellKey")) == "string" then
		return inst, inst.Parent
	end
end

local function onWorldTap(pos)
	if not picking then return end
	if os.clock() - lastTapAt < 0.25 then return end -- ignore double reports of one tap
	local b, folder = blockAt(pos)
	if not b then return end
	lastTapAt = os.clock()

	local sx, sy, sz = b:GetAttribute("CellKey"):match(KEY)
	local cell = { x = tonumber(sx), y = tonumber(sy), z = tonumber(sz) }

	if SelA and not SelB and SelSrc and SelSrc.folder == folder then
		SelB = cell              -- second tap, same island = corner B
	else
		local src = sourceFor(folder)
		if not src.own and not src.grid then
			notify("Cloner", "Couldn't read that island's grid. Get closer so its blocks load.")
			return
		end
		SelSrc, SelA, SelB = src, cell, nil -- first tap (or a new start) = corner A
	end
	refreshSelection()

	local x0, y0, z0, x1, y1, z1 = region()
	print(("[Cloner] selection %d x %d x %d on %s"):format(x1 - x0 + 1, y1 - y0 + 1, z1 - z0 + 1, folder.Parent and folder.Parent.Name or "?"))
end

local function startPicking()
	if not calibrate() then notify("Cloner", "Couldn't find your island's blocks."); return false end

	-- touch: only real taps on the world. A tap on any menu or button, or a camera drag, never fires this.
	tapConn = UIS.TouchTapInWorld:Connect(function(position, processedByUI)
		if processedByUI then return end
		onWorldTap(position)
	end)

	-- mouse: a click that barely moved and wasn't on a menu
	mouseDownConn = UIS.InputBegan:Connect(function(input, processed)
		if processed or input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		mouseStart = Vector2.new(input.Position.X, input.Position.Y)
	end)
	mouseUpConn = UIS.InputEnded:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 or not mouseStart then return end
		local p = Vector2.new(input.Position.X, input.Position.Y)
		local moved = (p - mouseStart).Magnitude
		mouseStart = nil
		if moved < 8 then onWorldTap(p) end
	end)

	refreshSelection()
	return true
end

local function stopPicking()
	if tapConn then tapConn:Disconnect(); tapConn = nil end
	if mouseDownConn then mouseDownConn:Disconnect(); mouseDownConn = nil end
	if mouseUpConn then mouseUpConn:Disconnect(); mouseUpConn = nil end
	mouseStart = nil
	updatePickLabel()
end

local function copySelection()
	local x0, y0, z0, x1, y1, z1 = region()
	if not x0 then notify("Cloner", "Pick two corners first."); return end
	ensureBlocks()

	local occ = occupied
	if SelSrc and not SelSrc.own then
		if not SelSrc.folder.Parent then notify("Cloner", "That island isn't loaded any more. Get closer and select again."); return end
		occ = scanSource(SelSrc.folder) -- fresh snapshot of that island
		SelSrc.occ = occ
		print("[Cloner] copying from " .. (SelSrc.folder.Parent and SelSrc.folder.Parent.Name or "another island"))
	end

	local blocks, colors, seenId = {}, {}, {}
	local ignoredCount = 0
	for key, inst in pairs(occ) do
		local x, y, z = key:match(KEY)
		x, y, z = tonumber(x), tonumber(y), tonumber(z)
		if x >= x0 and x <= x1 and y >= y0 and y <= y1 and z >= z0 and z <= z1 then
			local id = inst:GetAttribute("BlockId")
			if type(id) == "string" and isIgnored(id) then
				ignoredCount += 1
			elseif type(id) == "string" then
				blocks[#blocks + 1] = { x = x, y = y, z = z, id = id, rot = rotationOf(inst) }
				if not colors[id] then colors[id] = colorOf(inst) end
				if not seenId[id] then
					seenId[id] = true
					print(("[Cloner] %s attributes: %s"):format(id, attrDump(inst)))
				end
			end
		end
	end
	if ignoredCount > 0 then print(("[Cloner] skipped %d ignored blocks (water)"):format(ignoredCount)) end
	if #blocks == 0 then notify("Cloner", "No blocks in that box."); return end

	finishClone(blocks, colors)
	saveClone()
	local kinds = 0
	for _ in pairs(Clone.counts) do kinds += 1 end
	notify("Copied", ("%d blocks, %d x %d x %d, %d kinds"):format(#blocks, Clone.w, Clone.h, Clone.d, kinds))
	print(("[Cloner] copied %d blocks (%d x %d x %d)"):format(#blocks, Clone.w, Clone.h, Clone.d))
	onCloneChanged()
end

local function exportString()
	if not Clone then notify("Cloner", "Copy a selection first."); return end
	local str = encodeClone()
	if not str then return end
	if writefile then pcall(function() writefile(CFG.StringFile, str) end) end
	if setclipboard then
		setclipboard(str)
		notify("Exported", ("%d characters copied to your clipboard (also saved to %s)"):format(#str, CFG.StringFile))
	else
		notify("Exported", ("No clipboard here: saved to %s (%d characters)"):format(CFG.StringFile, #str))
	end
	print(("[Cloner] clone string: %d characters, %d blocks"):format(#str, #Clone.blocks))
end

local function importString(text)
	local blocks, colorsOrErr = decodeClone(text)
	if not blocks then
		notify("Import failed", tostring(colorsOrErr))
		return false
	end
	finishClone(blocks, colorsOrErr)
	saveClone()
	notify("Imported", ("%d blocks, %d x %d x %d"):format(#Clone.blocks, Clone.w, Clone.h, Clone.d))
	refreshHolo()
	onCloneChanged()
	return true
end

-- ===== where the clone goes: the ground you're standing on =====
local function cloneDims()
	if RotStep % 2 == 1 then return Clone.d, Clone.h, Clone.w end
	return Clone.w, Clone.h, Clone.d
end

-- a block's x,z after turning the clone RotStep quarter-turns
local function rotatedXZ(x, z)
	local w, d = Clone.w, Clone.d
	if Mirrored then x = (w - 1) - x end
	for _ = 1, RotStep do
		x, z = z, (w - 1) - x
		w, d = d, w
	end
	return x, z
end

-- the block under you (cell), or the cell under your feet if the ray misses
local function groundCell()
	local root = getRoot()
	if not (root and Grid and blocksFolder) then return end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { blocksFolder }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -40, 0), params)
	local inst = hit and hit.Instance
	while inst and inst.Parent ~= blocksFolder do inst = inst.Parent end
	if inst and inst.Parent == blocksFolder and cellOf(inst) then
		return cellOf(inst)
	end

	local fx, fy, fz = worldToCell(root.Position - Vector3.new(0, 3, 0))
	return fx, fy - 1, fz
end

local lockedOrigin = nil -- { x, y, z } while building: the hologram stays where the build is

local function originCell()
	if lockedOrigin then return lockedOrigin[1], lockedOrigin[2], lockedOrigin[3] end
	local gx, gy, gz = groundCell()
	if not gx then return end
	local w, _, d = cloneDims()
	return gx - math.floor(w / 2) + Nudge.x, gy + 1 + Nudge.y, gz - math.floor(d / 2) + Nudge.z
end

-- the cell your body is in, even in mid-air (from your feet, a little above them)
local function playerCell()
	if not Grid and not calibrate() then return end
	ensureBlocks()
	local root = getRoot()
	if not root then return end
	local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	local feetDrop = (hum and hum.HipHeight or 2) + root.Size.Y / 2
	local feet = Vector3.new(root.Position.X, root.Position.Y - feetDrop + 0.5, root.Position.Z)
	return worldToCell(feet)
end

-- what to place for an item that has substitutes (no dirt item): the first substitute you have enough of
local function resolveId(id, n)
	local subs = substitutesFor(id)
	if #subs == 0 then return id end
	for _, cand in ipairs(subs) do
		if not inventory or (inventory[cand] or 0) >= n then return cand end
	end
	return subs[1]
end

-- is this world block what the clone wants here? (a substitute counts)
local function sameBlock(existingId, wantedId)
	if existingId == wantedId then return true end
	for _, cand in ipairs(substitutesFor(wantedId)) do
		if existingId == cand then return true end
	end
	return false
end

-- everything about putting the clone at (ox, oy, oz): what is built, blocked, needed
local function planFor(ox, oy, oz, skipFloating)
	local plan = { items = {}, cells = {}, todo = 0, conflicts = 0, already = 0, need = {}, replaced = {} }
	local slice, n = newSlicer(), 0

	local raw = {}
	for _, b in ipairs(Clone.blocks) do
		local rx, rz = rotatedXZ(b.x, b.z)
		n += 1
		if n % 400 == 0 then slice() end
		local key = fmt(ox + rx, oy + b.y, oz + rz)
		local occ = occupied[key]
		plan.items[#plan.items + 1] = { b = b, rx = rx, rz = rz, key = key, occ = occ }
		if not occ then raw[b.id] = (raw[b.id] or 0) + 1 end
	end

	local chosen = {}
	for id, n in pairs(raw) do chosen[id] = resolveId(id, n) end

	for _, it in ipairs(plan.items) do
		n += 1
		if n % 400 == 0 then slice() end
		local b = it.b
		if it.occ then
			if sameBlock(it.occ:GetAttribute("BlockId"), b.id) then
				it.state = "done"
				plan.already += 1
			else
				it.state = "conflict"
				plan.conflicts += 1
			end
		else
			local pid = chosen[b.id] or b.id
			it.state = "todo"
			it.placeId = pid
			plan.todo += 1
			plan.need[pid] = (plan.need[pid] or 0) + 1
			if pid ~= b.id then
				plan.replaced[pid] = plan.replaced[pid] or {}
				plan.replaced[pid][b.id] = (plan.replaced[pid][b.id] or 0) + 1
			end
			local rot = b.rot ~= nil and rawFrom(b.rot, finalQuarter(b.rot)) or nil
			plan.cells[it.key] = { ox + it.rx, oy + b.y, oz + it.rz, pid, rot }
		end
	end

	-- floating parts: new cells that don't connect, through other new cells, to anything that already exists
	-- (skipped while building: nobody needs the count then, and it is the expensive part)
	if skipFloating then
		plan.floating = nil
		return plan
	end
	local cellNum = {}
	for _, c in pairs(plan.cells) do cellNum[nkey(c[1], c[2], c[3])] = true end
	local reach, queue = {}, {}
	for k in pairs(cellNum) do
		for i = 1, 6 do
			if occNum[k + NK_D[i]] then
				reach[k] = true
				queue[#queue + 1] = k
				break
			end
		end
	end
	local qi = 1
	while qi <= #queue do
		local k = queue[qi]
		qi += 1
		if qi % 600 == 0 then slice() end
		for i = 1, 6 do
			local nk = k + NK_D[i]
			if cellNum[nk] and not reach[nk] then
				reach[nk] = true
				queue[#queue + 1] = nk
			end
		end
	end
	plan.floating = plan.todo - #queue

	return plan
end

-- the lines of the "Materials needed" dropdown
local function materialLines(plan)
	local ids = {}
	for id in pairs(plan.need) do ids[#ids + 1] = id end
	table.sort(ids)

	local lines = { ("TOTAL · %d blocks to build"):format(plan.todo) }
	for _, id in ipairs(ids) do
		local need = plan.need[id]
		local isMachine = BlockTable ~= nil and BlockTable[id] == nil
		local line = ("%s%s · need %d"):format(id, isMachine and " (machine)" or "", need)
		if inventory and not (isMachine and inventory[id] == nil) then
			local have = inventory[id] or 0
			if have >= need then
				line ..= (" · have %d"):format(have)
			else
				line ..= (" · have %d (short %d)"):format(have, need - have)
			end
		end
		local rep = plan.replaced[id]
		if rep then
			local parts = {}
			for orig, n in pairs(rep) do parts[#parts + 1] = ("%s %d"):format(orig, n) end
			table.sort(parts)
			line ..= " · replaces " .. table.concat(parts, ", ")
		end
		lines[#lines + 1] = line
	end
	if plan.conflicts > 0 then lines[#lines + 1] = ("%d spots blocked by other blocks"):format(plan.conflicts) end
	if plan.already > 0 then lines[#lines + 1] = ("%d already built"):format(plan.already) end
	return lines
end

local MatDropdown
local lastMatSig, lastMatAt = "", 0
local function refreshMaterials(lines, force)
	local sig = table.concat(lines, "\n")
	if not force and (sig == lastMatSig or os.clock() - lastMatAt < 1) then return end
	lastMatSig, lastMatAt = sig, os.clock()
	if not MatDropdown then return end
	local ok = pcall(function() MatDropdown:Refresh(lines) end)
	if not ok then pcall(function() MatDropdown:Refresh(lines, true) end) end
end

onCloneChanged = function()
	if not Clone then return end
	local ox, oy, oz = originCell()
	if ox then refreshMaterials(materialLines(planFor(ox, oy, oz)), true) end
end

local function setCornerHere(which)
	local x, y, z = playerCell()
	if not x then notify("Cloner", "Couldn't read your position. Stand on your island."); return end
	local cell = { x = x, y = y, z = z }
	if not (SelSrc and SelSrc.own) then
		SelSrc, SelA, SelB = ownSource(), nil, nil -- position corners are always on the island you're standing on
	end
	if which == "A" then SelA = cell else SelB = cell end
	if which == "B" and not SelA then SelA = cell end
	refreshSelection()
	print(("[Cloner] corner %s = your position %d,%d,%d"):format(which, x, y, z))
end

-- ===== hologram =====
local holoFolder = Instance.new("Folder")
holoFolder.Name = "VantaClonerHolo"
holoFolder.Parent = workspace

local holoParts, holoOn, lastKey = {}, false, nil

local holoOutlinePart = Instance.new("Part")
holoOutlinePart.Anchored, holoOutlinePart.CanCollide, holoOutlinePart.CanQuery, holoOutlinePart.CanTouch = true, false, false, false
holoOutlinePart.Transparency = 1
holoOutlinePart.Parent = holoFolder
local holoOutline = Instance.new("SelectionBox")
holoOutline.Adornee = holoOutlinePart
holoOutline.Color3 = Color3.fromRGB(120, 255, 170)
holoOutline.LineThickness = 0.05
holoOutline.SurfaceTransparency = 1
holoOutline.Visible = false
holoOutline.Parent = holoOutlinePart

-- the status line lives in the side bar
local overlayLabel = Sidebar.proxy(Sidebar.status)

local function hideHolo()
	for _, p in ipairs(holoParts) do p.Transparency = 1 end
	holoOutline.Visible = false
	overlayLabel.Visible = false
end

-- merge cells of the same kind into boxes (so a big build is a few hundred parts, not thousands)
local function mesh(types, w, h, d)
	local visited, boxes = {}, {}
	local function idx(x, y, z) return x + w * (y + h * z) + 1 end
	local function free(x, y, z, t)
		local i = idx(x, y, z)
		return types[i] == t and not visited[i]
	end

	local slice = newSlicer()
	for z = 0, d - 1 do
		slice()
		for y = 0, h - 1 do
			for x = 0, w - 1 do
				local t = types[idx(x, y, z)]
				if t and not visited[idx(x, y, z)] then
					local sx = 1
					while x + sx < w and free(x + sx, y, z, t) do sx += 1 end

					local sz, ok = 1, true
					while ok and z + sz < d do
						for xx = x, x + sx - 1 do
							if not free(xx, y, z + sz, t) then ok = false break end
						end
						if ok then sz += 1 end
					end

					local sy = 1
					ok = true
					while ok and y + sy < h do
						for zz = z, z + sz - 1 do
							for xx = x, x + sx - 1 do
								if not free(xx, y + sy, zz, t) then ok = false break end
							end
							if not ok then break end
						end
						if ok then sy += 1 end
					end

					for yy = y, y + sy - 1 do
						for zz = z, z + sz - 1 do
							for xx = x, x + sx - 1 do visited[idx(xx, yy, zz)] = true end
						end
					end
					boxes[#boxes + 1] = { x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, t = t }
				end
			end
		end
	end
	return boxes
end

local function updateHoloNow(force)
	if not (holoOn and Clone) then hideHolo(); return end
	if not Grid and not calibrate() then return end
	ensureBlocks()

	local ox, oy, oz = originCell()
	if not ox then return end

	local key = fmt(ox, oy, oz) .. ":" .. RotStep
	if key == lastKey and not force then return end
	lastKey = key

	local plan = planFor(ox, oy, oz, buildingFlag())
	local w, h, d = cloneDims()
	local types, specials = {}, {}
	for _, it in ipairs(plan.items) do
		if it.state == "todo" or it.state == "conflict" then
			local b = it.b
			local t = it.state == "conflict" and "!" or b.id
			local shape = shapeOf(b.id) -- from BuildConfig
			if shape == "slab" or shape == "stairs" or shape == "fence" then
				specials[#specials + 1] = {
					x = it.rx, y = b.y, z = it.rz, id = b.id, shape = shape,
					red = (t == "!"), facing = finalQuarter(b.rot),
				}
			else
				types[it.rx + w * (b.y + h * it.rz) + 1] = t
			end
		end
	end

	local RED, GRAY = Color3.fromRGB(255, 70, 70), Color3.fromRGB(160, 160, 175)
	local draw = {} -- every hologram part: { cell x, y, z (centre), size x, y, z in cells, colour }
	local function addPart(cx, cy, cz, sx, sy, sz, color)
		draw[#draw + 1] = { cx, cy, cz, sx, sy, sz, color }
	end

	for _, sp in ipairs(specials) do
		local color = sp.red and RED or (Clone.colors[sp.id] or GRAY)
		local cx, cy, cz = ox + sp.x, oy + sp.y, oz + sp.z
		if sp.shape == "slab" then
			addPart(cx, cy - 0.25, cz, 1, 0.5, 1, color)
		elseif sp.shape == "fence" then
			addPart(cx, cy, cz, 0.3, 1, 0.3, color) -- a thin post
		else
			addPart(cx, cy - 0.25, cz, 1, 0.5, 1, color)
			local dir = FACING[sp.facing + 1]
			if dir[1] ~= 0 then
				addPart(cx + dir[1] * 0.25, cy + 0.25, cz, 0.5, 0.5, 1, color)
			else
				addPart(cx, cy + 0.25, cz + dir[2] * 0.25, 1, 0.5, 0.5, color)
			end
		end
	end

	local boxes = mesh(types, w, h, d)
	table.sort(boxes, function(a, b) return a.sx * a.sy * a.sz > b.sx * b.sy * b.sz end)
	for _, box in ipairs(boxes) do
		addPart(ox + box.x + (box.sx - 1) / 2, oy + box.y + (box.sy - 1) / 2, oz + box.z + (box.sz - 1) / 2,
			box.sx, box.sy, box.sz, box.t == "!" and RED or (Clone.colors[box.t] or GRAY))
	end

	local step = Grid.step
	for i = 1, math.max(#draw, #holoParts) do
		local dsc = draw[i]
		local part = holoParts[i]
		if dsc and i <= CFG.MaxBoxes then
			if not part then
				part = Instance.new("Part")
				part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
				part.Material = Enum.Material.SmoothPlastic
				part.Parent = holoFolder
				holoParts[i] = part
			end
			part.CFrame = CFrame.new(cellToWorld(dsc[1], dsc[2], dsc[3]))
			part.Size = Vector3.new(step.X * dsc[4], step.Y * dsc[5], step.Z * dsc[6]) * 0.985
			part.Color = dsc[7]
			part.Transparency = CFG.HoloTransparency
		elseif part then
			part.Transparency = 1
		end
	end

	local pa = cellToWorld(ox, oy, oz)
	local pb = cellToWorld(ox + w - 1, oy + h - 1, oz + d - 1)
	holoOutlinePart.CFrame = CFrame.new((pa + pb) / 2)
	holoOutlinePart.Size = Vector3.new(math.abs(pa.X - pb.X), math.abs(pa.Y - pb.Y), math.abs(pa.Z - pb.Z)) + step
	holoOutline.Visible = true

	-- the status line: size, what's left, what's in the way, what you're short of
	local short = {}
	if inventory then
		for id, n in pairs(plan.need) do
			local have = inventory[id] or 0
			if have < n then short[#short + 1] = ("%s -%d"):format(id, n - have) end
		end
		table.sort(short)
	end
	local text = ("Clone %dx%dx%d · %d to build"):format(w, h, d, plan.todo)
	if plan.conflicts > 0 then text ..= (" · %d blocked"):format(plan.conflicts) end
	if plan.floating and plan.floating > 0 then
		text ..= (" · %d floating%s"):format(plan.floating, CFG.Scaffold and " (will bridge)" or "")
	end
	if #short > 0 then
		text ..= " · short: " .. table.concat(short, ", ", 1, math.min(#short, 2)) .. (#short > 2 and " ..." or "")
	elseif plan.todo > 0 then
		text ..= " · materials ok"
	end
	if not buildingFlag() then
		overlayLabel.Text = text
		overlayLabel.Visible = true
		sidebarMaterials(plan.need)
	end

	refreshMaterials(materialLines(plan), false)
end

-- one hologram update at a time (an update can pause in the middle, so a second one must wait its turn)
local holoBusy, holoAgain = false, false
local function updateHolo(force)
	if holoBusy then
		holoAgain = holoAgain or force
		return
	end
	holoBusy = true
	local ok, err = pcall(updateHoloNow, force)
	holoBusy = false
	if not ok then warn("[Cloner] hologram: " .. tostring(err)) end
	if holoAgain then
		holoAgain = false
		task.defer(function() updateHolo(true) end)
	end
end

refreshHolo = function()
	lastKey = nil
	pcall(updateHolo, true)
end

task.spawn(function()
	local tick = 0
	while true do
		tick += 1
		if holoOn then
			local forceNow
			if buildingFlag() then forceNow = tick % 25 == 0 else forceNow = tick % 10 == 0 end -- every 5 s while building
			updateHolo(forceNow)
		end
		task.wait(0.2)
	end
end)

-- ===== building =====
local building, RunId = false, 0

local function tpAbove(pos)
	local r = getRoot()
	if not r then return false end
	r.CFrame = CFrame.new(pos + Vector3.new(0, CFG.StandHeight, 0))
	r.AssemblyLinearVelocity = Vector3.zero
	return true
end

-- equip the tool that breaks blocks
local function equipBreakTool()
	if not CFG.AutoEquip then return end
	local remote = RS:WaitForChild("Remotes"):FindFirstChild("RequestEquipSlot")
	if not remote then
		warn("[Cloner] no RequestEquipSlot remote found, so hold your axe yourself")
		return
	end
	remote:FireServer(CFG.BreakTool)
	task.wait(0.3)
end

-- Breaks a list of blocks: top layer first, nearest first, in bursts. Blocks until done or until isActive() is false.
-- Returns how many are gone and how many wouldn't break.
local function destroyBlocks(list, isActive, onProgress)
	local Swing = RS:WaitForChild("Remotes"):FindFirstChild("RequestSwing")
	if not Swing then return 0, #list end

	local remaining, stuck, skipped = list, {}, 0
	local total = #list
	local needEquip = true -- equip before the first swing, and again after a respawn

	while isActive() do
		local alive = {}
		for _, b in ipairs(remaining) do
			if b.Parent and (stuck[b] or 0) < 3 then alive[#alive + 1] = b end
		end
		remaining = alive
		if #remaining == 0 then break end
		if onProgress then onProgress(total - #remaining - skipped, total) end

		local root = getRoot()
		if not root then
			needEquip = true
			task.wait(0.5)
		else
			if needEquip then
				needEquip = false
				equipBreakTool()
			end
			local anchor, best
			for _, b in ipairs(remaining) do
				local p = posOf(b)
				if p then
					local score = -p.Y * 1000 + (p - root.Position).Magnitude
					if not best or score < best then anchor, best = b, score end
				end
			end
			if not anchor then break end
			local ap = posOf(anchor)

			local radius = ((Grid and Grid.step.X) or 4) * CFG.BurstRadius
			local batch = {}
			for _, b in ipairs(remaining) do
				local p = posOf(b)
				if p and (p - ap).Magnitude <= radius then batch[#batch + 1] = { b = b, d = (p - ap).Magnitude } end
			end
			table.sort(batch, function(a, b) return a.d < b.d end)
			for i = #batch, math.max(1, math.floor(CFG.Burst)) + 1, -1 do batch[i] = nil end

			tpAbove(ap)
			for _ = 1, CFG.DestroyRounds do
				if not isActive() then break end
				local any = false
				for _, it in ipairs(batch) do
					if it.b.Parent then
						any = true
						Swing:FireServer(it.b)
						task.wait(CFG.BurstGap)
					end
				end
				if not any then break end
				task.wait(0.15)
			end
			for _, it in ipairs(batch) do
				if it.b.Parent then
					stuck[it.b] = (stuck[it.b] or 0) + 1
					if stuck[it.b] >= 3 then skipped += 1 end
				end
			end
		end
	end

	local gone = 0
	for _, b in ipairs(list) do
		if not b.Parent then gone += 1 end
	end
	return gone, skipped
end

local function buildClone()
	if building then notify("Cloner", "Already building."); return end
	if not Clone then notify("Cloner", "Copy a selection first."); return end
	if not (Grid or calibrate()) then notify("Cloner", "Couldn't read your island's grid."); return end
	ensureBlocks()

	local ox, oy, oz = originCell()
	if not ox then notify("Cloner", "Stand on the ground where it should go."); return end

	local plan = planFor(ox, oy, oz)
	local pending, total, need = plan.cells, plan.todo, plan.need
	if total == 0 then notify("Cloner", "Nothing to build here (already built or blocked)."); return end

	refreshMaterials(materialLines(plan), true)

	-- ids that aren't in BuildConfig.Blocks are machines / items (drills, chests, benches, ...): they are built too
	local machineIds = {}
	if BlockTable then
		for id in pairs(need) do
			if BlockTable[id] == nil then machineIds[#machineIds + 1] = id end
		end
		table.sort(machineIds)
		if #machineIds > 0 then
			print("[Cloner] placing as machines (not in BuildConfig.Blocks): " .. table.concat(machineIds, ", "))
		end
	end

	-- block limit
	local existing = #blocksFolder:GetChildren()
	local room = CFG.BlockLimit - existing
	if total > room then
		notify("Block limit", ("Needs %d blocks, room for %d."):format(total, room))
		return
	end

	-- materials (after substitutions)
	if inventory then
		local short = {}
		for id, n in pairs(need) do
			local listed = inventory[id]
			if listed == nil and BlockTable and BlockTable[id] == nil then
				warn(("[Cloner] can't check how many %s you have (the counts don't list it), so I'm not checking it"):format(id))
			else
				local have = listed or 0
				if have < n then short[#short + 1] = ("%s %d/%d"):format(id, have, n) end
			end
		end
		if #short > 0 then
			table.sort(short)
			notify("Not enough blocks", table.concat(short, ", ", 1, math.min(#short, 4)) .. (#short > 4 and (" +" .. (#short - 4) .. " more") or ""))
			print("[Cloner] short on: " .. table.concat(short, ", "))
			return
		end
	else
		warn("[Cloner] your inventory counts haven't arrived yet, so I can't check materials")
	end

	-- start from what touches your island already
	local frontier = {}
	for key, c in pairs(pending) do
		local k = nkey(c[1], c[2], c[3])
		for i = 1, 6 do
			if occNum[k + NK_D[i]] then frontier[key] = c break end
		end
	end
	if next(frontier) == nil and not CFG.Scaffold then
		notify("Cloner", "Nothing there touches your island. Stand on the ground so the bottom layer sits on blocks (or turn on Auto-scaffold).")
		return
	end

	building = true
	RunId += 1
	local run = RunId
	lockedOrigin = { ox, oy, oz }   -- the hologram stays here until the build is done
	lastKey = nil
	notify("Building", ("%d blocks (%d already there, %d in the way)"):format(total, plan.already, plan.conflicts))
	Sidebar.setProgress(0, ("0 / %d"):format(total))
	sidebarMaterials(need)

	task.spawn(function()
		local Remote = RS:WaitForChild("Remotes"):WaitForChild("RequestPlace")
		local cx, cy, cz, curKey = nil, nil, nil, nil
		local delay = CFG.PlaceDelay
		local placed, misses, failed = 0, 0, 0
		local left = total
		local startedAt, lastShown = os.clock(), 0
		local preferred = {} -- block id -> the remote that worked for it
		local placedKeys = {} -- every block this build placed (Undo uses this)
		local aborted = false
		local needLeft = {}
		for id, n in pairs(need) do needLeft[id] = n end

		local function supporters(c)
			local list = {}
			for _, d in ipairs(DIRS) do
				local sk = fmt(c[1] + d[1], c[2] + d[2], c[3] + d[3])
				local sb = occupied[sk]
				if sb and sb.Parent then
					local e = { key = sk, normal = Vector3.new(-d[1], -d[2], -d[3]) }
					if sk == curKey then table.insert(list, 1, e) else list[#list + 1] = e end
				end
			end
			return list
		end

		local function nextCell()
			if cx then
				for _, d in ipairs(DIRS) do
					local nk = fmt(cx + d[1], cy + d[2], cz + d[3])
					if frontier[nk] then return nk, frontier[nk] end
				end
			end
			local bk, bd
			for key, c in pairs(frontier) do
				local dist = cx and ((c[1] - cx) ^ 2 + 2 * (c[2] - cy) ^ 2 + (c[3] - cz) ^ 2) or 0
				if not bd or dist < bd then bk, bd = key, dist end
			end
			if bk then return bk, frontier[bk] end
		end

		local function showProgress()
			if os.clock() - lastShown < 0.25 then return end
			lastShown = os.clock()
			local done = placed + failed
			local eta = ""
			if done > 5 then
				local secs = math.floor((os.clock() - startedAt) / done * (total - done))
				eta = (" · %d:%02d left"):format(math.floor(secs / 60), secs % 60)
			end
			overlayLabel.Text = "Building the clone"
			overlayLabel.Visible = true
			local sub = ("%.1f blocks/s · %d placed%s"):format(done / math.max(os.clock() - startedAt, 0.1), placed, failed > 0 and (" · " .. failed .. " failed") or "")
			Sidebar.setProgress(done / math.max(total, 1), ("%d / %d%s"):format(done, total, eta), sub)
			sidebarMaterials(needLeft)
		end

		local inBatch = {}
		local curBurst = math.max(1, math.floor(CFG.Burst))

		-- one block with the full retry logic: its own rotation first, other supporter faces, other place remotes for machines
		local function placeOne(key, c)
			local ok = false
			local sups = supporters(c)
			for attempt = 1, CFG.MaxRetries do
				if not building or run ~= RunId then break end
				local sup = sups[((attempt - 1) % math.max(#sups, 1)) + 1]
				if not sup then break end
				local sb = occupied[sup.key]
				if sb and sb.Parent then
					local sp = posOf(sb)
					if sp then tpAbove(sp) end
				end
				local rotArg = (attempt == 1 and c[5]) or 0
				local placeRemote = preferred[c[4]] or Remote
				placeRemote:FireServer({ x = c[1], y = c[2], z = c[3] }, c[4], rotArg, (attempt == 2) and FIXED_NORMAL or sup.normal, false, nil, false)
				local deadline = os.clock() + CFG.CheckTimeout
				while not occupied[key] and os.clock() < deadline and building and run == RunId do task.wait(0.03) end
				if occupied[key] then ok = true break end
				delay = math.min(math.max(delay * 1.6, 0.15), CFG.MaxDelay)
			end

			-- a machine that RequestPlace refused: try the game's other place-style remotes once each
			if not ok and BlockTable and BlockTable[c[4]] == nil and #AltPlace > 0 and sups[1] and building and run == RunId then
				for _, alt in ipairs(AltPlace) do
					alt:FireServer({ x = c[1], y = c[2], z = c[3] }, c[4], c[5] or 0, sups[1].normal, false, nil, false)
					local deadline = os.clock() + CFG.CheckTimeout
					while not occupied[key] and os.clock() < deadline and building and run == RunId do task.wait(0.03) end
					if occupied[key] then
						ok = true
						preferred[c[4]] = alt
						print(("[Cloner] %s was placed through %s"):format(c[4], alt.Name))
						break
					end
				end
			end
			return ok
		end

		local function succeeded(it)
			pending[it.key] = nil
			left -= 1
			placed += 1; misses = 0
			placedKeys[#placedKeys + 1] = it.key
			needLeft[it.c[4]] = (needLeft[it.c[4]] or 1) - 1
			cx, cy, cz, curKey = it.c[1], it.c[2], it.c[3], it.key
			for _, d in ipairs(DIRS) do
				local nk = fmt(it.c[1] + d[1], it.c[2] + d[2], it.c[3] + d[3])
				if pending[nk] and not inBatch[nk] then frontier[nk] = pending[nk] end
			end
			delay = math.max(CFG.PlaceDelay, delay * 0.95)
		end

		local function gaveUp(it)
			pending[it.key] = nil
			left -= 1
			failed += 1; misses += 1
			warn(("[Cloner] couldn't place %s at %s"):format(it.c[4], it.key))
		end

		local function runPhase()
		while building and run == RunId and left > 0 do
			-- dead? wait for the respawn and carry on
			local waited = 0
			while building and run == RunId and not getRoot() and waited < 60 do
				overlayLabel.Text = "Waiting for you to respawn..."
				overlayLabel.Visible = true
				task.wait(0.5)
				waited += 0.5
			end
			if not (building and run == RunId) then break end

			local key, c = nextCell()
			if not key then break end
			frontier[key] = nil

			-- a batch: this block plus its nearest open neighbours (all of them already touch something that exists)
			local batch = { { key = key, c = c } }
			local want = math.min(curBurst, left)
			if want > 1 then
				local near, R = {}, CFG.BurstRadius
				for k2, c2 in pairs(frontier) do
					local dx, dy, dz = c2[1] - c[1], c2[2] - c[2], c2[3] - c[3]
					if math.abs(dx) <= R and math.abs(dy) <= R and math.abs(dz) <= R then
						near[#near + 1] = { key = k2, c = c2, d = dx * dx + dy * dy + dz * dz }
					end
				end
				table.sort(near, function(a, b)
					if a.d ~= b.d then return a.d < b.d end
					return a.key < b.key
				end)
				for i = 1, math.min(#near, want - 1) do
					batch[#batch + 1] = near[i]
					frontier[near[i].key] = nil
				end
			end
			for _, it in ipairs(batch) do inBatch[it.key] = true end

			if #batch == 1 then
				if placeOne(key, c) then succeeded(batch[1]) else gaveUp(batch[1]) end
			else
				-- burst: stand over the first block, fire the whole batch, then check
				local sups0 = supporters(c)
				local sb0 = sups0[1] and occupied[sups0[1].key]
				if sb0 and sb0.Parent then
					local sp = posOf(sb0)
					if sp then tpAbove(sp) end
				end
				for _, it in ipairs(batch) do
					local sup = supporters(it.c)[1]
					if sup then
						local placeRemote = preferred[it.c[4]] or Remote
						placeRemote:FireServer({ x = it.c[1], y = it.c[2], z = it.c[3] }, it.c[4], it.c[5] or 0, sup.normal, false, nil, false)
					end
					task.wait(CFG.BurstGap)
				end

				local deadline = os.clock() + CFG.CheckTimeout
				while building and run == RunId and os.clock() < deadline do
					local all = true
					for _, it in ipairs(batch) do
						if not occupied[it.key] then all = false break end
					end
					if all then break end
					task.wait(0.03)
				end

				local leftovers = {}
				for _, it in ipairs(batch) do
					if occupied[it.key] then succeeded(it) else leftovers[#leftovers + 1] = it end
				end
				-- the ones the server dropped go in one at a time, with all the retries
				for _, it in ipairs(leftovers) do
					if not (building and run == RunId) then break end
					if placeOne(it.key, it.c) then succeeded(it) else gaveUp(it) end
				end

				-- adapt the batch size to what the server accepts
				if #leftovers == 0 then
					curBurst = math.min(math.floor(CFG.Burst), curBurst + 1)
				else
					curBurst = math.max(1, math.floor(curBurst / 2))
				end
			end
			for _, it in ipairs(batch) do inBatch[it.key] = nil end

			if misses >= CFG.MaxMisses then
				notify("Stopped", ("%d blocks in a row wouldn't go in (out of reach, out of blocks, or blocked)."):format(misses))
				aborted = true
				break
			end
			showProgress()
			task.wait(delay)
		end
		end -- runPhase

		runPhase()

		-- ===== floating parts =====
		-- place a group of independent blocks together (each one already touches something that exists)
		local function placeGroup(items)
			local sups0 = supporters(items[1].c)
			local sb0 = sups0[1] and occupied[sups0[1].key]
			if sb0 and sb0.Parent then
				local sp = posOf(sb0)
				if sp then tpAbove(sp) end
			end
			for _, it in ipairs(items) do
				local sup = supporters(it.c)[1]
				if sup then
					local placeRemote = preferred[it.c[4]] or Remote
					placeRemote:FireServer({ x = it.c[1], y = it.c[2], z = it.c[3] }, it.c[4], it.c[5] or 0, sup.normal, false, nil, false)
				end
				task.wait(CFG.BurstGap)
			end

			local deadline = os.clock() + CFG.CheckTimeout
			while building and run == RunId and os.clock() < deadline do
				local all = true
				for _, it in ipairs(items) do
					if not occupied[it.key] then all = false break end
				end
				if all then break end
				task.wait(0.03)
			end

			local oks = {}
			for _, it in ipairs(items) do
				if occupied[it.key] then
					oks[#oks + 1] = it
				elseif building and run == RunId and placeOne(it.key, it.c) then
					oks[#oks + 1] = it
				end
			end
			return oks
		end

		-- group the blocks that are close together (the whole list may be spread all over the build)
		local function placeGrouped(items)
			local okAll, rest = {}, items
			local R, cap = CFG.BurstRadius, math.max(1, math.floor(CFG.Burst))
			while #rest > 0 and building and run == RunId do
				local anchor = rest[1]
				local group, others = { anchor }, {}
				for i = 2, #rest do
					local it = rest[i]
					if #group < cap
						and math.abs(it.c[1] - anchor.c[1]) <= R and math.abs(it.c[2] - anchor.c[2]) <= R
						and math.abs(it.c[3] - anchor.c[3]) <= R then
						group[#group + 1] = it
					else
						others[#others + 1] = it
					end
				end
				for _, it in ipairs(placeGroup(group)) do okAll[#okAll + 1] = it end
				rest = others
			end
			return okAll
		end

		-- ONE search finds the shortest bridge for EVERY floating piece at once (numbers, not text, so it is fast)
		local function planBridges()
			local slice = newSlicer()
			local list, pendNum = {}, {}
			local minx, miny, minz, maxx, maxy, maxz = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
			for _, c in pairs(pending) do
				local k = nkey(c[1], c[2], c[3])
				pendNum[k] = true
				list[#list + 1] = k
				minx, miny, minz = math.min(minx, c[1]), math.min(miny, c[2]), math.min(minz, c[3])
				maxx, maxy, maxz = math.max(maxx, c[1]), math.max(maxy, c[2]), math.max(maxz, c[3])
			end
			if #list == 0 then return {} end
			local M = CFG.ScaffoldMargin
			minx, miny, minz, maxx, maxy, maxz = minx - M, miny - M, minz - M, maxx + M, maxy + M, maxz + M

			-- which floating piece does each new cell belong to
			local comp, comps = {}, 0
			for _, k in ipairs(list) do
				if not comp[k] then
					comps += 1
					comp[k] = comps
					local stack = { k }
					while #stack > 0 do
						local cur = table.remove(stack)
						for i = 1, 6 do
							local nk = cur + NK_D[i]
							if pendNum[nk] and not comp[nk] then
								comp[nk] = comps
								stack[#stack + 1] = nk
							end
						end
					end
				end
				if #list > 3000 then slice() end
			end

			-- search outward from all of them at once; a piece is finished when its wave touches something that exists
			local parent, owner, queue, qi = {}, {}, {}, 1
			for _, k in ipairs(list) do
				parent[k] = false
				owner[k] = comp[k]
				queue[#queue + 1] = k
			end
			local done, paths, remaining = {}, {}, comps
			while qi <= #queue and remaining > 0 and qi < 300000 do
				local cur = queue[qi]
				qi += 1
				if qi % 2000 == 0 then slice() end
				local own = owner[cur]
				if not done[own] then
					for i = 1, 6 do
						local nk = cur + NK_D[i]
						if parent[nk] == nil and not occNum[nk] and not pendNum[nk] then
							local x, y, z = nunkey(nk)
							if x >= minx and x <= maxx and y >= miny and y <= maxy and z >= minz and z <= maxz then
								parent[nk] = cur
								owner[nk] = own
								local touches = false
								for j = 1, 6 do
									if occNum[nk + NK_D[j]] then touches = true break end
								end
								if touches then
									-- walk back to the floating piece: the first cell touches something that exists
									local path, k = {}, nk
									while k and not pendNum[k] do
										path[#path + 1] = k
										k = parent[k]
									end
									if #path <= CFG.MaxScaffoldPath then paths[#paths + 1] = path end
									done[own] = true
									remaining -= 1
									break
								else
									queue[#queue + 1] = nk
								end
							end
						end
					end
				end
			end
			return paths
		end

		-- the cells that now touch something that exists can be built
		local function rebuildFrontier()
			local slice, n = newSlicer(), 0
			for key, c in pairs(pending) do
				n += 1
				if n % 1500 == 0 then slice() end
				if not frontier[key] then
					local k = nkey(c[1], c[2], c[3])
					for i = 1, 6 do
						if occNum[k + NK_D[i]] then frontier[key] = c break end
					end
				end
			end
		end

		-- rounds: bridge every floating piece it can reach, build what that connects, repeat
		local allBridges = {} -- every temporary block, removed together at the end
		local rounds = 0
		while CFG.Scaffold and building and run == RunId and not aborted and left > 0 and rounds < CFG.MaxBridgeRounds do
			rounds += 1
			overlayLabel.Text = ("Planning the bridges (round %d)"):format(rounds)
			overlayLabel.Visible = true
			local paths = planBridges()
			if #paths == 0 then
				print("[Cloner] couldn't find a way to bridge to the floating parts")
				break
			end

			-- enough grass? take the shortest bridges first if not
			local totalLen = 0
			for _, pth in ipairs(paths) do totalLen += #pth end
			if inventory and (inventory[CFG.ScaffoldBlock] or 0) < totalLen then
				table.sort(paths, function(a, b) return #a < #b end)
				local budget, kept = inventory[CFG.ScaffoldBlock] or 0, {}
				for _, pth in ipairs(paths) do
					if #pth <= budget then
						kept[#kept + 1] = pth
						budget -= #pth
					end
				end
				if #kept == 0 then
					notify("Scaffold", ("Need more %s to bridge to the floating parts."):format(CFG.ScaffoldBlock))
					break
				end
				paths = kept
			end

			overlayLabel.Text = ("Bridging %d floating pieces"):format(#paths)

			-- the first block of every bridge together, then the second block of each, and so on
			local alive, level = paths, 1
			while #alive > 0 and building and run == RunId do
				local items = {}
				for _, pth in ipairs(alive) do
					local k = pth[level]
					if k then
						local x, y, z = nunkey(k)
						items[#items + 1] = { key = fmt(x, y, z), c = { x, y, z, CFG.ScaffoldBlock, nil }, path = pth }
					end
				end
				if #items == 0 then break end
				local nextAlive = {}
				for _, it in ipairs(placeGrouped(items)) do
					allBridges[#allBridges + 1] = it.key
					placedKeys[#placedKeys + 1] = it.key -- so Undo can still remove them if you press Stop halfway
					nextAlive[#nextAlive + 1] = it.path
				end
				alive = nextAlive
				level += 1
			end

			local before = left
			rebuildFrontier()
			cx, cy, cz, curKey = nil, nil, nil, nil
			runPhase()
			if left == before then break end -- no progress: stop trying
		end

		-- everything is built: take all the temporary bridge blocks away
		if #allBridges > 0 then
			local toRemove = {}
			for _, key in ipairs(allBridges) do
				local inst = occupied[key]
				if inst and inst.Parent then toRemove[#toRemove + 1] = inst end
			end
			if #toRemove > 0 and building and run == RunId then
				overlayLabel.Text = ("Removing the bridges (%d blocks)"):format(#toRemove)
				overlayLabel.Visible = true
				destroyBlocks(toRemove, function() return building and run == RunId end)
			end
			print(("[Cloner] used %d temporary bridge blocks"):format(#allBridges))
		end

		local unreached = 0
		for _ in pairs(pending) do unreached += 1 end
		building = false
		LastBuild = placedKeys
		if run == RunId then lockedOrigin = nil end
		print(("[Cloner] done: %d placed, %d failed, %d not reached"):format(placed, failed, unreached))
		local msg = ("%d placed"):format(placed)
		if failed > 0 then msg ..= (", %d failed"):format(failed) end
		if unreached > 0 and run == RunId and left <= 0 then msg ..= (", %d not touching anything"):format(unreached) end
		notify("Clone finished", msg)
		overlayLabel.Text = "Clone finished · " .. msg
		Sidebar.clearProgress()
		lastKey = nil
		task.delay(4, function()
			if not building and not holoOn then overlayLabel.Visible = false end
		end)
	end)
end
buildingFlag = function() return building end

-- ===== destroy the selected area / undo the last build =====
local destroying = false
local armed = { what = nil, untilT = 0, count = 0 }

-- the first press arms it, the second press (same action, same blocks, within 6 seconds) confirms
local function confirmed(what, count, label)
	if armed.what == what and armed.count == count and os.clock() <= armed.untilT then
		armed.what = nil
		return true
	end
	armed.what, armed.count, armed.untilT = what, count, os.clock() + 6
	notify(("%s %d blocks?"):format(label, count), "Press the same button again within 6 seconds to confirm.")
	return false
end

local function runDestroy(list, title)
	destroying = true
	RunId += 1
	local run = RunId
	local total = #list
	notify(title, ("%d blocks. Equipping your %s."):format(total, CFG.BreakTool:lower()))

	task.spawn(function()
		local lastShown = 0
		local gone, skipped = destroyBlocks(list, function() return destroying and run == RunId end, function(done, tot)
			if os.clock() - lastShown > 0.25 then
				lastShown = os.clock()
				overlayLabel.Text = title
				overlayLabel.Visible = true
				Sidebar.setProgress(done / math.max(tot, 1), ("%d / %d blocks"):format(done, tot))
			end
		end)
		destroying = false
		print(("[Cloner] %s: %d of %d gone (%d wouldn't break)"):format(title, gone, total, skipped))
		notify("Done", ("%d of %d removed%s"):format(gone, total, skipped > 0 and (", " .. skipped .. " wouldn't break (wrong tool?)") or ""))
		overlayLabel.Text = ("%d of %d removed"):format(gone, total)
		Sidebar.clearProgress()
		lastKey = nil
		task.delay(4, function()
			if not building and not destroying and not holoOn then overlayLabel.Visible = false end
		end)
	end)
end

local function destroySelection()
	if building or destroying then notify("Cloner", "Busy. Press Stop first."); return end
	local x0, y0, z0, x1, y1, z1 = region()
	if not x0 then notify("Cloner", "Select an area first."); return end
	if not (SelSrc and SelSrc.own) then notify("Cloner", "You can only destroy blocks on your own island."); return end
	ensureBlocks()

	local list = {}
	for key, inst in pairs(occupied) do
		local x, y, z = key:match(KEY)
		x, y, z = tonumber(x), tonumber(y), tonumber(z)
		if x >= x0 and x <= x1 and y >= y0 and y <= y1 and z >= z0 and z <= z1 then list[#list + 1] = inst end
	end
	if #list == 0 then notify("Cloner", "No blocks in the selected area."); return end
	if not confirmed("area", #list, "Destroy") then return end
	runDestroy(list, "Destroying")
end

local function undoLastBuild()
	if building or destroying then notify("Cloner", "Busy. Press Stop first."); return end
	ensureBlocks()
	local list = {}
	for _, key in ipairs(LastBuild) do
		local inst = occupied[key]
		if inst and inst.Parent then list[#list + 1] = inst end
	end
	if #list == 0 then notify("Cloner", "Nothing to undo (none of the last build's blocks are left)."); return end
	if not confirmed("undo", #list, "Remove") then return end
	runDestroy(list, "Undoing")
end

-- ===== a simple list picker (search + tap a row), used by "Change a Block" =====
local listGui
local function closeListPicker()
	if listGui then
		listGui:Destroy()
		listGui = nil
	end
end

local function openListPicker(titleText, subText, entries, onPick)
	closeListPicker()

	local PANEL, FIELD, ROW = Color3.fromRGB(24, 24, 30), Color3.fromRGB(36, 36, 46), Color3.fromRGB(30, 30, 38)
	local BG, TEXT, DIM = Color3.fromRGB(14, 14, 18), Color3.fromRGB(240, 240, 245), Color3.fromRGB(140, 140, 155)

	local gui = Instance.new("ScreenGui")
	gui.Name = "ClonerList"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 999
	pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
	if not gui.Parent then gui.Parent = player:WaitForChild("PlayerGui") end
	listGui = gui

	local function round(inst, r)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, r)
		c.Parent = inst
	end

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0.92, 0, 0.82, 0)
	frame.Position = UDim2.new(0.04, 0, 0.09, 0)
	frame.BackgroundColor3 = PANEL
	frame.BorderSizePixel = 0
	frame.Parent = gui
	round(frame, 14)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -70, 0, 24)
	title.Position = UDim2.new(0, 16, 0, 10)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 18
	title.TextColor3 = TEXT
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Text = titleText
	title.Parent = frame

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -70, 0, 18)
	sub.Position = UDim2.new(0, 16, 0, 34)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.Gotham
	sub.TextSize = 13
	sub.TextColor3 = DIM
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.Text = subText
	sub.Parent = frame

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 38, 0, 38)
	closeBtn.Position = UDim2.new(1, -50, 0, 10)
	closeBtn.BackgroundColor3 = FIELD
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 18
	closeBtn.TextColor3 = TEXT
	closeBtn.Text = "X"
	closeBtn.Parent = frame
	round(closeBtn, 10)
	closeBtn.MouseButton1Click:Connect(closeListPicker)

	local search = Instance.new("TextBox")
	search.Size = UDim2.new(1, -32, 0, 38)
	search.Position = UDim2.new(0, 16, 0, 60)
	search.BackgroundColor3 = FIELD
	search.TextColor3 = TEXT
	search.PlaceholderColor3 = DIM
	search.PlaceholderText = "Search"
	search.Font = Enum.Font.Gotham
	search.TextSize = 15
	search.TextXAlignment = Enum.TextXAlignment.Left
	search.ClearTextOnFocus = false
	search.Text = ""
	search.Parent = frame
	round(search, 10)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.Parent = search

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, -32, 1, -112)
	list.Position = UDim2.new(0, 16, 0, 104)
	list.BackgroundColor3 = BG
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 4
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.Parent = frame
	round(list, 10)
	local listPad = Instance.new("UIPadding")
	listPad.PaddingLeft, listPad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
	listPad.PaddingTop, listPad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	listPad.Parent = list
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = list

	local function render()
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		local q = search.Text:lower()
		local shown, matched = 0, 0
		for i, e in ipairs(entries) do
			if q == "" or e.name:lower():find(q, 1, true) then
				matched += 1
				if shown < 300 then
					shown += 1
					local row = Instance.new("TextButton")
					row.LayoutOrder = i
					row.Size = UDim2.new(1, 0, 0, 42)
					row.BackgroundColor3 = ROW
					row.AutoButtonColor = true
					row.Text = ""
					row.Parent = list
					round(row, 8)

					local name = Instance.new("TextLabel")
					name.BackgroundTransparency = 1
					name.Position = UDim2.new(0, 12, 0, 0)
					name.Size = UDim2.new(0.64, -12, 1, 0)
					name.Font = Enum.Font.GothamMedium
					name.TextSize = 15
					name.TextColor3 = TEXT
					name.TextXAlignment = Enum.TextXAlignment.Left
					name.TextTruncate = Enum.TextTruncate.AtEnd
					name.Text = e.name
					name.Parent = row

					local right = Instance.new("TextLabel")
					right.BackgroundTransparency = 1
					right.Position = UDim2.new(0.64, 0, 0, 0)
					right.Size = UDim2.new(0.36, -12, 1, 0)
					right.Font = Enum.Font.Gotham
					right.TextSize = 12
					right.TextColor3 = DIM
					right.TextXAlignment = Enum.TextXAlignment.Right
					right.TextTruncate = Enum.TextTruncate.AtEnd
					right.Text = e.sub or ""
					right.Parent = row

					row.MouseButton1Click:Connect(function()
						closeListPicker()
						onPick(e.name)
					end)
				end
			end
		end
		if matched == 0 then
			local n = Instance.new("TextLabel")
			n.Size = UDim2.new(1, 0, 0, 60)
			n.BackgroundTransparency = 1
			n.Font = Enum.Font.Gotham
			n.TextSize = 14
			n.TextColor3 = DIM
			n.Text = "Nothing found"
			n.Parent = list
		elseif matched > shown then
			local n = Instance.new("TextLabel")
			n.LayoutOrder = #entries + 1
			n.Size = UDim2.new(1, 0, 0, 36)
			n.BackgroundTransparency = 1
			n.Font = Enum.Font.Gotham
			n.TextSize = 12
			n.TextColor3 = DIM
			n.Text = ("Showing %d of %d. Search to narrow it down."):format(shown, matched)
			n.Parent = list
		end
	end

	local token = 0
	search:GetPropertyChangedSignal("Text"):Connect(function()
		token += 1
		local mine = token
		task.delay(0.15, function()
			if mine == token and gui.Parent then render() end
		end)
	end)

	render()
end

-- step 1: which block of the copy, step 2: what to build instead
local function openChangeBlock()
	if not Clone then notify("Cloner", "Copy a selection first."); return end

	local ids = {}
	for id in pairs(Clone.counts) do ids[#ids + 1] = id end
	table.sort(ids, function(a, b)
		if Clone.counts[a] ~= Clone.counts[b] then return Clone.counts[a] > Clone.counts[b] end
		return a < b
	end)
	local entries = {}
	for _, id in ipairs(ids) do
		entries[#entries + 1] = { name = id, sub = ("%d blocks"):format(Clone.counts[id]) }
	end

	openListPicker("Change which block?", "Tap a block type from your copy", entries, function(oldId)
		local names = {}
		if BlockTable then
			for name in pairs(BlockTable) do
				if type(name) == "string" and name ~= oldId and not isIgnored(name) then names[#names + 1] = name end
			end
		elseif inventory then
			for name in pairs(inventory) do
				if type(name) == "string" and name ~= oldId and not isIgnored(name) then names[#names + 1] = name end
			end
		end
		table.sort(names, function(a, b)
			local ha, hb = (inventory and inventory[a]) or 0, (inventory and inventory[b]) or 0
			if (ha > 0) ~= (hb > 0) then return ha > 0 end -- blocks you own first
			return a < b
		end)

		local choices = {}
		for _, name in ipairs(names) do
			local sub = inventory and ("have %d"):format(inventory[name] or 0) or shapeOf(name)
			choices[#choices + 1] = { name = name, sub = sub }
		end
		openListPicker("Change " .. oldId .. " to...", "Pick the block to build instead (the ones you have come first)", choices, function(newId)
			replaceBlockId(oldId, newId)
		end)
	end)
end

local function openRemoveBlock()
	if not Clone then notify("Cloner", "Copy a selection first."); return end
	local ids = {}
	for id in pairs(Clone.counts) do ids[#ids + 1] = id end
	table.sort(ids, function(a, b)
		if Clone.counts[a] ~= Clone.counts[b] then return Clone.counts[a] > Clone.counts[b] end
		return a < b
	end)
	local entries = {}
	for _, id in ipairs(ids) do
		entries[#entries + 1] = { name = id, sub = ("%d blocks"):format(Clone.counts[id]) }
	end
	openListPicker("Remove which block?", "Every block of the type you tap leaves the copy", entries, removeBlockId)
end

-- ===== UI: top to bottom is the order you use it =====
local function section(name)
	local ok = pcall(function() Tab:CreateSection(name) end)
	if not ok then pcall(function() Tab:CreateSection(dual({ name = name })) end) end
end

Sidebar.modeFn = function()
	if building then return "BUILDING", Color3.fromRGB(86, 224, 140) end
	if destroying then return "BREAKING", Color3.fromRGB(255, 99, 99) end
	if picking or SelA then return "SELECTING", Color3.fromRGB(90, 200, 255) end
	if holoOn then return "PREVIEW", Color3.fromRGB(176, 140, 255) end
	return "READY", Color3.fromRGB(135, 141, 158)
end

Sidebar.cloneFn = function()
	if not Clone then return nil end
	local w, h, d = cloneDims()
	local text = ("%d x %d x %d  ·  %d blocks"):format(w, h, d, #Clone.blocks)
	local bits = {}
	if RotStep ~= 0 then bits[#bits + 1] = ("turned %d°"):format(RotStep * 90) end
	if Mirrored then bits[#bits + 1] = "mirrored" end
	if Nudge.x ~= 0 or Nudge.y ~= 0 or Nudge.z ~= 0 then
		bits[#bits + 1] = ("nudge %d, %d, %d"):format(Nudge.x, Nudge.y, Nudge.z)
	end
	if #bits > 0 then text ..= "\n" .. table.concat(bits, "  ·  ") end
	return text
end

section("1 · Select the build (any island)")

Tab:CreateToggle(dual({
	name = "Pick Corners (tap block A, then block B)",
	flag = "ClonerPick",
	currentValue = false,
	callback = function(on)
		picking = on
		if on then
			if not startPicking() then picking = false end
		else
			stopPicking()
		end
	end,
}))

Tab:CreateButton(dual({ name = "Corner A = my position", callback = function() setCornerHere("A") end }))
Tab:CreateButton(dual({ name = "Corner B = my position", callback = function() setCornerHere("B") end }))
Tab:CreateButton(dual({ name = "Clear Selection", callback = clearSelection }))

section("2 · Copy, save and share")

Tab:CreateButton(dual({ name = "Copy Selection", callback = copySelection }))

Tab:CreateButton(dual({
	name = "Load Saved Copy",
	callback = function()
		if loadClone() then
			lastKey = nil
			notify("Loaded", ("%d blocks, %d x %d x %d"):format(#Clone.blocks, Clone.w, Clone.h, Clone.d))
			pcall(updateHolo, true)
			onCloneChanged()
		else
			notify("Cloner", "No saved copy found.")
		end
	end,
}))

Tab:CreateButton(dual({ name = "Export as Text (copies to clipboard)", callback = exportString }))

pcall(function()
	Tab:CreateInput(dual({
		name = "Import: paste a clone string here",
		placeholderText = "VC1:...",
		removeTextAfterFocusLost = true,
		callback = function(text)
			if text and #text > 0 then importString(text) end
		end,
	}))
end)

Tab:CreateButton(dual({
	name = "Import from Clipboard",
	callback = function()
		local reader = (getgenv and (getgenv().getclipboard or getgenv().readclipboard)) or getclipboard or readclipboard
		if not reader then
			notify("Cloner", "This executor can't read the clipboard. Paste the string into the box above instead.")
			return
		end
		local ok, text = pcall(reader)
		if ok and type(text) == "string" and #text > 0 then
			importString(text)
		else
			notify("Cloner", "The clipboard is empty.")
		end
	end,
}))

section("3 · Change blocks (optional)")

Tab:CreateButton(dual({ name = "Change a Block", callback = openChangeBlock }))
Tab:CreateButton(dual({ name = "Remove a Block", callback = openRemoveBlock }))
Tab:CreateButton(dual({ name = "Restore Original Copy", callback = restoreOriginal }))

section("4 · Preview where it goes")

Tab:CreateToggle(dual({
	name = "Hologram (follows you)",
	flag = "ClonerHolo",
	currentValue = false,
	callback = function(on)
		holoOn = on
		lastKey = nil
		if on then
			if not Clone then notify("Cloner", "Copy a selection first, then the hologram shows.") end
			pcall(updateHolo, true)
		else
			hideHolo()
		end
	end,
}))

Tab:CreateButton(dual({
	name = "Rotate 90°",
	callback = function()
		if not Clone then return end
		RotStep = (RotStep + 1) % 4
		lastKey = nil
		pcall(updateHolo, true)
		onCloneChanged()
	end,
}))

Tab:CreateButton(dual({
	name = "Mirror (flip left-right)",
	callback = function()
		if not Clone then return end
		Mirrored = not Mirrored
		refreshHolo()
		onCloneChanged()
	end,
}))

local function nudgeSlider(axis, label)
	pcall(function()
		Tab:CreateSlider(dual({
			name = label,
			flag = "ClonerNudge" .. axis,
			range = { -30, 30 },
			increment = 1,
			suffix = " blocks",
			currentValue = 0,
			callback = function(v)
				Nudge[axis] = math.floor(v)
				refreshHolo()
				onCloneChanged()
			end,
		}))
	end)
end
nudgeSlider("x", "Nudge X (east / west)")
nudgeSlider("y", "Nudge Y (up / down)")
nudgeSlider("z", "Nudge Z (north / south)")

pcall(function()
	MatDropdown = Tab:CreateDropdown(dual({
		name = "Materials needed",
		options = { "Copy something first" },
		currentOption = { "Copy something first" },
		multipleOptions = false,
		flag = "ClonerMaterials",
		callback = function(choice)
			local line = type(choice) == "table" and choice[1] or choice
			if line then notify("Materials", tostring(line)) end
		end,
	}))
end)

section("5 · Build")

Tab:CreateButton(dual({ name = "Build Clone", callback = buildClone }))


pcall(function()
	Tab:CreateSlider(dual({
		name = "Burst size (blocks per step)",
		flag = "ClonerBurst",
		range = { 1, 25 },
		increment = 1,
		suffix = " blocks",
		currentValue = CFG.Burst,
		callback = function(v) CFG.Burst = math.clamp(math.floor(v), 1, 25) end,
	}))
end)

Tab:CreateButton(dual({
	name = "Stop",
	callback = function()
		building = false
		destroying = false
		RunId += 1
		lockedOrigin = nil
		lastKey = nil
	end,
}))

section("6 · Clear an area")

Tab:CreateButton(dual({ name = "Destroy Selected Area (press twice)", callback = destroySelection }))
Tab:CreateButton(dual({ name = "Undo Last Build (press twice)", callback = undoLastBuild }))

notify("VANTA Build Cloner", "Loaded. Turn on Pick Corners and tap two blocks.")
