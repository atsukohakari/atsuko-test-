local Runner = loadmodule("Testing/mocks/boot_runner.lua")

local env = Runner.boot({ seconds = 3 })
T.ok(env.mainOk, "the hub starts: " .. tostring(env.mainErr))
local core = env.core
local Spin = core.Halo
local Star = core.Spin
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

T.section("halo_spin: only the halo turns")
T.ok(type(genv.AtsukoSpin) == "function", "the hub hands the reanimates its spinner")
T.eq(Spin.ASSET, "134132186717876", "it's the Sorasaki Hina halo")
T.eq(Spin.cfg.axis, "y", "it spins like a turntable by default")
T.eq(Spin.cfg.on, true, "and spins the moment you wear it")
Spin.want = { asset = Spin.ASSET, mesh = "333", tex = "444" }
local halo = handle("333", "444")
local other = handle("333", "999")
local hat = handle("555", "444")
local base = CFrame.new(4, 5, 6)
T.eq(genv.AtsukoSpin(other, base), nil, "the same mesh in another colour stays still")
T.eq(genv.AtsukoSpin(hat, base), nil, "other hats stay still")
local a = genv.AtsukoSpin(halo, base)
T.ok(typeof(a) == "CFrame", "the halo gets a new spot")
T.ok((a.Position - base.Position).Magnitude < 1e-4, "it stays where it is")

T.section("halo_spin: the star and the halo don't fight")
Star.want = { asset = Star.ASSET, mesh = "111", tex = "222" }
local star = handle("111", "222")
T.ok(typeof(genv.AtsukoSpin(star, base)) == "CFrame", "the star still turns")
T.ok(typeof(genv.AtsukoSpin(halo, base)) == "CFrame", "and so does the halo")
Star.want = nil

T.section("halo_spin: the halo has its own tab in the align window")
Spin.mod = core.loadModule("halo")
T.ok(Spin.mod ~= nil, "the halo module loads")
local A = core.Align
genv.AtsukoAlign = nil
Spin.seen = nil
T.eq(A.api(), nil, "no halo on, no halo tab")
genv.AtsukoSpin(halo, base)
local alone = A.api()
T.ok(alone ~= nil and alone.tabs[1] == "Halo", "with just the halo on, the align window opens on a Halo tab")
alone.set(1, 2, 0.5)
T.eq(Spin.cfg.p[2], 0.5, "moving it up is kept")
T.eq(alone.dirty, true, "and waits for Save")
local moved = genv.AtsukoSpin(halo, base)
T.ok((moved.Position - Vector3.new(4, 5.5, 6)).Magnitude < 1e-4, "the halo moves up")
alone.setOpt("haloSpeed", 8)
alone.setOpt("haloDir", -1)
alone.setOpt("haloAxis", "z")
alone.setOpt("haloSpin", false)
T.eq(Spin.cfg.speed, 8, "speed")
T.eq(Spin.cfg.dir, -1, "direction")
T.eq(Spin.cfg.axis, "z", "how it spins")
T.eq(Spin.cfg.on, false, "and it can stand still")
T.ok(env.files["Atsuko Hub/halo.json"] ~= nil, "the halo's settings are saved")
Spin.cfg.speed, Spin.cfg.on, Spin.cfg.axis = 4, true, "y"
Spin.mod.load()
T.eq(Spin.cfg.speed, 8, "and come back next time")
T.eq(Spin.cfg.on, false)
T.eq(Spin.cfg.axis, "z")
Spin.cfg.on = true

local inner = { title = "Gun script", tabs = { "Gun", "Muzzle" }, get = function(s) return { s, 0, 0, 0, 0, 0 } end, set = function() end, put = function() end, hat = function(s) return "h" .. s end }
genv.AtsukoAlign = inner
local w = A.api()
T.eq(w and #w.tabs, 3, "a script's window gets a Halo tab at the end")
T.eq(w and w.tabs[3], "Halo")
T.eq(w and w.get(1)[1], 1, "script tabs still read the script")
T.eq(w and w.get(3)[2], 0.5, "the halo tab reads the halo")
T.eq(w and w.hat(3), nil, "the halo tab is never one of the script's hats")
T.eq(w and w.hat(1), "h1")
genv.AtsukoAlign = nil
Spin.seen = nil
T.eq(A.api(), nil, "taking the halo off takes the tab away")

T.section("halo_spin: both tabs when you wear the star and the halo")
Star.want = { asset = Star.ASSET, mesh = "111", tex = "222" }
Star.mod = core.loadModule("star")
genv.AtsukoSpin(star, base)
genv.AtsukoSpin(halo, base)
local two = A.api()
T.ok(two ~= nil, "the window opens")
T.eq(two and two.tabs[#two.tabs], "Halo", "the Halo tab is last")
local names = {}
for _, n in ipairs(two and two.tabs or {}) do
	names[n] = true
end
T.ok(names.Star and names.Halo, "both the Star and the Halo get a tab")

T.section("halo_spin: the reanimates ask the hub")
local function has(path, needle)
	local ok, src = pcall(readsource, path)
	return ok and type(src) == "string" and string.find(src, needle, 1, true) ~= nil
end
T.ok(has("Reanimation/Hat/FDless.lua", "AtsukoSpin"), "FDless")
T.ok(has("Hub/Reanimate.lua", "AtsukoSpin"), "Script Reanimate")
