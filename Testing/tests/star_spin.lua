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
