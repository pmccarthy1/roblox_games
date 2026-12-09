local Progression = {}

Progression.XPReward = {win=40, draw=30, loss=25}

Progression.Belts = {
 {id='White', minLevel=1, maxLevel=5, skillCap=2},
 {id='Blue', minLevel=6, maxLevel=10, skillCap=3},
 {id='Purple', minLevel=11, maxLevel=15, skillCap=4},
 {id='Brown', minLevel=16, maxLevel=20, skillCap=5},
 {id='Black', minLevel=21, maxLevel=25, skillCap=5},
}
Progression.BeltById = {}
for _, belt in ipairs(Progression.Belts) do Progression.BeltById[belt.id] = belt end

Progression.Branches = {
 {id='Takedowns', title='Takedowns', ranks={
  {description='Unlock the takedown, or complete its Academy Manual lesson.', unlocks='takedown'},
  {description='Improve takedown timing by 3%.'},
  {description='Improve takedown timing by another 3%.'},
  {description='Improve takedown timing by another 3%.'},
  {description='Improve takedown timing by another 3%.'},
 }},
 {id='Guard', title='Guard', ranks={
  {description='Unlock the hip bump. The basic sweep is available from the start.', unlocks='hipbump'},
  {description='Improve hip bumps and sweeps by 3%.'},
  {description='Improve hip bumps and sweeps by another 3%.'},
  {description='Improve hip bumps and sweeps by another 3%.'},
  {description='Improve hip bumps and sweeps by another 3%.'},
 }},
 {id='Passing', title='Passing', ranks={
  {description='Unlock the knee cut. The basic pass is available from the start.', unlocks='kneecut'},
  {description='Improve underhooks and passes by 3%.'},
  {description='Improve underhooks and passes by another 3%.'},
  {description='Improve underhooks and passes by another 3%.'},
  {description='Improve underhooks and passes by another 3%.'},
 }},
 {id='TopControl', title='Top control', ranks={
  {description='Unlock positional advances.', unlocks='advance'},
  {description='Improve control and advances by 3%.'},
  {description='Improve control and advances by another 3%.'},
  {description='Improve control and advances by another 3%.'},
  {description='Improve control and advances by another 3%.'},
 }},
 {id='Submissions', title='Submissions', ranks={
  {description='Unlock submission attacks.', unlocks='attack'},
  {description='Improve submission setups by 3%.'},
  {description='Improve submission setups by another 3%.'},
  {description='Improve submission setups by another 3%.'},
  {description='Improve submission setups by another 3%.'},
 }},
 {id='Escapes', title='Escapes & defense', ranks={
  {description='Unlock the Granby roll. Basic frames and escapes are always available.', unlocks='granby'},
  {description='Improve escapes and recoveries by 3%.'},
  {description='Improve escapes and recoveries by another 3%.'},
  {description='Improve escapes and recoveries by another 3%.'},
  {description='Improve escapes and recoveries by another 3%.'},
 }},
}
Progression.BranchById = {}
for _, branch in ipairs(Progression.Branches) do Progression.BranchById[branch.id] = branch end

Progression.ActionRequirements = {
 takedown='Takedowns',
 hipbump='Guard',
 kneecut='Passing',
 advance='TopControl',
 attack='Submissions',
 granby='Escapes',
}

local BONUS_ACTIONS = {
 Takedowns={takedown=true},
 Guard={hipbump=true,sweep=true},
 Passing={underhook=true,kneecut=true,pass=true},
 TopControl={control=true,advance=true},
 Submissions={attack=true},
 Escapes={frame=true,escape=true,recover=true,granby=true},
}

function Progression.XPToNextLevel(level)
 return 100 + (level - 1) * 20
end

function Progression.SkillCap(beltId)
 local belt = Progression.BeltById[beltId]
 return belt and belt.skillCap or 0
end

function Progression.PromotionReady(profile)
 return profile.belt == 'White' and profile.level >= Progression.BeltById.White.maxLevel
end

function Progression.New(skillPoints)
 return {xp=0,level=1,belt='White',skillPoints=skillPoints or 3,ranks={},manual={},training={}}
end

function Progression.Validate(data)
 if typeof(data) ~= 'table' then return nil end
 local belt = Progression.BeltById[data.belt]
 if not belt or typeof(data.level) ~= 'number' or data.level % 1 ~= 0
  or data.level < belt.minLevel or data.level > belt.maxLevel then return nil end
 if typeof(data.xp) ~= 'number' or data.xp % 1 ~= 0 or data.xp < 0
  or data.xp >= Progression.XPToNextLevel(data.level) then return nil end
 if typeof(data.skillPoints) ~= 'number' or data.skillPoints % 1 ~= 0
  or data.skillPoints < 0 or data.skillPoints > 10000 then return nil end
 if typeof(data.ranks) ~= 'table' then return nil end

 local ranks = {}
 for id, rank in pairs(data.ranks) do
  if Progression.BranchById[id] then
   if typeof(rank) ~= 'number' or rank % 1 ~= 0 or rank < 0 or rank > belt.skillCap then return nil end
   if rank > 0 then ranks[id] = rank end
  end
 end
 if data.manual ~= nil and typeof(data.manual) ~= 'table' then return nil end
 if data.manual and data.manual.takedown ~= nil and data.manual.takedown ~= true then return nil end
 local manual = {}
 if data.manual and data.manual.takedown then manual.takedown = true end
 if data.training ~= nil and typeof(data.training) ~= 'table' then return nil end
 local training = {}
 if data.training == nil then
  training.exempt = true
 else
  for _,id in ipairs({'sweep','pass','exempt'}) do
   if data.training[id] ~= nil and data.training[id] ~= true then return nil end
   if data.training[id] then training[id] = true end
  end
  if training.pass and not training.sweep and not training.exempt then return nil end
 end
 return {xp=data.xp,level=data.level,belt=belt.id,skillPoints=data.skillPoints,ranks=ranks,manual=manual,training=training}
end

function Progression.Stripes(profile)
 if profile.training.exempt then return 2 end
 return (profile.training.sweep and 1 or 0) + (profile.training.pass and 1 or 0)
end

function Progression.PracticeGuard(profile, drill, choice)
 if drill ~= 'sweep' and drill ~= 'pass' then return false, false, 'That drill is unavailable.' end
 if drill == 'pass' and not profile.training.sweep and not profile.training.exempt then
  return false, false, 'Complete the sweep drill before the passing drill.'
 end
 if choice ~= 'move' and choice ~= 'wait' then return false, false, 'Choose one of the two answers.' end
 if choice == 'wait' then
  return false, false, 'Mateo: Look for a chance to move. Give it another try!'
 end
 local learned = not profile.training[drill]
 profile.training[drill] = true
 if drill == 'sweep' then
  return true, learned, 'Mateo: Nice! A committed passer can give you a chance to sweep. '
   .. (learned and 'Stripe 1 earned! Choose the passing drill next.' or 'Sweep practice complete!')
 end
 return true, learned, 'Mateo: Nice! Passing can take you from open guard to half guard. '
  .. (learned and 'Stripe 2 earned! You can spar now.' or 'Passing practice complete!')
end

function Progression.PracticeTakedown(profile, choice)
 if choice == 'rush' then
  return false, false, 'Mateo: Rushing can leave you open. Try creating an opening first!'
 end
 if choice ~= 'handfight' then return false, false, 'Choose one of the two answers.' end
 local learned = not profile.manual.takedown
 profile.manual.takedown = true
 local unlocked = (profile.ranks.Takedowns or 0) < 1
 if unlocked then profile.ranks.Takedowns = 1 end
 local message = 'Mateo: Nice! Hand fighting can help create an opening for your shot.'
 if unlocked then
  message ..= ' Takedown unlocked at rank 1 without spending a point!'
 else
  message ..= ' Lesson complete. You already know the takedown.'
 end
 return true, learned or unlocked, message
end

function Progression.CanUseAction(ranks, action)
 local branchId = Progression.ActionRequirements[action]
 return not branchId or (ranks and ranks[branchId] or 0) >= 1
end

function Progression.MoveBonus(ranks, action)
 local rank = 0
 for branchId, actions in pairs(BONUS_ACTIONS) do
  if actions[action] then
   rank = ranks and ranks[branchId] or 0
   break
  end
 end
 return math.max(0, rank - 1) * 0.03
end

function Progression.Spend(profile, branchId)
 local branch = Progression.BranchById[branchId]
 if not branch then return false, 'That skill branch is unavailable.' end
 if profile.skillPoints < 1 then return false, 'Earn a skill point before training this branch.' end
 local rank = profile.ranks[branchId] or 0
 local cap = Progression.SkillCap(profile.belt)
 if rank >= cap then
  return false, 'Your current belt does not allow another rank in this branch.'
 end
 profile.ranks[branchId] = rank + 1
 profile.skillPoints -= 1
 return true
end

function Progression.Award(profile, result)
 local amount = Progression.XPReward[result]
 if not amount then return nil end
 local belt = Progression.BeltById[profile.belt]
 if profile.level >= belt.maxLevel then return {xp=0,levels=0,capped=true} end

 profile.xp += amount
 local levels = 0
 while profile.level < belt.maxLevel and profile.xp >= Progression.XPToNextLevel(profile.level) do
  profile.xp -= Progression.XPToNextLevel(profile.level)
  profile.level += 1
  profile.skillPoints += 1
  levels += 1
 end
 return {xp=amount,levels=levels,capped=profile.level >= belt.maxLevel}
end

function Progression.Promote(profile)
 if not Progression.PromotionReady(profile) then return false end
 profile.belt = 'Blue'
 profile.level = Progression.BeltById.Blue.minLevel
 profile.xp = 0
 profile.skillPoints += 2
 return true
end

Progression.RivalRanks = {
 Takedowns=1, Guard=1, Passing=1, TopControl=1, Submissions=1, Escapes=1,
}

return Progression
