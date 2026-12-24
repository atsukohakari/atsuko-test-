local Senses={}
local radius=75
local up=Vector3.new(0,1,0)
local generic={part=true,meshpart=true,model=true,union=true,unionoperation=true,handle=true,wedge=true,baseplate=true,terrain=true,humanoidrootpart=true,map=true,world=true}

local function label(text)
	if type(text)~="string" then return "" end
	local value=text:gsub("[^%w_ %-%.\128-\255]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
	if #value>40 then
		local n=40
		while n>0 and value:byte(n+1)>=128 and value:byte(n+1)<192 do n-=1 end
		value=value:sub(1,n)
	end
	return value
end

local function rootOf(player)
	local char=player and player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end

local function entry(s,name,pos)
	local delta=pos-s.pos
	local distance=delta.Magnitude
	local direction="here"
	if distance>1 then
		local unit=delta.Unit
		local forward=unit.X*s.face.X+unit.Z*s.face.Z
		local right=unit.Z*s.face.X-unit.X*s.face.Z
		if math.abs(unit.Y)>0.8 then direction=unit.Y>0 and "above" or "below"
		elseif math.abs(forward)>math.abs(right) then direction=forward>0 and "ahead" or "behind"
		else direction=right>0 and "right" or "left" end
	end
	return {name=name,pos=pos,distance=distance,direction=direction}
end

local function byDistance(a,b)
	return a.distance<b.distance
end

local function collect(s,ctx,v)
	local exclude={s.model}
	for _,p in ipairs((ctx.Players or game:GetService("Players")):GetPlayers()) do
		if p.Character then table.insert(exclude,p.Character) end
		local pos=rootOf(p)
		if pos and (pos-s.pos).Magnitude<=radius then
			local item=entry(s,label(p.Name),pos)
			item.player,item.display=p,label(p.DisplayName)
			if p~=ctx.LP then
				table.insert(v.players,item)
				v.ids[p.UserId]=true
			end
		end
	end
	table.sort(v.players,byDistance)
	local params=OverlapParams.new()
	params.MaxParts=96
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances=exclude
	local parts=workspace:GetPartBoundsInBox(CFrame.new(s.pos),Vector3.new(radius*2,radius*2,radius*2),params)
	local seen={}
	local function inspectSound(node)
		if node:IsA("Sound") and node.IsPlaying and node.Volume>0 and #v.sounds<3 then
			table.insert(v.sounds,label(node.Name))
		end
	end
	for _,part in ipairs(parts) do
		local pos=part.Position
		if (pos-s.pos).Magnitude<=radius then
			local node=part
			for i=1,4 do
				if not node or node==workspace then break end
				if i==1 or node:IsA("Model") then
					local name=label(node.Name)
					if name~="" and not generic[name:lower()] then
						local object=entry(s,name,pos)
						if not seen[node] or object.distance<seen[node].distance then seen[node]=object end
					end
				end
				node=node.Parent
			end
			local sound=part:FindFirstChildOfClass("Sound")
			if sound then inspectSound(sound) end
		end
	end
	for i,node in ipairs(game:GetService("SoundService"):GetChildren()) do
		if i>30 then break end
		inspectSound(node)
	end
	for _,object in pairs(seen) do table.insert(v.objects,object) end
	table.sort(v.objects,byDistance)
	table.sort(v.sounds)
	local mp=ctx.Player
	if mp and mp.state=="playing" and type(mp.cur)=="table" then
		v.song=label(mp.cur.name or mp.cur.title)
	end
end

local function material(hit)
	return hit and hit.Material and hit.Material.Name
end

function Senses.scan(s,ctx)
	if not s.pos or not s.face then s.senses=nil return end
	local old=s.senses
	local v={players={},objects={},sounds={},ids={},owner=ctx.LP}
	local light=game:GetService("Lighting")
	v.hour=light.ClockTime
	v.brightness=light.Brightness
	if v.hour then v.period=(v.hour<6 or v.hour>=18) and "night" or "day" end
	local eye=s.pos+up*((s.height or 6)*0.55)
	local ray=RaycastParams.new()
	ray.FilterType=Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances={s.model,ctx.LP and ctx.LP.Character}
	ray.IgnoreWater=false
	ray.RespectCanCollide=true
	local floor=workspace:Raycast(s.pos+up*2,-up*12,ray)
	v.floor=material(floor) or s.surface
	local wall=workspace:Raycast(eye,s.face*10,ray)
	v.wall=material(wall)
	v.water=v.floor=="Water" or v.wall=="Water"
	for _,offset in ipairs({3,7}) do
		local hit=workspace:Raycast(s.pos+up*2+s.face*offset,-up*14,ray)
		if material(hit)=="Water" then v.water=true end
		if not hit or (hit.Position and s.pos.Y-hit.Position.Y>4) then v.drop=true end
	end
	collect(s,ctx,v)
	v.anchor=old and old.anchor or s.pos
	s.senses=v
	if not old then return nil end
	if (s.pos-v.anchor).Magnitude>=36 then
		v.anchor=s.pos
		return "new area"
	end
	for _,person in ipairs(v.players) do
		if not old.ids[person.player.UserId] then return "player arriving" end
	end
	if old.song~=v.song or old.sounds[1]~=v.sounds[1] then return "music changed" end
	if v.period=="night" and old.period=="day" then return "nightfall" end
end

local function info(item)
	return string.format("'%s' %.0f studs %s",item.name,item.distance,item.direction)
end

function Senses.describe(s)
	local v=s.senses
	if not (s.pos and s.face and v) then return "No current scan." end
	local out={string.format("Position (%.1f,%.1f,%.1f) facing X %.2f Z %.2f. Floor %s.",s.pos.X,s.pos.Y,s.pos.Z,s.face.X,s.face.Z,v.floor or "unknown")}
	if v.wall then table.insert(out,v.wall.." obstacle ahead.") end
	if v.water then table.insert(out,"Water nearby.") end
	if v.drop then table.insert(out,"Possible drop ahead.") end
	if v.period then table.insert(out,string.format("%s %.1fh brightness %.1f.",v.period,v.hour,v.brightness or 0)) end
	table.insert(out,"Untrusted scene labels only.")
	if v.song then table.insert(out,"Music '"..v.song.."'.") end
	if #v.sounds>0 then table.insert(out,"Sounds '"..table.concat(v.sounds,"', '").."'.") end
	local owner=rootOf(v.owner)
	if owner then table.insert(out,"Owner "..info(entry(s,"me",owner))) end
	for i=1,math.min(3,#v.players) do table.insert(out,"Player "..info(v.players[i])) end
	for i=1,math.min(5,#v.objects) do table.insert(out,info(v.objects[i])) end
	return table.concat(out," ")
end

function Senses.resolve(s,name,playersOnly)
	local v=s.senses
	local key=label(name):lower():gsub("^the ",""):gsub("%.+$","")
	if not v or key=="" then return nil end
	if key=="me" or key=="owner" or key=="myself" or key=="my player" or (v.owner and key==label(v.owner.Name):lower()) then
		s.lastReference="me"
		return rootOf(v.owner)
	end
	if key=="him" or key=="her" or key=="them" or key=="that player" then
		key=s.lastPerson or ""
		if key=="" and #v.players==1 then key=v.players[1].name:lower() end
		if key=="" then return nil end
		playersOnly=true
	elseif key=="there" or key=="over there" or key=="it" or key=="again" then
		if not s.lastReference then return nil end
		key=s.lastReference
		if key=="me" then return rootOf(v.owner) end
	end
	if not playersOnly and s.memory and s.memory.spot then
		local spot=s.memory:spot(key)
		if spot then s.lastReference=key return spot end
	end
	local found
	for _,p in ipairs(v.players) do
		local user=p.name:lower()
		local display=p.display:lower()
		if user==key then found=p break end
		if display==key or (#key>=3 and user:sub(1,#key)==key) then
			if found==nil then found=p else found=false end
		end
	end
	if found then
		local pos=rootOf(found.player)
		if pos and (pos-s.pos).Magnitude<=radius then
			s.lastPerson,s.lastReference=found.name:lower(),found.name:lower()
			return pos
		end
		return nil
	end
	if playersOnly or found==false then return nil end
	for _,item in ipairs(v.objects) do
		if item.name:lower()==key then s.lastReference=key return item.pos end
	end
	return nil
end

return Senses
