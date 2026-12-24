local Arona = {}
local ctx, active
local up = Vector3.new(0,1,0)
local scale = 0.11

function Arona.init(c)
	ctx = c
end

function Arona.destroy()
	local s = active
	active = nil
	if ctx and ctx.Core.Arona == Arona then ctx.Core.Arona = nil end
	if not s then return end
	if s.conn then s.conn:Disconnect() end
	if s.model then s.model:Destroy() end
end

local function bubble(s, head)
	local ui = ctx.UI
	local gui = ui.new("BillboardGui", {
		Name = "AronaChat", Adornee = head, AlwaysOnTop = true, MaxDistance = 70,
		Size = UDim2.fromOffset(282,116), StudsOffsetWorldSpace = up * 2.35, Enabled = false,
	}, head)
	local dark, face, border = Color3.fromRGB(10,16,32), Color3.fromRGB(24,35,56), Color3.fromRGB(130,223,255)
	local function block(x,y,w,h,color)
		ui.new("Frame", {Position=UDim2.fromOffset(x,y), Size=UDim2.fromOffset(w,h),
			BorderSizePixel=0, BackgroundColor3=color},gui)
	end
	local function panel(i,c)
		block(i+6,i,270-2*i,98-2*i,c)
		block(i,i+6,282-2*i,86-2*i,c)
	end
	panel(0,dark)
	panel(3,border)
	panel(5,face)
	for i=0,2 do
		block(126+5*i,98+5*i,30-10*i,5,dark)
		block(129+5*i,95+5*i,24-10*i,5,border)
	end
	local function label(y,h,font,size,color)
		return ui.new("TextLabel",{Position=UDim2.fromOffset(14,y),Size=UDim2.fromOffset(254,h),
			Font=font, TextSize=size, BackgroundTransparency=1, TextColor3=color,
			TextXAlignment=Enum.TextXAlignment.Left, TextWrapped=true, Text="", RichText=false,
			TextStrokeTransparency=0.4, TextTruncate=Enum.TextTruncate.AtEnd, ZIndex=2},gui)
	end
	label(9,20,Enum.Font.Arcade,14,border).Text = "ARONA"
	s.text = label(29,61,Enum.Font.Code,15,Color3.new(1,1,1))
	s.gui = gui
end

local function showPage(s)
	local text = s.remaining
	local cut = utf8.offset(text, 73)
	if cut and cut <= #text then
		local prefix = text:sub(1,cut-1)
		local space = prefix:match(".*()%s")
		if space and space > #prefix/2 then cut = space end
		s.text.Text = text:sub(1,cut-1) .. "..."
		s.remaining = text:sub(cut):gsub("^%s+", "")
	else
		s.text.Text, s.remaining = text, ""
	end
	s.untilAt = s.time + math.clamp(3 + #s.text.Text / 13,4,10)
	s.gui.Enabled = true
end

function Arona.say(text)
	local s = active
	if not s or not s.gui or type(text) ~= "string" then return false end
	text = text:gsub("%s+"," "):match("^%s*(.-)%s*$")
	if text == "" then return false end
	s.remaining = text
	showPage(s)
	return true
end

function Arona.describe()
	local s = active
	if not s or not s.pos then return "I'm looking for solid ground." end
	local wall = workspace:Raycast(s.pos+up*2.5,s.face*8,s.params)
	local path = wall and ("There's a " .. string.lower(wall.Material.Name) .. " obstacle ahead.") or "The way ahead looks clear."
	return "I'm on " .. s.surface .. ". " .. path
end

function Arona.observation(text)
	local q = string.lower(text)
	if q:find("what do you see",1,true) or q:find("look around",1,true) or q:find("where are you",1,true) then
		return Arona.describe()
	end
end

function Arona.ask(text)
	if not ctx.Core.canUse("ysm") then return false,"Owner or tester access required" end
	local s = active
	if not s then return false, "Turn on Arona first" end
	if not text or text == "" then return false, "Use askarona followed by a question" end
	if s.busy then return false, "Arona is thinking" end
	local observation = Arona.observation(text)
	if observation then return Arona.say(observation) end
	s.busy = true
	Arona.say("Thinking...")
	task.spawn(function()
		local ok, answer, actions = pcall(function()
			local ai = ctx.Core.aiko()
			if ai then return ai.reply(text,{exec=false, source="arona"}) end
		end)
		if active ~= s then return end
		s.busy = false
		if not ok or not answer then
			Arona.say("I couldn't get an answer. Try asking what I see.")
		elseif type(actions) == "table" and #actions > 0 then
			Arona.say("I can chat here. Use the command bar for actions.")
		else
			Arona.say(answer)
		end
	end)
	return true
end

local function point(p)
	return CFrame.new(p[1]*scale,p[2]*scale,p[3]*scale)
end

local function angle(x,y,z)
	return CFrame.Angles(0,0,math.rad(-z))*CFrame.Angles(0,math.rad(y),0)*CFrame.Angles(math.rad(-x),0,0)
end

local function build(s,data)
	assert(data.skin=="arona1" and #data.bones==77,"Wrong Arona skin data")
	s.model = Instance.new("Model")
	s.model.Name = "Arona"
	local eyes = {Eyelid=true}
	for _,item in ipairs(data.bones) do
		local name,parent,pivot,rest,boxes = table.unpack(item)
		if eyes[parent] then eyes[name] = true end
		local bone = {name=name,parent=parent,at=point(pivot),rest=rest,first=#s.parts+1,offsets={},eye=eyes[name]}
		bone.inverse = bone.at:Inverse()
		s.bones[#s.bones+1] = bone
		for _,box in ipairs(boxes) do
			assert(#s.parts<513,"Unexpected part count")
			local center,size,q,r,rgb,detail = table.unpack(box)
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow = true,false,false,false,false
			p.Material = name=="bone9" and Enum.Material.Neon or Enum.Material.SmoothPlastic
			p.Color = Color3.fromRGB(table.unpack(rgb))
			p.Size = Vector3.new(table.unpack(size))*scale
			p.Parent = s.model
			s.parts[#s.parts+1] = p
			local at = point(q)
			local offset = at*angle(table.unpack(r))*at:Inverse()*point(center)
			if detail then offset *= point(detail) end
			bone.offsets[#bone.offsets+1] = offset
			if not s.remote and name=="Head" and not s.gui then bubble(s,p) end
		end
	end
	assert(#s.parts==513 and (s.remote or s.gui),"Incomplete Arona data")
end

local function ground(s,point)
	local hit = workspace:Raycast(point+up*2, -up*6, s.params)
	if hit and hit.Normal.Y >= 0.68 and hit.Material ~= Enum.Material.Water then return hit end
end

local function clear(s,from,direction)
	return not workspace:Blockcast(CFrame.new(from+up*2.55),Vector3.new(1.25,3.35,1.25),direction,s.params)
end

local function material(hit)
	return string.lower(hit.Material.Name)
end

local function navigate(s,root,dt)
	local center = root.Position
	if not s.pos or (center-s.pos).Magnitude>36 then
		local hit = ground(s,(root.CFrame*CFrame.new(3,-2,2)).Position) or ground(s,center-up*2)
		if not hit then s.pos=nil return end
		s.pos,s.surface,s.goal,s.plan = hit.Position,material(hit),nil,0
	end
	local follow = (center-s.pos).Magnitude>12 or not ctx.Core.aronaExplore
	if follow ~= s.follow then s.goal,s.plan,s.follow = nil,0,follow end
	if s.time>=s.plan then
		s.plan = s.time + (follow and 0.5 or 3+math.random()*2)
		local aim = (root.CFrame*CFrame.new(2.7,0,2)).Position
		s.goal = nil
		for i=1,6 do
			local a = math.random()*math.pi*2
			local goal = follow and aim or center+Vector3.new(math.cos(a),0,math.sin(a))*math.random(4,9)
			local path = Vector3.new(goal.X-s.pos.X,0,goal.Z-s.pos.Z)
			if path.Magnitude < 0.7 then break end
			local step = path.Unit * math.min(path.Magnitude,5)
			local hit = ground(s,s.pos+step)
			if hit and math.abs(hit.Position.Y-s.pos.Y)<1.5 and clear(s,s.pos,step) then
				s.goal=goal
				break
			end
			if follow then break end
		end
	end
	local moving = false
	if s.goal then
		local path=Vector3.new(s.goal.X-s.pos.X,0,s.goal.Z-s.pos.Z)
		if path.Magnitude>0.35 then
			local step=path.Unit*math.min(path.Magnitude,(follow and 9 or 4)*dt)
			local hit=ground(s,s.pos+step)
			if hit and math.abs(hit.Position.Y-s.pos.Y)<0.85 and clear(s,s.pos,step) then
				s.pos,s.surface,s.face=hit.Position,material(hit),path.Unit
				moving=true
			else
				s.goal=nil
			end
		else
			s.goal=nil
		end
	end
	if not moving then
		local hit=ground(s,s.pos)
		if not hit then s.pos=nil return end
		s.pos,s.surface=hit.Position,material(hit)
		local toward=Vector3.new(center.X-s.pos.X,0,center.Z-s.pos.Z)
		if toward.Magnitude>0.1 then s.face=toward.Unit end
	end
	if s.time>s.comment and not s.busy and s.time>s.untilAt then
		s.comment=s.time+35
		local observation=Arona.describe()
		if observation~=s.lastComment then
			s.lastComment=observation
			Arona.say(observation)
		end
	end
	return moving and (follow and "run" or "walk") or "idle"
end

local function pose(s,motion)
	local clip=s.clips[motion]
	local phase=s.time%clip[1]
	local tx,ty,tz=s.sample(clip[3],phase)
	local at=CFrame.lookAt(s.pos,s.pos+s.face)*CFrame.new(-tx*scale,ty*scale,tz*scale)
	s.transforms[""]=at
	local chatting=s.time<s.untilAt
	if s.gui then s.gui.Enabled=chatting end
	local open=chatting and not s.busy and math.sin(15*s.time)>0
	for _,b in ipairs(s.bones) do
		local n,r=b.name,b.rest
		local x,y,z=s.sample(clip[2][n],phase)
		if n=="Head" then
			x+=chatting and math.sin(7*s.time)*3 or 0
			z+=s.busy and 9 or 0
		end
		local cf=s.transforms[b.parent]*b.at*angle(x+r[1],y+r[2],z+r[3])*b.inverse
		if n=="Mouth2" then cf*=CFrame.new(0,0,-1.02*scale) end
		s.transforms[n]=cf
		local hide=(b.eye and s.time%3.7>3.56) or (n=="Head_Mouth_5" and open) or (n=="Head_Mouth_8" and not open)
		local alpha=hide and 1 or 0
		for j,offset in ipairs(b.offsets) do
			local i=b.first+j-1
			s.frames[i]=cf*offset
			if s.parts[i].Transparency~=alpha then s.parts[i].Transparency=alpha end
		end
	end
	if not s.model.Parent then s.model.Parent=workspace end
	workspace:BulkMoveTo(s.parts,s.frames,Enum.BulkMoveMode.FireCFrameChanged)
end

local function frame(s,dt)
	s.elapsed += dt
	if s.elapsed<1/24 then return end
	dt=math.min(s.elapsed,0.1)
	s.time+=s.elapsed
	s.elapsed=0
	if s.time>=s.untilAt and s.remaining~="" then showPage(s) end
	local char=ctx.LP.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	if s.char~=char then
		s.params.FilterDescendantsInstances={s.model,char}
		s.char,s.pos=char,nil
	end
	local motion=root and navigate(s,root,dt)
	if not motion then s.model.Parent=nil return end
	s.motion=motion
	pose(s,motion)
end

function Arona.snapshot(root)
	local s=active
	if not root or not s or not s.pos or not s.model.Parent then return end
	local d=s.pos-root.Position
	if d.Magnitude>40 then return end
	return {k="pose",skin="arona1",x=d.X,y=d.Y,z=d.Z,fx=s.face.X,fz=s.face.Z,m=s.motion}
end

function Arona.replica(data,sample)
	if not ctx.Core.canUse("ysm") then return nil end
	local s={remote=true,sample=sample,parts={},bones={},frames={},transforms={},time=0,untilAt=0,clips=data.clips}
	local ok,err=pcall(build,s,data)
	if not ok then
		if s.model then s.model:Destroy() end
		error(err)
	end
	return {
		move=function(pos,face,motion,dt)
			s.time+=dt
			local t=math.min(1,dt*12)
			s.pos=s.pos and (s.pos-pos).Magnitude<10 and s.pos:Lerp(pos,t) or pos
			s.face=face
			pose(s,motion)
		end,
		destroy=function() s.model:Destroy() end,
	}
end

local cachedSkin

function Arona.skin()
	if not ctx.Core.canUse("ysm") then return nil,"Owner or tester access required" end
	if cachedSkin then return cachedSkin end
	local raw,err=ctx.Core.fileSource("Hub/characters/arona.json",false)
	if not raw then raw=ctx.Core.aronaData or ctx.FS.read(ctx.Core.LOCAL_DIR.."/arona.json") end
	if not raw then return nil,err or "Arona could not load. Check your connection and retry." end
	if #raw>150000 then return nil,"Unexpected skin file size" end
	local ok,data=pcall(ctx.jsonDecode,raw)
	if not ok or type(data)~="table" or data.skin~="arona1" or type(data.clips)~="table"
		or type(data.bones)~="table" or #data.bones~=77 then return nil,"Invalid Arona model" end
	cachedSkin=raw
	return raw
end

function Arona.start()
	local raw,why=Arona.skin()
	if not raw then return false,why end
	Arona.destroy()
	local rig,err=ctx.Core.loadModule("rabbit",true)
	if not rig then return false,err end
	local s={sample=rig.sample,parts={},bones={},frames={},transforms={},time=0,elapsed=0,face=Vector3.new(0,0,-1),comment=17,params=RaycastParams.new()}
	s.params.FilterType=Enum.RaycastFilterType.Exclude
	s.params.RespectCanCollide=true
	active=s
	local ok,why=pcall(function()
		local data=ctx.jsonDecode(raw)
		s.clips=data.clips
		build(s,data)
	end)
	if not ok then Arona.destroy() return false,tostring(why) end
	ctx.Core.Arona=Arona
	local ai=ctx.Core.Aiko
	if ai and ai.disconnectVoice then ai.disconnectVoice() end
	if ai and ai.stopVoice then ai.stopVoice() end
	Arona.say("Hi! I'm Arona. Ask me what I see!")
	s.conn=ctx.RunService.Heartbeat:Connect(function(dt)
		local good,msg=pcall(frame,s,dt)
		if not good and active==s then
			Arona.destroy()
			ctx.Cmd.set("arona",false,nil,true)
			ctx.notify("Arona",tostring(msg),"error")
		end
	end)
	return true
end

return Arona
