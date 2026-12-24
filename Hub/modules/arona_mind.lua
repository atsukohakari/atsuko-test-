local Mind = {}

local reactions = {
	edge = {"That drops away pretty fast. I'll check the footing.", "There's a ledge here. I need a safe landing."},
	blocked = {"Something's in my way. Let me look for a way around.", "I can't squeeze through there."},
	land = {"Made it! Both feet down.", "That landing went well!"},
}
local reasons = {
	edge = "The ground dropped away ahead of me.",
	blocked = "There wasn't enough room to go straight.",
	land = "I just landed a jump.",
	jump = "I found room for a jump.",
}
local function memory(s)
	if not s.mind then
		s.mind = {nextTalk=s.time+math.random(7,11), places={}, recent={}, heard={}}
	end
	return s.mind
end

local function mode(s,ctx)
	if s.hold then return "stay" end
	return ctx.Core.aronaExplore and "explore" or "follow"
end

local function ahead(s)
	if not s.face then return nil end
	local hit = workspace:Raycast(s.pos+Vector3.new(0,(s.height or 6)*0.5,0),s.face*8,s.params)
	if hit then return string.lower(hit.Material.Name) end
end

function Mind.describe(s)
	if not s or not s.pos then return "I'm looking for solid ground." end
	local wall = ahead(s)
	local ground = s.surface or "solid ground"
	local here = s.jumpPhase and ("I'm jumping over "..ground..".") or ("I'm on "..ground..".")
	if wall then return here.." There's "..wall.." in front of me." end
	if s.intent=="checking the space overhead" then return here.." No room overhead for a jump." end
	if s.event=="edge" then return here.." There's a drop ahead." end
	return here.." I don't see a wall ahead."
end

local function plan(s)
	if s.search then return "I'm looking for "..s.search.kind.."." end
	if s.hold then return "I'm staying here until you ask me to move." end
	if s.intent then return "I'm "..s.intent.."." end
	return "I'm checking where I can walk safely."
end

local function reason(s,m)
	if m.reason and s.time-m.reasonAt<12 then return m.reason end
	if s.hold then return "You asked me to stay here." end
	return plan(s)
end

function Mind.context(s)
	if not s then return Mind.describe(nil) end
	local m = memory(s)
	local info = Mind.describe(s).." "..plan(s)
	if m.reason and s.time-m.reasonAt<12 then info=info.." "..m.reason end
	if #m.places>1 then info=info.." Earlier terrain: "..m.places[#m.places-1].."." end
	return info
end

local function change(s,ctx,m,choice)
	m.offer=nil
	if choice=="quiet" or choice=="chat" then
		ctx.Core.aronaChatter=choice=="chat"
		m.pending=nil
	else
		s.nextOrder,s.search,s.result=nil,nil,nil
		s.hold=choice=="stay"
		if not s.hold then ctx.Core.aronaExplore=choice=="explore" end
		s.requestJump=false
		m.reason=nil
		m.pending=nil
	end
	if ctx.Bus then ctx.Bus.fire("aronaPrefs") end
	local confirmations={
		quiet="Okay. I'll only talk when you ask me.",
		chat="I'll tell you when I notice something!",
		stay="I'll wait here.",
		follow="I'll come find you and follow you.",
		explore="I'll pick my own route. Ask me to follow you anytime.",
	}
	return confirmations[choice]
end

local commands = {
	["jump"]="jump", ["hop"]="jump", ["jump now"]="jump", ["do a jump"]="jump",
	["follow"]="follow", ["follow me"]="follow", ["come here"]="follow", ["come back"]="follow", ["come to me"]="follow",
	["stay"]="stay", ["wait"]="stay", ["stay here"]="stay", ["stop moving"]="stay", ["hold still"]="stay", ["stay still"]="stay",
	["explore"]="explore", ["go explore"]="explore", ["walk freely"]="explore", ["roam"]="explore", ["stop following me"]="explore",
	["quiet"]="quiet", ["be quiet"]="quiet", ["stop talking"]="quiet", ["quiet mode"]="quiet",
	["chat"]="chat", ["start talking"]="chat", ["talk again"]="chat", ["chat on"]="chat",
}

local materials={
	grass=true,sand=true,snow=true,ice=true,rock=true,slate=true,concrete=true,wood=true,
	brick=true,plastic=true,metal=true,mud=true,asphalt=true,ground=true,pavement=true,
	cobblestone=true,marble=true,glass=true,fabric=true,woodplanks=true,smoothplastic=true,
}

function Mind.answer(s,ctx,text)
	if not s or type(text)~="string" then return nil end
	local m=memory(s)
	m.nextTalk=math.max(m.nextTalk,s.time+15)
	local q=text:lower():gsub("[%p%s]+"," "):match("^%s*(.-)%s*$")
	q=q:gsub("^hey ",""):gsub("^arona ",""):gsub("^deepseek ",""):gsub("^please ",""):gsub(" please$","")
	q=q:gsub("^can you ",""):gsub("^could you ",""):gsub("^would you ",""):gsub("^please ","")
	if q=="who are you" or q=="what s your name" or q=="what can you do" then
		return "I'm "..(s.profile and s.profile.name or "Arona").."! I can explore, follow you, stay, and jump. Try 'explore for 20 seconds then follow me'."
	end
	if q=="hi" or q=="hello" or q=="hey" or q=="hi arona" or q=="hello arona" or q=="hi deepseek" or q=="hello deepseek" then
		return "Hi! "..plan(s)
	end
	local target=q:match("^find ([%a ]+)$") or q:match("^look for ([%a ]+)$")
	if target then
		target=target:gsub("^some ",""):gsub("^the ",""):gsub(" ","")
		if materials[target] then
			if s.surface==target and s.pos and not s.jumpPhase then return "I'm already on "..target.."!" end
			change(s,ctx,m,"explore")
			s.search={kind=target,expires=s.time+45,scanAt=0}
			return "I'll look for "..target.." and stop if I find it."
		end
	end
	if q=="cancel plan" or q=="cancel the plan" or q=="stop searching" then
		s.nextOrder,s.search=nil,nil
		return "I'll keep doing what I'm doing now."
	end
	local first,duration,after=q:match("^(.+) for (%d+) seconds? then (.+)$")
	if first then
		local verbs={stay="wait here",explore="explore",follow="follow you"}
		local a,b=commands[first],commands[after]
		if verbs[a] and verbs[b] then
			local seconds=tonumber(duration)
			if not seconds or seconds<1 or seconds>300 then return "Pick a time from 1 to 300 seconds." end
			change(s,ctx,m,a)
			s.nextOrder={at=s.time+seconds,choice=b,description=verbs[b]}
			return "I'll "..verbs[a].." for "..duration.." seconds, then "..verbs[b].."."
		end
	end
	local cmd=commands[q]
	if m.offer and s.time<=m.expires and mode(s,ctx)==m.offeredFrom then
		if q=="yes" or q=="sure" or q=="okay" or q=="yeah" then cmd=m.offer end
		if q=="no" or q=="no thanks" then m.offer=nil return "Okay, I'll keep doing what I was doing." end
	end
	m.offer=nil
	if cmd=="jump" then
		if not s.pos then return "Let me find solid ground first." end
		if s.jumpPhase or s.requestJump then return "One jump at a time!" end
		s.requestJump=true
		return "I'll jump if there's room!"
	elseif cmd then
		return change(s,ctx,m,cmd)
	end
	if q=="where are you" or q=="how far away are you" then
		local char=ctx.LP and ctx.LP.Character
		local root=char and char:FindFirstChild("HumanoidRootPart")
		if not root or not s.pos then return Mind.describe(s) end
		local d=s.pos-root.Position
		local front,right=d:Dot(root.CFrame.LookVector),d:Dot(root.CFrame.RightVector)
		local dir=front>=0 and "ahead of you" or "behind you"
		if math.abs(right)>math.abs(front) then dir=right>0 and "to your right" or "to your left" end
		if math.abs(d.Y)>math.max(6,math.abs(front),math.abs(right)) then dir=d.Y>0 and "above you" or "below you" end
		if d.Magnitude<5 then return "I'm right beside you." end
		return "I'm about "..math.floor(d.Magnitude+0.5).." studs "..dir.." on "..(s.surface or "solid ground").."."
	end
	if q=="look around" or q:find("what do you see",1,true)
		or q:find("what can you see",1,true) or q=="describe your surroundings" then
		return Mind.describe(s)
	end
	if q=="why" or q=="why did you stop" or q=="why did you turn" or q=="why did you jump" then
		return reason(s,m)
	end
	if q=="what are you doing" or q=="what are you thinking" or q=="where are you going" or q=="what s your plan" then
		if s.nextOrder then
			return plan(s).." In "..math.max(0,math.ceil(s.nextOrder.at-s.time)).." seconds I'll "..s.nextOrder.description.."."
		end
		return plan(s)
	end
	if q=="where have you been" or q=="what have you seen" or q=="what do you remember" then
		if #m.places==0 then return "I'm still looking around." end
		return "I crossed "..table.concat(m.places,", then ").."."
	end
	return nil
end

local function notice(s,m,key,lines)
	if s.time<(m.heard[key] or 0) then return end
	m.heard[key]=s.time+50
	m.pending={lines=lines,untilAt=s.time+5}
end

local function observe(s,m)
	local ground=s.surface
	if not s.jumpPhase and ground and ground~=m.places[#m.places] then
		local last=m.places[#m.places]
		if #m.places>=4 then table.remove(m.places,1) end
		m.places[#m.places+1]=ground
		if last then notice(s,m,"ground",{"We went from "..last.." to "..ground..".","Oh, "..ground.." underfoot now!"}) end
	end
	local event=s.event
	if event=="blocked" and s.intent=="checking the space overhead" then
		m.reason,m.reasonAt="I didn't have enough clear space overhead to jump.",s.time
		m.pending=nil
	elseif event and event~=m.previous and reasons[event] then
		m.reason,m.reasonAt=reasons[event],s.time
		if reactions[event] then notice(s,m,event,reactions[event]) end
	end
	m.previous=event
end

local function ambient(s,ctx,m)
	local choices={"What should we look for next?", "If you drew a map here, where would you start?", plan(s)}
	local current=mode(s,ctx)
	local offer
	if current=="explore" then
		choices[#choices+1]="I wonder how far the ground stays level here."
		offer="Want me to come back and follow you?"
	elseif current=="follow" then
		choices[#choices+1]="You pick the route. I'll keep an eye on the ground."
		offer="Should I go explore on my own?"
	else
		choices[#choices+1]="Still here! I'll wait for you to say when."
	end
	if offer and not s.nextOrder and not s.search then choices[#choices+1]=offer end
	local wall=ahead(s)
	if wall then choices[#choices+1]="There's "..wall.." just ahead of me." end
	if s.surface then choices[#choices+1]="Do you like the look of this "..s.surface.."?" end
	return choices,offer
end

function Mind.advance(s,ctx)
	if s.search and s.time>=s.search.expires then
		s.result="I couldn't reach "..s.search.kind..". I'll keep exploring."
		s.search=nil
	end
	if s.nextOrder and s.time>=s.nextOrder.at then
		change(s,ctx,memory(s),s.nextOrder.choice)
	end
end

function Mind.tick(s,ctx,say)
	if not s.pos then return end
	local m=memory(s)
	observe(s,m)
	if s.search and s.surface==s.search.kind and not s.jumpPhase then
		local kind=s.search.kind
		change(s,ctx,m,"stay")
		s.result="Found "..kind.."! I'll wait here."
	end
	if s.result and not s.busy and s.time>(s.untilAt or 0) then
		say(s.result)
		s.result=nil
		return
	end
	if s.event=="blocked" and s.intent=="checking the space overhead" and not s.busy then
		say(m.reason)
		return
	end
	if s.live or ctx.Core.aronaChatter==false then m.pending=nil return end
	if s.time>=m.nextTalk or m.pending then
		local char=ctx.LP and ctx.LP.Character
		local root=char and char:FindFirstChild("HumanoidRootPart")
		if root and (s.pos-root.Position).Magnitude>60 then m.pending=nil m.nextTalk=s.time+2 return end
	end
	if s.busy or s.time<=(s.untilAt or 0) or (s.remaining and s.remaining~="") then return end
	local choices,offer
	if m.pending and s.time<=m.pending.untilAt and s.time>=(m.after or 6) then
		choices=m.pending.lines
	elseif s.time>=m.nextTalk then
		choices,offer=ambient(s,ctx,m)
	else
		return
	end
	m.pending=nil
	m.after=s.time+12
	m.nextTalk=s.time+math.random(25,46)
	local first=math.random(1,#choices)
	for i=0,#choices-1 do
		local line=choices[(first+i-1)%#choices+1]
		if not table.find(m.recent,line) then
			if #m.recent>=3 then table.remove(m.recent,1) end
			m.recent[#m.recent+1]=line
			m.offer=nil
			if line==offer then
				m.offeredFrom=mode(s,ctx)
				m.offer=m.offeredFrom=="explore" and "follow" or "explore"
				m.expires=s.time+20
			end
			if mode(s,ctx)=="explore" and not s.search and not s.jumpPhase and s.nav then
				s.nav.pause=s.time+2.5
				s.intent="looking around"
			end
			say(line)
			return
		end
	end
end

return Mind
