return function()
 local Combat=require(game.ReplicatedStorage.GroundworkCombat)
 local always={NextNumber=function() return 0 end}
 local never={NextNumber=function() return 0.999 end}
 local function exchange(state,a,b,random)
  local ok,message=Combat.Resolve(state,a,b,random or always)
  assert(ok,message)
 end
 local function at(position,top,extra)
  local s=Combat.New()
  s.position,s.top=position,top
  for k,v in pairs(extra or {}) do s[k]=v end
  return s
 end

 local s=Combat.New()
 assert(s.position=='Standing' and s.top==0)
 exchange(s,'sit','takedown')
 assert(s.position=='Open Guard' and s.top==2 and s.score[2]==0,'Sitting is not a scored takedown')
 assert(s.lastActions[1]=='sit' and s.lastActions[2]=='takedown','Resolved exchanges expose both choices for animation')
 local both=Combat.New()
 exchange(both,'sit','pull')
 assert(both.position=='Standing' and both.score[1]==0 and both.score[2]==0,'Double guard pull resets')
 local t=Combat.New()
 exchange(t,'takedown','rest')
 assert(t.position=='Closed Guard' and t.top==1 and t.score[1]==2,'Takedowns land in closed guard')
 local hf=Combat.New()
 exchange(hf,'takedown','engage',never)
 assert(hf.position=='Standing' and hf.opening.actor==2 and hf.opening.action=='takedown','Stuffed shot opens a counter')
 local flagged=false
 for _,o in ipairs(Combat.Options(hf,2)) do if o.id=='takedown' then flagged=o.opening end end
 assert(flagged,'Openings are flagged in the move menu')

 -- Closed guard: stand to open, posture vs hip bump.
 local cg=at('Closed Guard',1)
 exchange(cg,'standopen','rest')
 assert(cg.position=='Open Guard' and cg.top==1 and cg.score[1]==0,'Standing opens closed guard')
 local blocked=at('Closed Guard',1)
 exchange(blocked,'standopen','breakdown',never)
 assert(blocked.position=='Closed Guard' and blocked.opening.actor==2 and blocked.opening.action=='hipbump','Broken posture opens the hip bump')
 local bump=at('Closed Guard',1)
 exchange(bump,'posture','hipbump')
 assert(bump.position=='Mount' and bump.top==2 and bump.score[2]==2,'Hip bump sweeps a tall posture to mount')

 -- Underhook and knee cut.
 local uh=at('Open Guard',1)
 exchange(uh,'underhook','retain')
 assert(uh.underhook==1,'Top can win the underhook')
 exchange(uh,'kneecut','granby',never)
 assert(uh.position=='Side Control' and uh.score[1]==3 and table.find(uh.lessons,'granby_stuffed'),'Underhook stuffs the Granby')
 local roll=at('Open Guard',1)
 exchange(roll,'kneecut','granby')
 assert(roll.position=='Open Guard' and roll.score[1]==0 and roll.opening.actor==2 and roll.opening.action=='sweep','Granby beats an unanchored knee cut')
 local back=at('Open Guard',1)
 exchange(back,'kneecut','underhook')
 assert(back.position=='Back Control' and back.top==2 and back.score[2]==4,'Knee cut without underhook risks the back')
 local safe=at('Open Guard',1,{underhook=1})
 exchange(safe,'kneecut','underhook')
 assert(safe.position=='Side Control' and safe.top==1 and table.find(safe.lessons,'underhook_kneecut'),'Owning the underhook removes the back-take risk')
 local outside=at('Open Guard',1)
 exchange(outside,'pass','rest')
 assert(outside.position=='Side Control' and outside.score[1]==3,'The toreando reaches side control for three points')
 local turnIn=at('Back Control',1)
 exchange(turnIn,'rest','escape')
 assert(turnIn.position=='Open Guard' and turnIn.top==2,'Escaping the back puts you on top in guard')

 -- Openings boost the next attempt, then expire.
 local o1=at('Open Guard',1,{opening={actor=2,action='sweep'}})
 exchange(o1,'rest','retain')
 assert(o1.opening==nil,'Openings last one exchange')

 -- Backgrounds and validation.
 local wrestler=Combat.New({'Wrestling'})
 local mid={NextNumber=function() return 0.6 end}
 exchange(wrestler,'takedown','rest',mid)
 assert(wrestler.position=='Closed Guard','Wrestling background boosts takedowns')
 local plain=Combat.New({'Beginner'})
 exchange(plain,'takedown','rest',mid)
 assert(plain.position=='Standing')

 -- Types: bonus in their favorite role, small penalty out of it.
 local roll62={NextNumber=function() return 0.62 end}
 local guardBump=Combat.New(nil,{'Passer','Guard'})
 guardBump.position,guardBump.top='Closed Guard',1
 exchange(guardBump,'rest','hipbump',roll62)
 assert(guardBump.position=='Mount' and guardBump.top==2,'Guard players are better at bottom sweeps')
 local plainBump=at('Closed Guard',1)
 exchange(plainBump,'rest','hipbump',roll62)
 assert(plainBump.position=='Closed Guard','Untyped hip bump misses at the same roll')
 local roll60={NextNumber=function() return 0.6 end}
 local passerStand=Combat.New(nil,{'Passer'})
 passerStand.position,passerStand.top='Closed Guard',1
 exchange(passerStand,'standopen','rest',roll60)
 assert(passerStand.position=='Open Guard','Passers are better at opening the guard')
 local guardOnTop=Combat.New(nil,{'Guard'})
 guardOnTop.position,guardOnTop.top='Closed Guard',1
 exchange(guardOnTop,'standopen','rest',{NextNumber=function() return 0.5 end})
 assert(guardOnTop.position=='Closed Guard','Guard players are slightly weaker on top')
 assert(Combat.TypeRole(Combat.New(nil,{'Guard'}),1)==0,'No type effect while standing')
 local bad=Combat.New()
 assert(not Combat.Resolve(bad,'kneecut','rest',always))
 assert(bad.revision==1 and bad.stamina[1]==100,'Illegal moves cannot mutate the match')
 bad.stamina[1]=0
 assert(not Combat.Resolve(bad,'takedown','rest',always))
 assert(bad.revision==1 and bad.stamina[1]==0,'Unaffordable moves cannot mutate the match')

 local submission=at('Side Control',1,{control={12,0}})
 exchange(submission,'attack','rest')
 assert(submission.threatOwner==1 and submission.phase=='Live')
 exchange(submission,'attack','defend')
 assert(submission.threatOwner==0 and submission.phase=='Live','Defense must clear the threat')
 exchange(submission,'attack','rest')
 exchange(submission,'attack','rest')
 assert(submission.phase=='Finished' and submission.result=='You win by submission!')

 local random=Random.new(718)
 local exchanges,seen=0,{}
 local styles={'Wrestling','MMA','Beginner'}
 for i=1,150 do
  local match=Combat.New({styles[i%3+1]},{i%2==0 and 'Guard' or 'Passer',Combat.RIVAL_TYPE})
  while match.phase=='Live' do
   local legal={}
   for _,o in ipairs(Combat.Options(match,1)) do if o.enabled then table.insert(legal,o.id) end end
   assert(#legal>0 and #legal<=6,'A live match needs 1-6 affordable choices')
   local ok,message=Combat.Resolve(match,legal[random:NextInteger(1,#legal)],Combat.ChooseAI(match,random),random)
   assert(ok,message)
   for k=1,2 do assert(match.stamina[k]>=0 and match.stamina[k]<=100,'Stamina must stay bounded') end
   assert((match.position=='Standing' and match.top==0) or (match.position~='Standing' and (match.top==1 or match.top==2)))
   assert(match.underhook==0 or match.position~='Standing')
   seen[match.position]=true
   exchanges+=1
  end
 end
 for _,p in ipairs({'Closed Guard','Open Guard','Headquarters','Half Guard','Side Control','Mount','Back Control'}) do
  assert(seen[p],'Simulation should reach ' .. p)
 end

 local Appearance=require(game.ReplicatedStorage.FighterAppearance)
 local Save=require(game.ServerScriptService.FighterSave)
 local Progression=require(game.ReplicatedStorage.GroundworkProgression)
 local look=Appearance.Random(Random.new(4))
 assert(Appearance.Validate(look),'Random looks are valid')
 assert(not Appearance.Validate({presentation=1,skin=99,hairStyle=1,hairColor=1,gear=1}),'Out-of-range looks are rejected')
 assert(not Appearance.Validate({presentation=1.5,skin=1,hairStyle=1,hairColor=1,gear=1}),'Fractional choices are rejected')
 assert(Appearance.Name('  Ana Lima ')=='Ana Lima','Names are trimmed')
 assert(not Appearance.Name('A') and not Appearance.Name(string.rep('x',25)) and not Appearance.Name('Bad\nName'),'Invalid names are rejected')
 local record={version=1,id='a',background='MMA',fighterType='Passer',name='Ana Lima',look=look,notebook={'granby','bogus','granby'}}
 local profile,notebook=Save.Read(record)
 assert(profile and profile.type=='Passer' and profile.skillPoints==3 and #notebook==1,'Saved fighters load and drop unknown lessons')
 assert(not Save.Read({version=1,id='a',background='MMA',fighterType='Nope',name='Ana Lima',look=look,notebook={}}),'Corrupt saves do not load')
 local merged=Save.MergeNotebook(record,'a',{'underhook'})
 assert(merged and #merged.notebook==2 and #record.notebook==3,'Notebook merges without mutating the stored record')
 assert(not Save.MergeNotebook(record,'other',{'underhook'}) and not Save.MergeNotebook(nil,'a',{}),'Saves never overwrite a different or missing fighter')
 assert(profile.belt=='White' and profile.level==1 and profile.xp==0 and profile.skillPoints==3,
  'Version 1 saves migrate to White belt with starter skill points')
 local upgradedRecord=Save.MergeProgress(record,'a',profile,{'underhook'})
 local upgradedProfile,upgradedNotebook=Save.Read(upgradedRecord)
 assert(upgradedRecord.version==2 and upgradedProfile and #upgradedNotebook==2,
  'Progress saves upgrade legacy records without losing notebook entries')
 local lossProfile=Progression.New(0)
 local lossReward=Progression.Award(lossProfile,'loss')
 assert(lossReward.xp==25 and lossProfile.xp==25 and lossProfile.level==1,
  'Completed losses still earn career XP')
 local levelProfile=Progression.New(0)
 levelProfile.xp=80
 local levelReward=Progression.Award(levelProfile,'win')
 assert(levelReward.levels==1 and levelProfile.level==2 and levelProfile.xp==20 and levelProfile.skillPoints==1,
  'Leveling carries leftover XP and grants one skill point')
 local capProfile=Progression.New(0)
 capProfile.level,capProfile.xp=5,0
 local capReward=Progression.Award(capProfile,'win')
 assert(capReward.capped and capReward.xp==0 and Progression.PromotionReady(capProfile),
  'White belt progression stops at its promotion test')
 assert(Progression.Promote(capProfile) and capProfile.belt=='Blue' and capProfile.level==6
  and capProfile.skillPoints==2,'Passing the White belt trial grants Blue belt and two skill points')
 local spendProfile=Progression.New(1)
 local spent=Progression.Spend(spendProfile,'Passing')
 assert(spent and spendProfile.ranks.Passing==1 and spendProfile.skillPoints==0
  and Progression.CanUseAction(spendProfile.ranks,'kneecut'),'Skill spending unlocks the selected branch')
 assert(not Progression.Spend(spendProfile,'Unknown') and not Progression.Spend(spendProfile,'Guard'),
  'Invalid branches and unaffordable ranks are rejected')
 local beginnerCareer=Progression.New(3)
 assert(Progression.Stripes(beginnerCareer)==0,'New fighters need two stripes before sparring')
 assert(not Progression.CanAttendClass(beginnerCareer,'sweep')
  and not Progression.CompleteClass(beginnerCareer,'sweep'),'New fighters must complete closed-guard class first')
 local intro=Combat.NewClass('intro',nil,nil,{{},{}})
 assert(intro.position=='Closed Guard' and intro.top==1 and intro.class.stage=='stand')
 assert(not Combat.ClassResolve(intro,'classopen',always),'Opening cannot precede standing')
 assert(Combat.ClassResolve(intro,'classstand',always) and intro.position=='Closed Guard' and intro.class.stage=='open')
 assert(Combat.ClassResolve(intro,'classopen',always) and intro.position=='Open Guard' and intro.class.stage=='headquarters')
 assert(Combat.ClassResolve(intro,'headquarters',never) and intro.position=='Open Guard'
  and intro.class.successes==0,'A blocked headquarters entry can be retried')
 assert(Combat.ClassResolve(intro,'headquarters',always) and intro.position=='Headquarters'
  and intro.score[1]==0 and intro.class.awaitingReset and intro.class.successes==1,
  'Entering headquarters is not a guard pass or a point-scoring position')
 assert(Combat.NextClassRep(intro) and intro.position=='Closed Guard' and intro.class.stage=='stand')
 assert(Combat.ClassResolve(intro,'classstand',always) and Combat.ClassResolve(intro,'classopen',always)
  and Combat.ClassResolve(intro,'headquarters',always) and intro.phase=='Finished',
  'Two completed sequences finish the closed-guard class')
 assert(Progression.CompleteClass(beginnerCareer,'intro') and Progression.Stripes(beginnerCareer)==0
  and Progression.CanAttendClass(beginnerCareer,'sweep'),'The prerequisite unlocks sweep class without a stripe')
 assert(not Progression.CanAttendClass(beginnerCareer,'pass')
  and not Progression.CompleteClass(beginnerCareer,'pass'),'The passing class cannot be skipped ahead')
 local class=Combat.NewClass('sweep',nil,nil,{{},{}})
 assert(class.top==2 and class.position=='Open Guard' and class.opening.action=='sweep',
  'Sweep class begins on the bottom with an indicated opening')
 assert(Combat.ClassResolve(class,'sweep',never) and class.class.successes==0
  and class.class.awaitingReset,'A defended sweep does not count')
 assert(not Combat.ClassResolve(class,'sweep',always),'A repetition must be reset before another choice')
 assert(Combat.NextClassRep(class) and not class.opening and class.class.coaching:find('NO OPENING'),
  'Reset changes the indicated situation')
 assert(Combat.ClassResolve(class,'sweep',always)
  and class.class.successes==1 and class.phase=='Live','One success without an opening does not finish class')
 assert(Progression.Stripes(beginnerCareer)==0,'An incomplete class earns no stripe')
 assert(Combat.NextClassRep(class) and Combat.ClassResolve(class,'sweep',always)
  and class.phase=='Finished' and class.class.successes==2,'Two sweeps complete class')
 assert(Progression.CompleteClass(beginnerCareer,'sweep') and Progression.Stripes(beginnerCareer)==1,
  'Completing sweep class earns one stripe')
 assert(not Progression.CompleteClass(beginnerCareer,'sweep') and Progression.Stripes(beginnerCareer)==1,
  'Repeating a class cannot award another stripe')
 local passing=Combat.NewClass('pass',nil,nil,{{},{}})
 assert(passing.top==1 and passing.opening.action=='pass'
  and Combat.ClassResolve(passing,'pass',always) and passing.position=='Side Control'
  and passing.score[1]==3 and passing.class.successes==1
  and Combat.NextClassRep(passing) and Combat.ClassResolve(passing,'pass',always)
  and passing.phase=='Finished','Two passes complete the passing class')
 assert(Progression.CompleteClass(beginnerCareer,'pass') and Progression.Stripes(beginnerCareer)==2,
  'The passing class unlocks sparring')
 local newRecord=table.clone(upgradedRecord)
 newRecord.training={}
 local savedDrills=Save.MergeProgress(newRecord,'a',beginnerCareer,notebook)
 local loadedDrills=Save.Read(savedDrills)
 assert(loadedDrills and Progression.Stripes(loadedDrills)==2,'Drill completion persists across reloads')
 local staleCareer=Progression.New(3)
 local mergedDrills=Save.MergeProgress(savedDrills,'a',staleCareer,notebook)
 assert(Progression.Stripes(Save.Read(mergedDrills))==2,'Stale saves cannot erase earned stripes')
 assert(Progression.Stripes(Save.Read(record))==2 and Progression.Stripes(Save.Read(upgradedRecord))==2,
  'Existing version 1 and 2 fighters retain access to sparring')
 local invalidTraining=table.clone(newRecord)
 invalidTraining.training={pass=true}
 assert(not Save.Read(invalidTraining),'A second stripe without the first is invalid')
 local oldTraining=table.clone(newRecord)
 oldTraining.training={sweep=true}
 local oldFighter=Save.Read(oldTraining)
 assert(oldFighter and Progression.Stripes(oldFighter)==1 and Progression.CanAttendClass(oldFighter,'pass'),
  'Existing fighters keep their completed classes without the new prerequisite')
 local savedIntro=Save.MergeProgress(newRecord,'a',beginnerCareer,notebook)
 assert(Save.Read(savedIntro).training.intro,'Closed-guard class completion persists')
 local whiteCap=Progression.New(1)
 whiteCap.ranks.Takedowns=2
 assert(not Progression.Spend(whiteCap,'Takedowns') and Progression.SkillCap('Blue')==3,
  'Belt rank caps reject overtraining and rise at promotion')
 local function hasAction(options,id)
  for _,option in ipairs(options) do if option.id==id then return true end end
  return false
 end
 local openingRoll={NextNumber=function() return 0.6 end}
 local withOpening=at('Open Guard',2,{opening={actor=1,action='sweep'}})
 local withoutOpening=at('Open Guard',2)
 exchange(withOpening,'sweep','pass',openingRoll)
 exchange(withoutOpening,'sweep','pass',openingRoll)
 assert(withOpening.top==1 and withoutOpening.top==2,
  'The indicated opening improves the sweep chance against the same response')
 for _,drill in ipairs({'sweep','pass'}) do
  local chanceClass=Combat.NewClass(drill,nil,nil,{{},{}})
  assert(Combat.ClassResolve(chanceClass,drill,never) and chanceClass.class.successes==0,
   'An indicated opening does not guarantee success')
 end
 local untrained=Combat.New(nil,nil,{{},{}})
 local trained=Combat.New(nil,nil,{{Takedowns=1},{}})
 assert(not hasAction(Combat.Options(untrained,1),'takedown')
  and hasAction(Combat.Options(trained,1),'takedown'),'Combat only offers techniques unlocked by the fighter')
 for _,top in ipairs({1,2}) do
  for _,position in ipairs({'Open Guard','Half Guard'}) do
   local beginner=Combat.New(nil,nil,{{},{}})
   beginner.position,beginner.top=position,top
   assert(hasAction(Combat.Options(beginner,top),'pass')
    and hasAction(Combat.Options(beginner,3-top),'sweep'),
    'Both fighters can use basic passing and sweeping from ' .. position)
   assert(not hasAction(Combat.Options(beginner,top),'kneecut'),
    'The knee cut still requires the Passing skill')
  end
  local open=at('Open Guard',top)
  exchange(open,top==1 and 'pass' or 'rest',top==2 and 'pass' or 'rest')
  assert(open.position=='Side Control' and open.score[top]==3,
   'Either fighter can use the outside pass for three points')
  local entry=at('Open Guard',top)
  exchange(entry,top==1 and 'headquarters' or 'rest',top==2 and 'headquarters' or 'rest')
  assert(entry.position=='Headquarters' and entry.top==top and entry.score[top]==0,
   'Either fighter can enter headquarters without scoring')
  exchange(entry,top==1 and 'pass' or 'rest',top==2 and 'pass' or 'rest')
  assert(entry.position=='Side Control' and entry.score[top]==3,'A pass from headquarters scores three points')
  local half=Combat.New(nil,nil,{{},{}})
  half.position,half.top='Half Guard',top
  exchange(half,top==1 and 'pass' or 'rest',top==2 and 'pass' or 'rest')
  assert(half.position=='Side Control' and half.top==top and half.score[top]==3,
   'A successful basic half-guard pass reaches side control for three points')
  local blocked=Combat.New(nil,nil,{{},{}})
  blocked.position,blocked.top='Half Guard',top
  exchange(blocked,top==1 and 'pass' or 'rest',top==2 and 'pass' or 'rest',never)
  assert(blocked.position=='Half Guard' and blocked.score[top]==0,
   'A defended basic pass does not advance or score')
 end
 local closed=Combat.New(nil,nil,{{},{}})
 closed.position,closed.top='Closed Guard',2
 assert(not hasAction(Combat.Options(closed,1),'hipbump'),'The hip bump still requires the Guard skill')
 local student=Progression.New(3)
 local correct,changed=Progression.PracticeTakedown(student,'rush')
 assert(not correct and not changed and not student.manual.takedown and not student.ranks.Takedowns,
  'An incorrect manual answer gives feedback without unlocking the takedown')
 assert(not Progression.PracticeTakedown(student,'invalid') and not student.manual.takedown,
  'Unknown manual answers cannot complete the lesson')
 correct,changed=Progression.PracticeTakedown(student,'handfight')
 assert(correct and changed and student.manual.takedown and student.ranks.Takedowns==1 and student.skillPoints==3,
  'Completing the lesson unlocks the takedown without spending a point')
 local lessonMatch=Combat.New(nil,nil,{student.ranks,{}})
 assert(hasAction(Combat.Options(lessonMatch,1),'takedown'),'The lesson unlocks the actual match option')
 correct,changed=Progression.PracticeTakedown(student,'handfight')
 assert(correct and not changed and student.ranks.Takedowns==1 and student.skillPoints==3,
  'Replaying the lesson cannot grant another rank or point')
 local veteran=Progression.New(2)
 veteran.ranks.Takedowns=2
 correct,changed=Progression.PracticeTakedown(veteran,'handfight')
 assert(correct and changed and veteran.ranks.Takedowns==2 and veteran.skillPoints==2,
  'The lesson preserves already-trained fighters')
 local saved=Save.MergeProgress(record,'a',student,notebook)
 local restored=Save.Read(saved)
 assert(restored and restored.manual.takedown and restored.ranks.Takedowns==1,
  'Lesson completion and its unlock survive saving and loading')
 local legacyV2=table.clone(upgradedRecord)
 legacyV2.manual=nil
 local legacyProfile=Save.Read(legacyV2)
 assert(legacyProfile and not legacyProfile.manual.takedown,'Existing version 2 saves load without manual data')
 local invalidManual=table.clone(legacyV2)
 invalidManual.manual={takedown='yes'}
 assert(not Save.Read(invalidManual),'Malformed manual progress is rejected')
 local mergedManual=Save.MergeProgress(saved,'a',legacyProfile,notebook)
 local mergedProfile=Save.Read(mergedManual)
 assert(mergedProfile.manual.takedown and mergedProfile.ranks.Takedowns==1,
  'A stale progress snapshot cannot erase a completed lesson or its unlock')
 for _,spot in ipairs({{'Standing',0},{'Closed Guard',1},{'Closed Guard',2},{'Open Guard',1},
  {'Open Guard',2},{'Half Guard',1},{'Half Guard',2},{'Side Control',1},{'Side Control',2},
  {'Mount',1},{'Mount',2},{'Back Control',1},{'Back Control',2}}) do
  local novice=Combat.New(nil,nil,{{},{}})
  novice.position,novice.top=spot[1],spot[2]
  assert(#Combat.Options(novice,1)>0,'Untrained fighters retain a legal option at ' .. spot[1])
 end
 assert(math.abs(Progression.MoveBonus({Passing=2},'kneecut')-0.03)<0.0001,
  'Higher branch ranks improve their related techniques')
 local store=Save.MemoryStore()
 store:UpdateAsync('k',function(current) return current==nil and record or nil end)
 assert(store:UpdateAsync('k',function(current) return current==nil and {} or nil end)==nil and store:GetAsync('k')==record,'Creation does not replace an existing fighter')
 return {passed=true,matches=150,exchanges=exchanges}
end
