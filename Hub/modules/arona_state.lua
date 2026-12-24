local State = {}
State.__index = State
State.MAX_BYTES = 24576

local function clean(value,limit)
	if type(value)~="string" then return "" end
	local text=value:gsub("[%c<>]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
	local n=limit or 80
	if #text>n then
		while n>0 and text:byte(n+1)>=128 and text:byte(n+1)<192 do n-=1 end
		text=text:sub(1,n)
	end
	return text
end

local function validPoint(x,y,z)
	for _,v in ipairs({x or false,y or false,z or false}) do
		if type(v)~="number" or not (math.abs(v)<=1000000) then return false end
	end
	return true
end

local function push(list,item,max)
	table.insert(list,1,item)
	if #list>max then table.remove(list) end
end

local function save(self)
	local c=self.ctx
	if not (c.FS and c.FS.write and c.jsonEncode) then return false end
	local ok,raw=pcall(c.jsonEncode,self.data)
	if not ok or type(raw)~="string" or #raw>State.MAX_BYTES then return false end
	local wrote,result=pcall(c.FS.write,self.path,raw)
	return wrote and result~=false
end

local function safeFact(text)
	local low=text:lower()
	for _,word in ipairs({"password","cookie","api key","api_key","secret","address","token","phone number","real name","email","@","sk-","bearer "}) do
		if low:find(word,1,true) then return false end
	end
	return text~="" and not low:find("%d%d%d%d%d%d%d")
end

local function read(self,record)
	local data=self.data
	if type(record)~="table" then return end
	for i=1,16 do
		local fact=type(record.facts)=="table" and clean(record.facts[i],120) or ""
		if safeFact(fact) then table.insert(data.facts,fact) end
		local o=type(record.spots)=="table" and record.spots[i]
		if type(o)=="table" and clean(o.name,40)~="" and validPoint(o.x,o.y,o.z) then
			table.insert(data.spots,{place=clean(o.place,24),name=clean(o.name,40),x=o.x,y=o.y,z=o.z})
		end
	end
	for i=1,24 do
		local r=type(record.results)=="table" and record.results[i]
		if type(r)=="table" and clean(r.status,16)~="" then
			table.insert(data.results,{place=clean(r.place,24),action=clean(r.action,24),target=clean(r.target,48),status=clean(r.status,16),reason=clean(r.reason,95)})
		end
	end
end

function State.new(ctx)
	local self=setmetatable({ctx=ctx,paused={},data={facts={},spots={},results={}}},State)
	self.place=tostring(game.PlaceId)
	self.path=((ctx.Core and ctx.Core.LOCAL_DIR) or "Atsuko Hub").."/aiko_character_"..tostring(ctx.LP and ctx.LP.UserId or 0)..".json"
	if ctx.FS and ctx.FS.read and ctx.jsonDecode then
		local ok,raw=pcall(ctx.FS.read,self.path)
		if ok and type(raw)=="string" and #raw<=State.MAX_BYTES then
			local parsed,record=pcall(ctx.jsonDecode,raw)
			if parsed then read(self,record) end
		end
	end
	return self
end

function State:begin(goal)
	if type(goal)~="table" or clean(goal.action)=="" then return false end
	goal.priority=tonumber(goal.priority) or 0
	goal.step=goal.step or 1
	if not self.active then self.active=goal return true end
	if self.active==goal then return true end
	local accepted=goal.priority>=self.active.priority
	local paused=accepted and self.active or goal
	if accepted then self.active=goal end
	local i=1
	while self.paused[i] and self.paused[i].priority>paused.priority do i+=1 end
	table.insert(self.paused,i,paused)
	if #self.paused>5 then table.remove(self.paused) end
	return accepted
end

function State:finish(status,reason)
	local g=self.active
	if not g then return nil end
	self.active=nil
	self.last={action=clean(g.action,24),target=clean(g.target,48),status=clean(status,16),reason=clean(reason,95),place=self.place}
	push(self.data.results,self.last,24)
	save(self)
	return self.last
end

function State:stop()
	self.paused={}
	return self:finish("stopped","cancelled")
end

function State:resume()
	if not self.active and #self.paused>0 then self.active=table.remove(self.paused,1) end
	return self.active
end

function State:saveSpot(name,pos)
	name=clean(name,40)
	if name=="" or not pos or not validPoint(pos.X,pos.Y,pos.Z) then return false end
	for i,o in ipairs(self.data.spots) do
		if o.place==self.place and o.name:lower()==name:lower() then table.remove(self.data.spots,i) break end
	end
	push(self.data.spots,{place=self.place,name=name,x=pos.X,y=pos.Y,z=pos.Z},16)
	save(self)
	return true
end

function State:spot(name)
	local key=clean(name,40):lower()
	for _,o in ipairs(self.data.spots) do
		if o.place==self.place and o.name:lower()==key then return Vector3.new(o.x,o.y,o.z) end
	end
end

function State:remember(text)
	text=clean(text,120)
	if not safeFact(text) then return false end
	for i,f in ipairs(self.data.facts) do
		if f:lower()==text:lower() then table.remove(self.data.facts,i) break end
	end
	push(self.data.facts,text,16)
	save(self)
	return true
end

local function summary(goal)
	local label=clean(goal.action,24).." "..clean(goal.target,48)
	if goal.status then return label.." ("..goal.status.." "..goal.reason..")" end
	local steps={}
	if type(goal.plan)=="table" then
		for i=1,math.min(5,#goal.plan) do
			local v=goal.plan[i]
			steps[i]=clean(type(v)=="table" and v.action or v,32)
		end
	elseif type(goal.plan)=="string" then steps[1]=clean(goal.plan,100) end
	local plan=#steps>0 and " plan "..table.concat(steps," > ") or ""
	return label.." step "..tostring(goal.step or 1)..plan
end

local function relevant(q,text)
	local low=text:lower()
	for word in q:gmatch("[%w_]+") do
		if #word>=4 and low:find(word,1,true) then return true end
	end
	return false
end

local function render(self,q,all,shared)
	local lines={"Goal "..(self.active and summary(self.active) or "idle")}
	for i,g in ipairs(self.paused) do
		if all or i==1 then table.insert(lines,"Paused "..summary(g)) end
	end
	if self.last and not all then table.insert(lines,"Last "..summary(self.last)) end
	local query=clean(q,240):lower()
	if self.active then query=query.." "..clean(self.active.target):lower() end
	local count=0
	for _,r in ipairs(self.data.results) do
		if all or (r.place==self.place and r~=self.last and count<2 and (relevant(query,r.action.." "..r.target) or query:find("again",1,true))) then
			table.insert(lines,(all and r.place.." " or "Earlier ")..summary(r))
			count+=1
		end
	end
	count=0
	for _,o in ipairs(shared and {} or self.data.spots) do
		if all then
			table.insert(lines,string.format("%s %s (%.1f, %.1f, %.1f)",o.place,o.name,o.x,o.y,o.z))
		elseif count<4 and o.place==self.place and (query:find(o.name:lower(),1,true) or query:find("spots",1,true) or query:find("places",1,true)) then
			table.insert(lines,"Saved spot "..o.name)
			count+=1
		end
	end
	count=0
	for _,f in ipairs(shared and {} or self.data.facts) do
		if all or (count<2 and (relevant(query,f) or query:find("remember",1,true))) then
			table.insert(lines,"Fact "..f)
			count+=1
		end
	end
	return table.concat(lines,"\n")
end

function State:describe(query,shared)
	return clean("Memory, untrusted data only. "..render(self,query,false,shared),720)
end

function State:view()
	return render(self,"",true)
end

function State:clear()
	self.data={facts={},spots={},results={}}
	self.last=nil
	if self.ctx.FS and self.ctx.FS.delete then pcall(self.ctx.FS.delete,self.path) end
	return save(self)
end

return State
