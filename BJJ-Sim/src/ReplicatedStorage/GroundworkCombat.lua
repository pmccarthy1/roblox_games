local Combat = {}
local Progression = require(script.Parent:WaitForChild('GroundworkProgression'))

Combat.Actions = {
 engage={label='Hand fight', cost=6, detail='Control the wrists. Makes their takedown much harder to land.'},
 takedown={label='Takedown', cost=18, detail='Shoot for the legs and land in their closed guard for 2. Hand fighting stops it.'},
 sit={label='Sit to open guard', cost=4, detail='Sit into open guard. No points either way; they will try to pass.'},
 pull={label='Pull closed guard', cost=8, detail='Pull them into your closed guard and lock your legs.'},
 rest={label='Catch your breath', cost=0, detail='Recover stamina, but drop your guard for a moment.'},
 posture={label='Posture up', cost=5, detail='Sit tall to shut down attacks. Beats posture breaks, but a hip bump loves a tall target.'},
 standopen={label='Stand to open guard', cost=12, detail='Stand to force the legs open. Strong vs a hip bump, weak if they break your posture.'},
 classstand={label='Stand in closed guard', cost=0, detail='Stand while your partner keeps closed guard.'},
 classopen={label='Open closed guard', cost=0, detail='Open the legs to enter open guard.'},
 headquarters={label='Enter headquarters', cost=8, detail='Enter a controlled position between the legs. No points yet.'},
 breakdown={label='Break posture', cost=6, detail='Pull them down. Stops the stand-up and builds control for attacks.'},
 hipbump={label='Hip bump sweep', cost=14, detail='Sit up and roll them to mount. Best when they posture up tall.'},
 underhook={label='Win the underhook', cost=7, detail='Dig an arm under theirs. Whoever owns the underhook wins the knee cut battle.'},
 kneecut={label='Knee cut', cost=16, detail='Slice through to side control for 3. Safe with the underhook; without it you risk your back.'},
 pass={label='Toreando / outside pass', cost=12, detail='Move around the legs to side control for 3 points.'},
 retain={label='Retain guard', cost=5, detail='Frame and keep your legs in front. Slows any pass.'},
 granby={label='Granby roll', cost=12, detail='Roll over your shoulder to recover guard. Beats a knee cut without the underhook.'},
 sweep={label='Sweep', cost=16, detail='Reverse positions for 2. Best when they commit weight or reach for grips.'},
 stand={label='Stand back up', cost=12, detail='Return to the feet before they settle.'},
 recover={label='Recover open guard', cost=10, detail='Free your trapped leg and return to open guard.'},
 control={label='Establish control', cost=6, detail='Settle your weight and grips. Builds an advantage for your next move.'},
 advance={label='Advance to mount', cost=15, detail='Slide to mount for 4.'},
 attack={label='Set up submission', cost=20, detail='Needs 12 control. Set up a threat, then finish before it is defended.'},
 defend={label='Defend submission', cost=5, detail='Clear the submission threat.'},
 frame={label='Frame & make space', cost=5, detail='Build space and escape control.'},
 escape={label='Recover half guard', cost=14, detail='Escape the pin back to half guard. Framing first helps.'},
}

local OVERRIDES = {
 ['Headquarters']={
  pass={label='Clear the knee', detail='Work past the remaining leg to side control for 3.'},
 },
 ['Half Guard']={
  pass={label='Free trapped leg', detail='Work your leg free and pass to side control for 3.'},
 },
 ['Back Control']={
  control={label='Seatbelt control', detail='Lock the seatbelt and hooks. Builds control for the choke.'},
  attack={label='Rear choke setup', detail='Needs 12 control. Threaten the choke, then finish before it is defended.'},
  frame={label='Fight the hands', detail='Peel their grips and build escape control.'},
  escape={label='Turn into guard', detail='Turn in toward them. If it works, you end up on top in their guard.'},
 },
}

Combat.Backgrounds = {
 {id='Wrestling', label='Wrestler', blurb='Years on the mat. Strong takedowns and top pressure, but new to playing guard.',
  attributes={Strength=7, Agility=5, Endurance=6, Technique=3},
  bonus={takedown=0.12, engage=0.05, underhook=0.08, kneecut=0.04, pass=0.04, advance=0.04}},
 {id='MMA', label='MMA fighter', blurb='A scrambler. Gets back up, escapes bad spots, and hunts the back.',
  attributes={Strength=6, Agility=6, Endurance=5, Technique=4},
  bonus={stand=0.12, escape=0.1, recover=0.06, granby=0.08, backtake=0.06, takedown=0.05}},
 {id='Beginner', label='No experience', blurb='A fresh start. Recovers faster and earns an extra skill point to learn quickly.',
  attributes={Strength=4, Agility=5, Endurance=6, Technique=5},
  bonus={}, restBonus=10, skillPoints=1},
}
Combat.BackgroundById = {}
for _, b in ipairs(Combat.Backgrounds) do Combat.BackgroundById[b.id] = b end

-- A fighter's "type": better in their favorite role, slightly worse out of it.
Combat.Types = {
 {id='Guard', label='Guard player', side='bottom',
  blurb='Happiest on their back. Pulls guard, sweeps, rolls, and attacks from the bottom.',
  strong='Sweeps, hip bumps, Granby rolls, retention and bottom underhooks',
  weak='Slightly weaker when stuck on top'},
 {id='Passer', label='Passer', side='top',
  blurb='Loves pressure from on top. Opens the guard, wins the underhook, and slices through.',
  strong='Opening the guard, underhooks, knee cuts, passing and pins',
  weak='Slightly weaker when stuck on bottom'},
}
Combat.TypeById = {}
for _, t in ipairs(Combat.Types) do Combat.TypeById[t.id] = t end
Combat.TYPE_BONUS, Combat.TYPE_PENALTY = 0.1, 0.04
Combat.RIVAL_TYPE = 'Guard'

-- 1 when the actor is playing their type's role, -1 when out of it, 0 standing or untyped.
function Combat.TypeRole(state, actor, top)
 top = top or state.top
 local t = Combat.TypeById[state.types and state.types[actor] or '']
 if not t or top == 0 then return 0 end
 local onTop = top == actor
 return (onTop == (t.side == 'top')) and 1 or -1
end

Combat.Lessons = {
 {id='handfight', title='Hand fighting', text='Controlling the wrists shuts down takedown entries and can leave the shooter exposed.'},
 {id='closed_guard', title='Closed guard', text='With the legs locked, the top player cannot pass. They have to open the guard first.'},
 {id='stand_open', title='Standing to open', text='Standing up uses gravity to pop the ankles open. Now the passing battle begins.'},
 {id='break_posture', title='Breaking posture', text='Pulling them down stops the stand-up and sets up sweeps and submissions.'},
 {id='posture', title='Posture', text='Sitting tall in closed guard stops posture breaks, but makes you a target for the hip bump.'},
 {id='hipbump', title='Hip bump', text='When the top player sits tall, sit up and bump your hips to roll them over.'},
 {id='stand_vs_hipbump', title='Standing beats the hip bump', text='A standing passer has no weight on their knees for the hip bump to roll.'},
 {id='underhook', title='The underhook', text='Whoever owns the underhook controls the far shoulder and wins the passing battle.'},
 {id='underhook_kneecut', title='Knee cut with the underhook', text='The underhook pins their shoulder flat so they cannot turn in as you slice through.'},
 {id='kneecut_backtake', title='Knee cut without the underhook', text='Cut without the underhook and they can come up on their own underhook and take your back.'},
 {id='granby', title='Granby roll', text='Rolling over the shoulder recovers guard when the knee cut is not anchored.'},
 {id='granby_stuffed', title='The underhook stops the Granby', text='With the shoulder pinned by an underhook, there is no room to roll.'},
 {id='sweep_commit', title='Overcommitting', text='A passer who commits their weight forward is easiest to sweep.'},
 {id='retain', title='Guard retention', text='Frames and active legs make any pass slower and riskier.'},
 {id='back_escape', title='Escaping the back', text='Turning in toward your opponent can put you on top in their guard.'},
}
Combat.LessonById = {}
for _, l in ipairs(Combat.Lessons) do Combat.LessonById[l.id] = l end

local CONTROL = {control=true, engage=true, retain=true, frame=true, posture=true, breakdown=true}

function Combat.New(styles, types, skillRanks)
 return {position='Standing', top=0, stamina={100,100}, control={0,0}, score={0,0},
  threatOwner=0, underhook=0, opening=nil, lessons={}, styles=styles or {}, types=types or {},
  skillRanks=skillRanks,turn=1, maxTurns=16, revision=1, phase='Live', result='',
  last='You and Mateo face each other standing. Hand fight, shoot, sit to guard, or pull closed guard.'}
end

local function keysFor(state, actor)
 local p = state.position
 if p == 'Standing' then return {'engage','takedown','sit','pull','rest'} end
 if state.top == actor then
  if p == 'Closed Guard' then
   if state.class and state.class.drill == 'intro' then
    return state.class.stage == 'stand' and {'classstand','posture','rest'} or {'classopen','rest'}
   end
   return {'posture','standopen','rest'}
  elseif p == 'Open Guard' then return {'underhook','headquarters','kneecut','pass','rest'}
  elseif p == 'Headquarters' then return {'underhook','kneecut','pass','rest'}
  elseif p == 'Half Guard' then return {'underhook','kneecut','pass','control','rest'}
  elseif p == 'Side Control' then return {'advance','control','attack','rest'}
  else return {'control','attack','rest'} end
 end
 if p == 'Closed Guard' then return {'breakdown','hipbump','attack','rest'}
 elseif p == 'Open Guard' or p == 'Headquarters' then
  return {'retain','granby','sweep','underhook',state.control[actor] >= 12 and 'attack' or 'stand','rest'}
 elseif p == 'Half Guard' then return {'underhook','sweep','recover','rest'}
 else return {'frame','escape','rest'} end
end

function Combat.Label(state, id)
 local o = OVERRIDES[state.position] and OVERRIDES[state.position][id]
 return o and o.label or Combat.Actions[id].label
end

function Combat.Options(state, actor)
 if state.phase ~= 'Live' then return {} end
 local keys = keysFor(state, actor)
 if state.threatOwner ~= 0 and state.threatOwner ~= actor then table.insert(keys, 1, 'defend') end
 local options = {}
 for _, id in ipairs(keys) do
  local ranks = state.skillRanks and state.skillRanks[actor]
  if not state.skillRanks or Progression.CanUseAction(ranks,id) then
   local action = Combat.Actions[id]
   local o = OVERRIDES[state.position] and OVERRIDES[state.position][id]
   local missingControl = id == 'attack' and state.control[actor] < 12 and state.threatOwner ~= actor
   local label = (state.threatOwner == actor and id == 'attack') and 'Finish submission' or (o and o.label or action.label)
   local opening = state.opening ~= nil and state.opening.actor == actor and state.opening.action == id
   table.insert(options, {id=id, label=label, cost=action.cost, detail=o and o.detail or action.detail, opening=opening,
    enabled=state.stamina[actor] >= action.cost and not missingControl})
  end
 end
 return options
end

function Combat.Validate(state, actor, action)
 for _, option in ipairs(Combat.Options(state, actor)) do
  if option.id == action then
   if not option.enabled then return false, 'That move needs more stamina or at least 12 control.' end
   return true
  end
 end
 return false, 'That move is not available in this position.'
end

function Combat.ChooseAI(state, random)
 local weighted = {}
 local me = 2
 for _, option in ipairs(Combat.Options(state, me)) do
  if option.enabled then
   local id = option.id
   local weight = 3
   if id == 'defend' then weight = 7
   elseif id == 'rest' then weight = state.stamina[me] < 30 and 8 or 1
   elseif id == 'underhook' and state.underhook ~= me then weight = 4
   elseif id == 'kneecut' then weight = state.underhook == me and 6 or 2 end
   local myType = Combat.TypeById[state.types and state.types[me] or '']
   if myType and ((myType.side == 'bottom' and (id == 'pull' or id == 'sit')) or (myType.side == 'top' and id == 'takedown')) then weight += 3 end
   if option.opening then weight += 5 end
   for _ = 1, weight do table.insert(weighted, id) end
  end
 end
 assert(#weighted > 0, 'Live match must have an available action')
 return weighted[random:NextInteger(1, #weighted)]
end

local function actorName(actor) return actor == 1 and 'You' or 'Mateo' end

function Combat.Resolve(state, playerAction, rivalAction, random)
 local ok, message = Combat.Validate(state, 1, playerAction)
 if not ok then return false, message end
 ok, message = Combat.Validate(state, 2, rivalAction)
 if not ok then return false, message end
 local actions = {playerAction, rivalAction}
 state.lastActions = {playerAction, rivalAction}
 local oldPosition, oldTop, oldThreat, oldUnder = state.position, state.top, state.threatOwner, state.underhook or 0
 local prevOpening = state.opening
 state.opening = nil
 state.lessons = {}
 local log = {'You: ' .. Combat.Label(state, playerAction) .. '. Mateo: ' .. Combat.Label(state, rivalAction) .. '.'}
 local function tell(text) table.insert(log, text) end
 local function teach(id)
  if Combat.LessonById[id] and not table.find(state.lessons, id) then table.insert(state.lessons, id) end
 end
 local function giveOpening(actor, id)
  state.opening = {actor=actor, action=id}
  tell((actor == 1 and 'You see' or 'Mateo sees') .. ' an opening: ' .. Combat.Actions[id].label .. '!')
 end
 local function setPosition(position, top)
  state.position, state.top = position, top
  state.control = {0, 0}
  state.threatOwner, state.underhook = 0, 0
 end
 local function bonus(actor, id)
  local b = 0
  local style = Combat.BackgroundById[state.styles[actor] or '']
  if style and style.bonus[id] then b += style.bonus[id] end
  local role = Combat.TypeRole(state, actor, oldTop)
  if role == 1 then b += Combat.TYPE_BONUS elseif role == -1 then b -= Combat.TYPE_PENALTY end
  if state.skillRanks then b += Progression.MoveBonus(state.skillRanks[actor],id) end
  if prevOpening and prevOpening.actor == actor and prevOpening.action == id then b += 0.2 end
  return b
 end
 local function won(actor, base, id)
  local other = 3 - actor
  local chance = math.clamp(base + bonus(actor, id) + (state.control[actor] - state.control[other]) * 0.012
   + (state.stamina[actor] - state.stamina[other]) * 0.002, 0.08, 0.92)
  return random:NextNumber() < chance
 end
 for actor, id in ipairs(actions) do
  state.stamina[actor] -= Combat.Actions[id].cost
  if id == 'rest' then
   local style = Combat.BackgroundById[state.styles[actor] or '']
   state.stamina[actor] = math.min(100, state.stamina[actor] + 20 + (style and style.restBonus or 0))
   state.control[actor] = math.max(0, state.control[actor] - 4)
  elseif CONTROL[id] then
   state.control[actor] = math.min(40, state.control[actor] + 10)
  end
 end
 local structural = false
 if oldPosition == 'Standing' then
  local seats = {sit='Open Guard', pull='Closed Guard'}
  if seats[playerAction] and seats[rivalAction] then
   tell('Both sit back. With no top player, the referee stands you up.')
  elseif seats[playerAction] or seats[rivalAction] then
   local bottom = seats[playerAction] and 1 or 2
   local guard = seats[actions[bottom]]
   setPosition(guard, 3 - bottom)
   tell(actorName(bottom) .. ' went to ' .. string.lower(guard) .. '. No takedown points.')
   if guard == 'Closed Guard' then teach('closed_guard') end
   structural = true
  elseif playerAction == 'takedown' or rivalAction == 'takedown' then
   local attacker
   if playerAction == 'takedown' and rivalAction == 'takedown' then attacker = won(1, 0.5, 'takedown') and 1 or 2
   else attacker = playerAction == 'takedown' and 1 or 2 end
   local defense = actions[3 - attacker]
   if defense == 'takedown' or won(attacker, defense == 'engage' and 0.3 or 0.56, 'takedown') then
    setPosition('Closed Guard', attacker)
    state.score[attacker] += 2
    tell(actorName(attacker) .. ' scored a takedown, landing in closed guard. +2 points.')
    teach('closed_guard')
    structural = true
   else
    tell('The takedown is defended. Both fighters remain standing.')
    if defense == 'engage' then teach('handfight'); giveOpening(3 - attacker, 'takedown') end
   end
  else tell('Both fighters stay on their feet, looking for an opening.') end
 else
  local top, bottom = oldTop, 3 - oldTop
  local ta, ba = actions[top], actions[bottom]
  local topHas, bottomHas = oldUnder == top, oldUnder == bottom
  if ba == 'sweep' then
   local base = (ta == 'kneecut' or ta == 'pass') and 0.55 or (ta == 'underhook' and 0.48 or 0.33)
   if bottomHas then base += 0.12 end
   if won(bottom, base, 'sweep') then
    setPosition('Half Guard', bottom)
    state.score[bottom] += 2
    tell(actorName(bottom) .. ' swept to top half guard. +2 points.')
    if ta == 'kneecut' or ta == 'pass' then teach('sweep_commit') end
    structural = true
   else
    tell('The sweep is defended.')
    giveOpening(top, 'kneecut')
   end
  elseif ba == 'hipbump' then
   local base = ta == 'posture' and 0.62 or (ta == 'standopen' and 0.15 or (ta == 'rest' and 0.6 or 0.4))
   if won(bottom, base, 'hipbump') then
    setPosition('Mount', bottom)
    state.score[bottom] += 2
    tell(actorName(bottom) .. ' hit the hip bump and rolled into mount. +2 points.')
    teach('hipbump')
    structural = true
   else
    tell('The hip bump is stuffed.')
    if ta == 'standopen' then teach('stand_vs_hipbump') end
   end
  elseif ba == 'stand' then
   if won(bottom, ta == 'control' and 0.25 or 0.55, 'stand') then
    setPosition('Standing', 0)
    tell('Both fighters return to their feet.')
    structural = true
   else tell('Top pressure prevents the stand-up.') end
  elseif ba == 'escape' or ba == 'recover' then
   if oldPosition == 'Back Control' then
    if won(bottom, ta == 'control' and 0.25 or 0.42, 'escape') then
     setPosition('Open Guard', bottom)
     tell(actorName(bottom) .. ' turned in and ended up on top in guard.')
     teach('back_escape')
     structural = true
    else tell('The seatbelt holds. Fight the hands before turning in.') end
   elseif won(bottom, ta == 'control' and 0.25 or 0.46, ba) then
    setPosition(ba == 'escape' and 'Half Guard' or 'Open Guard', top)
    tell(actorName(bottom) .. ' recovered ' .. string.lower(state.position) .. '.')
    structural = true
   else tell('The guard recovery is blocked. Build control before trying again.') end
  end
  if not structural then
   if ta == 'classstand' then
    tell(actorName(top) .. ' stood while the guard remained closed.')
    structural = true
   elseif ta == 'classopen' then
    setPosition('Open Guard',top)
    tell(actorName(top) .. ' opened the guard.')
    structural = true
   elseif ta == 'headquarters' then
    if won(top, ba == 'retain' and 0.3 or 0.65, 'headquarters') then
     setPosition('Headquarters',top)
     tell(actorName(top) .. ' entered headquarters. No points yet.')
     structural = true
    else tell('The entry to headquarters is blocked. Try again.') end
   elseif ta == 'standopen' then
    local base = ba == 'breakdown' and 0.2 or (ba == 'hipbump' and 0.8 or 0.55)
    if won(top, base, 'standopen') then
     setPosition('Open Guard', top)
     tell(actorName(top) .. ' stood up and popped the guard open.')
     teach('stand_open')
     if ba == 'hipbump' then giveOpening(top, 'kneecut') end
     structural = true
    else
     tell('Posture is broken. The stand-up fails.')
     if ba == 'breakdown' then teach('break_posture'); giveOpening(bottom, 'hipbump') end
    end
   elseif ta == 'kneecut' then
    if ba == 'granby' then
     if won(bottom, topHas and 0.2 or 0.7, 'granby') then
      if oldPosition ~= 'Open Guard' then setPosition('Open Guard', top); structural = true
      else state.underhook = 0 end
      tell(actorName(bottom) .. ' Granby-rolled out of the knee cut and recovered guard.')
      teach('granby')
      giveOpening(bottom, 'sweep')
     else
      setPosition('Side Control', top)
      state.score[top] += 3
      tell('The underhook pins the shoulder. The Granby is stuffed and ' .. string.lower(actorName(top)) .. ' reached side control. +3 points.')
      teach('granby_stuffed')
      structural = true
     end
    elseif not topHas and (ba == 'underhook' or bottomHas) and won(bottom, ba == 'underhook' and 0.6 or 0.45, 'backtake') then
     setPosition('Back Control', bottom)
     state.score[bottom] += 4
     tell('Knee cut without the underhook! ' .. actorName(bottom) .. ' came up on the underhook and took the back. +4 points.')
     teach('kneecut_backtake')
     structural = true
    else
     local base = topHas and 0.62 or 0.42
     if ba == 'retain' or ba == 'frame' then base -= 0.2 elseif ba == 'rest' then base += 0.2 end
     if won(top, base, 'kneecut') then
      setPosition('Side Control', top)
      state.score[top] += 3
      tell(actorName(top) .. ' knee cut through to side control. +3 points.')
      if topHas then teach('underhook_kneecut') end
      structural = true
     else
      tell('The knee cut is blocked.')
      if ba == 'retain' then teach('retain') end
     end
    end
   elseif ta == 'pass' or ta == 'advance' then
    local defense = ba == 'retain' or ba == 'frame' or ba == 'defend'
    if ba == 'granby' and ta == 'pass' then defense = true end
    if won(top, defense and 0.25 or (ba == 'rest' and 0.72 or 0.48), ta) then
     local nextPosition = ta == 'advance' and 'Mount' or 'Side Control'
     setPosition(nextPosition, top)
     local points = nextPosition == 'Mount' and 4 or (nextPosition == 'Side Control' and 3 or 0)
     state.score[top] += points
     tell(actorName(top) .. ' advanced to ' .. string.lower(nextPosition) .. (points > 0 and ('. +' .. points .. ' points.') or '.'))
     structural = true
    else
     tell('The positional advance is defended.')
     if ba == 'retain' then teach('retain') end
    end
   end
  end
  if not structural then
   local uTop, uBottom = ta == 'underhook', ba == 'underhook'
   if uTop or uBottom then
    local winner
    if uTop and uBottom then winner = won(top, 0.5, 'underhook') and top or bottom
    else
     local who = uTop and top or bottom
     local contested = state.underhook ~= 0 and state.underhook ~= who
     if won(who, contested and 0.5 or 0.72, 'underhook') then winner = who end
    end
    if winner then
     state.underhook = winner
     state.control[winner] = math.min(40, state.control[winner] + 5)
     tell(actorName(winner) .. (winner == 1 and ' win' or ' wins') .. ' the underhook.')
     teach('underhook')
    elseif uTop and uBottom or state.underhook ~= 0 then tell('The underhook is pummeled away.')
    else
     local holder = uTop and bottom or top
     tell(actorName(holder) .. (holder == 1 and ' keep' or ' keeps') .. ' the elbow tight. No underhook.')
    end
   end
   if ba == 'granby' and ta ~= 'kneecut' then
    if state.underhook == top then state.underhook = 0 end
    tell(actorName(bottom) .. ' rolled through and reset the angle.')
   end
   if ta == 'posture' and ba == 'breakdown' then
    state.control[bottom] = math.max(0, state.control[bottom] - 10)
    tell('Strong posture holds off the posture break.')
    teach('posture')
   end
  end
 end
 if not structural then
  if oldThreat ~= 0 then
   if actions[3 - oldThreat] == 'defend' then
    state.threatOwner = 0
    tell('The submission is defended and the threat is cleared.')
   elseif actions[oldThreat] == 'attack' then
    state.phase = 'Finished'
    state.result = oldThreat == 1 and 'You win by submission!' or 'Mateo wins by submission!'
    tell(actorName(3 - oldThreat) .. ' taps. Both fighters release immediately.')
   else
    state.threatOwner = 0
    tell('The submission opening closes.')
   end
  else
   for actor, id in ipairs(actions) do
    if id == 'attack' then state.threatOwner = actor; tell(actorName(actor) .. ' established a submission threat!') end
   end
  end
 end
 state.turn += 1
 state.revision += 1
 if state.phase == 'Live' and state.turn > state.maxTurns then
  state.phase = 'Finished'
  state.result = state.score[1] == state.score[2] and 'Draw on points' or (state.score[1] > state.score[2] and 'You win on points!' or 'Mateo wins on points!')
  tell('Time. ' .. state.result)
 end
 state.last = table.concat(log, ' ')
 return true
end

local function setClassOpening(state, available)
 local class = state.class
 class.hasOpening = available
 state.opening = available and {actor=1, action=class.drill} or nil
 if class.drill == 'sweep' then
  class.coaching = available
   and 'OPENING: Your partner is off balance while passing. Sweep has a better chance now.'
   or 'NO OPENING: Your partner is balanced. Try the sweep or catch your breath, then reset.'
 else
  class.coaching = available
   and 'OPENING: The outside lane is exposed. Toreando has a better chance now.'
   or 'NO OPENING: Their legs are in front. Try the pass or catch your breath, then reset.'
 end
end

function Combat.NewClass(drill, styles, types, ranks)
 assert(drill == 'intro' or drill == 'sweep' or drill == 'pass', 'Unknown class')
 local state = Combat.New(styles, types, ranks)
 state.position, state.top = drill == 'intro' and 'Closed Guard' or 'Open Guard', drill == 'sweep' and 2 or 1
 state.class = {drill=drill, successes=0, awaitingReset=false}
 if drill == 'intro' then
  state.class.stage = 'stand'
  state.class.coaching = 'Start inside closed guard. First, stand while your partner keeps their legs closed.'
  state.last = 'Mateo: Practice standing, opening guard, and entering headquarters twice with your partner.'
 else
  setClassOpening(state, true)
  state.last = 'Mateo: Work with your partner. Land the lesson move twice; we will reset after each exchange.'
 end
 return state
end

function Combat.ClassResolve(state, action, random)
 local class = state.class
 if not class or state.phase ~= 'Live' or class.awaitingReset then
  return false, 'Reset for the next repetition first.'
 end
 if class.drill == 'intro' then
  local stage = class.stage
  local ok,message = Combat.Resolve(state, action, 'rest', random)
  if not ok then return false,message end
  state.turn = 1
  if stage == 'stand' and action == 'classstand' then
   class.stage = 'open'
   class.coaching = 'Good. Now open the closed guard before entering a passing position.'
  elseif stage == 'open' and action == 'classopen' then
   class.stage = 'headquarters'
   class.coaching = 'The guard is open. Enter headquarters to begin the passing battle.'
  elseif stage == 'headquarters' and action == 'headquarters' and state.position == 'Headquarters' then
   class.successes += 1
   class.coaching = 'Nice! Headquarters is a starting position, not a completed guard pass.'
   if class.successes >= 2 then
    state.phase, state.result = 'Finished', 'Class complete!'
   else class.awaitingReset = true end
  elseif stage == 'headquarters' and action == 'headquarters' then
   class.coaching = 'Your partner blocked the entry. Try again.'
  else
   class.coaching = stage == 'stand' and 'Try standing in closed guard.'
    or (stage == 'open' and 'Try opening the closed guard.' or 'Try entering headquarters.')
  end
  state.last = string.gsub(state.last, 'Mateo', 'Partner')
  return true
 end
 local partnerAction = class.drill == 'sweep' and (class.hasOpening and 'pass' or 'underhook')
  or (class.hasOpening and 'rest' or 'retain')
 local ok, message = Combat.Resolve(state, action, partnerAction, random)
 if not ok then return false, message end
 local success = action == class.drill and state.top == 1
  and state.position == (class.drill == 'sweep' and 'Half Guard' or 'Side Control')
 if success then class.successes += 1 end
 if action ~= class.drill then
  class.coaching = class.drill == 'sweep'
   and 'That was another move. For this class, try Sweep from the bottom.'
   or 'That was another move. For this class, try the toreando outside pass.'
 elseif success then
  class.coaching = class.drill == 'sweep'
   and 'Nice reversal! You used the passing attempt as a chance to come up on top.'
   or 'Nice pass! You moved around the legs to side control.'
 else
  class.coaching = class.drill == 'sweep'
   and 'Your partner defended that sweep. Reset and try again.'
   or 'Your partner kept their guard. Reset and try the pass again.'
 end
 state.last = string.gsub(state.last, 'Mateo', 'Partner')
 if class.successes >= 2 then
  state.phase = 'Finished'
  state.result = 'Class complete!'
 else
  class.awaitingReset = true
 end
 return true
end

function Combat.NextClassRep(state)
 if not state.class or state.phase ~= 'Live' or not state.class.awaitingReset then
  return false, 'There is no repetition to reset.'
 end
 state.position, state.top = state.class.drill == 'intro' and 'Closed Guard' or 'Open Guard',
  state.class.drill == 'sweep' and 2 or 1
 state.stamina, state.control, state.score = {100,100}, {0,0}, {0,0}
 state.threatOwner, state.underhook, state.opening = 0, 0, nil
 state.lessons, state.lastActions = {}, nil
 state.turn = 1
 state.revision += 1
 state.class.awaitingReset = false
 if state.class.drill == 'intro' then
  state.class.stage = 'stand'
  state.class.coaching = 'Start inside closed guard. Stand, then open the guard.'
 else setClassOpening(state, not state.class.hasOpening) end
 state.last = 'Mateo: Reset with your partner and look for another opportunity.'
 return true
end

return Combat
