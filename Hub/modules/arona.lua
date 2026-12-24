local Arona = {}
local profiles={
	arona1={name="Arona",units=38,bones=77,parts=513,closed="Head_Mouth_5",open="Head_Mouth_8"},
	deepseek1={name="Deepseek",units=48,bones=137,parts=851,closed="Head_Mouth_2",open="Head_Mouth_4"},
}
local tails={YuW=0,YuW2=1,YuW3=2,YuW4=3}
local emotes={wave="wave",dance="dance",sit="sit",jacks="jacks",["jumping jacks"]="jacks"}
local ctx, active
local up = Vector3.new(0,1,0)

function Arona.init(c)
	ctx = c
end

local ticket=0

function Arona.destroy()
	ticket+=1
	local s = active
	active = nil
	if ctx and ctx.Core.Arona == Arona then ctx.Core.Arona = nil end
	if not s then return end
	s.closed=true
	s.live.cancel(s)
	ctx.Core.characterMemory=nil
	if ctx.Core.Aiko and ctx.Core.Aiko.stopVoice then ctx.Core.Aiko.stopVoice() end
	if ctx.Bus then ctx.Bus.fire("aronaActivity") end
	if s.conn then s.conn:Disconnect() end
	if s.model then s.model:Destroy() end
end

local function characterHeight(char)
	local height = 5
	if char then
		local _,size = char:GetBoundingBox()
		height = math.max(height,size.Y)
		local root = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChildOfClass("Humanoid")
		if root and hum then
			height = math.max(height,root.Size.Y + 2*math.max(0,hum.HipHeight or 0))
		end
	end
	return math.clamp(height*1.22,7.5,24)
end

local function updateBubble(s)
	if not s.gui or not s.gui.Enabled then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local distance = (cam.CFrame.Position-s.gui.Adornee.Position).Magnitude
	local width = math.floor(math.min(282,cam.ViewportSize.X*0.85,282*18/math.max(1,distance))+0.5)
	if width==s.chatWidth then return end
	s.chatWidth = width
	local ratio = width/282
	s.chatScale.Scale = ratio
	s.gui.Size = UDim2.fromOffset(width,math.ceil(232*ratio))
end

local function bubble(s, head)
	local ui = ctx.UI
	local gui = ui.new("BillboardGui", {
		Name="AronaChat", Adornee=head, AlwaysOnTop=true, MaxDistance=65,
		Size=UDim2.fromOffset(282,232), StudsOffsetWorldSpace=up*((s.height or 7.5)*0.31), Enabled=false,
	},head)
	local canvas = ui.new("Frame", {
		Name="PixelBubble", BackgroundTransparency=1, Size=UDim2.fromOffset(282,116),
	},gui)
	s.chatScale = ui.new("UIScale",{Scale=1},canvas)
	local ink,white = Color3.fromRGB(12,17,25),Color3.fromRGB(255,255,255)
	local blue,cyan = Color3.fromRGB(10,89,151),Color3.fromRGB(88,207,246)
	local function block(x,y,w,h,color)
		ui.new("Frame",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
			BorderSizePixel=0,BackgroundColor3=color},canvas)
	end
	local function panel(i,c)
		block(i+6,i,270-2*i,98-2*i,c)
		block(i,i+6,282-2*i,86-2*i,c)
	end
	panel(0,ink)
	panel(3,cyan)
	panel(5,white)
	for i=0,2 do block(126+5*i,98+5*i,30-10*i,5,ink) end
	for i=0,2 do block(129+5*i,95+5*i,24-10*i,5,cyan) end
	block(131,92,20,5,white)
	block(136,97,10,5,white)
	block(15,14,9,9,blue)
	block(15,14,6,6,cyan)
	local function label(x,y,w,h,font,size,color)
		return ui.new("TextLabel",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
			Font=font,TextSize=size,BackgroundTransparency=1,TextColor3=color,
			TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,Text="",RichText=false,
			TextStrokeTransparency=1,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=2},canvas)
	end
	label(31,9,236,20,Enum.Font.Arcade,14,blue).Text="ARONA"
	s.text=label(14,29,254,61,Enum.Font.Code,15,ink)
	s.gui=gui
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

function Arona.say(text,private)
	local s = active
	if not s or not s.gui or type(text) ~= "string" then return false end
	text = text:gsub("%s+"," "):match("^%s*(.-)%s*$")
	if text == "" then return false end
	s.remaining = text
	showPage(s)
	if ctx.Bus then ctx.Bus.fire("aronaSpeech",text) end
	local ai=ctx.Core.Aiko
	if not private and ai and ai.speak and ctx.S and ctx.S.voiceBeta and ctx.S.voiceSpeak then
		pcall(ai.speak,text,{character=true})
	end
	return true
end

function Arona.describe()
	return active and active.brainModule.describe(active) or "I'm looking for solid ground."
end

function Arona.context(query)
	return active and active.live.context(active,query,false) or Arona.describe()
end

function Arona.cancel()
	if active then active.live.cancel(active) end
end

function Arona.observation(text)
	if active then return active.live.answer(active,text,false) end
end

function Arona.actions(list,goal)
	if not active then return 0,"Character is off." end
	return active.live.actions(active,list,goal,false)
end

function Arona.session()
	return active and active.generation
end

function Arona.setExplore(enabled)
	ctx.Core.aronaExplore=enabled
	if active then
		Arona.cancel()
		active.hold=false
		if not active.jumpPhase then active.nav=nil end
	end
	ctx.Bus.fire("aronaPrefs")
end

function Arona.recall()
	local s=active
	if not s then return end
	Arona.setExplore(false)
	s.nav,s.pos,s.jumpPhase,s.requestJump=nil,nil,nil,nil
	if not s.busy then Arona.say("I'm back! I'll follow you.") end
end

function Arona.whisper(text)
	if not ctx.Core.canUse("ysm") then return false,"Owner or tester access required" end
	local s=active
	if not s then return false,"Turn on AI Character first" end
	if type(text)~="string" or #text>600 then return false,"Use a shorter message." end
	local action=emotes[text:lower():match("^%s*(.-)%s*$")]
	if action and s.skin=="deepseek1" then
		if s.motion and s.motion~="idle" then return false,"Tell me to stay first so I can do that." end
		s.emote,s.emoteAt=action,s.time
		return Arona.say("Okay!",true)
	end
	local reply=s.live.answer(s,text,true)
	return Arona.say(reply,true)
end

local function point(p,scale)
	return CFrame.new(p[1]*scale,p[2]*scale,p[3]*scale)
end

local function angle(x,y,z)
	return CFrame.Angles(0,0,math.rad(-z))*CFrame.Angles(0,math.rad(y),0)*CFrame.Angles(math.rad(-x),0,0)
end

local function build(s,data)
	local profile=profiles[data.skin]
	assert(profile and #data.bones==profile.bones,"Wrong character data")
	s.skin,s.profile=data.skin,profile
	local scale=s.height/profile.units
	s.scale=scale
	s.model = Instance.new("Model")
	s.model.Name = profile.name
	local eyes = {Eyelid=true}
	for _,item in ipairs(data.bones) do
		local name,parent,pivot,rest,boxes = table.unpack(item)
		if eyes[parent] then eyes[name] = true end
		local bone = {name=name,parent=parent,at=point(pivot,scale),rest=rest,first=#s.parts+1,offsets={},eye=eyes[name]}
		bone.inverse = bone.at:Inverse()
		s.bones[#s.bones+1] = bone
		for _,box in ipairs(boxes) do
			assert(#s.parts<profile.parts,"Unexpected part count")
			local center,size,q,r,rgb,detail = table.unpack(box)
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow = true,false,false,false,false
			p.Material = name=="bone9" and Enum.Material.Neon or Enum.Material.SmoothPlastic
			p.Color = Color3.fromRGB(table.unpack(rgb))
			p.Size = Vector3.new(table.unpack(size))*scale
			p.Parent = s.model
			s.parts[#s.parts+1] = p
			local at = point(q,scale)
			local offset = at*angle(table.unpack(r))*at:Inverse()*point(center,scale)
			if detail then offset *= point(detail,scale) end
			bone.offsets[#bone.offsets+1] = offset
			if not s.remote and name=="Head" and not s.gui then bubble(s,p) end
		end
	end
	assert(#s.parts==profile.parts and (s.remote or s.gui),"Incomplete character data")
end

local function resize(s,height)
	local ratio=height/s.height
	local function scaled(cf)
		return cf + cf.Position*(ratio-1)
	end
	for _,b in ipairs(s.bones) do
		b.at=scaled(b.at)
		b.inverse=b.at:Inverse()
		for i,offset in ipairs(b.offsets) do
			b.offsets[i]=scaled(offset)
		end
	end
	for _,part in ipairs(s.parts) do part.Size=part.Size*ratio end
	s.height,s.scale=height,height/s.profile.units
	if s.gui then s.gui.StudsOffsetWorldSpace=up*(height*0.31) end
end

local function pose(s,motion,dt)
	local scale=s.scale
	local clip=s.clips[motion] or s.clips.run
	local phase=motion=="jump" and (s.jumpPhase or 0)*clip[1] or s.time%clip[1]
	if s.emoteAt and s.emote==motion then phase=s.time-s.emoteAt end
	local blend=1-math.exp(-dt*(motion=="jump" and 23 or 16))
	local tx,ty,tz=s.sample(clip[3],phase)
	local heading=math.atan2(s.face.X,s.face.Z)
	if s.heading then
		local delta=(heading-s.heading+math.pi)%(2*math.pi)-math.pi
		heading=s.heading+math.clamp(delta,-dt*7,dt*7)
	end
	s.heading=heading
	local facing=Vector3.new(math.sin(heading),0,math.cos(heading))
	local at=CFrame.lookAt(s.pos,s.pos+facing)*CFrame.new(-tx*scale,ty*scale,tz*scale)
	s.transforms[""]=at
	local chatting=s.time<s.untilAt
	if s.gui then s.gui.Enabled=chatting end
	local open=chatting and not s.busy and math.sin(15*s.time)>0
	for _,b in ipairs(s.bones) do
		local n,r=b.name,b.rest
		local x,y,z=s.sample(clip[2][n],phase)
		if tails[n] then
			local i=tails[n]
			y+=(i==0 and 10 or 7.5)*math.cos(s.time*3.77-math.rad(50*i))
		end
		if n=="Head" then
			if motion=="idle" and not chatting then
				y+=math.sin(s.time*1.8)*12
				x+=math.sin(s.time*1.3)*3
			end
			x+=chatting and math.sin(7*s.time)*3 or 0
			z+=s.busy and 9 or 0
		end
		if b.x then
			x,y,z=b.x+(x-b.x)*blend,b.y+(y-b.y)*blend,b.z+(z-b.z)*blend
		end
		b.x,b.y,b.z=x,y,z
		local parent=s.transforms[b.parent]
		if clip[4] and clip[4][n] then
			local dx,dy,dz=s.sample(clip[4][n],phase)
			parent*=CFrame.new(-dx*scale,dy*scale,dz*scale)
		end
		local cf=parent*b.at*angle(x+r[1],y+r[2],z+r[3])*b.inverse
		if n=="Mouth2" or (s.skin=="deepseek1" and n=="Mouth") then cf*=CFrame.new(0,0,-1.02*scale) end
		s.transforms[n]=cf
		local hide=(b.eye and s.time%3.7>3.56) or (n==s.profile.closed and open) or (n==s.profile.open and not open)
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
		if s.char then Arona.cancel() s.senses=nil s.hold=false end
		s.params.FilterDescendantsInstances={s.model,char}
		s.char,s.pos,s.nav,s.jumpPhase,s.measureAt=char,nil,nil,nil,0
	end
	if root and s.time>=(s.measureAt or 0) then
		s.measureAt=s.time+2
		local height=characterHeight(char)
		if math.abs(height-s.height)>0.35 then resize(s,height) end
	end
	s.live.step(s,root,dt)
	s.brainModule.advance(s,ctx)
	local motion=root and s.navigation.step(s,root,dt,ctx.Core.aronaExplore)
	if not motion then
		if ctx.Bus and s.model.Parent then ctx.Bus.fire("aronaActivity",nil,"waiting for ground to load") end
		s.model.Parent=nil
		return
	end
	if s.emote then
		if motion=="idle" and s.time-s.emoteAt<s.clips[s.emote][1] then
			motion=s.emote
		else
			s.emote,s.emoteAt=nil,nil
		end
	end
	s.motion=motion
	if ctx.Bus and s.time>=(s.nextStatus or 0) then
		s.nextStatus=s.time+1
		ctx.Bus.fire("aronaActivity",math.floor((s.pos-root.Position).Magnitude+0.5),s.search and ("looking for "..s.search.kind) or s.intent)
	end
	s.brainModule.tick(s,ctx,function(line) Arona.say(line,s.private) end)
	s.live.after(s)
	pose(s,motion,dt)
	if s.gui.Enabled then updateBubble(s) end
end

function Arona.snapshot(root)
	local s=active
	if not root or not s or not s.pos or not s.model.Parent then return end
	local d=s.pos-root.Position
	if d.Magnitude>4096 then return end
	return {k="pose",skin=s.skin,x=d.X,y=d.Y,z=d.Z,fx=s.face.X,fz=s.face.Z,m=s.motion,h=s.height,j=s.jumpPhase}
end

function Arona.replica(data,sample,height)
	if not ctx.Core.canUse("ysm") then return nil end
	local s={remote=true,height=height or 7.5,sample=sample,parts={},bones={},frames={},transforms={},time=0,untilAt=0,clips=data.clips}
	local ok,err=pcall(build,s,data)
	if not ok then
		if s.model then s.model:Destroy() end
		error(err)
	end
	return {
		move=function(pos,face,motion,dt,jumpPhase,height)
			if height and math.abs(height-s.height)>0.35 then resize(s,height) end
			if s.motion~=motion then
				s.motion=motion
				if emotes[motion] then s.emote,s.emoteAt=motion,s.time else s.emote,s.emoteAt=nil,nil end
			end
			s.jumpPhase=jumpPhase
			s.time+=dt
			local t=math.min(1,dt*12)
			s.pos=s.pos and (s.pos-pos).Magnitude<10 and s.pos:Lerp(pos,t) or pos
			s.face=face
			pose(s,motion,dt)
		end,
		destroy=function() s.model:Destroy() end,
	}
end

local cachedSkin={}

function Arona.skin(id)
	if not ctx.Core.canUse("ysm") then return nil,"Owner or tester access required" end
	id=id or ctx.Core.characterSkin or "arona1"
	local profile=profiles[id]
	if not profile then return nil,"Unknown character" end
	if cachedSkin[id] then return cachedSkin[id] end
	local file=profile.name:lower()..".json"
	local raw,err=ctx.Core.fileSource("Hub/characters/"..file,false)
	if not raw and id=="arona1" then raw=ctx.Core.aronaData end
	if not raw then raw=ctx.FS.read(ctx.Core.LOCAL_DIR.."/"..file) end
	if not raw then return nil,err or profile.name.." could not load. Check your connection and retry." end
	if #raw>150000 then return nil,"Unexpected skin file size" end
	local ok,data=pcall(ctx.jsonDecode,raw)
	if not ok or type(data)~="table" or data.skin~=id or type(data.clips)~="table"
		or type(data.bones)~="table" or #data.bones~=profile.bones then return nil,"Invalid character model" end
	cachedSkin[id]=raw
	return raw
end

function Arona.start()
	local raw,why=Arona.skin()
	if not raw then return false,why end
	Arona.destroy()
	local mine=ticket
	local rig,err=ctx.Core.loadModule("rabbit",true)
	if not rig then return false,err end
	local navigation,navErr=ctx.Core.loadModule("arona_nav",true)
	if not navigation then return false,navErr end
	local mind,mindErr=ctx.Core.loadModule("arona_mind",true)
	if not mind then return false,mindErr end
	local live,liveErr=ctx.Core.loadModule("arona_live",true)
	if not live then return false,liveErr end
	if ctx.HUB and not ctx.HUB.alive then return false,"Hub closed" end
	if active then return true end
	local s={
		height=characterHeight(ctx.LP.Character),navigation=navigation,brainModule=mind,
		sample=rig.sample,parts={},bones={},frames={},transforms={},time=0,elapsed=0,
		face=Vector3.new(0,0,-1),params=RaycastParams.new(),
	}
	s.live=live
	local ready,reason=live.initBody(s,ctx,Arona.say)
	if not ready then return false,reason end
	if ticket~=mine then return false,"Cancelled" end
	if active then return true end
	if ctx.HUB and not ctx.HUB.alive then return false,"Hub closed" end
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
	ctx.Core.characterMemory=s.memory
	local ai=ctx.Core.Aiko
	if ai and ai.disconnectVoice then ai.disconnectVoice() end
	if ai and ai.stopVoice then ai.stopVoice() end
	Arona.say("Hi! Type /w "..s.profile.name.." in Hub Chat to whisper to me.",true)
	s.conn=ctx.RunService.Heartbeat:Connect(function(dt)
		local good,msg=pcall(frame,s,dt)
		if not good and active==s then
			Arona.destroy()
			ctx.Cmd.set("arona",false,nil,true)
			ctx.notify(s.profile.name,tostring(msg),"error")
		end
	end)
	return true
end

return Arona
