local Players=game:GetService('Players')
local ReplicatedStorage=game:GetService('ReplicatedStorage')
local Combat=require(ReplicatedStorage:WaitForChild('GroundworkCombat'))
local World=require(ReplicatedStorage:WaitForChild('GroundworkWorld'))
local Appearance=require(ReplicatedStorage:WaitForChild('FighterAppearance'))
local Progression=require(ReplicatedStorage:WaitForChild('GroundworkProgression'))
local Save=require(script.Parent:WaitForChild('FighterSave'))
local studio=game:GetService('RunService'):IsStudio()
local http=game:GetService('HttpService')
local store=studio and Save.MemoryStore() or game:GetService('DataStoreService'):GetDataStore('GroundworkFighters_v1')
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

local function markDirty(session)
 session.dirty=true
 session.saveRevision+=1
end
local function snapshotProfile(profile)
 local snapshot=table.clone(profile)
 snapshot.ranks=table.clone(profile.ranks)
 snapshot.manual=table.clone(profile.manual)
 snapshot.training=table.clone(profile.training)
 return snapshot
end
local function unfreeze(session)
 if session.root and session.root.Parent then session.root.Anchored=session.wasAnchored end
 session.root=nil
end
local function send(player,session,message)
 remote:FireClient(player,{mode=session.state and 'Match' or 'Town',state=session.state,matchId=session.id,message=message,
  profile=session.profile,notebook=session.notebook,loadState=session.loadState,
  studio=studio,saveIssue=session.saveIssue,careerNotice=session.careerNotice,
  promotionTrial=session.promotionTrial})
 session.careerNotice=nil
end
local function style(player,session,character)
 if session.profile and character and character==player.Character then World.StyleTown(character,session.profile) end
end
local function load(player,session)
 session.loadState='Loading'
 send(player,session)
 local ok,data=pcall(store.GetAsync,store,session.key)
 local profile,notebook,nameNotice
 if ok and data~=nil then
  profile,notebook=Save.Read(data)
  if profile then
   local safeName=Save.FilterName(profile.name,player.UserId)
   if not safeName then
    nameNotice='Your fighter name could not be displayed. Using Fighter for this session.'
   end
   profile.name=safeName or 'Fighter'
  else
   ok=false
  end
 end
 if sessions[player]~=session then return end
 if not ok then
  warn('Groundwork: fighter load failed for',player.UserId)
  session.loadState='Failed'
  send(player,session,'Your fighter could not load. Retry before creating or playing.')
  return
 end
 session.profile=profile
 if data then session.recordId,session.notebook=data.id,notebook end
 session.loadState='Ready'
 style(player,session,player.Character)
 send(player,session,nameNotice)
end
local function flush(session)
 if session.saving or not session.dirty then return end
 session.saving=true
 local revision=session.saveRevision
 local profile=snapshotProfile(session.profile)
 local notebook=table.clone(session.notebook)
 local ok,updated=pcall(store.UpdateAsync,store,session.key,function(current)
  return Save.MergeProgress(current,session.recordId,profile,notebook)
 end)
 session.saving=false
 if ok and updated then
  session.dirty=session.saveRevision~=revision
  session.saveIssue=nil
 else
  warn('Groundwork: fighter progress save failed for',session.key)
  session.saveIssue='Fighter progress has not saved. Retrying.'
 end
 if sessions[session.player]==session and not session.leaving then
  remote:FireClient(session.player,{saveUpdate=true,saveIssue=session.saveIssue,studio=studio})
 end
end
local function record(session,state)
 for _,id in ipairs(state.lessons or {}) do
  if not table.find(session.notebook,id) then
   table.insert(session.notebook,id)
   markDirty(session)
  end
 end
end
local function begin(player,session)
 local root=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
 if not root then send(player,session,'Your fighter is still loading. Try again in a moment.'); return end
 if not session.profile then send(player,session,'Create your fighter first.'); return end
 if Progression.Stripes(session.profile)<2 then
  send(player,session,'Earn your first two stripes in class before sparring.')
  return
 end
 unfreeze(session)
 session.root,session.wasAnchored=root,root.Anchored
 root.Anchored=true
 serial+=1
 session.id=serial
 session.promotionTrial=Progression.PromotionReady(session.profile)
 session.state=Combat.New({session.profile.background},{session.profile.type,Combat.RIVAL_TYPE},
  {session.profile.ranks,Progression.RivalRanks})
 session.ai=Combat.ChooseAI(session.state,random)
 send(player,session)
end
local function setup(player)
 if sessions[player] then return end
 local session={id=0,lastRequest=-math.huge,player=player,notebook={},key='fighter:'..player.UserId,
  loadState='Loading',saveRevision=0}
 sessions[player]=session
 player.CharacterAdded:Connect(function()
  unfreeze(session)
  session.state=nil
  session.ai=nil
  session.promotionTrial=false
  style(player,session,player.Character)
  send(player,session)
 end)
 player.CharacterAppearanceLoaded:Connect(function(character) style(player,session,character) end)
 task.spawn(load,player,session)
end
Players.PlayerAdded:Connect(setup)
local function finish(session)
 local untilTime=os.clock()+10
 while session.saving and os.clock()<untilTime do task.wait() end
 flush(session)
end
Players.PlayerRemoving:Connect(function(player)
 local session=sessions[player]
 if not session then return end
 session.leaving=true
 finish(session)
 sessions[player]=nil
end)
game:BindToClose(function()
 local remaining=0
 for _,session in pairs(sessions) do
  remaining+=1
  task.spawn(function()
   finish(session)
   remaining-=1
  end)
 end
 local untilTime=os.clock()+20
 while remaining>0 and os.clock()<untilTime do task.wait() end
end)
task.spawn(function()
 while task.wait(15) do
  for _,session in pairs(sessions) do
   if not session.leaving and session.dirty then task.spawn(flush,session) end
  end
 end
end)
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
 if session.leaving then return end
 if session.creating then send(player,session,'Your fighter is still being created.'); return end
 if request.verb=='RetryLoad' then
  local now=os.clock()
  if session.loadState=='Failed' and now-session.lastRequest>=1 then
   session.lastRequest=now
   load(player,session)
  else
   send(player,session,session.loadState=='Failed' and 'Please wait a moment, then retry.' or nil)
  end
  return
 end
 if session.loadState~='Ready' then send(player,session,'Wait for your fighter to load.'); return end
 if request.verb=='Town' then
  unfreeze(session)
  session.state=nil
  session.ai=nil
  session.promotionTrial=false
  send(player,session)
  return
 end
 local now=os.clock()
 if now-session.lastRequest<0.25 then send(player,session,'Please wait a moment before the next choice.'); return end
 session.lastRequest=now
 if request.verb=='Create' then
  if session.profile then send(player,session,'You already have a fighter.'); return end
  local background=Combat.BackgroundById[typeof(request.action)=='string' and request.action or '']
  if not background then send(player,session,'Choose a background to begin.'); return end
  local fighterType=Combat.TypeById[typeof(request.fighterType)=='string' and request.fighterType or '']
  if not fighterType then send(player,session,'Choose your type: guard player or passer.'); return end
  local look,name=Appearance.Validate(request.look),Appearance.Name(request.name)
  if not look then send(player,session,'Choose a valid appearance.'); return end
  if not name then send(player,session,'Enter a name of 2 to 24 characters.'); return end
  session.creating=true
  local filtered,errorMessage=Save.FilterName(name,player.UserId)
  if session.leaving then return end
  if not filtered then
   session.creating=false
   send(player,session,errorMessage)
   return
  end
  local career=Progression.New(3+(background.skillPoints or 0))
  local data={version=2,id=http:GenerateGUID(false),background=background.id,fighterType=fighterType.id,
   name=name,look=look,notebook={},xp=career.xp,level=career.level,belt=career.belt,
   skillPoints=career.skillPoints,ranks=career.ranks,manual=career.manual,training=career.training}
  local ok,result=pcall(store.UpdateAsync,store,session.key,function(current)
   if current==nil then return data end
   return nil
  end)
  session.creating=false
  if session.leaving then return end
  if not ok then
   warn('Groundwork: fighter creation save failed for',player.UserId)
   send(player,session,'Could not confirm the fighter was saved. Try again.')
   return
  end
  if not result then load(player,session); return end
  session.profile=Save.Read(data)
  session.profile.name=filtered
  session.recordId=data.id
  session.notebook={}
  style(player,session,player.Character)
  send(player,session,'Fighter created. Attend class and earn two stripes before sparring.')
  return
 end
 if request.verb=='Class' then
  if not session.profile then send(player,session,'Create your fighter before attending class.'); return end
  if session.state then send(player,session,'Return to town before starting class.'); return end
  local allowed,message=Progression.CanAttendClass(session.profile,request.drill)
  if not allowed then send(player,session,message); return end
  local root=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
  if not root then send(player,session,'Your fighter is still loading. Try again in a moment.'); return end
  unfreeze(session)
  session.root,session.wasAnchored=root,root.Anchored
  root.Anchored=true
  serial+=1
  session.id=serial
  session.promotionTrial=false
  session.state=Combat.NewClass(request.drill,{session.profile.background},
   {session.profile.type,Combat.RIVAL_TYPE},{session.profile.ranks,{}})
  session.ai=nil
  send(player,session)
  return
 end
 if request.verb=='Manual' then
  if not session.profile then send(player,session,'Create your fighter before studying.'); return end
  if session.state then send(player,session,'Return to town before studying.'); return end
  local _,changed,message=Progression.PracticeTakedown(session.profile,request.action)
  if changed then markDirty(session) end
  send(player,session,message)
  return
 end
 if request.verb=='Spend' then
  if not session.profile then send(player,session,'Create your fighter before training a skill.'); return end
  if session.state then send(player,session,'Return to town before training a skill.'); return end
  local ok,message=Progression.Spend(session.profile,request.branch)
  if not ok then send(player,session,message); return end
  markDirty(session)
  send(player,session,'Skill trained. The move list now reflects your unlocked techniques.')
  return
 end
 if request.verb=='Start' then begin(player,session); return end
 if request.verb=='NextClassRep' then
  local state=session.state
  if not state or request.matchId~=session.id or request.revision~=state.revision then
   send(player,session,'The class has changed. Choose from the current screen.')
   return
  end
  local ok,message=Combat.NextClassRep(state)
  send(player,session,not ok and message or nil)
  return
 end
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
 local ok,message
 if state.class then ok,message=Combat.ClassResolve(state,request.action,random)
 else ok,message=Combat.Resolve(state,request.action,session.ai,random) end
 if ok and not state.class then record(session,state) end
 if ok and state.class and state.phase=='Finished' and session.rewardedMatchId~=session.id then
  session.rewardedMatchId=session.id
  local changed=Progression.CompleteClass(session.profile,state.class.drill)
  if changed then markDirty(session) end
  session.careerNotice=changed and (state.class.drill=='intro'
   and 'Closed-guard class complete! Sweep class is next.'
   or (state.class.drill=='sweep' and 'Stripe 1 earned! The passing class is next.'
   or 'Stripe 2 earned! You can spar now.'))
   or 'Class complete. You can practice again anytime.'
 elseif ok and not state.class and state.phase=='Finished' and session.rewardedMatchId~=session.id then
  session.rewardedMatchId=session.id
  local result=state.result:find('You win') and 'win'
   or (state.result:find('Draw') and 'draw' or 'loss')
  if session.promotionTrial and result=='win' and Progression.Promote(session.profile) then
   local reward=Progression.Award(session.profile,'win')
   markDirty(session)
   session.careerNotice='Promotion earned: Blue Belt! +2 skill points and +' .. reward.xp .. ' XP.'
  elseif session.promotionTrial then
   session.careerNotice=result=='draw' and 'The promotion test is still open. Beat Mateo to earn your Blue Belt.'
    or 'Promotion test not passed. Keep training and try again.'
  else
   local reward=Progression.Award(session.profile,result)
   if reward then
    if reward.xp>0 or reward.levels>0 then markDirty(session) end
    session.careerNotice='+' .. reward.xp .. ' XP'
    if reward.levels>0 then
     session.careerNotice ..=' / Level ' .. session.profile.level .. ' / +'
      .. reward.levels .. ' skill point' .. (reward.levels==1 and '' or 's')
     if reward.capped and session.profile.belt=='White' then session.careerNotice ..=' / Promotion test ready.' end
    elseif reward.capped then
     session.careerNotice='Belt level cap reached. ' .. (session.profile.belt=='White'
      and 'Mateo can give you a promotion test.' or 'More competition progression is coming soon.')
    end
   end
  end
 end
 if ok and not state.class and state.phase=='Live' then session.ai=Combat.ChooseAI(state,random) end
 send(player,session,not ok and message or nil)
end)
