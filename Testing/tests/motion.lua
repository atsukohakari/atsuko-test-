local Runner = loadmodule("Testing/mocks/boot_runner.lua")
local KEY = "atsuko-owner-key:v1:" .. string.rep("ab", 110)

T.section("motion: only the owner loads it")
local other = Runner.boot({ touch = true, viewW = 844, viewH = 390 })
T.eq(other.core.Motion, nil, "someone without the owner key never loads it")

local env = Runner.boot({ touch = true, viewW = 844, viewH = 390, files = { ["Atsuko Hub/owner.key"] = KEY } })
local hub, core = env.hub, env.core
local Mo = core.Motion
T.ok(Mo ~= nil, "the owner gets the motion module")
T.eq(#env.errors, 0, "no errors while booting: " .. table.concat(env.errors, " | "))
local edgeBtn = hub.Root:FindFirstChild("Edge")
local stage = core.Stage
local P = stage:FindFirstChild("Panel")
local card = P and P:FindFirstChild("Card")
local Dock = core.ctx.Dock
local dock = Dock.frame

T.section("motion: Original and computers keep the old animations")
core.UIDesigns.use("original")
env.run(1)
T.eq(Mo.recipe(), nil, "Original has no phone recipe")
for id in pairs(Mo.RECIPES) do
	T.ok(core.DESIGN_SHAPES[id] ~= nil and core.DESIGN_SHAPES[id].phone ~= nil, id .. " is a real design with a phone version")
end

local function open(id)
	core.UIDesigns.use(id)
	env.run(1)
	hub.Panel.closeAll()
	env.run(1.5)
	if id == "island" then
		hub.Panel.toggleAll()
	else
		edgeBtn.Activated:Fire()
	end
	env.run(0.02)
end

local function settled(id)
	env.run(1.2)
	T.eq(hub.Panel.open, true, id .. ": the hub is open")
	T.eq(card.Position, UDim2.fromOffset(4, 4), id .. ": the page lands in place")
	T.eq(stage.Position, UDim2.new(0.5, core.stageX, 0.5, core.stageY), id .. ": the stage is back home")
	T.eq(core.stageScale.Scale, 1, id .. ": at full size")
	local d = Dock.frame
	T.eq(d.Position, Dock.posOn, id .. ": the menu lands in place")
	T.eq(Dock.moving, false, id .. ": and stops moving")
	local sc = d:FindFirstChildOfClass("UIScale")
	if sc then
		T.eq(sc.Scale, 1, id .. ": the menu is full size")
	end
	local cs = card:FindFirstChildOfClass("UIScale")
	if cs then
		T.eq(cs.Scale, 1, id .. ": the page is full size")
	end
end

local function closeIt(id)
	if core.Scrim.Visible then
		core.Scrim.Activated:Fire()
	else
		hub.Panel.closeAll()
	end
	env.run(1.2)
	T.eq(hub.Panel.open, false, id .. ": it closes")
	T.eq(P.Visible, false, id .. ": the page is hidden after closing")
	T.eq(stage.Position, UDim2.new(0.5, core.stageX, 0.5, core.stageY), id .. ": the stage goes back home after closing")
	T.eq(core.stageScale.Scale, 1)
	local d = Dock.frame
	local sc = d:FindFirstChildOfClass("UIScale")
	if sc then
		T.eq(sc.Scale, 1, id .. ": the menu scale resets after closing")
	end
	T.eq(d.Rotation, 0)
	T.eq(card.Rotation, 0)
	T.eq(#env.errors, 0, id .. ": no errors")
end

T.section("motion: Shade drops down and rolls back up")
open("shade")
T.ok(Mo.recipe() ~= nil, "Shade has a phone recipe")
T.ok(card.Position.Y.Offset < 0, "the page starts above the screen")
T.ok(dock.Position.Y.Offset < 0, "the menu starts above the screen")
settled("shade")
closeIt("shade")

T.section("motion: Carousel rises from the bottom")
open("carousel")
T.ok(card.Position.Y.Offset > hub.L.H / 2, "the page starts below the screen")
T.ok(dock.Position.Y.Offset > 0, "the menu starts below the screen")
settled("carousel")
closeIt("carousel")

T.section("motion: Deck deals the page in from the right")
open("deck")
T.ok(card.Position.X.Offset > hub.L.W / 2, "the page starts off the right side")
local cs = card:FindFirstChildOfClass("UIScale")
T.ok(cs ~= nil and cs.Scale < 1, "a little smaller, like a card being dealt")
local back = stage:FindFirstChild("DeckBack1")
T.ok(back == nil or back.BackgroundTransparency == 1, "the cards behind wait until the page lands")
settled("deck")
T.ok(stage:FindFirstChild("DeckBack1").BackgroundTransparency < 1, "then the cards behind fade in")
closeIt("deck")

T.section("motion: Radial blooms out")
open("radial")
local sc = dock:FindFirstChildOfClass("UIScale")
T.ok(sc ~= nil and sc.Scale < 0.5, "the ring starts tiny")
T.eq(dock.AnchorPoint, Vector2.new(0.5, 0.5), "and grows from its middle")
T.ok(card.Position.X.Offset > 0, "the page comes from the orb side")
settled("radial")
T.eq(dock.AnchorPoint, Vector2.new(0, 0.5), "the ring is anchored normally again")
closeIt("radial")
T.eq(dock.AnchorPoint, Vector2.new(0, 0.5), "and stays that way after closing")

T.section("motion: Strip unfolds from the sliver")
open("strip")
T.eq(dock.Size.X.Offset, Mo.SLIVER, "the strip starts as thin as the sliver")
T.eq(dock.Position.X.Offset, 0, "against the left edge")
settled("strip")
T.ok(dock.Size.X.Offset > Mo.SLIVER, "then it opens up")
closeIt("strip")

T.section("motion: Island grows the menu out of the island")
open("island")
sc = dock:FindFirstChildOfClass("UIScale")
T.ok(sc ~= nil and sc.Scale < 0.5, "the menu starts tiny")
T.eq(dock.Position, UDim2.new(0.5, 0, 0, 8), "right at the island")
T.ok(card.Position.Y.Offset < 0, "the page drops from the top")
settled("island")
closeIt("island")

T.section("motion: Drawers slides in as one drawer")
open("drawers")
T.ok(card.Position.X.Offset < 0, "the page starts off the left side")
T.ok(dock.Position.X.Offset < 0, "the menu too")
settled("drawers")
closeIt("drawers")

T.section("motion: Pause slides the words in")
open("pause")
T.ok(card.Position.X.Offset > 0, "the page comes in from the right")
settled("pause")
closeIt("pause")

T.section("motion: Tiles and Pocket grow out of their button")
for _, id in ipairs({ "tiles", "pocket" }) do
	open(id)
	T.ok(core.stageScale.Scale < 0.5, id .. ": the window starts small")
	T.ok(stage.Position.X.Offset > 0, id .. ": near its button on the right")
	settled(id)
	closeIt(id)
end

T.section("motion: closing halfway through opening")
open("shade")
env.run(0.05)
hub.Panel.closeAll()
env.run(1.5)
T.eq(hub.Panel.open, false, "it still closes")
T.eq(P.Visible, false, "and nothing is left on screen")
T.eq(#env.errors, 0)

T.section("motion: with animations off it just appears")
hub.S.animations = false
T.eq(Mo.recipe(), nil, "no recipe while animations are off")
hub.Panel.toggleAll()
env.run(0.05)
T.eq(card.Position, UDim2.fromOffset(4, 4), "the page is in place right away")
hub.S.animations = true
hub.Panel.closeAll()
env.run(1)
core.UIDesigns.use("original")
env.run(1)
T.eq(#env.errors, 0, "no errors at the end")

T.section("motion: switching the new designs")
for _, id in ipairs({ "studio", "wing", "skyline" }) do
	core.UIDesigns.use(id)
	env.run(1)
	T.eq(core.designShape().style, id)
	T.ok(Dock.items.home.marker ~= nil)
	T.eq(Dock.captioned == true, id == "skyline")
end
core.UIDesigns.use("original")
env.run(1)
T.eq(Dock.items.home.marker, nil)
T.eq(Dock.captioned, false)
T.eq(#env.errors, 0, table.concat(env.errors, " | "))
