local Runner = loadmodule("Testing/mocks/boot_runner.lua")

local env = Runner.boot({ seconds = 3 })
T.ok(env.mainOk, "the hub starts: " .. tostring(env.mainErr))
local core = env.core
local Spin = core.Spin
local genv = env.genv

local function handle(mesh, tex)
	local p = Instance.new("Part")
	p.Name = "Handle"
	local m = Instance.new("SpecialMesh")
	m.MeshId = "rbxassetid://" .. mesh
	m.TextureId = "rbxassetid://" .. tex
	m.Parent = p
	local a = Instance.new("Attachment")
	a.Name = "BodyFrontAttachment"
	a.CFrame = CFrame.new(0, 0, -0.2)
	a.Parent = p
	return p
end

T.section("star_spin: only the star turns")
T.eq(genv.AtsukoSpin, Spin.apply, "the hub hands the reanimates its spinner")
T.eq(Spin.ASSET, "105175908832169", "it's the white neon star")
Spin.want = { asset = Spin.ASSET, mesh = "111", tex = "222" }
local star = handle("111", "222")
local other = handle("111", "999")
local hat = handle("555", "222")
local base = CFrame.new(4, 5, 6)
T.eq(genv.AtsukoSpin(other, base), nil, "the same mesh in another colour stays still")
T.eq(genv.AtsukoSpin(hat, base), nil, "other hats stay still")
local a = genv.AtsukoSpin(star, base)
T.ok(typeof(a) == "CFrame", "the star gets a new spot")
T.ok((a.Position - base.Position).Magnitude < 1e-4, "it stays where it is")
T.ok(math.abs(a.LookVector:Dot(base.LookVector)) > 0.999, "and keeps facing forward, like a windmill")

T.section("star_spin: the reanimates ask the hub")
local function has(path, needle)
	local ok, src = pcall(readsource, path)
	return ok and type(src) == "string" and string.find(src, needle, 1, true) ~= nil
end
T.ok(has("Reanimation/Hat/FDless.lua", "AtsukoSpin"), "FDless")
T.ok(has("Reanimation/Limb/Uhhhhhh.lua", "AtsukoSpin"), "Uhhhhhh")
T.ok(has("Hub/Reanimate.lua", "AtsukoSpin"), "Script Reanimate")
T.ok(has("Hub/AtsukoHub.lua", "p.id == \"gelatek\""), "and Gelatek is driven by the hub")

T.section("star_spin: the star has its own tab in the align window")
Spin.mod = core.loadModule("star")
T.ok(Spin.mod ~= nil, "the star module loads")
local A = core.Align
genv.AtsukoAlign = nil
Spin.seen = nil
T.eq(A.api(), nil, "no star on, no star tab")
genv.AtsukoSpin(star, base)
local alone = A.api()
T.ok(alone ~= nil and alone.tabs[1] == "Star", "with just the star on, the align window opens on a Star tab")
alone.set(1, 2, 0.5)
T.eq(Spin.cfg.p[2], 0.5, "moving it up is kept")
T.eq(alone.dirty, true, "and waits for Save")
local moved = genv.AtsukoSpin(star, base)
T.ok((moved.Position - Vector3.new(4, 5.5, 6)).Magnitude < 1e-4, "the star moves up")
alone.setOpt("starSpeed", 8)
alone.setOpt("starDir", -1)
alone.setOpt("starAxis", "y")
alone.setOpt("starSpin", false)
T.eq(Spin.cfg.speed, 8, "speed")
T.eq(Spin.cfg.dir, -1, "direction")
T.eq(Spin.cfg.axis, "y", "how it spins")
T.eq(Spin.cfg.on, false, "and it can stand still")
T.ok(env.files["Atsuko Hub/star.json"] ~= nil, "the star's settings are saved")
Spin.cfg.speed, Spin.cfg.on = 4, true
Spin.mod.load()
T.eq(Spin.cfg.speed, 8, "and come back next time")
T.eq(Spin.cfg.on, false)
Spin.cfg.on = true

local inner = { title = "Gun script", tabs = { "Gun", "Muzzle" }, get = function(s) return { s, 0, 0, 0, 0, 0 } end, set = function() end, put = function() end, hat = function(s) return "h" .. s end }
genv.AtsukoAlign = inner
local w = A.api()
T.eq(w and #w.tabs, 3, "a script's window gets a Star tab at the end")
T.eq(w and w.tabs[3], "Star")
T.eq(w and w.get(1)[1], 1, "script tabs still read the script")
T.eq(w and w.get(3)[2], 0.5, "the star tab reads the star")
T.eq(w and w.hat(3), nil, "the star tab is never one of the script's hats")
T.eq(w and w.hat(1), "h1")
T.eq(A.api(), w, "the window keeps the same one")
w.open = true
T.eq(inner.open, true, "the script still knows the window is open")
genv.AtsukoAlign = nil
Spin.seen = nil
T.eq(A.api(), nil, "taking the star off takes the tab away")

T.section("star_spin: the align window opens with the star")
local before = #env.errors
genv.AtsukoSpin(star, base)
A.open()
env.run(0.3)
T.eq(env.hub.Win.isOpen("align"), true, "the window opens with just the star")
A.focus(A.api(), 1)
A.step(1, 1)
genv.AtsukoSpin(star, base)
T.ok(Spin.cfg.p[1] > 0, "the + button moves the star")
env.hub.Win.close("align")
genv.AtsukoAlign = inner
genv.AtsukoSpin(star, base)
A.open()
env.run(0.3)
T.eq(env.hub.Win.isOpen("align"), true, "and next to a script's tabs")
env.hub.Win.close("align")
genv.AtsukoAlign = nil
T.eq(#env.errors, before, "no errors: " .. table.concat(env.errors, " / ", before + 1))
