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

local ctx, current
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
					return true,(d.usage or d.id).."\n"..(d.desc or "").."\nAliases  "..table.concat(d.aliases or {},", ")
				end
			end
			return false,"No command named "..arg
		end
		local rows={}
		local words=Module.words(arg)
		for _,e in ipairs(s.entries) do
			local d=e.def
			if word=="help" or (word=="ps" and e.owner=="hub" and cmd.isOn(d.id)) or (word=="grep" and Module.matches(e,words)) then
				table.insert(rows,(d.usage or d.id).."  "..(d.desc or ""))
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
	if s.root then s.root:Destroy() end
end
function Module.hide()
	local old=current
	current=nil
	stop(old)
end
function Module.destroy()
	Module.hide()
	table.clear(history)

end
function Module.init(context)
	assert(context.Core.canUse("terminal"),"Owner or tester access required")
	ctx=context
	started=os.clock()
end

local function mount(s)
	local linux=ctx.S.terminalUI=="Linux"
	local rgb=Color3.fromHex
	local pink,red,dim,white=rgb(linux and "E8B4B2" or "85C9FF"),rgb("D65C5C"),rgb("8C8488"),rgb("ECE8E8")
	local colors={error=red,warn=rgb("FFD866"),info=rgb("82CFFF"),ok=rgb("92D9A1"),print=white}
	local base=rgb(linux and "161316" or "0C0C0C")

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
	local root=box(ctx.page.frame,xy(0,0),wh(1,0,1,0),base)
	s.root=root
	root.Name="AtsukoTerminal"
	root.BackgroundTransparency=linux and .08 or 0
	root.ClipsDescendants=true
	local bar=box(root,xy(0,0),wh(1,0,0,30),rgb(linux and "161316" or "242424"))
	local caption=label(bar,12,0,-24,30,linux and "kitty" or "Atsuko Terminal",linux and dim or white)
	if linux then
		caption.TextXAlignment=Enum.TextXAlignment.Center
		for i,c in ipairs({"ED6A5E","F4BF4F","61C554"}) do
			box(bar,xy(12+(i-1)*16,10),xy(10,10),rgb(c))
		end
		make("UIStroke",root,{Color=pink,Thickness=1})
	end
	local output=scroll(root,xy(10,34),wh(1,-18,1,-40),true)
	local prompt=box(output,xy(0,0),wh(1,-6,0,32))
	prompt.LayoutOrder=2147483647
	local prefix=linux and "~ ❯" or ctx.LP.Name.."@hub ~ >"
	local lead=label(prompt,0,0,0,32,prefix,pink)
	local input=box(prompt,xy(0,0),wh(1,0,1,0),nil,"TextBox","")
	input.TextTruncate=Enum.TextTruncate.None
	input.ClipsDescendants=true
	input.Name="CommandInput"
	local caret=box(prompt,xy(0,9),xy(7,14),white)
	local function layout()
		local width=math.min(math.floor(root.AbsoluteSize.X*.56),(utf8.len(prefix) or #prefix)*8+6)
		lead.Size=xy(width,32)
		input.Position=xy(width,0)
		input.Size=wh(1,-width,1,0)
		caret.Position=xy(width,9)
	end
	layout()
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
	s.write("Atsuko Terminal [Beta v"..ctx.HUB_VERSION.."]")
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
		local w=output.AbsoluteSize.X
		local side=asset and w>=405 and math.min(192,math.floor(w*.4)) or 0
		local above=asset and side==0 and 126 or 0
		local groupBox=box(output,xy(0,0),wh(1,-6,0,above+224))
		seq+=1
		groupBox.LayoutOrder=seq
		if asset then
			local size=side>0 and side-10 or 118
			make("ImageLabel",groupBox,{Size=xy(size,size),Image=asset,BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit})
		end
		local data={{"OS",linux and "Arch Linux" or "Windows"},{"Host","Atsuko Hub"},{"Build","Beta v"..ctx.HUB_VERSION},{"Kernel",build},{"Uptime",string.format("%dh %dm %ds",seconds//3600,seconds//60%60,seconds%60)},{"Cmds",#s.entries},{"Shell","Luau"},{"Term",linux and "kitty" or "Atsuko Terminal"},{"Font","Code 13"}}
		label(groupBox,side,above,-side,18,ctx.LP.Name.."@hub",red)
		for i,pair in ipairs(data) do
			local y=above+i*18+(i>4 and 20 or 0)
			label(groupBox,side,y,-side,18,pair[1],pink)
			local value=label(groupBox,side+55,y,-side-55,i==4 and 36 or 18,tostring(pair[2]),white)
			if i==4 then
				value.TextTruncate=Enum.TextTruncate.None
				value.TextWrapped=true
				value.TextYAlignment=Enum.TextYAlignment.Top
			end
		end
		for i,c in ipairs({"313131","D65C5C","92D9A1","FFDA72","519FE2","D27AD6","45BBD0","ECE8E8"}) do
			for y=0,1 do
				local swatch=box(groupBox,xy(side+(i-1)*17,above+202+y*10),xy(17,10))
				swatch.BackgroundTransparency=0
				swatch.BackgroundColor3=rgb(c):Lerp(Color3.new(1,1,1),y*.23)
			end
		end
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
		input.PlaceholderText="…"
		caret.Visible=false
		local word,arg=lower(line):match("^(%S+)%s*(.*)$")
		s.write(prefix.." "..line,"info")
		later(.16,function()
			if not ctx.Core.canUse("terminal") then Module.hide() return end
			local ok,success,result
			if word=="console" and (arg=="" or arg=="errors" or arg=="error" or arg=="warn") then
				watching=arg
				ok,result=pcall(redraw)
				success=ok
			else
				ok,success,result=pcall(execute,s,line)
			end
			if current~=s then return end
			if not ok then result,success=result or success,false end
			if not success then
				s.write(result or "Command failed","error")
			elseif result~=nil then
				if word=="help" or word=="grep" then
					for row in tostring(result):gmatch("[^\n]+") do s.write(row) end
				else
					s.write(result)
				end
			elseif not builtins[word] then
				s.write("✓ "..word,"ok")
			end
			for _,o in ipairs(output:GetChildren()) do
				if o~=prompt and o:IsA("GuiObject") and o.LayoutOrder<=seq-800 then o:Destroy() end
			end
			busy=false
			input.TextEditable=true
			input.PlaceholderText=""
			later(.05,bottom)
		end)
	end
	on(input.FocusLost,function(enter)
		if enter then submit(input.Text) end
	end)
	if input.ReturnPressedFromOnScreenKeyboard then
		on(input.ReturnPressedFromOnScreenKeyboard,function() submit(input.Text) end)
	end
	on(input.Focused,function() caret.Visible=false bottom() end)
	on(input:GetPropertyChangedSignal("Text"),function() caret.Visible=false end)
	on(output.InputEnded,function(evt)
		if evt.UserInputType==Enum.UserInputType.MouseButton1 and not busy then input:CaptureFocus() end
	end)
	local function blink()
		caret.Visible=not busy and input.Text=="" and not input:IsFocused() and not caret.Visible
		later(.55,blink)
	end
	later(.55,blink)
	if ctx.Core.showErrors then ctx.Core.showErrors=nil submit("console errors") end
end

function Module.show()
	if not ctx.Core.canUse("terminal") then Module.hide() return end
	if current then
		if not ctx.Core.showErrors then return end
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
