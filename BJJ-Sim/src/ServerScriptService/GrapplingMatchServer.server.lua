local Players=game:GetService('Players')
local ReplicatedStorage=game:GetService('ReplicatedStorage')
local Combat=require(ReplicatedStorage:WaitForChild('GroundworkCombat'))
local World=require(ReplicatedStorage:WaitForChild('GroundworkWorld'))
World.Build()
local remote=ReplicatedStorage:FindFirstChild('GrapplingMatchEvent')
if not remote then
 remote=Instance.new('RemoteEvent')
 remote.Name='GrapplingMatchEvent'
 remote.Parent=ReplicatedStorage
end
assert(remote:IsA('RemoteEvent'),'GrapplingMatchEvent must be a RemoteEvent')
local sessions={}
local serial=0
local random=Random.new()

local function unfreeze(session)
 if session.root and session.root.Parent then session.root.Anchored=session.wasAnchored end
 session.root=nil
end
local function send(player,session,message)
 remote:FireClient(player,{mode=session.state and 'Match' or 'Town',state=session.state,matchId=session.id,message=message,
  profile=session.profile,notebook=session.notebook})
end
local function record(session,state)
 for _,id in ipairs(state.lessons or {}) do
  if not table.find(session.notebook,id) then table.insert(session.notebook,id) end
 end
end
local function begin(player,session)
 local root=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
 if not root then send(player,session,'Your fighter is still loading. Try again in a moment.'); return end
 if not session.profile then send(player,session,'Create your fighter first.'); return end
 unfreeze(session)
 session.root,session.wasAnchored=root,root.Anchored
 root.Anchored=true
 serial+=1
 session.id=serial
 session.state=Combat.New({session.profile.background},{session.profile.type,Combat.RIVAL_TYPE})
 session.ai=Combat.ChooseAI(session.state,random)
 send(player,session)
end
local function setup(player)
 local session={id=0,lastRequest=0,notebook={}}
 sessions[player]=session
 player.CharacterAdded:Connect(function()
  unfreeze(session)
  session.state=nil
  session.ai=nil
  send(player,session)
 end)
end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(player) sessions[player]=nil end)
for _, player in ipairs(Players:GetPlayers()) do setup(player) end

remote.OnServerEvent:Connect(function(player,request)
 local session=sessions[player]
 if not session then warn('Groundwork: missing player session'); return end
 if typeof(request)~='table' or typeof(request.verb)~='string' then
  warn('Groundwork: malformed request')
  send(player,session,'Invalid request. Please try again.')
  return
 end
 if request.verb=='Ready' then send(player,session); return end
 if request.verb=='Town' then
  unfreeze(session)
  session.state=nil
  session.ai=nil
  send(player,session)
  return
 end
 local now=os.clock()
 if now-session.lastRequest<0.25 then send(player,session,'Please wait a moment before the next choice.'); return end
 session.lastRequest=now
 if request.verb=='Create' then
  local background=Combat.BackgroundById[typeof(request.action)=='string' and request.action or '']
  if not background then send(player,session,'Choose a background to begin.'); return end
  local fighterType=Combat.TypeById[typeof(request.fighterType)=='string' and request.fighterType or '']
  if not fighterType then send(player,session,'Choose your type: guard player or passer.'); return end
  if session.state then send(player,session,'Finish your match first.'); return end
  session.profile={background=background.id,type=fighterType.id,attributes=table.clone(background.attributes),skillPoints=3+(background.skillPoints or 0)}
  send(player,session,'Fighter created: ' .. background.label .. ' / ' .. fighterType.label .. '. Visit the academy to meet Mateo, a guard player.')
  return
 end
 if request.verb=='Start' then begin(player,session); return end
 if request.verb~='Choose' or typeof(request.action)~='string' or #request.action>24 then
  warn('Groundwork: unsupported action request')
  send(player,session,'Unknown action.')
  return
 end
 local state=session.state
 if not state then send(player,session,'Start a training match first.'); return end
 if request.matchId~=session.id or request.revision~=state.revision then
  send(player,session,'The exchange has already changed. Choose from the current moves.')
  return
 end
 local ok,message=Combat.Resolve(state,request.action,session.ai,random)
 if ok then record(session,state) end
 if ok and state.phase=='Live' then session.ai=Combat.ChooseAI(state,random) end
 send(player,session,not ok and message or nil)
end)
