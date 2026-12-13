local Mock = loadmodule("Testing/mocks/roblox_mock.lua")
local Mod = loadmodule("Hub/modules/ui_designs.lua")

T.section("ui designs: the list")
T.eq(#Mod.LIST, 11, "eleven designs")
local ids = {}
for i, d in ipairs(Mod.LIST) do
	ids[i] = d.id
	T.ok(type(d.name) == "string" and d.name ~= "", d.id .. " has a name")
	T.ok(type(d.desc) == "string" and d.desc ~= "", d.id .. " has a line under it")
end
T.eq(table.concat(ids, ","), "original,tiles,drawers,island,pocket,strip,radial,shade,deck,pause,carousel", "in the same order as the mock-up")
T.eq(Mod.find("pocket").name, "Pocket")
T.eq(Mod.find("nope"), nil)
T.eq(Mod.nameOf("nope"), "Original", "an unknown id reads as Original")

T.section("ui designs: the little previews")
for _, d in ipairs(Mod.LIST) do
	local parts = Mod.preview(d.id)
	T.ok(#parts > 0, d.id .. " has a preview")
	for i, p in ipairs(parts) do
		T.ok(p.x >= -0.001 and p.y >= -0.001 and p.x + p.w <= 1.001 and p.y + p.h <= 1.001, d.id .. " part " .. i .. " fits inside the box")
		T.ok(Mod.COLORS[p.c] ~= nil, d.id .. " part " .. i .. " has a known color")
		if p.kind then
			T.ok(Mod.from(p) ~= nil, d.id .. " part " .. i .. " knows where it starts moving from")
		end
	end
end
local function firstKind(id, kind)
	for _, p in ipairs(Mod.preview(id)) do
		if p.kind == kind then return p end
	end
	return nil
end
local flies = 0
for _, p in ipairs(Mod.preview("radial")) do
	if p.kind == "fly" then flies += 1 end
end
T.eq(flies, 8, "the radial preview has eight icons around the orb")
local fly = Mod.preview("radial")[5]
T.eq(fly.kind, "fly")
T.ok(fly.delay > 0, "the radial icons leave one after another")
local start = Mod.from(fly)
T.ok(math.abs(start.x + start.w / 2 - 0.5) < 0.001 and math.abs(start.y + start.h / 2 - 0.5) < 0.001, "and they fly out of the orb")
T.eq(Mod.from(firstKind("island", "drop")).h, 0, "the island page drops down from nothing")
T.eq(Mod.from(firstKind("strip", "unfold")).w, 0, "the strip flyout unfolds from nothing")
T.eq(Mod.from(firstKind("shade", "drop")).h, 0, "the shade pulls down from nothing")
local deal = Mod.from(firstKind("deck", "deal"))
T.ok(deal.fade and deal.rot == 8, "a dealt card comes in tilted")
T.ok(Mod.BOUNCY.pop and Mod.BOUNCY.fly and not Mod.BOUNCY.left, "pops and fly-outs bounce, slides do not")
local outline = firstKind("tiles", nil)
T.ok(outline ~= nil, "some parts never move")
local hole = nil
for _, p in ipairs(Mod.preview("tiles")) do
	if p.outline then hole = p end
end
T.ok(hole ~= nil and Mod.COLORS.o[4] == 1, "the tiles game hole is an outline only")
T.ok(Mod.preview("pause")[1].alpha > 0, "the pause menu dims the game, it doesn't hide it")
local fan = 0
for _, p in ipairs(Mod.preview("deck")) do
	if p.rot ~= 0 then fan += 1 end
end
T.eq(fan, 2, "two window cards are tilted in the deck fan")
for _, d in ipairs(Mod.LIST) do
	T.ok(#Mod.preview(d.id) >= 15, d.id .. " looks like the real thing, not a few blocks")
end

T.section("ui designs: animation speed")
local S0 = { animations = true, animSpeed = 1 }
T.eq(Mod.speedOf(S0), "normal")
Mod.setSpeed(S0, "fast")
T.eq(S0.animSpeed, Mod.FAST)
T.eq(Mod.speedOf(S0), "fast")
Mod.setSpeed(S0, "off")
T.eq(S0.animations, false)
T.eq(Mod.speedOf(S0), "off")
Mod.setSpeed(S0, "normal")
T.eq(S0.animations, true)
T.eq(S0.animSpeed, 1)
T.ok(Mod.isReady({ strip = {} }, "strip") and not Mod.isReady({ strip = {} }, "tiles") and not Mod.isReady(nil, "strip"), "ready means the hub knows its shape")

local env = Mock.install()
local ctx = env.ctx
local made = {}
local Ctl = {}
function Ctl.note(parent, order, text)
	made[#made + 1] = { kind = "note", text = text }
	return ctx.UI.label(parent, { Text = text, LayoutOrder = order })
end
function Ctl.choice(parent, order, title, options, get, set)
	local c = { kind = "choice", title = title, options = options, get = get, set = set }
	function c.render() end
	made[#made + 1] = c
	return c
end
function Ctl.action(parent, order, text, icon, danger, fn)
	local b = ctx.UI.button(parent, { Name = "Action", LayoutOrder = order })
	local lab = ctx.UI.label(b, { Text = text })
	made[#made + 1] = { kind = "action", text = text, fn = fn, lab = lab, icon = icon }
	return b, lab
end
local function control(kind, title)
	for _, c in ipairs(made) do
		if c.kind == kind and (c.title == title or c.text == title) then return c end
	end
	return nil
end
local applied, saves, notes, regs = 0, 0, {}, {}
ctx.Core.DESIGN_SHAPES = { original = {}, strip = {}, drawers = {}, pocket = {} }
ctx.Core.applyDesign = function()
	applied += 1
end
ctx.S.uiDesign = "original"
ctx.S.uiSize = "normal"
ctx.notify = function(_, text)
	notes[#notes + 1] = text
end
ctx.saveSettings = function()
	saves += 1
end
ctx.Ctl = Ctl
ctx.reg = function(c)
	regs[#regs + 1] = c
	return c
end
ctx.accentColor = function()
	return "accent"
end
local shown = true
ctx.visible = function()
	return shown
end
ctx.view = Instance.new("ScrollingFrame")
Mod.init(ctx)
local P = Mod.parts()
local function card(id)
	for _, c in ipairs(P.cards) do
		if c.id == id then return c end
	end
	return nil
end

T.section("ui designs: the tab")
T.eq(#P.cards, 11, "a card for every design")
T.eq(P.grid.Parent, ctx.view, "the cards sit in the UI Designs tab")
T.ok(control("note", "Only you can see this tab while the designs are being tested.") ~= nil, "it says the tab is only for the owner")
T.eq(card("original").check.Visible, true, "Original is marked as in use")
T.eq(card("drawers").check.Visible, false)
for _, id in ipairs({ "tiles", "island", "radial", "shade", "deck", "pause", "carousel" }) do
	T.eq(card(id).chip.Visible, true, id .. " says SOON")
	T.eq(card(id).name.TextTransparency, 0.45, id .. " is dimmed")
end
for _, id in ipairs({ "original", "drawers", "pocket", "strip" }) do
	T.eq(card(id).chip.Visible, false, id .. " is ready")
end
T.eq(#card("drawers").parts, #Mod.preview("drawers"), "the drawers card has its little preview")
local box = card("drawers").box
T.ok(box ~= nil and box.Parent == card("drawers").btn and box.Size.Y.Offset == Mod.PREVIEW_H, "the preview is tall enough to read")
T.eq(P.gridLayout.CellSize.Y.Offset, Mod.CARD_H, "and the card has room for it")
T.ok(control("choice", "Size") ~= nil and control("choice", "Animations") ~= nil, "size and animation choices are there")
T.eq(P.useLabel.Text, "Using Original")
T.eq(P.tryLabel.Text, "Try it for 10 seconds")
T.ok(#regs >= 3, "the controls redraw with the rest of Settings")

T.section("ui designs: the big preview")
T.ok(P.big ~= nil and P.big.frame.Parent == ctx.view, "a big preview sits above the cards")
T.eq(P.big.id, "original", "it starts on the design you use")
T.eq(P.big.name.Text, "Original")
T.eq(#P.big.parts, #Mod.preview("original"), "with the whole scene in it")
T.eq(P.big.box.Size.Y.Offset, Mod.STAGE_H)

T.section("ui designs: picking")
Mod.pick("tiles")
T.eq(notes[#notes], "Tiles is coming soon", "a design that isn't built yet says so")
T.eq(Mod.parts().picked, "original", "and it doesn't get picked")
Mod.pick("drawers")
T.eq(Mod.parts().picked, "drawers")
env.advance(0.3)
T.eq(card("drawers").stroke.Color, "accent", "the picked card gets an accent outline")
T.eq(card("drawers").stroke.Transparency, 0)
T.eq(card("original").stroke.Transparency, 1)
T.eq(P.useLabel.Text, "Use Drawers", "the button names the picked design")
T.eq(Mod.parts().big.id, "drawers", "the big preview shows the picked design")
T.eq(Mod.parts().big.desc.Text, "Panels slide from the edge")
T.eq(#Mod.parts().big.parts, #Mod.preview("drawers"))
Mod.pick("deck")
T.eq(Mod.parts().big.id, "drawers", "a design that isn't built yet doesn't take over the preview")
T.eq(applied, 0, "picking alone changes nothing")

T.section("ui designs: trying for ten seconds")
T.eq(Mod.try(), true)
T.eq(ctx.Core.designTrial, "drawers", "the hub switches to the picked design")
T.eq(ctx.S.uiDesign, "original", "but your saved design stays the same")
T.eq(applied, 1)
T.eq(saves, 0, "a trial is never saved")
T.eq(notes[#notes], "Trying Drawers for 10 seconds")
T.eq(P.tryLabel.Text, "Trying Drawers...")
env.advance(9)
T.eq(ctx.Core.designTrial, "drawers", "still trying after nine seconds")
env.advance(1.5)
T.eq(ctx.Core.designTrial, nil, "back after ten")
T.eq(applied, 2)
T.eq(notes[#notes], "Back to Original")

T.section("ui designs: using one")
T.eq(Mod.use("pocket"), true)
T.eq(ctx.S.uiDesign, "pocket")
T.eq(saves, 1, "using a design saves it")
T.eq(applied, 3)
T.eq(card("pocket").check.Visible, true)
T.eq(card("original").check.Visible, false)
T.eq(notes[#notes], "Pocket is on")
T.eq(Mod.try("pocket"), false)
T.eq(notes[#notes], "You're already using Pocket")
T.eq(Mod.use("tiles"), false, "a design that isn't built can't be used")
T.eq(ctx.S.uiDesign, "pocket")
Mod.try("strip")
T.eq(ctx.Core.designTrial, "strip")
Mod.use("strip")
local was = applied
env.advance(11)
T.eq(ctx.S.uiDesign, "strip", "using it during a trial keeps it")
T.eq(ctx.Core.designTrial, nil)
T.eq(applied, was, "and the trial doesn't switch back later")

T.section("ui designs: size and animations")
control("choice", "Size").set("xsmall")
T.eq(ctx.S.uiSize, "xsmall")
T.eq(applied, was + 1, "a new size is put on right away")
control("choice", "Animations").set("fast")
T.eq(ctx.S.animSpeed, Mod.FAST)
T.eq(control("choice", "Animations").get(), "fast")
control("choice", "Animations").set("off")
T.eq(ctx.S.animations, false)
ctx.S.animations = true
ctx.S.animSpeed = 1

T.section("ui designs: the previews move")
shown = false
env.advance(3.3)
local under = nil
for _, part in ipairs(card("drawers").parts) do
	if part.p.kind == "under" and not under then under = part end
end
Mod.play()
T.ok(math.abs(under.f.Position.X.Scale - (under.p.x - 0.22)) < 0.001, "the second drawer starts tucked under the first")
env.advance(0.6)
T.ok(math.abs(under.f.Position.X.Scale - under.p.x) < 0.001, "and slides out")
local pop = nil
for _, part in ipairs(card("tiles").parts) do
	if part.p.kind == "pop" and not pop then pop = part end
end
Mod.play()
T.eq(pop.f.BackgroundTransparency, 1, "a popping tile starts hidden")
env.advance(0.6)
T.eq(pop.f.BackgroundTransparency, 0, "and shows")
local still = card("tiles").parts[1]
T.eq(still.p.kind, nil, "parts without a move stay put")

T.section("ui designs: closing")
Mod.try("drawers")
Mod.destroy()
T.eq(ctx.Core.designTrial, nil, "closing ends a trial")
T.eq(Mod.parts().grid, nil)
T.eq(Mod.parts().big, nil)

T.section("ui designs: the note on a phone")
do
	local was = ctx.Core.mobile
	ctx.Core.mobile = function()
		return false
	end
	T.eq(Mod.noteText(), Mod.NOTE, "on a computer it only says the tab is yours")
	ctx.Core.mobile = function()
		return true
	end
	T.ok(string.find(Mod.noteText(), "tap outside the hub to close it", 1, true) ~= nil, "on a phone it explains the phone layouts")
	ctx.Core.mobile = was
end
