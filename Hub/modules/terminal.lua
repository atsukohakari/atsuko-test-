local Module = {}

local function lower(s)
	return string.lower(tostring(s or ""))
end

local function trim(s)
	return (string.gsub(string.gsub(tostring(s or ""), "^%s+", ""), "%s+$", ""))
end

function Module.nameOf(def)
	local n = def.name
	if type(n) == "string" and n ~= "" then
		return n
	end
	return tostring(def.id)
end

function Module.words(query, prefix)
	local q = lower(trim(query))
	if type(prefix) == "string" and prefix ~= "" and string.sub(q, 1, #prefix) == lower(prefix) then
		q = string.sub(q, #prefix + 1)
	end
	local out = {}
	for w in string.gmatch(q, "%S+") do
		out[#out + 1] = w
	end
	return out
end

function Module.haystack(entry)
	if entry.hay then
		return entry.hay
	end
	local def = entry.def
	local parts = { lower(Module.nameOf(def)), lower(def.id) }
	for _, a in ipairs(def.aliases or {}) do
		parts[#parts + 1] = lower(a)
	end
	for _, a in ipairs(def.offNames or {}) do
		parts[#parts + 1] = lower(a)
	end
	parts[#parts + 1] = lower(def.desc)
	entry.hay = table.concat(parts, "\n")
	return entry.hay
end

function Module.matches(entry, words)
	if #words == 0 then
		return true
	end
	local hay = Module.haystack(entry)
	for _, w in ipairs(words) do
		if not string.find(hay, w, 1, true) then
			return false
		end
	end
	return true
end

function Module.sortEntries(list)
	table.sort(list, function(a, b)
		local an, bn = lower(Module.nameOf(a.def)), lower(Module.nameOf(b.def))
		if an ~= bn then
			return an < bn
		end
		if a.owner ~= b.owner then
			return tostring(a.owner) < tostring(b.owner)
		end
		return tostring(a.def.id) < tostring(b.def.id)
	end)
	return list
end

function Module.collect(Cmd, Dispatch)
	local out = {}
	local rows
	if Dispatch and type(Dispatch.list) == "function" then
		local ok, res = pcall(Dispatch.list, Dispatch)
		if ok and type(res) == "table" then
			rows = res
		end
	end
	if rows then
		for _, e in ipairs(rows) do
			if type(e) == "table" and type(e.def) == "table" and e.def.id ~= nil and not e.def.hidden then
				local owner = tostring(e.owner or "hub")
				out[#out + 1] = { def = e.def, owner = owner, label = e.label, shadowedBy = e.shadowedBy, key = owner .. ":" .. tostring(e.def.id) }
			end
		end
	else
		for _, def in ipairs(Cmd.list) do
			if not def.hidden then
				out[#out + 1] = { def = def, owner = "hub", label = "Atsuko Hub", key = "hub:" .. tostring(def.id) }
			end
		end
	end
	return Module.sortEntries(out)
end

local ctx, current, suspended
local history = {}
local started = os.clock()
local builtins = {
	console = {"console [errors|warn|clear|copy]", "Read the hub log, filter it, copy it or clear it."},
	help = {"help", "Show terminal and registered commands."},
	ls = {"ls [folder]", "List files inside the hub directory."},
	pwd = {"pwd", "Print the hub directory."},
	man = {"man <command>", "Show command usage and aliases."},
	grep = {"grep <text>", "Search commands and descriptions."},
	which = {"which <command>", "Find the command provider."},
	echo = {"echo <text>", "Print text."},
	whoami = {"whoami", "Print your username."},
	uname = {"uname", "Show the Atsuko kernel build."},
	date = {"date", "Show the current date and time."},
	ps = {"ps", "List active hub toggles."},
	clear = {"clear", "Clear terminal output."},
	history = {"history", "Show recent terminal input."},
	fastfetch = {"fastfetch", "Show the terminal and hub environment."},
}
local function registry()
	local entries = Module.collect(ctx.Cmd, ctx.Core.Dispatch)
	for id, spec in pairs(builtins) do
		if id=="clear" and ctx.Cmd.by and ctx.Cmd.by.clear then continue end
		table.insert(entries, {key="terminal:"..id, owner="terminal", def={id=id, usage=spec[1], desc=spec[2], kind="action"}})
	end
	return Module.sortEntries(entries)
end

local function directory(arg)
	local x = ctx.X
	if not x.listfiles then return false, "This executor does not support listfiles" end
	local dir = ctx.directory
	if arg ~= "" and arg ~= "." then
		if arg:find("[:\\%c]") or arg:sub(1,1)=="/" then return false, "Use a relative hub folder" end
		for part in arg:gmatch("[^/]+") do
			if part:match("^[%. ]+$") or part:match("[%. ]$") then return false, "Stay inside the hub folder" end
			dir ..= "/"..part
		end
	end
	local ok, files = pcall(x.listfiles, dir)
	if not ok or type(files)~="table" then return false, ok and "Directory unavailable" or tostring(files) end
	local names = {}
	for _,path in ipairs(files) do
		local name = tostring(path):gsub("\\","/"):match("([^/]+)/?$")
		if name then
			local folder, yes = false, false
			if x.isfolder then folder,yes = pcall(x.isfolder,dir.."/"..name) end
			table.insert(names,name..(folder and yes and "/" or ""))
		end
	end
	table.sort(names)
	return true, dir.."/\n"..(#names>0 and table.concat(names,"\n") or "(empty)")
end

local function kernel()
	local v, n = ctx.HUB_VERSION, 37
	for i=1,#v do n = (n*131 + v:byte(i))%900000 end
	return "Atsuko Kernel "..v.."-"..(100000+n)
end

local function console(arg, printLine)
	if arg=="clear" then ctx.Log.clear() return true,"Console cleared" end
	if arg=="copy" then ctx.copyText(ctx.Log.text(),"Console log") return true end
	if arg=="errors" then arg="error" end
	if arg~="" and arg~="error" and arg~="warn" then return false,builtins.console[1] end
	local found = false
	for _,item in ipairs(ctx.Log.items) do
		if arg=="" or item.kind==arg then
			found=true
			printLine(string.format("%s  [%s] %s%s  %s",item.time,item.kind,item.src,item.count>1 and " ×"..item.count or "",item.msg),item.kind)
		end
	end
	if not found then printLine("No matching messages","info") end
	return true
end

local function execute(s,line)
	if not ctx.Core.canUse("terminal") then return false,"Owner or tester access required" end
	local word,arg = line:match("^(%S+)%s*(.*)$")
	word=lower(word)
	local cmd,D=ctx.Cmd,ctx.Core.Dispatch
	if builtins[word] then
		if word=="console" then return console(lower(arg),s.write) end
		if word=="ls" then return directory(arg) end
		if word=="pwd" then return true,ctx.directory end
		if word=="clear" then
			s.clear()
			if cmd.by and cmd.by.clear then return cmd.run("clear") end
			return true
		end
		if word=="history" then return true,table.concat(history,"\n") end
		if word=="whoami" then return true,ctx.LP.Name end
		if word=="date" then return true,os.date("%Y-%m-%d %H:%M:%S") end
		if word=="echo" then return true,arg end
		if word=="uname" then return true,kernel() end
		if word=="fastfetch" then s.fetch(kernel(),math.floor(os.clock()-started)) return true end
		if word=="man" or word=="which" then
			for _,e in ipairs(s.entries) do
				local d=e.def
				if d.id==lower(arg) or table.find(d.aliases or {},lower(arg)) or table.find(d.offNames or {},lower(arg)) then
					if word=="which" then return true,e.owner.."/"..d.id end
					local aliases=table.concat(d.aliases or {},", ")
					local lines={"NAME       "..d.id, "USAGE      "..(d.usage or d.id), "SOURCE     "..e.owner}
					if aliases~="" then table.insert(lines,"ALIASES    "..aliases) end
					if d.offNames and #d.offNames>0 then table.insert(lines,"DISABLE    "..table.concat(d.offNames,", ")) end
					if d.desc and d.desc~="" then table.insert(lines,"\n"..d.desc) end
					return true,table.concat(lines,"\n")
				end
			end
			return false,"No command named "..arg
		end
		local rows={}
		local words=Module.words(arg)
		for _,e in ipairs(s.entries) do
			local d=e.def
			if word=="help" or (word=="ps" and e.owner=="hub" and cmd.isOn(d.id)) or (word=="grep" and Module.matches(e,words)) then
				table.insert(rows,string.format("  %-24s  %s",d.usage or d.id,d.desc or ""))
			end
		end
		return true,#rows>0 and table.concat(rows,"\n") or "No matches"
	end
	if D then
		local handled,_,success,reason=D:run(word,arg,"ui")
		if handled then return success,reason end
	elseif cmd.by[word] or cmd.off[word] then
		return cmd.execPlain(line)
	end
	return false,"Unknown command "..word
end

local function stop(s)
	if not s then return end
	for _,c in ipairs(s.connections) do c:Disconnect() end
	for _,pair in ipairs(s.events) do ctx.Bus.off(pair[1],pair[2]) end

	for job in pairs(s.jobs) do task.cancel(job) end
	if s.stage then s.stage.Visible=s.stageVisible end
	if s.dock then ctx.terminalDock(false) end
	if s.minimize and s.save then suspended=s.save() end
	if s.root then s.root:Destroy() end
end
function Module.hide()
	local old=current
	current=nil
	stop(old)
end
function Module.leavePage()
	if current and current.floating and not current.closing then
		current.detach()
	else
		Module.hide()
	end
end
function Module.destroy()
	Module.hide()
	table.clear(history)
	if suspended then
		for _,o in ipairs(suspended.lines) do o:Destroy() end
		suspended=nil
	end

end
function Module.init(context)
	assert(context.Core.canUse("terminal"),"Owner or tester access required")
	ctx=context
	started=os.clock()
end

local function mount(s)
	local linux=ctx.S.terminalUI=="Linux"
	s.theme=ctx.S.terminalUI
	local T=ctx.T
	local accent,red,dim,white=ctx.accentColor(),T.red,T.sub,T.text
	local colors={error=red,warn=T.yellow,info=T.blue,ok=T.green,print=white}
	local base=T.panel
	local nickname=ctx.LP.DisplayName or ctx.LP.Name
	local xy,wh=UDim2.fromOffset,UDim2.new
	local function on(signal,f)
		table.insert(s.connections,signal:Connect(f))
	end
	local function listen(name,f)
		ctx.Bus.on(name,f)
		table.insert(s.events,{name,f})
	end
	local function later(sec,f)
		local job
		job=task.delay(sec,function()
			s.jobs[job]=nil
			if current==s then f() end
		end)
		s.jobs[job]=true
	end
	local function make(kind,parent,props)
		local o=Instance.new(kind)
		for k,v in pairs(props) do o[k]=v end
		o.Parent=parent
		return o
	end
	local function box(parent,pos,size,bg,kind,text,col)
		kind=kind or "Frame"
		local o=make(kind,parent,{Position=pos,Size=size,BackgroundTransparency=bg and 0 or 1,BackgroundColor3=bg or base,BorderSizePixel=0})
		if bg then make("UICorner",o,{CornerRadius=UDim.new(0,10)}) end
		if text then
			o.Text=text
			o.TextColor3=col or white
			o.Font=Enum.Font.Code
			o.TextSize=13
			o.TextTruncate=Enum.TextTruncate.AtEnd
			o.TextXAlignment=Enum.TextXAlignment.Left
			if kind=="TextBox" then o.ClearTextOnFocus=false o.PlaceholderColor3=dim end
		end
		return o
	end
	local function label(p,x,y,w,h,text,c)
		return box(p,xy(x,y),wh(1,w,0,h),nil,"TextLabel",text,c)
	end
	local function scroll(p,pos,size,auto)
		local v=box(p,pos,size,nil,"ScrollingFrame")
		v.CanvasSize=xy(0,0)
		v.ScrollBarThickness=3
		v.ScrollBarImageColor3=dim
		v.ScrollingDirection=Enum.ScrollingDirection.Y
		if auto then
			v.AutomaticCanvasSize=Enum.AutomaticSize.Y
			make("UIListLayout",v,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,4)})
		end
		return v
	end
	local surface=box(ctx.HUB.gui,xy(0,0),wh(1,0,1,0))
	s.root=surface
	surface.Name="AtsukoTerminal"
	surface.ZIndex=5000
	local inputService=game:GetService("UserInputService")
	local guiService=game:GetService("GuiService")
	local full=true
	local posX,posY,drag,lastTap
	local w,h,top=0,0,0
	local dock=ctx.terminalDock and ctx.terminalDock(true)
	s.dock=dock
	local root=box(surface,xy(0,0),wh(1,0,1,0))
	root.Name="Window"
	root.BackgroundTransparency=0
	root.Active=true
	root.ClipsDescendants=true
	local outline=box(root,xy(2,2),wh(1,-4,1,-4))
	outline.Name="Outline"
	outline.ZIndex=5
	local edge=make("UIStroke",outline,{Color=accent,Thickness=linux and 2 or 1})
	local radius=linux and 12 or 9
	make("UICorner",outline,{CornerRadius=UDim.new(0,radius-2)})
	local corner=make("UICorner",root,{CornerRadius=UDim.new(0,radius)})
	local titleHeight=linux and 38 or 42
	local bar=box(root,xy(0,0),wh(1,0,0,titleHeight))
	bar.Name="Title"
	bar.BackgroundColor3=linux and base or T.card2
	bar.BackgroundTransparency=linux and 1 or 0
	if not linux then
		make("UICorner",bar,{CornerRadius=UDim.new(0,radius)})
		local fill=box(bar,wh(0,0,1,-radius),wh(1,0,0,radius))
		fill.BackgroundColor3=bar.BackgroundColor3
		fill.BackgroundTransparency=0
	end
	local line=box(bar,wh(0,0,1,-1),wh(1,0,0,1))
	line.BackgroundTransparency=0
	line.BackgroundColor3=T.stroke
	local strip=box(bar,xy(linux and 100 or 0,0),wh(1,linux and -100 or -138,1,0))
	strip.Name="Drag"
	strip.Active=true
	if linux then
		local caption=label(bar,0,0,0,titleHeight,"kitty",T.sub)
		caption.TextXAlignment=Enum.TextXAlignment.Center
	else
		local tab=box(strip,xy(8,6),wh(1,-12,1,-5),base)
		make("UISizeConstraint",tab,{MaxSize=Vector2.new(222,38)})
		label(tab,10,0,-12,36,">_",accent)
		label(tab,36,0,-44,36,"Atsuko Terminal",white)
	end
	local margin=linux and 16 or 12
	local output=scroll(root,xy(margin,titleHeight+12),wh(1,-2*margin,1,-titleHeight-20),true)
	output.Name="Output"
	local function fit()
		local size=surface.AbsoluteSize
		if size.X<1 or size.Y<1 then return end
		local ok,inset=pcall(function() return guiService:GetGuiInset() end)
		top=math.clamp(ok and inset.Y or 0,0,64)
		local reserve=math.min(math.floor(size.Y*.28),math.ceil((dock and dock.AbsoluteSize.Y or 52)+18))
		s.floating=not full
		surface.ZIndex=full and 0 or 5000
		local available=math.max(1,size.Y-top-reserve)
		w=math.min(size.X,math.clamp(math.floor(size.X*.73),math.min(310,size.X),1024))
		h=math.min(available,math.clamp(math.floor(available*.74),160,720))
		posX=math.clamp(posX or math.floor((size.X-w)/2),0,size.X-w)
		posY=math.clamp(posY or top+math.floor((available-h)/2),top,math.max(top,size.Y-reserve-h))
		local pad=full and top or 0
		root.Position=full and xy(0,0) or xy(posX,posY)
		root.Size=full and wh(1,0,1,0) or xy(w,h)
		corner.CornerRadius=UDim.new(0,full and 0 or radius)
		outline.Position=xy(2,2+pad)
		outline.Size=wh(1,-4,1,-4-pad-(full and reserve or 0))
		bar.Position=xy(0,pad)
		output.Position=xy(margin,pad+titleHeight+10)
		output.Size=wh(1,-2*margin,1,-pad-titleHeight-18-(full and reserve or 0))
	end
	local function attach()
		if s.detached then
			s.detached=false
			s.stage=ctx.Core.Stage
			s.stageVisible=s.stage.Visible
			s.stage.Visible=false
			s.dock=ctx.terminalDock(true)
		end
	end
	s.detach=function()
		if s.detached then return end
		s.detached=true
		s.stage.Visible=s.stageVisible
		s.stage=nil
		s.dock=nil
		ctx.terminalDock(false)
	end
	s.restore=function()
		attach()
		full=true
		drag=nil
		fit()
	end
	local function maximize()
		drag=nil
		if full then
			full=false
			fit()
		elseif s.detached then
			ctx.Panel.go("commands")
		else
			s.restore()
		end
	end
	local function leave(minimize)
		drag=nil
		s.minimize=minimize
		s.closing=true
		if s.detached then Module.hide() else ctx.returnToHub() end
	end
	local function control(i,name,symbol,color,run)
		local width=linux and 26 or 46
		local position=linux and xy(9+(i-1)*width,0) or wh(1,-i*width,0,0)
		local b=box(bar,position,xy(width,titleHeight),nil,"TextButton",linux and "" or symbol,white)
		b.Name=name
		if not linux then make("UICorner",b,{CornerRadius=UDim.new(0,radius)}) end
		b.ZIndex=3
		b.TextXAlignment=Enum.TextXAlignment.Center
		b.TextSize=17
		b.AutoButtonColor=false
		if linux then
			local dot=box(b,xy(9,13),xy(12,12),color,"TextLabel","",base)
			dot.TextXAlignment=Enum.TextXAlignment.Center
			on(b.MouseEnter,function() dot.Text=symbol end)
			on(b.MouseLeave,function() dot.Text="" end)
		else
			b.BackgroundColor3=name=="Close" and T.red or white
			on(b.MouseEnter,function() b.BackgroundTransparency=name=="Close" and 0 or .9 end)
			on(b.MouseLeave,function() b.BackgroundTransparency=1 end)
		end
		on(b.Activated,run)
	end
	control(1,"Close","×",T.red,function() leave(false) end)
	control(linux and 2 or 3,"Minimize","−",T.yellow,function() leave(true) end)
	control(linux and 3 or 2,"Maximize","□",T.green,maximize)
	on(strip.InputBegan,function(evt)
		local touch=evt.UserInputType==Enum.UserInputType.Touch
		if drag or (not touch and evt.UserInputType~=Enum.UserInputType.MouseButton1) then return end
		local p=evt.Position
		drag={event=evt,touch=touch,x=p.X,y=p.Y,left=posX,upper=posY,
			fraction=math.clamp((p.X-root.AbsolutePosition.X)/math.max(1,root.AbsoluteSize.X),0,1)}
	end)
	on(inputService.InputChanged,function(evt)
		local d=drag
		if not d or (d.touch and evt~=d.event) or (not d.touch and evt.UserInputType~=Enum.UserInputType.MouseMovement) then return end
		local dx,dy=evt.Position.X-d.x,evt.Position.Y-d.y
		if not d.moved and dx*dx+dy*dy<25 then return end
		d.moved=true
		lastTap=nil
		if full then
			full=false
			d.left=d.x-surface.AbsolutePosition.X-w*d.fraction
			d.upper=top
		end
		posX,posY=d.left+dx,d.upper+dy
		local bottom=surface.AbsoluteSize.Y
		if dy>0 and (posY+h>=bottom-12 or evt.Position.Y-surface.AbsolutePosition.Y>=bottom-12) then
			maximize()
			return
		end
		fit()
	end)
	on(inputService.InputEnded,function(evt)
		local d=drag
		if not d or (d.touch and evt~=d.event) or (not d.touch and evt.UserInputType~=Enum.UserInputType.MouseButton1) then return end
		drag=nil
		if not d.moved then
			local now=os.clock()
			if lastTap and now-lastTap<.35 then lastTap=nil maximize() else lastTap=now end
		end
	end)
	on(inputService.WindowFocusReleased,function() drag=nil lastTap=nil end)
	if dock then on(dock:GetPropertyChangedSignal("AbsoluteSize"),fit) end
	on(surface:GetPropertyChangedSignal("AbsoluteSize"),function() drag=nil fit() end)
	fit()
	s.stage=ctx.Core.Stage
	s.stageVisible=s.stage.Visible
	s.stage.Visible=false
	local prompt=box(output,xy(0,0),wh(1,-6,0,32))
	prompt.LayoutOrder=2147483647
	local prefix=nickname.."@hub ~ >"
	local lead=label(prompt,0,0,0,32,prefix,accent)
	lead.Name="Prompt"
	local function tintLabel(o)
		ctx.UI.accent(o,"TextColor3")
		return o
	end
	local function palette()
		accent=ctx.accentColor()
		edge.Color=accent
		lead.TextColor3=accent
		output.ScrollBarImageColor3=accent
		root.BackgroundColor3=T.panel
		bar.BackgroundColor3=linux and T.panel or T.card2
		line.BackgroundColor3=T.stroke
		white,dim,base=T.text,T.sub,T.panel
		colors.print=white
	end
	listen("accent",palette)
	listen("theme",palette)
	local input=box(prompt,xy(0,0),wh(1,0,1,0),nil,"TextBox","")
	input.TextTruncate=Enum.TextTruncate.None
	input.ClipsDescendants=true
	input.Name="CommandInput"
	s.focus=function() input:CaptureFocus() end
	local function layout()
		local width=math.ceil(ctx.textWidth(prefix,13,Enum.Font.Code))+8
		local wrap=width+90>output.AbsoluteSize.X
		local start=wrap and 0 or width
		prompt.Size=wh(1,-6,0,wrap and 52 or 28)
		lead.Size=wh(wrap and 1 or 0,wrap and 0 or width,0,28)
		input.Position=xy(start,wrap and 24 or 0)
		input.Size=wh(1,-start,0,28)
		input.TextColor3=T.text
	end
	layout()
	on(output:GetPropertyChangedSignal("AbsoluteWindowSize"),layout)
	on(root:GetPropertyChangedSignal("AbsoluteSize"),layout)
	local seq=0
	local function bottom()
		output.CanvasPosition=Vector2.new(0,math.max(0,output.AbsoluteCanvasSize.Y-output.AbsoluteWindowSize.Y))
	end
	function s.clear()
		for _,o in ipairs(output:GetChildren()) do
			if o~=prompt and o:IsA("GuiObject") then o:Destroy() end
		end
		seq=0
	end
	function s.write(text,kind)
		if current~=s then return end
		local l=label(output,0,0,-6,0,tostring(text),colors[kind] or white)
		l.TextTruncate=Enum.TextTruncate.None
		l.TextWrapped=true
		l.AutomaticSize=Enum.AutomaticSize.Y
		seq+=1
		l.LayoutOrder=seq
		return l
	end
	local fetchHeight=292
	local function arrangeFetch(group)
		local portrait=group:FindFirstChild("Portrait")
		local info=group:FindFirstChild("Details")
		if not portrait or not info then return end
		local width=output.AbsoluteSize.X
		local side=width>=445 and math.min(355,math.floor(width*.39),math.max(180,output.AbsoluteSize.Y-70)) or 0
		local above=side==0 and 126 or 0
		local size=side>0 and side-18 or 118
		portrait.Size=xy(size,size)
		info.Position=xy(side,above)
		info.Size=wh(1,-side,0,fetchHeight)
		group.Size=wh(1,-6,0,above+math.max(side,fetchHeight))
	end
	on(output:GetPropertyChangedSignal("AbsoluteSize"),function()
		for _,child in ipairs(output:GetChildren()) do
			if child.Name=="Fastfetch" then arrangeFetch(child) end
		end
	end)
	s.save=function()
		if s.progress and s.progress.Parent then
			s.progress.Text=s.started and "Terminal minimized before the result was available." or "Canceled before execution."
			s.progress.TextColor3=colors.warn
		end
		local saved={lines={},text=input.Text,seq=seq}
		for _,o in ipairs(output:GetChildren()) do
			if o~=prompt and o:IsA("GuiObject") then
				o.Parent=nil
				table.insert(saved.lines,o)
			end
		end
		return saved
	end
	if suspended then
		seq=suspended.seq
		for _,o in ipairs(suspended.lines) do
			o.Parent=output
			if o.Name=="Fastfetch" then arrangeFetch(o) end
		end
		input.Text=suspended.text
		suspended=nil
		later(.06,bottom)
	else
		s.write("Atsuko Terminal [Beta v"..ctx.HUB_VERSION.."]")
	end
	function s.fetch(build,seconds)
		local path=ctx.directory.."/cache/theresa.png"
		local asset
		if ctx.HAS_FS and ctx.X.getcustomasset then
			if not ctx.FS.exists(path) then
				local ok,data=ctx.Net.get(ctx.portrait)
				if ok and type(data)=="string" and data:sub(1,4)=="\137PNG" then ctx.FS.write(path,data) end
			end
			local ok,id=pcall(ctx.X.getcustomasset,path)
			if ok and type(id)=="string" and id~="" then asset=id end
		end
		if current~=s then return end
		local groupBox=box(output,xy(0,0),wh(1,-6,0,fetchHeight))
		groupBox.Name="Fastfetch"
		seq+=1
		groupBox.LayoutOrder=seq
		if asset then
			make("ImageLabel",groupBox,{Name="Portrait",Image=asset,BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit})
		end
		local info=box(groupBox,xy(0,0),wh(1,0,0,fetchHeight))
		info.Name="Details"
		local data={{"OS",linux and "Arch Linux" or "Windows"},{"Host","Atsuko Hub"},{"Build","Beta v"..ctx.HUB_VERSION},{"Kernel",build},{"Uptime",string.format("%dh %dm %ds",seconds//3600,seconds//60%60,seconds%60)},{"Cmds",#s.entries},{"User",nickname},{"Shell","Luau"},{"Term",linux and "kitty" or "Atsuko Terminal"},{"Font","Code 13"}}
		tintLabel(label(info,0,0,0,18,nickname.."@hub",accent))
		label(info,0,18,0,18,string.rep("-",(utf8.len(nickname) or #nickname)+4),white)
		for i,pair in ipairs(data) do
			local y=18+i*18+(i>4 and 20 or 0)+(i>6 and 9 or 0)
			tintLabel(label(info,0,y,0,18,pair[1],accent))
			local value=label(info,60,y,-60,i==4 and 36 or 18,tostring(pair[2]),white)
			if i==4 then
				value.TextTruncate=Enum.TextTruncate.None
				value.TextWrapped=true
				value.TextYAlignment=Enum.TextYAlignment.Top
			end
		end
		for i,c in ipairs({T.card2,T.red,T.green,T.yellow,T.blue,T.violet,accent,T.text}) do
			for y=0,1 do
				local swatch=box(info,xy((i-1)*22,fetchHeight-30+y*13),xy(22,13))
				swatch.BackgroundTransparency=0
				swatch.BackgroundColor3=c:Lerp(T.text,y*.23)
			end
		end
		arrangeFetch(groupBox)
	end
	local busy,watching,queued=false,nil,false
	local live={}
	local function redraw()
		local follow=output.CanvasPosition.Y+output.AbsoluteWindowSize.Y>=output.AbsoluteCanvasSize.Y-14
		for _,o in ipairs(live) do o:Destroy() end
		table.clear(live)
		console(watching,function(text,kind)
			table.insert(live,s.write(text,kind))
		end)
		if follow then later(.04,bottom) end
	end
	listen("log",function()
		if watching==nil or queued then return end
		queued=true
		later(.15,function()
			queued=false
			if watching~=nil then redraw() end
		end)
	end)
	s.entries=registry()
	listen("dispatch",function() s.entries=registry() end)
	local function present(word,success,result,elapsed,def,owner)
		local name=def and def.id or word
		local function field(key,value,kind)
			s.write(string.format("  %-11s %s",key,tostring(value)),kind)
		end
		if not success then
			s.write("ERROR   "..name,"error")
			s.write(result or "The command returned no error details.","error")
			if def then
				field("Usage",def.usage or name,"info")
			elseif builtins[word] then
				field("Usage",builtins[word][1],"info")
			else
				field("Find", "grep "..word.."  or  help","info")
			end
			return
		end
		if not builtins[word] then
			local state
			if owner=="hub" and def and def.kind=="toggle" then
				state=ctx.Cmd.isOn(name) and "Enabled" or "Disabled"
			end
			s.write(string.format("OK   %s   ·   %s   ·   %.0f ms",name,state or "Completed",elapsed*1000),"ok")
			if result~=nil and tostring(result)~="" then field("Result",result) end
			if state=="Enabled" and type(def.label)=="function" then
				local ok,text=pcall(def.label)
				if ok and text and text~="On" then field("Current",text) end
			end
			if state then
				local off=(def.offNames or {})[1] or name.." off"
				field(state=="Enabled" and "Disable" or "Enable",state=="Enabled" and off or (def.usage or name),"info")
			elseif result==nil then
				field("Source",owner or "hub")
				if def and def.desc and def.desc~="" then field("About",def.desc) end
			end
			return
		end
		if word=="clear" or result==nil then return end
		if word=="help" or word=="grep" or word=="ps" then
			local rows={}
			for row in tostring(result):gmatch("[^\n]+") do table.insert(rows,row) end
			local count=result=="No matches" and 0 or #rows
			local title=word=="ps" and "Active commands" or word=="grep" and "Search results" or "Command reference"
			s.write(title.."   ·   "..count,"info")
			for i,row in ipairs(rows) do
				if i%35==0 then
					task.wait()
					if current~=s then return end
				end
				s.write(row)
			end
			if word~="ps" then s.write("Use man <command> for usage and aliases.","info") end
		elseif word=="history" then
			s.write("Session history   ·   "..#history.." entries","info")
			for i,value in ipairs(history) do s.write(string.format("  %3d   %s",i,value)) end
		elseif word=="ls" then
			local path,files=result:match("^([^\n]+)\n(.*)$")
			if not path then s.write(result) return end
			s.write("Directory   "..path,"info")
			local n=0
			if files~="(empty)" then
				for entry in files:gmatch("[^\n]+") do
					n+=1
					local folder=entry:sub(-1)=="/"
					s.write((folder and "  DIR    " or "  FILE   ")..entry,folder and "info" or "print")
				end
			end
			s.write(n==1 and "1 entry" or n.." entries","ok")
		else
			local labels={pwd="Directory",date="Local time",whoami="User",uname="Kernel",which="Provider"}
			if labels[word] then field(labels[word],result) else s.write(result) end
		end
	end
	local function submit(raw)
		local line=trim(raw)
		if busy or line=="" or current~=s then return end
		if not ctx.Core.canUse("terminal") then Module.hide() return end
		watching=nil
		table.clear(live)
		busy=true
		table.insert(history,line)
		if #history>80 then table.remove(history,1) end
		input.Text=""
		input.TextEditable=false
		input.PlaceholderText="Running…"
		local word,arg=lower(line):match("^(%S+)%s*(.*)$")
		s.write(prefix.." "..line,"info")
		local def,owner
		if not builtins[word] then
			if ctx.Core.Dispatch then def,owner=ctx.Core.Dispatch:resolve(word)
			else def,owner=ctx.Cmd.by[word] or ctx.Cmd.off[word],"hub" end
		end
		local progress=s.write("Running "..word.."…","info")
		s.progress,s.started=progress,false
		bottom()
		later(ctx.S.animations and .32 or 0,function()
			s.started=true
			local startedAt=os.clock()
			if not ctx.Core.canUse("terminal") then Module.hide() return end
			local ok,success,result
			if word=="console" and (arg=="" or arg=="errors" or arg=="error" or arg=="warn") then
				watching=arg
				ok,result=pcall(redraw)
				success=ok
			else
				local notes={}
				local run=ctx.Core.runTerminal or function(_,fn,...) return pcall(fn,...) end
				ok,success,result=run(function(title,text,kind)
					table.insert(notes,{title=tostring(title or ""),text=tostring(text or ""),kind=kind})
				end,execute,s,line)
				if current~=s then return end
				for _,note in ipairs(notes) do
					if note.text~=tostring(result) and word~="clear" then
						s.write(note.title..(note.text~="" and "  "..note.text or ""),note.kind)
					end
				end
			end
			if current~=s then return end
			if not ok then result,success=result or success,false end
			if progress.Parent then progress:Destroy() end
			s.progress=nil
			local shown,err=pcall(present,word,success,result,os.clock()-startedAt,def,owner)
			if current~=s then return end
			if not shown then s.write(tostring(err),"error") end
			for _,o in ipairs(output:GetChildren()) do
				if o~=prompt and o:IsA("GuiObject") and o.LayoutOrder<=seq-800 then o:Destroy() end
			end
			busy=false
			input.TextEditable=true
			input.PlaceholderText=""
			if not s.detached and inputService.KeyboardEnabled and not inputService.TouchEnabled and not inputService:GetFocusedTextBox() then
				input:CaptureFocus()
			end
			later(.05,bottom)
		end)
	end
	on(input.FocusLost,function(enter)
		if enter then submit(input.Text) end
	end)
	if input.ReturnPressedFromOnScreenKeyboard then
		on(input.ReturnPressedFromOnScreenKeyboard,function() submit(input.Text) end)
	end
	on(input.Focused,bottom)
	on(output.InputEnded,function(evt)
		if evt.UserInputType==Enum.UserInputType.MouseButton1 and not busy then input:CaptureFocus() end
	end)
	if ctx.Core.showErrors then ctx.Core.showErrors=nil submit("console errors") end
end

function Module.show()
	if not ctx.Core.canUse("terminal") then Module.hide() return end
	if current then
		if not ctx.Core.showErrors and current.theme==ctx.S.terminalUI then
			current.restore()
			return
		end
		current.minimize=true
		Module.hide()
	end
	local s={connections={},events={},jobs={}}
	current=s
	local ok,err=pcall(mount,s)
	if not ok then
		Module.hide()
		ctx.Log.add("error","Terminal",tostring(err))
		ctx.notify("Terminal",tostring(err),"error")
	end
end
return Module
