local ReplicatedStorage=game:GetService('ReplicatedStorage')
local TextService=game:GetService('TextService')
local Appearance=require(ReplicatedStorage.FighterAppearance)
local Combat=require(ReplicatedStorage.GroundworkCombat)
local Progression=require(ReplicatedStorage.GroundworkProgression)
local Save={}

function Save.FilterName(name,userId)
 if table.find(Appearance.Names,name) then return name end
 local ok,filtered=pcall(function()
  return TextService:FilterStringAsync(name,userId):GetNonChatStringForBroadcastAsync()
 end)
 if not ok then
  warn('Groundwork: fighter name filtering unavailable for',userId)
  return nil,'Name filtering is unavailable. Try again or choose a generated name.'
 end
 if not filtered:find('[^#%s]') then return nil,'Choose a different fighter name.' end
 return filtered
end

function Save.Read(data)
 if typeof(data)~='table' or (data.version~=1 and data.version~=2)
  or typeof(data.id)~='string' or typeof(data.notebook)~='table' then return nil end
 local background=typeof(data.background)=='string' and Combat.BackgroundById[data.background]
 local fighterType=typeof(data.fighterType)=='string' and Combat.TypeById[data.fighterType]
 local look=Appearance.Validate(data.look)
 local name=Appearance.Name(data.name)
 if not background or not fighterType or not look or not name then return nil end
 local progression
 if data.version==1 then
  progression=Progression.New(3+(background.skillPoints or 0))
  progression.training.exempt=true
 else
  progression=Progression.Validate(data)
  if not progression then return nil end
 end
 local notebook={}
 for _,id in ipairs(data.notebook) do
  if typeof(id)=='string' and Combat.LessonById[id] and not table.find(notebook,id) then table.insert(notebook,id) end
 end
 return {background=background.id,type=fighterType.id,look=look,name=name,
  attributes=table.clone(background.attributes),xp=progression.xp,level=progression.level,belt=progression.belt,
  skillPoints=progression.skillPoints,ranks=progression.ranks,manual=progression.manual,
  training=progression.training},notebook
end

function Save.MergeProgress(current,id,profile,notebook)
 local existing,merged=Save.Read(current)
 local progression=Progression.Validate(profile)
 if not merged or current.id~=id or not progression then return nil end
 for _,lesson in ipairs(notebook) do
  if Combat.LessonById[lesson] and not table.find(merged,lesson) then table.insert(merged,lesson) end
 end
 local updated=table.clone(current)
 updated.version=2
 updated.xp=profile.xp
 updated.level=profile.level
 updated.belt=profile.belt
 updated.skillPoints=profile.skillPoints
 updated.ranks=table.clone(profile.ranks)
 updated.manual=table.clone(existing.manual)
 for id,completed in pairs(progression.manual) do updated.manual[id]=completed end
 if updated.manual.takedown then updated.ranks.Takedowns=math.max(updated.ranks.Takedowns or 0,1) end
 updated.training=table.clone(existing.training)
 for id,completed in pairs(progression.training) do updated.training[id]=completed end
 updated.notebook=merged
 return updated
end

function Save.MergeNotebook(current,id,notebook)
 local profile=Save.Read(current)
 if not profile then return nil end
 return Save.MergeProgress(current,id,profile,notebook)
end

function Save.MemoryStore()
 local records={}
 return {
  GetAsync=function(_,key) return records[key] end,
  UpdateAsync=function(_,key,transform)
   local updated=transform(records[key])
   if updated then records[key]=updated end
   return updated
  end,
 }
end

return Save
