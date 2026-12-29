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

local ctx, current, suspended, draft
local history = {}
local started = os.clock()
local builtins = {
	console = {"console [errors|warn|clear|copy]", "Read the hub log, filter it, copy it or clear it."},
	help = {"help", "Show terminal and registered commands."},
	ls = {"ls [folder]", "List files in the current or specified directory."},
	cd = {"cd [folder]", "Use cd / or cd workspace for the executor workspace, cd ~ for the hub, .. for parent, or - for previous."},
	mkdir = {"mkdir [-p] <folder>", "Create a folder. Use -p to create missing parents."},
	nano = {"nano <file.lua|file.luau>", "Edit local source. Ctrl+O saves all pages, Ctrl+X exits. Existing files are backed up."},
	pwd = {"pwd", "Print the current directory."},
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
	for i=#entries,1,-1 do
		if entries[i].owner=="hub" and entries[i].def.id=="clear" then table.remove(entries,i) end
	end
	for id, spec in pairs(builtins) do
		table.insert(entries, {key="terminal:"..id, owner="terminal", def={id=id, usage=spec[1], desc=spec[2], kind="action"}})
	end
	return Module.sortEntries(entries)
end

local home,cwd,previous={},{},nil
local function pathOf(parts)
	return table.concat(parts,"/")
end

local function displayPath(parts)
	return "/"..pathOf(parts)
end

local function workspaceFiles()
	if not ctx.X.listfiles then return nil,"This executor does not support listfiles" end
	local empty
	for _,root in ipairs({"", "."}) do
		local ok,files=pcall(ctx.X.listfiles,root)
		if ok and type(files)=="table" then
			if #files>0 then return files end
			empty=files
		end
	end
	return empty,"This executor does not expose its workspace root"
end

local function resolve(arg)
	local first=arg:sub(1,1)
	if first=='"' or first=="'" then
		if #arg<2 or arg:sub(-1)~=first then return nil,"Unclosed quote" end
		arg=arg:sub(2,-2)
	end
	if arg:find('[:\\%c<>|"?*]') or arg:sub(1,2)=="//" then
		return nil,"Use a workspace path such as /Projects or ~/Scripts"
	end
	local parts=table.clone(cwd)
	if arg=="~" or arg:sub(1,2)=="~/" then
		parts=table.clone(home)
		arg=arg:sub(3)
	elseif arg:sub(1,1)=="/" then
		parts={}
	end
	for part in arg:gmatch("[^/]+") do
		if part==".." then
			if #parts==0 then return nil,"Already at the workspace root" end
			table.remove(parts)
		elseif part~="." then
			if part:match("[%. ]$") or part:match("^ ") then return nil,"Invalid path component" end
			table.insert(parts,part)
		end
	end
	return parts
end

local function exists(api,path)
	local fn=ctx.X[api]
	if not fn then return nil,"This executor does not support "..api end
	local ok,result=pcall(fn,path)
	if not ok or type(result)~="boolean" then return nil,"Cannot check "..path end
	return result
end

local function directoryExists(parts)
	if #parts==0 then
		local files,err=workspaceFiles()
		if files then return true end
		return false,err
	end
	return exists("isfolder",pathOf(parts))
end

local function changeDirectory(arg)
	if arg=="workspace" then arg="/" end
	local parts,err
	if arg=="-" then parts,err=previous,"No previous directory"
	else parts,err=resolve(arg=="" and "~" or arg) end
	if not parts then return false,err end
	local path=displayPath(parts)
	local found,why=directoryExists(parts)
	if not found then return false,why or ("Folder not found: "..path) end
	previous,cwd=cwd,parts
	return true,path
end

local function mkdir(arg)
	local recursive=arg:match("^%-p%s+")~=nil
	if recursive then arg=arg:gsub("^%-p%s+","") end
	if arg=="" or arg=="-p" then return false,builtins.mkdir[1] end
	local parts,err=resolve(arg)
	if not parts then return false,err end
	if not ctx.X.makefolder then return false,"This executor does not support makefolder" end
	local path=""
	local made=0
	if #parts==0 then return recursive,"Workspace root already exists" end
	for i,component in ipairs(parts) do
		path=path=="" and component or path.."/"..component
		local found,why=exists("isfolder",path)
		if found==nil then return false,why end
		if not found then
			if not recursive and i<#parts then return false,"Missing parent folder. Use mkdir -p to create parents." end
			if ctx.X.isfile and exists("isfile",path) then return false,"File already exists: "..path end
			local ok=pcall(ctx.X.makefolder,path)
			if not ok or not exists("isfolder",path) then return false,"Could not create "..path end
			made+=1
		end
	end
	if made==0 then return recursive,"Directory already exists: "..path end
	return true,"Created "..path
end

local function readSource(path)
	local folder,err=exists("isfolder",path)
	if folder==nil then return nil,err end
	if folder then return nil,"Expected a file, found a directory" end
	local found,why=exists("isfile",path)
	if found==nil then return nil,why end
	if not found then return false end
	local ok,text=pcall(ctx.X.readfile,path)
	if not ok or type(text)~="string" then return nil,"Cannot read "..path end
	return text
end

local function splitSource(text)
	local pages={}
	local start=1
	repeat
		local last=math.min(#text,start+11999)
		if last<#text then
			local newline=text:sub(start,last):match(".*()\n")
			if newline and newline>5000 then
				last=start+newline-1
			else
				while text:byte(last+1)>=128 and text:byte(last+1)<192 do last-=1 end
			end
		end
		table.insert(pages,text:sub(start,last))
		start=last+1
	until start>#text
	return pages
end

local function openSource(arg)
	if arg=="" or arg:sub(-1)=="/" then return nil,builtins.nano[1] end
	local parts,err=resolve(arg)
	if not parts then return nil,err end
	if #parts==0 or not lower(parts[#parts]):match("%.luau?$") then return nil,"Choose a .lua or .luau file" end
	local parent=table.clone(parts)
	table.remove(parent)
	local found,why=directoryExists(parent)
	if not found then return nil,why or "Parent folder is missing. Create it with mkdir first." end
	if not ctx.X.readfile or not ctx.X.writefile then return nil,"nano needs readfile and writefile support" end
	local path=pathOf(parts)
	local original,reason=readSource(path)
	if original==nil then return nil,reason end
	local text=original or ""
	if text:find("%z") or not utf8.len(text) then return nil,"Expected UTF-8 source text" end
	local crlf=text:find("\r\n",1,true)~=nil
	if crlf then
		text=text:gsub("\r\n","\n")
		if text:find("\r",1,true) or text:gsub("\n","\r\n")~=original then return nil,"Mixed line endings. Normalize the file before editing." end
	end
	return {path=path,original=original,crlf=crlf,pages=splitSource(text),index=1}
end

local function saveSource(doc)
	if not ctx.Core.canUse("terminal") then return false,"Owner or tester access required" end
	local text=table.concat(doc.pages)
	if text:find("%z") or not utf8.len(text) then return false,"Invalid UTF-8 source. Save canceled." end
	if doc.crlf then text=text:gsub("\r\n","\n"):gsub("\n","\r\n") end
	local disk,err=readSource(doc.path)
	if disk==nil then return false,err end
	if disk~=doc.original then return false,"File changed on disk. Save canceled." end
	if text==disk then return true,"No changes to save" end
	local backup
	if disk~=false then
		local base=doc.path.."."..os.time()
		for i=1,100 do
			local candidate=base.."."..i..".bak"
			if exists("isfile",candidate)==false and exists("isfolder",candidate)==false then
				backup=candidate
				break
			end
		end
		if not backup or not pcall(ctx.X.writefile,backup,disk) or readSource(backup)~=disk then
			return false,"Backup failed. Original left untouched."
		end
	end
	if readSource(doc.path)~=disk then return false,"File changed during save. Write canceled." end
	local wrote=pcall(ctx.X.writefile,doc.path,text)
	if not wrote or readSource(doc.path)~=text then
		return false,"Could not verify save"..(backup and ". Backup: "..backup or "")
	end
	doc.original=text
	doc.dirty=false
	return true,string.format("Wrote %d bytes%s",#text,backup and "  ·  Backup: "..backup or "")
end

local function directory(arg)
	local x = ctx.X
	if not x.listfiles then return false, "This executor does not support listfiles" end
	local parts,err=resolve(arg)
	if not parts then return false,err end
	local dir=pathOf(parts)
	local files
	if dir=="" then
		files,err=workspaceFiles()
		if not files then return false,err end
	else
		local ok,result=pcall(x.listfiles,dir)
		if not ok or type(result)~="table" then return false,"Directory unavailable: "..displayPath(parts) end
		files=result
	end
	local names = {}
	for _,path in ipairs(files) do
		local name = tostring(path):gsub("\\","/"):match("([^/]+)/?$")
		if name and name~="." and name~=".." then
			local folder, yes = false, false
			if x.isfolder then folder,yes = pcall(x.isfolder,dir=="" and name or dir.."/"..name) end
			table.insert(names,name..(folder and yes and "/" or ""))
		end
	end
	table.sort(names)
	return true, displayPath(parts)..(#parts>0 and "/" or "").."\n"..(#names>0 and table.concat(names,"\n") or "(empty)")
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

local function shortPath()
	local here,base=pathOf(cwd),pathOf(home)
	if here==base then return "~" end
	if base~="" and here:sub(1,#base+1)==base.."/" then return "~"..here:sub(#base+1) end
	return "/"..here
end

local function escape(text)
	return (tostring(text):gsub("[&<>\"']",{["&"]="&amp;",["<"]="&lt;",[">"]="&gt;",['"']="&quot;",["'"]="&apos;"}))
end

local function commonPrefix(list)
	local out=list[1]
	for _,item in ipairs(list) do
		while item:sub(1,#out)~=out do out=out:sub(1,-2) end
	end
	while out~="" and not utf8.len(out) do out=out:sub(1,-2) end
	return out
end

local function completions(entries,text)
	local word,arg=text:match("^(%S+)%s+(.*)$")
	local head,stem,found="",text,{}
	if not word then
		local seen={}
		for _,e in ipairs(entries) do
			local id=tostring(e.def.id)
			if not seen[id] and id:sub(1,#text)==lower(text) then
				seen[id]=true
				table.insert(found,id)
			end
		end
		table.sort(found)
		return head,stem,found," "
	end
	word=lower(word)
	if word~="cd" and word~="ls" and word~="nano" and word~="mkdir" then return head,stem,found,"" end
	local folder=arg:match("^(.*/)") or ""
	head,stem=text:sub(1,#text-#arg)..folder,arg:sub(#folder+1)
	local ok,listing=directory(folder)
	if not ok then return head,stem,found,"" end
	local first=true
	for name in listing:gmatch("[^\n]+") do
		if not first and name~="(empty)" and name:sub(1,#stem)==stem and (word=="ls" or word=="nano" or name:sub(-1)=="/") then
			table.insert(found,name)
		end
		first=false
	end
	return head,stem,found,""
end

local function execute(s,line)
	if not ctx.Core.canUse("terminal") then return false,"Owner or tester access required" end
	local word,arg = line:match("^(%S+)%s*(.*)$")
	word=lower(word)
	local cmd,D=ctx.Cmd,ctx.Core.Dispatch
	if builtins[word] then
		if word=="console" then return console(lower(arg),s.write) end
		if word=="ls" then return directory(arg) end
		if word=="pwd" then return true,displayPath(cwd) end
		if word=="cd" then return changeDirectory(arg) end
		if word=="mkdir" then return mkdir(arg) end
		if word=="nano" then return s.nano(arg) end
		if word=="clear" then s.clear() return true end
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
		if word=="help" then
			local groups={{title="Terminal Commands",rows={}},{title="Script Commands",rows={}}}
			for _,entry in ipairs(s.entries) do
				local d=entry.def
				local group=groups[entry.owner=="terminal" and 1 or 2]
				local usage=tostring(d.usage or d.id)
				local desc=trim(d.desc or "")
				if desc=="" then desc=tostring(d.name or d.id) end
				table.insert(group.rows,{usage,desc})
			end
			return true,groups
		end
		local rows={}
		local words=Module.words(arg)
		for _,e in ipairs(s.entries) do
			local d=e.def
			if (word=="ps" and e.owner=="hub" and cmd.isOn(d.id)) or (word=="grep" and Module.matches(e,words)) then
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
	if s.hideSnap then s.hideSnap() end
	if s.cancelMotion then s.cancelMotion() end
	if s.doc then
		s.capture()
		if s.doc.dirty or s.minimize or s.saving then draft=s.doc end
	end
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
function Module.center()
	if current and current.floating then current.center() end
end
function Module.isFloating()
	return current~=nil and current.floating==true and not current.closing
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
	draft=nil
	cwd,previous={},nil
	if suspended then
		for _,o in ipairs(suspended.lines) do o:Destroy() end
		suspended=nil
	end

end
function Module.init(context)
	assert(context.Core.canUse("terminal"),"Owner or tester access required")
	ctx=context
	home,cwd,previous={},{},nil
	local parts,err=resolve(ctx.directory)
	assert(parts,err)
	home=parts
	cwd=table.clone(home)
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
	local fontSize=linux and 14 or 13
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
			o.TextSize=fontSize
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
	local full=true
	local posX,posY,drag,lastTap
	local w,h,snapped
	local handles={}
	local dock=ctx.terminalDock and ctx.terminalDock(true)
	s.dock=dock
	local root=box(surface,xy(0,0),wh(1,0,1,0))
	root.Name="Window"
	root.BackgroundTransparency=0
	root.Active=true
	root.ClipsDescendants=false
	local outline=box(root,xy(2,2),wh(1,-4,1,-4))
	outline.Name="Outline"
	outline.ZIndex=5
	local edge=make("UIStroke",outline,{Color=accent,Thickness=linux and 2 or 1})
	local radius=linux and 12 or 9
	local outlineCorner=make("UICorner",outline,{CornerRadius=UDim.new(0,radius-2)})
	local corner=make("UICorner",root,{CornerRadius=UDim.new(0,radius)})
	local titleHeight=linux and 38 or 42
	local bar=box(root,xy(0,0),wh(1,0,0,titleHeight))
	bar.Name="Title"
	bar.BackgroundColor3=linux and base or T.card2
	bar.BackgroundTransparency=linux and 1 or 0
	local barCorner
	if not linux then
		barCorner=make("UICorner",bar,{CornerRadius=UDim.new(0,radius)})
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
	local caption
	if linux then
		caption=label(bar,0,0,0,titleHeight,"kitty",T.sub)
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
	local motion
	local tweenService=game:GetService("TweenService")
	function s.cancelMotion()
		if motion then
			motion:Cancel()
			motion=nil
		end
	end
	local function bounds(zone)
		local size=surface.AbsoluteSize
		local height=size.Y
		if not s.detached then height-=math.min(math.floor(size.Y*.28),math.ceil((dock and dock.AbsoluteSize.Y or 52)+18)) end
		local x=math.floor(size.X*zone.x/zone.cols)
		local y=math.floor(height*zone.y/zone.rows)
		return x,y,math.floor(size.X*(zone.x+1)/zone.cols)-x,math.floor(height*(zone.y+1)/zone.rows)-y
	end
	local function fit(animate)
		local size=surface.AbsoluteSize
		if size.X<1 or size.Y<1 then return end
		local reserve=math.min(math.floor(size.Y*.28),math.ceil((dock and dock.AbsoluteSize.Y or 52)+18))
		s.floating=not full
		surface.ZIndex=full and 0 or 5000
		if snapped then
			posX,posY,w,h=bounds(snapped)
			if w<260 or h<162 then snapped=nil end
		end
		w=math.clamp(w or math.clamp(math.floor(size.X*.73),310,1024),math.min(260,size.X),size.X)
		h=math.clamp(h or math.clamp(math.floor(size.Y*.74),210,720),math.min(162,size.Y),size.Y)
		for _,handle in ipairs(handles) do handle.Visible=not full end
		posX=posX or math.floor((size.X-w)/2)
		posY=posY or math.floor((size.Y-h)/2)
		local targetPosition=full and xy(0,0) or xy(posX,posY)
		local targetSize=full and wh(1,0,1,0) or xy(w,h)
		s.cancelMotion()
		if animate==true and ctx.S.animations then
			local timing=TweenInfo.new(.25/math.max(.5,ctx.S.animSpeed or 1),Enum.EasingStyle.Quart,Enum.EasingDirection.Out)
			motion=tweenService:Create(root,timing,{Position=targetPosition,Size=targetSize})
			motion:Play()
		else
			root.Position=targetPosition
			root.Size=targetSize
		end
		corner.CornerRadius=UDim.new(0,full and 0 or radius)
		outlineCorner.CornerRadius=UDim.new(0,full and 0 or radius-2)
		if barCorner then barCorner.CornerRadius=corner.CornerRadius end
		if caption then
			caption.Position=xy(full and 100 or 0,0)
			caption.Size=wh(1,full and -100 or 0,0,titleHeight)
			caption.TextXAlignment=full and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
		end
		outline.Position=xy(2,2)
		outline.Size=wh(1,-4,1,-4)
		bar.Position=xy(0,0)
		output.Position=xy(margin,titleHeight+10)
		output.Size=wh(1,-2*margin,1,-titleHeight-18-(full and reserve or 0))
	end
	function s.center()
		drag,snapped,posX,posY=nil,nil,nil,nil
		s.hideSnap()
		fit(true)
	end
	local function attach()
		if s.detached then
			snapped=nil
			s.detached=false
			s.stage=ctx.Core.Stage
			s.stageVisible=s.stage.Visible
			s.stage.Visible=false
			s.dock=ctx.terminalDock(true)
		end
	end
	s.detach=function()
		drag=nil
		s.hideSnap()
		snapped=nil
		if s.detached then return end
		s.detached=true
		s.stage.Visible=s.stageVisible
		s.stage=nil
		s.dock=nil
		ctx.terminalDock(false)
	end
	s.restore=function()
		local animate=s.maximizeRequested and not full
		attach()
		if s.maximizeRequested then full=true end
		s.maximizeRequested=nil
		s.hideSnap()
		drag=nil
		fit(animate)
	end
	local function maximize()
		s.hideSnap()
		drag=nil
		if full then
			full=false
			fit(true)
		else
			s.maximizeRequested=true
			if s.detached then ctx.Panel.go("commands") else s.restore() end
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
	local picker=box(surface,xy(0,0),xy(0,0),T.card2)
	picker.Name="SnapLayouts"
	picker.ZIndex=20
	picker.Visible=false
	picker.Active=true
	local rim=make("UIStroke",picker,{Color=T.stroke,Thickness=1})
	local preview=box(surface,xy(0,0),xy(0,0),accent)
	preview.Name="SnapPreview"
	preview.BackgroundTransparency=.86
	preview.ZIndex=19
	preview.Visible=false
	local border=make("UIStroke",preview,{Color=accent,Thickness=2})
	local groups,targets={},{}
	local chosen,pop,pickerTop
	local function highlight(zone)
		if chosen==zone then return end
		if chosen then chosen.button.BackgroundColor3=T.sub end
		chosen=zone
		preview.Visible=zone~=nil
		if not zone then return end
		zone.button.BackgroundColor3=accent
		local x,y,bw,bh=bounds(zone)
		if zone.full then x,y,bw,bh=0,0,surface.AbsoluteSize.X,surface.AbsoluteSize.Y end
		preview.Position=xy(x+4,y+4)
		preview.Size=xy(bw-8,bh-8)
		preview.BackgroundColor3=accent
		border.Color=accent
	end
	function s.hideSnap()
		if pop then pop:Cancel() pop=nil end
		picker.Visible=false
		highlight(nil)
	end
	local function selectZone(zone)
		s.hideSnap()
		drag=nil
		if zone.full then
			if not full then maximize() end
		else
			snapped=zone
			fit(true)
		end
	end
	local function group(cols,rows)
		local g={cols=cols,rows=rows,zones={}}
		table.insert(groups,g)
		for y=0,rows-1 do
			for x=0,cols-1 do
				local b=box(picker,xy(0,0),xy(0,0),nil,"TextButton","",white)
				b.Name=string.format("Snap%dx%d_%d_%d",cols,rows,x,y)
				b.BackgroundTransparency=.12
				b.BackgroundColor3=T.sub
				b.AutoButtonColor=false
				make("UICorner",b,{CornerRadius=UDim.new(0,4)})
				local z={button=b,x=x,y=y,cols=cols,rows=rows,full=cols*rows==1}
				table.insert(g.zones,z)
				table.insert(targets,z)
				on(b.Activated,function() if picker.Visible and not drag then selectZone(z) end end)
				on(b.MouseEnter,function() if picker.Visible and not drag then highlight(z) end end)
				on(b.MouseLeave,function() if chosen==z and not drag then highlight(nil) end end)
			end
		end
	end
	group(1,1)
	group(2,1)
	group(2,2)
	group(3,1)
	group(1,2)
	local function showSnap()
		local size=surface.AbsoluteSize
		local left=10
		for _,g in ipairs(groups) do
			local _,_,bw,bh=bounds(g.zones[1])
			local allowed=g.zones[1].full or (bw>=260 and bh>=162)
			local gw=g.cols==3 and 96 or 80
			for _,z in ipairs(g.zones) do
				z.button.Visible=allowed
				if allowed then
					z.button.Position=xy(left+z.x*gw/g.cols,10+z.y*28)
					z.button.Size=xy(gw/g.cols-3,56/g.rows-3)
					z.button.BackgroundColor3=T.sub
				end
			end
			if allowed then left+=gw+9 end
		end
		local top=math.min(56,math.max(0,size.Y-76))
		pickerTop=top
		local x=math.floor((size.X-left+2)/2)
		picker.Size=xy(left-2,73)
		picker.BackgroundColor3=T.card2
		rim.Color=T.stroke
		picker.Visible=true
		picker.Position=xy(x,top)
		if ctx.S.animations then
			picker.Position=xy(x,-76)
			pop=tweenService:Create(picker,TweenInfo.new(.19/math.max(.5,ctx.S.animSpeed or 1),Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Position=xy(x,top)})
			pop:Play()
		end
	end
	local function inside(obj,p)
		local origin,size=obj.AbsolutePosition,obj.AbsoluteSize
		return p.X>=origin.X and p.Y>=origin.Y and p.X<origin.X+size.X and p.Y<origin.Y+size.Y
	end
	local function pointer(evt)
		return evt.UserInputType==Enum.UserInputType.Touch or evt.UserInputType==Enum.UserInputType.MouseButton1
	end
	on(inputService.InputBegan,function(evt)
		if picker.Visible and pointer(evt) and not inside(picker,evt.Position) then s.hideSnap() end
	end)
	local function begin(evt,hx,hy)
		if drag or not pointer(evt) then return end
		s.hideSnap()
		local p=evt.Position
		drag={event=evt,touch=evt.UserInputType==Enum.UserInputType.Touch,x=p.X,y=p.Y,left=posX,upper=posY,
			hx=hx,hy=hy,w=w,h=h,fraction=math.clamp((p.X-root.AbsolutePosition.X)/math.max(1,root.AbsoluteSize.X),0,1)}
	end
	on(strip.InputBegan,function(evt) begin(evt) end)
	local grip=inputService.TouchEnabled and 12 or 7
	local function handle(hx,hy)
		local cornerGrip=hx~=0 and hy~=0
		local span=cornerGrip and grip*3 or grip*2
		local function axis(dir)
			if dir==0 then return 0,grip*2,1,-grip*4 end
			return dir<0 and 0 or 1,dir<0 and -grip or grip-span,0,span
		end
		local x,dx,sx,sw=axis(hx)
		local y,dy,sy,sh=axis(hy)
		local hit=box(root,wh(x,dx,y,dy),wh(sx,sw,sy,sh))
		hit.Name="Resize"..(hy<0 and "Top" or hy>0 and "Bottom" or "")..(hx<0 and "Left" or hx>0 and "Right" or "")
		hit.Active=true
		hit.ZIndex=cornerGrip and 12 or 11
		table.insert(handles,hit)
		on(hit.MouseEnter,function() if not full then edge.Thickness=3 end end)
		on(hit.MouseLeave,function() edge.Thickness=linux and 2 or 1 end)
		on(hit.InputBegan,function(evt) if not full then begin(evt,hx,hy) end end)
	end
	for x=-1,1 do for y=-1,1 do if x~=0 or y~=0 then handle(x,y) end end end
	local function stretch(start,length,dir,delta,limit,minimum)
		if dir<0 then
			local finish=start+length
			local first=math.clamp(start+delta,math.min(start,0),math.max(start,finish-minimum))
			return first,finish-first
		elseif dir>0 then
			local available=math.max(length,limit-start)
			return start,math.clamp(length+delta,math.min(minimum,available),available)
		end
		return start,length
	end
	on(inputService.InputChanged,function(evt)
		local d=drag
		if not d or (d.touch and evt~=d.event) or (not d.touch and evt.UserInputType~=Enum.UserInputType.MouseMovement) then return end
		local dx,dy=evt.Position.X-d.x,evt.Position.Y-d.y
		if not d.moved and dx*dx+dy*dy<25 then return end
		d.moved=true
		lastTap=nil
		snapped=nil
		if d.hx then
			posX,w=stretch(d.left,d.w,d.hx,dx,surface.AbsoluteSize.X,260)
			posY,h=stretch(d.upper,d.h,d.hy,dy,surface.AbsoluteSize.Y,162)
			fit()
			return
		end
		if full then
			full=false
			d.left=d.x-surface.AbsolutePosition.X-w*d.fraction
			d.upper=d.y-surface.AbsolutePosition.Y-math.floor(titleHeight/2)
		end
		posX,posY=d.left+dx,d.upper+dy
		fit()
		local y=evt.Position.Y-surface.AbsolutePosition.Y
		if y<=32 and not picker.Visible then showSnap() end
		if picker.Visible then
			if y>pickerTop+102 then s.hideSnap() return end
			if y<pickerTop then highlight(nil) return end
			for _,z in ipairs(targets) do
				if z.button.Visible and inside(z.button,evt.Position) then highlight(z) return end
			end
			highlight(nil)
		end
	end)
	on(inputService.InputEnded,function(evt)
		local d=drag
		if not d or (d.touch and evt~=d.event) or (not d.touch and evt.UserInputType~=Enum.UserInputType.MouseButton1) then return end
		drag=nil
		if d.hx then return end
		if chosen and picker.Visible then
			selectZone(chosen)
		elseif d.moved and not full and ctx.Panel.open and not ctx.HUB.hidden and evt.Position.Y>=surface.AbsolutePosition.Y+surface.AbsoluteSize.Y-24 then
			maximize()
		elseif not d.moved then
			local now=os.clock()
			if lastTap and now-lastTap<.35 then lastTap=nil maximize() else lastTap=now end
		end
	end)
	on(inputService.WindowFocusReleased,function() drag=nil lastTap=nil s.hideSnap() end)
	if dock then on(dock:GetPropertyChangedSignal("AbsoluteSize"),fit) end
	on(surface:GetPropertyChangedSignal("AbsoluteSize"),function() drag=nil s.hideSnap() fit() end)
	if ctx.S.animations then
		root.Position=wh(.035,0,.055,0)
		root.Size=wh(.93,0,.93,0)
	end
	fit(true)
	s.stage=ctx.Core.Stage
	s.stageVisible=s.stage.Visible
	s.stage.Visible=false
	local prompt=box(output,xy(0,0),wh(1,-6,0,32))
	prompt.LayoutOrder=2147483647
	local function promptText()
		return nickname.."@hub "..(linux and shortPath() or "~").." >"
	end
	local prefix=promptText()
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
		local width=math.ceil(ctx.textWidth(prefix,fontSize,Enum.Font.Code))+8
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
	local fetchHeight,tailY=281,117
	local function arrangeFetch(group)
		local portrait=group:FindFirstChild("Portrait")
		local info=group:FindFirstChild("Details")
		if not info then return end
		local width=output.AbsoluteSize.X
		local side=portrait and width>=445 and math.min(fetchHeight+18,math.floor(width*.39),math.max(180,output.AbsoluteSize.Y-70)) or 0
		local above=portrait and side==0 and 126 or 0
		local size=side>0 and side-18 or 118
		if portrait then portrait.Size=xy(size,size) end
		local key=info:FindFirstChild("KernelLabel")
		local value=info:FindFirstChild("KernelValue")
		local tail=info:FindFirstChild("AfterKernel")
		if not key or not value or not tail then return end
		local wrap=ctx.textWidth(value.Text,fontSize,Enum.Font.Code)>width-side-66
		local extra=wrap and 18 or 0
		local align=wrap and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center
		key.Size=xy(60,18+extra)
		key.TextYAlignment=align
		value.TextYAlignment=align
		value.TextWrapped=wrap
		value.Size=wh(1,-60,0,18+extra)
		tail.Position=xy(0,tailY+extra)
		info.Position=xy(side,above)
		info.Size=wh(1,-side,0,fetchHeight+extra)
		group.Size=wh(1,-6,0,above+math.max(side,fetchHeight+extra))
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
			local portrait=make("ImageLabel",groupBox,{Name="Portrait",Image=asset,BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit})
			make("UICorner",portrait,{CornerRadius=UDim.new(0,10)})
		end
		local info=box(groupBox,xy(0,0),wh(1,0,0,fetchHeight))
		info.Name="Details"
		local data={{"OS",linux and "Arch Linux" or "Windows"},{"Host","Atsuko Hub"},{"Build","Beta v"..ctx.HUB_VERSION},{"Kernel",build},{"Uptime",string.format("%dh %dm %ds",seconds//3600,seconds//60%60,seconds%60)},{"Cmds",#s.entries},{"User",nickname},{"Shell","Luau"},{"Term",linux and "kitty" or "Atsuko Terminal"},{"Font","Code "..fontSize}}
		tintLabel(label(info,0,0,0,18,nickname.."@hub",accent))
		label(info,0,18,0,18,string.rep("-",(utf8.len(nickname) or #nickname)+4),white)
		local tail=box(info,xy(0,tailY),wh(1,0,0,fetchHeight-tailY))
		tail.Name="AfterKernel"
		for i,pair in ipairs(data) do
			local parent=i>4 and tail or info
			local y=i>4 and ((i-5)*18+(i>6 and 9 or 0)) or 18+i*18
			local key=tintLabel(label(parent,0,y,0,18,pair[1],accent))
			local value=label(parent,60,y,-60,18,tostring(pair[2]),white)
			if pair[1]=="Kernel" then
				key.Name="KernelLabel"
				value.Name="KernelValue"
				value.TextTruncate=Enum.TextTruncate.None
			end
		end
		for i,c in ipairs({T.card2,T.red,T.green,T.yellow,T.blue,T.violet,accent,T.text}) do
			for y=0,1 do
				local swatch=box(tail,xy((i-1)*22,fetchHeight-tailY-30+y*13),xy(22,13))
				swatch.BackgroundTransparency=0
				swatch.BackgroundColor3=c:Lerp(T.text,y*.23)
			end
		end
		arrangeFetch(groupBox)
	end
	local editor=box(root,output.Position,output.Size,base)
	editor.Name="Nano"
	editor.Visible=false
	local function alignEditor()
		editor.Position=output.Position
		editor.Size=output.Size
	end
	on(output:GetPropertyChangedSignal("Position"),alignEditor)
	on(output:GetPropertyChangedSignal("Size"),alignEditor)
	local title=label(editor,6,0,-12,22,"",accent)
	local search=box(editor,xy(4,24),wh(1,-76,0,30),T.card,"TextBox","")
	search.Name="NanoSearch"
	search.PlaceholderText="Find in file"
	local pane=scroll(editor,xy(4,58),wh(1,-8,1,-124),false)
	pane.AutomaticCanvasSize=Enum.AutomaticSize.Y
	local code=box(pane,xy(2,0),wh(1,-9,1,0),nil,"TextBox","")
	code.Name="NanoSource"
	code.MultiLine=true
	code.TextWrapped=true
	code.TextTruncate=Enum.TextTruncate.None
	code.TextYAlignment=Enum.TextYAlignment.Top
	code.AutomaticSize=Enum.AutomaticSize.Y
	local status=box(editor,wh(0,4,1,-64),wh(1,-8,0,28),nil,"TextLabel","",T.sub)
	status.TextSize=11
	status.TextTruncate=Enum.TextTruncate.None
	status.TextWrapped=true
	local discard,loading=false,false
	local lastQuery,lastEnd
	local function message(text,kind)
		status.Text=text
		status.TextColor3=colors[kind] or T.sub
	end
	local function heading()
		local d=s.doc
		title.Text=string.format("nano  %d/%d  %s%s",d.index,#d.pages,d.dirty and "* " or "",d.path)
	end
	local function capture()
		local d=s.doc
		if d and code.Text~=d.pages[d.index] then
			d.pages[d.index]=code.Text
			d.dirty=true
			lastQuery=nil
			discard=false
			heading()
		end
	end
	s.capture=capture
	local function page(i)
		local d=s.doc
		if not d or i<1 or i>#d.pages then return false end
		local old=d.index
		loading=true
		code.Text=d.pages[i]
		if code.Text~=d.pages[i] then
			code.Text=d.pages[old]
			loading=false
			message("This page exceeds the device's text limit.","error")
			return false
		end
		d.index=i
		loading=false
		pane.CanvasPosition=Vector2.zero
		heading()
		return true
	end
	local function showDoc(d)
		s.doc=d
		if not page(d.index) then s.doc=nil return false,"Cannot load this text without truncation" end
		editor.Visible=true
		output.Visible=false
		discard=false
		lastQuery=nil
		search.Text=""
		message(d.dirty and "Restored unsaved edits" or (d.original==false and "New file · Save to create" or "Ctrl+O  Save    Ctrl+X  Exit"))
		return true
	end
	function s.nano(arg)
		local d,err=openSource(arg)
		if not d or current~=s then return false,err end
		return showDoc(d)
	end
	local function finish()
		if not s.doc or s.saving then return end
		capture()
		if s.doc.dirty and not discard then
			discard=true
			message("Unsaved edits. Exit again to discard or choose Save.","warn")
			return
		end
		local d=s.doc
		s.doc=nil
		editor.Visible=false
		output.Visible=true
		s.write((d.dirty and "Discarded edits to " or "Closed ")..d.path,d.dirty and "warn" or "info")
		later(.04,bottom)
	end
	local function save()
		if not s.doc or s.saving then return end
		capture()
		discard=false
		s.saving=true
		message("Saving…","info")
		code.TextEditable=false
		local ok,success,result=pcall(saveSource,s.doc)
		s.saving=false
		if current~=s then return end
		code.TextEditable=true
		if not ok then result,success=tostring(success),false end
		message(result,success and "ok" or "error")
		if success then
			s.doc.dirty=false
			s.write(s.doc.path.."  ·  "..result,"ok")
		end
		heading()
	end
	local function find()
		local d=s.doc
		local q=search.Text
		if not d or s.saving or q=="" then return end
		capture()
		local offset=0
		for j=1,d.index-1 do offset+=#d.pages[j] end
		local pos=math.max(1,code.CursorPosition or 1)
		local start=offset+(utf8.offset(code.Text,pos) or 1)
		local text=table.concat(d.pages)
		if lastQuery==q then start=lastEnd+1 end
		local hit=text:find(q,start,true) or text:find(q,1,true)
		if not hit then message("No match","warn") return end
		lastQuery,lastEnd=q,hit+#q-1
		for i,part in ipairs(d.pages) do
			if hit<=#part then
				if not page(i) then return end
				local first=utf8.len(part:sub(1,hit-1))+1
				code:CaptureFocus()
				code.CursorPosition=math.min(first+utf8.len(q),utf8.len(part)+1)
				code.SelectionStart=first
				message("Match on page "..i,"info")
				return
			end
			hit-=#part
		end
	end
	local function action(caption,x,fn)
		local button=box(editor,wh(x,2,1,-34),wh(.25,-4,0,32),T.card2,"TextButton",caption,white)
		button.Name="Nano"..caption
		button.TextXAlignment=Enum.TextXAlignment.Center
		on(button.Activated,fn)
		return button
	end
	local function move(step)
		if not s.doc or s.saving then return end
		capture()
		discard=false
		lastQuery=nil
		if page(s.doc.index+step) then message("Page "..s.doc.index.." of "..#s.doc.pages) end
	end
	action("Prev",0,function() move(-1) end)
	action("Next",.25,function() move(1) end)
	action("Save",.5,save)
	action("Exit",.75,finish)
	local findButton=action("Find",0,find)
	findButton.Size=xy(64,30)
	findButton.Position=wh(1,-68,0,24)
	on(search.FocusLost,function(enter) if enter then find() end end)
	on(code:GetPropertyChangedSignal("Text"),function()
		if not loading and s.doc and code.Text~=s.doc.pages[s.doc.index] then capture() message("Modified · Save to write all pages") end
	end)
	on(code:GetPropertyChangedSignal("CursorPosition"),function()
		if not s.doc or loading or code.CursorPosition<1 then return end
		local offset=utf8.offset(code.Text,code.CursorPosition)
		if not offset then return end
		local prefixText=code.Text:sub(1,offset-1).."|"
		local y=ctx.Core.TextService:GetTextSize(prefixText,code.TextSize,code.Font,Vector2.new(math.max(1,code.AbsoluteSize.X),1000000)).Y
		local topY=pane.CanvasPosition.Y
		if y<topY+18 or y>topY+pane.AbsoluteWindowSize.Y then
			pane.CanvasPosition=Vector2.new(0,math.max(0,y-pane.AbsoluteWindowSize.Y*.5))
		end
	end)
	on(inputService.InputBegan,function(event)
		if not s.doc or not code:IsFocused() then return end
		local key=Enum.KeyCode
		if not (inputService:IsKeyDown(key.LeftControl) or inputService:IsKeyDown(key.RightControl)) then return end
		if event.KeyCode==key.O or event.KeyCode==key.S then save()
		elseif event.KeyCode==key.X and code.SelectionStart<1 then finish() end
	end)
	if draft then
		local ok,err=showDoc(draft)
		if ok then draft=nil else s.write(err,"error") end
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
	local function echo(line,suffix)
		if not linux then return s.write(prefix.." "..line,"info") end
		local l=s.write("","print")
		if l then
			l.RichText=true
			l.Text=string.format('<font color="#%s">%s</font> %s',accent:ToHex(),escape(prefix),escape(line..(suffix or "")))
		end
		return l
	end
	local function columns(names)
		local widest=0
		for _,name in ipairs(names) do widest=math.max(widest,utf8.len(name) or #name) end
		local cell=widest+2
		local chars=math.floor((output.AbsoluteWindowSize.X-8)/math.max(1,ctx.textWidth("M",fontSize,Enum.Font.Code)))
		local count=math.max(1,math.floor(chars/cell))
		local rows=math.ceil(#names/count)
		for row=1,rows do
			local parts={}
			for index=row,#names,rows do
				local name=names[index]
				local text=escape(name)
				if name:sub(-1)=="/" then text='<font color="#'..T.blue:ToHex()..'">'..text..'</font>' end
				table.insert(parts,text..string.rep(" ",cell-(utf8.len(name) or #name)))
			end
			local l=s.write("","print")
			if l then
				l.RichText=true
				l.Text=table.concat(parts)
			end
			if row%35==0 then
				task.wait()
				if current~=s then return end
			end
		end
	end
	local function shell(word,success,result,def,owner)
		local name=def and def.id or word
		if not success then
			if not builtins[word] and not def then
				s.write("luau: "..word..": command not found","error")
				return
			end
			s.write(name..": "..tostring(result or "failed"),"error")
			local usage=def and def.usage or builtins[word] and builtins[word][1]
			if usage and usage~=result then s.write("usage: "..usage) end
			return
		end
		if not builtins[word] then
			if result~=nil and tostring(result)~="" then
				s.write(tostring(result))
			elseif owner=="hub" and def and def.kind=="toggle" then
				s.write(name..": "..(ctx.Cmd.isOn(name) and "enabled" or "disabled"))
			end
			return
		end
		if word=="clear" or word=="mkdir" or word=="cd" or result==nil then return end
		if word=="history" then
			for i,value in ipairs(history) do s.write(string.format("%5d  %s",i,value)) end
		elseif word=="ls" then
			local files=result:match("^[^\n]+\n(.*)$")
			if files and files~="(empty)" then
				local names={}
				for entry in files:gmatch("[^\n]+") do table.insert(names,entry) end
				columns(names)
			end
		elseif word=="ps" or word=="grep" then
			if result=="No matches" then return end
			local n=0
			for row in tostring(result):gmatch("[^\n]+") do
				n+=1
				if n%35==0 then
					task.wait()
					if current~=s then return end
				end
				s.write(row)
			end
		else
			s.write(result)
		end
	end
	local function present(word,success,result,elapsed,def,owner)
		if linux and not (success and word=="help") then return shell(word,success,result,def,owner) end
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
		if word=="help" then
			local first
			for _,group in ipairs(result) do
				local title=s.write(group.title,"info")
				first=first or title
				s.write(string.rep("─",#group.title))
				for i,row in ipairs(group.rows) do
					if i%35==0 then
						task.wait()
						if current~=s then return end
					end
					local narrow=output.AbsoluteWindowSize.X<475 or #row[1]>25
					local text=narrow and ("  "..row[1].."\n    "..row[2]) or string.format("  %-26s  %s",row[1],row[2])
					s.write(text)
				end
				if #group.rows==0 then s.write("  No commands registered.") end
			end
			s.write("Use man <command> for usage and aliases.","info")
			s.helpStart=first
		elseif word=="grep" or word=="ps" then
			local rows={}
			for row in tostring(result):gmatch("[^\n]+") do table.insert(rows,row) end
			local count=result=="No matches" and 0 or #rows
			local title=word=="ps" and "Active commands" or "Search results"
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
			local labels={cd="Directory",pwd="Directory",date="Local time",whoami="User",uname="Kernel",which="Provider"}
			if labels[word] then field(labels[word],result) else s.write(result) end
		end
	end
	local function submit(raw)
		local line=trim(raw)
		if s.doc or busy or current~=s then return end
		if line=="" then
			if linux then
				input.Text=""
				echo("")
				later(.05,bottom)
			end
			return
		end
		if not ctx.Core.canUse("terminal") then Module.hide() return end
		watching=nil
		s.helpStart=nil
		table.clear(live)
		busy=true
		table.insert(history,line)
		if #history>80 then table.remove(history,1) end
		input.Text=""
		input.TextEditable=false
		input.PlaceholderText=linux and "" or "Running…"
		local word,arg=lower(line):match("^(%S+)%s*(.*)$")
		echo(line)
		local def,owner
		if not builtins[word] then
			if ctx.Core.Dispatch then def,owner=ctx.Core.Dispatch:resolve(word)
			else def,owner=ctx.Cmd.by[word] or ctx.Cmd.off[word],"hub" end
		end
		local progress=not linux and s.write("Running "..word.."…","info") or nil
		s.progress,s.started=progress,false
		bottom()
		later(not linux and ctx.S.animations and .32 or 0,function()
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
			if progress and progress.Parent then progress:Destroy() end
			s.progress=nil
			local shown,err=pcall(present,word,success,result,os.clock()-startedAt,def,owner)
			if current~=s then return end
			if not shown then s.write(tostring(err),"error") end
			for _,o in ipairs(output:GetChildren()) do
				if o~=prompt and o:IsA("GuiObject") and o.LayoutOrder<=seq-800 then o:Destroy() end
			end
			prefix=promptText()
			lead.Text=prefix
			layout()
			busy=false
			input.TextEditable=true
			input.PlaceholderText=""
			if not s.helpStart and not s.doc and not s.detached and inputService.KeyboardEnabled and not inputService.TouchEnabled and not inputService:GetFocusedTextBox() then
				input:CaptureFocus()
			end
			later(.05,function()
				local first=s.helpStart
				if first and first.Parent then
					output.CanvasPosition=Vector2.new(0,math.max(0,output.CanvasPosition.Y+first.AbsolutePosition.Y-output.AbsolutePosition.Y))
				else
					bottom()
				end
			end)
		end)
	end
	if linux then
		local position,typed
		local function put(text)
			input.Text=text
			input.CursorPosition=#text+1
		end
		local function recall(step)
			if not position then
				if step>0 then return end
				position,typed=#history+1,input.Text
			end
			position=math.clamp(position+step,1,#history+1)
			put(history[position] or typed)
			if position>#history then position=nil end
		end
		local function complete()
			local text=input.Text:gsub("\t","")
			local head,stem,found,tail=completions(s.entries,text)
			if #found==1 then
				put(head..found[1]..(found[1]:sub(-1)=="/" and "" or tail))
				return
			end
			local shared=#found>0 and commonPrefix(found) or ""
			put(#shared>#stem and head..shared or text)
			if #found>1 and #shared<=#stem then
				echo(text)
				columns(found)
				later(.05,bottom)
			end
		end
		on(input.FocusLost,function() position=nil end)
		on(inputService.InputBegan,function(event)
			if s.doc or busy or not input:IsFocused() then return end
			local key=Enum.KeyCode
			local code=event.KeyCode
			local control=inputService:IsKeyDown(key.LeftControl) or inputService:IsKeyDown(key.RightControl)
			if code==key.Up then recall(-1)
			elseif code==key.Down then recall(1)
			elseif code==key.Tab then later(0,complete)
			elseif control and code==key.L then
				watching=nil
				table.clear(live)
				s.clear()
			elseif control and code==key.C and input.SelectionStart<1 then
				echo(input.Text,"^C")
				input.Text=""
				position=nil
				later(.05,bottom)
			end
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
		if not s.doc and evt.UserInputType==Enum.UserInputType.MouseButton1 and not busy then input:CaptureFocus() end
	end)
	if ctx.Core.showErrors and not s.doc then ctx.Core.showErrors=nil submit("console errors") end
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
