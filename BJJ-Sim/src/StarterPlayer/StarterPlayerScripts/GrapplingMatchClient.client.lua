local Players=game:GetService('Players')
local ReplicatedStorage=game:GetService('ReplicatedStorage')
local RunService=game:GetService('RunService')
local Input=game:GetService('UserInputService')
local ContextActionService=game:GetService('ContextActionService')
local Prompts=game:GetService('ProximityPromptService')
local TweenService=game:GetService('TweenService')
local GuiService=game:GetService('GuiService')
local player=Players.LocalPlayer
local remote=ReplicatedStorage:WaitForChild('GrapplingMatchEvent')
local World=require(ReplicatedStorage:WaitForChild('GroundworkWorld'))
local Combat=require(ReplicatedStorage:WaitForChild('GroundworkCombat'))
local Appearance=require(ReplicatedStorage:WaitForChild('FighterAppearance'))
local Progression=require(ReplicatedStorage:WaitForChild('GroundworkProgression'))
local Promotions=require(ReplicatedStorage:WaitForChild('GroundworkPromotions'))
local Lighting=game:GetService('Lighting')
game:GetService('StarterGui'):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
local C=World.Colors
local state,matchId
local mode='Town'
local pending=false
local busy=false
local sequence=0
local shakeUntil,shakeAmount=0,0
local cameraCF
local requestId=0
local selected=1
local options,buttons,strokes={},{},{}
local profile,notebook=nil,{}
local creating,loadState=false,'Loading'
local createChoice=1
local promotionPending,promotionActive,promotionGeneration=nil,false,0
local OPENING_COLOR=Color3.fromRGB(255,166,77)
local gui=Instance.new('ScreenGui')
gui.Name='GrapplingMatchUI'
gui.ResetOnSpawn=false
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.Parent=player:WaitForChild('PlayerGui')

local function rounded(object,radius,stroke)
 local corner=Instance.new('UICorner')
 corner.CornerRadius=UDim.new(0,radius)
 corner.Parent=object
 if stroke then
  local line=Instance.new('UIStroke')
  line.Color,line.Thickness=C.ink,stroke
  line.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
  line.Parent=object
  return line
 end
end
local function frame(parent,name,position,size,color)
 local f=Instance.new('Frame')
 f.Name,f.Position,f.Size,f.BackgroundColor3=name,position,size,color
 f.BorderSizePixel=0
 f.Parent=parent
 return f
end
local function text(parent,name,position,size,value,color,font)
 local t=Instance.new('TextLabel')
 t.Name,t.Position,t.Size=name,position,size
 t.BackgroundTransparency=1
 t.Text,t.TextColor3=value,color or C.ink
 t.Font=font or Enum.Font.GothamMedium
 t.TextSize=14
 t.TextWrapped=true
 t.Parent=parent
 return t
end
local function button(parent,name,position,size,value,color)
 local b=Instance.new('TextButton')
 b.Name,b.Position,b.Size=name,position,size
 b.BackgroundColor3,b.BorderSizePixel=color or C.gold,0
 b.Text,b.TextColor3,b.TextSize=value,C.ink,14
 b.Font,b.TextWrapped=Enum.Font.GothamBold,true
 b.Selectable=false
 b.Parent=parent
 rounded(b,9,2)
 return b
end
local function panel(name,y,height)
 local f=frame(gui,name,UDim2.new(0.5,0,y, y==1 and -12 or 12),UDim2.new(0.94,0,0,height),C.cream)
 f.AnchorPoint=Vector2.new(0.5,y)
 rounded(f,14,3)
 local constraint=Instance.new('UISizeConstraint')
 constraint.MaxSize=Vector2.new(960,height)
 constraint.Parent=f
 return f
end
local header=panel('Header',0,72)
local heading=text(header,'Heading',UDim2.fromOffset(14,7),UDim2.new(1,-135,0,30),'WILLOW TOWN',C.ink,Enum.Font.Cartoon)
heading.TextSize=24
heading.TextXAlignment=Enum.TextXAlignment.Left
local subtitle=text(header,'Subtitle',UDim2.fromOffset(15,39),UDim2.new(1,-135,0,24),'A small town. A big journey.',C.ink)
subtitle.TextSize=12
subtitle.TextXAlignment=Enum.TextXAlignment.Left
local back=button(header,'TownButton',UDim2.new(1,-112,0,16),UDim2.fromOffset(98,40),'TOWN',C.coral)
back.Visible=false
local badge=text(header,'Belt',UDim2.new(1,-115,0,15),UDim2.fromOffset(105,44),'WHITE BELT\nSTARTER TOWN',C.ink,Enum.Font.GothamBold)
badge.TextSize=11
local position=text(gui,'Position',UDim2.new(0.5,0,0,92),UDim2.new(0.78,0,0,45),'STANDING',C.ink,Enum.Font.Cartoon)
position.AnchorPoint=Vector2.new(0.5,0)
position.BackgroundTransparency=0
position.BackgroundColor3=C.gold
position.TextSize=21
position.Visible=false
rounded(position,12,2)
local town=panel('TownGuide',1,196)
local quest=text(town,'Quest',UDim2.fromOffset(14,8),UDim2.new(1,-28,0,25),'CHAPTER 1 / YOUR FIRST OPEN MAT',C.ink,Enum.Font.GothamBold)
quest.TextSize=13
quest.TextXAlignment=Enum.TextXAlignment.Left
local townMessage=text(town,'TownMessage',UDim2.fromOffset(14,36),UDim2.new(1,-28,0,43),'Visit the academy to meet Mateo. Explore home, the local venue, and the bus stop along the way.',C.ink)
townMessage.TextSize=13
local train=button(town,'Train',UDim2.new(0,14,0,85),UDim2.new(0.25,-17,0,36),'TRAIN  [T]',C.teal)
local skillsButton=button(town,'Skills',UDim2.new(0.25,4,0,85),UDim2.new(0.25,-8,0,36),'SKILLS  [K / R1]',C.gold)
local notebookButton=button(town,'Notebook',UDim2.new(0.5,4,0,85),UDim2.new(0.25,-8,0,36),'NOTEBOOK  [N / Y]',C.gold)
local manualButton=button(town,'Manual',UDim2.new(0.75,4,0,85),UDim2.new(0.25,-18,0,36),'MANUAL  [M / R2]',C.teal)
train.TextSize,skillsButton.TextSize,notebookButton.TextSize,manualButton.TextSize=11,11,11,11
local practiceButton=button(town,'Practice',UDim2.new(0,14,0,126),UDim2.new(1,-28,0,34),'GO TO CLASS  [P / L1]',C.teal)
practiceButton.TextSize=11
text(town,'WalkHint',UDim2.new(0,8,1,-20),UDim2.new(1,-16,0,16),'WASD / LEFT STICK: walk    E / X: interact',C.ink).TextSize=10

local function centered(name,width,height)
 local f=frame(gui,name,UDim2.fromScale(0.5,0.5),UDim2.new(0.94,0,0,height),C.cream)
 f.AnchorPoint=Vector2.new(0.5,0.5)
 rounded(f,14,3)
 local constraint=Instance.new('UISizeConstraint')
 constraint.MaxSize=Vector2.new(width,height)
 constraint.Parent=f
 f.Visible=false
 return f
end
local create=centered('CreateFighter',820,330)
local createTitle=text(create,'Title',UDim2.fromOffset(14,10),UDim2.new(1,-28,0,32),'CREATE YOUR FIGHTER',C.ink,Enum.Font.Cartoon)
createTitle.TextSize=26
local createPrompt=text(create,'Prompt',UDim2.fromOffset(14,44),UDim2.new(1,-28,0,20),'',C.ink)
createPrompt.TextSize=13
local createButton=button(create,'Confirm',UDim2.new(0.5,-150,1,-52),UDim2.fromOffset(300,40),'',C.teal)
local createBack=button(create,'Back',UDim2.new(0,14,1,-52),UDim2.fromOffset(110,40),'BACK  [B]',C.coral)
local createError=text(create,'CreateStatus',UDim2.new(0,12,1,-72),UDim2.new(1,-24,0,18),'',C.ink)
createError.TextSize=12
local function cardGroup(name)
 local g=frame(create,name,UDim2.fromOffset(0,72),UDim2.new(1,0,0,190),C.cream)
 g.BackgroundTransparency=1
 return g
end
local backgroundCards,typeCards=cardGroup('Backgrounds'),cardGroup('Types')
local identity=cardGroup('Identity')
local preview=Instance.new('ViewportFrame')
preview.Name,preview.Position,preview.Size='Preview',UDim2.fromOffset(14,0),UDim2.new(0.35,-14,1,0)
preview.BackgroundColor3=C.blue
preview.Ambient,preview.LightColor=Color3.fromRGB(180,180,180),Color3.new(1,1,1)
preview.Parent=identity
rounded(preview,9,2)
local previewCamera=Instance.new('Camera')
previewCamera.FieldOfView=38
previewCamera.Parent,preview.CurrentCamera=preview,previewCamera
local function framePreview()
 local aspect=preview.AbsoluteSize.X/math.max(1,preview.AbsoluteSize.Y)
 local target=Vector3.new(0,2.3,0)
 previewCamera.CFrame=CFrame.lookAt(target+Vector3.new(3,0.15,-9)*math.max(1,0.6/math.max(aspect,0.1)),target)
end
preview:GetPropertyChangedSignal('AbsoluteSize'):Connect(framePreview)
framePreview()
local previewWorld=Instance.new('WorldModel')
previewWorld.Parent=preview
local random=Random.new()
local look=Appearance.Random()
local previewFighter=World.Fighter(previewWorld,'PreviewFighter',C.teal,look)
local nameBox=Instance.new('TextBox')
nameBox.Name,nameBox.Position,nameBox.Size='FighterName',UDim2.new(0.35,8,0,0),UDim2.new(0.65,-22,0,29)
nameBox.BackgroundColor3,nameBox.TextColor3=Color3.new(1,1,1),C.ink
nameBox.Font,nameBox.TextSize=Enum.Font.GothamBold,14
nameBox.PlaceholderText,nameBox.ClearTextOnFocus='Fighter name',false
nameBox.Text=Appearance.Names[random:NextInteger(1,#Appearance.Names)]
nameBox.Parent=identity
rounded(nameBox,9,2)
local choices,identityControls={},{{object=nameBox,activate=function() nameBox:CaptureFocus() end}}
local identityFocus=1
local function refreshLook()
 for i,field in ipairs(Appearance.Fields) do choices[i].Text=field.label .. ': ' .. field.options[look[field.key]][1] end
 World.StyleFighter(previewFighter,look)
 World.PosePreview(previewFighter)
end
local function addIdentityControl(object,activate)
 table.insert(identityControls,{object=object,activate=activate})
 object.Activated:Connect(activate)
end
for i,field in ipairs(Appearance.Fields) do
 local choice=button(identity,field.key,UDim2.new(0.35,8,0,33+(i-1)*24),UDim2.new(0.65,-22,0,21),'',C.gold)
 choice.TextSize=12
 choices[i]=choice
 addIdentityControl(choice,function()
  look[field.key]=look[field.key]%#field.options+1
  refreshLook()
 end)
end
local dice={}
for i,label in ipairs({'Name','Look','All'}) do
 local roll=button(identity,'Random' .. label,UDim2.new(0.35+(i-1)*0.65/3,8-(i-1)*4,0,155),UDim2.new(0.65/3,-14,0,35),'Roll ' .. label,C.teal)
 roll.TextSize=11
 dice[i]=roll
end
refreshLook()
local cardStrokes,typeStrokes={},{}
local function bonusText(background)
 local names={}
 for id in pairs(background.bonus) do table.insert(names,Combat.Actions[id] and Combat.Actions[id].label or (id=='backtake' and 'Back takes' or id)) end
 table.sort(names)
 if background.restBonus then table.insert(names,'Faster recovery') end
 if background.skillPoints then table.insert(names,'+' .. background.skillPoints .. ' skill point') end
 return 'STRONG AT: ' .. table.concat(names,', ')
end
local createStep=1
local typeChoice=1
local function highlight(list,choice)
 for i,st in ipairs(list) do st.Color=i==choice and C.coral or C.ink; st.Thickness=i==choice and 4 or 2 end
end
local function refreshCreate()
 backgroundCards.Visible,typeCards.Visible,identity.Visible,createBack.Visible=createStep==1,createStep==2,createStep==3,createStep>1
 createBack.Size=UDim2.new(0.25,-14,0,40)
 if createStep==1 then
  createButton.Position,createButton.Size=UDim2.new(0.15,0,1,-52),UDim2.new(0.7,0,0,40)
 else
  createButton.Position,createButton.Size=UDim2.new(0.25,8,1,-52),UDim2.new(0.75,-22,0,40)
 end
 if createStep==1 then
  createPrompt.Text='STEP 1 OF 3: Where does your journey start?'
  createButton.Text='NEXT: CHOOSE YOUR TYPE  [A / ENTER]'
 elseif createStep==2 then
  createPrompt.Text='STEP 2 OF 3: What is your game?'
  createButton.Text='NEXT: NAME AND APPEARANCE  [A / ENTER]'
 else
  createPrompt.Text=Combat.Backgrounds[createChoice].label .. ' / ' .. Combat.Types[typeChoice].label .. '    |    STEP 3 OF 3'
  createButton.Text='CREATE FIGHTER  [ENTER]'
 end
end
local function pickBackground(index)
 createChoice=(index-1)%#Combat.Backgrounds+1
 highlight(cardStrokes,createChoice)
 refreshCreate()
end
local function pickType(index)
 typeChoice=(index-1)%#Combat.Types+1
 highlight(typeStrokes,typeChoice)
 refreshCreate()
end
local function setCreateStep(step)
 createStep=step
 createError.Text=''
 refreshCreate()
end
local function rollName()
 nameBox.Text=Appearance.Names[random:NextInteger(1,#Appearance.Names)]
end
local function rollLook()
 look=Appearance.Random(random)
 refreshLook()
end
addIdentityControl(dice[1],rollName)
addIdentityControl(dice[2],rollLook)
addIdentityControl(dice[3],function()
 rollName()
 rollLook()
 pickBackground(random:NextInteger(1,#Combat.Backgrounds))
 pickType(random:NextInteger(1,#Combat.Types))
end)
for i,background in ipairs(Combat.Backgrounds) do
 local card=button(backgroundCards,background.id,UDim2.new((i-1)/3,i==1 and 14 or 6,0,0),UDim2.new(1/3,i==2 and -12 or -20,0,190),'',i==1 and C.gold or (i==2 and Color3.fromRGB(181,219,206) or Color3.fromRGB(255,214,186)))
 local a=background.attributes
 local name=text(card,'Name',UDim2.fromOffset(8,8),UDim2.new(1,-16,0,26),i .. '. ' .. string.upper(background.label),C.ink,Enum.Font.Cartoon)
 name.TextSize=19
 text(card,'Blurb',UDim2.fromOffset(8,38),UDim2.new(1,-16,0,58),background.blurb,C.ink).TextSize=12
 local stat=text(card,'Attributes',UDim2.fromOffset(8,98),UDim2.new(1,-16,0,20),string.format('STR %d  AGI %d  END %d  TEC %d',a.Strength,a.Agility,a.Endurance,a.Technique),C.ink,Enum.Font.GothamBold)
 stat.TextSize=12
 text(card,'Bonus',UDim2.fromOffset(8,122),UDim2.new(1,-16,0,60),bonusText(background),C.ink).TextSize=11
 table.insert(cardStrokes,card:FindFirstChildOfClass('UIStroke'))
 card.Activated:Connect(function() pickBackground(i) end)
end
for i,fighterType in ipairs(Combat.Types) do
 local card=button(typeCards,fighterType.id,UDim2.new((i-1)/2,i==1 and 14 or 6,0,0),UDim2.new(1/2,-20,0,190),'',i==1 and Color3.fromRGB(181,219,206) or C.gold)
 local name=text(card,'Name',UDim2.fromOffset(8,8),UDim2.new(1,-16,0,26),i .. '. ' .. string.upper(fighterType.label),C.ink,Enum.Font.Cartoon)
 name.TextSize=19
 text(card,'Blurb',UDim2.fromOffset(8,40),UDim2.new(1,-16,0,44),fighterType.blurb,C.ink).TextSize=12
 local strong=text(card,'Strong',UDim2.fromOffset(8,92),UDim2.new(1,-16,0,44),'STRONG ON ' .. string.upper(fighterType.side) .. ': ' .. fighterType.strong,C.ink,Enum.Font.GothamBold)
 strong.TextSize=11
 text(card,'Weak',UDim2.fromOffset(8,140),UDim2.new(1,-16,0,40),'WEAK: ' .. fighterType.weak,C.ink).TextSize=11
 table.insert(typeStrokes,card:FindFirstChildOfClass('UIStroke'))
 card.Activated:Connect(function() pickType(i) end)
end
pickType(1)
pickBackground(1)
local loading=centered('FighterLoading',450,124)
local loadMessage=text(loading,'Status',UDim2.fromOffset(12,9),UDim2.new(1,-24,0,58),'Loading your fighter...',C.ink)
local retryLoad=button(loading,'Retry',UDim2.new(0.15,0,1,-47),UDim2.new(0.7,0,0,36),'RETRY  [A / ENTER]',C.teal)
retryLoad.Visible=false
loading.Visible=true
town.Visible=false
local saveStatus=text(header,'SaveStatus',UDim2.new(0,15,1,2),UDim2.new(1,-30,0,20),'',C.ink)
saveStatus.BackgroundTransparency=0
saveStatus.BackgroundColor3=C.cream
saveStatus.TextSize=11
saveStatus.Visible=false

local book=centered('NotebookPanel',640,380)
local bookTitle=text(book,'Title',UDim2.fromOffset(14,10),UDim2.new(1,-130,0,30),'TRAINING NOTEBOOK',C.ink,Enum.Font.Cartoon)
bookTitle.TextSize=22
bookTitle.TextXAlignment=Enum.TextXAlignment.Left
local closeBook=button(book,'Close',UDim2.new(1,-104,0,10),UDim2.fromOffset(90,32),'CLOSE',C.coral)
local bookList=Instance.new('ScrollingFrame')
bookList.Name='Entries'
bookList.Position,bookList.Size=UDim2.fromOffset(14,50),UDim2.new(1,-28,1,-64)
bookList.BackgroundTransparency,bookList.BorderSizePixel=1,0
bookList.ScrollBarThickness=6
bookList.AutomaticCanvasSize=Enum.AutomaticSize.Y
bookList.CanvasSize=UDim2.new()
bookList.Parent=book
local listLayout=Instance.new('UIListLayout')
listLayout.Padding=UDim.new(0,6)
listLayout.Parent=bookList
local function drawNotebook()
 for _,child in ipairs(bookList:GetChildren()) do if child:IsA('TextLabel') then child:Destroy() end end
 bookTitle.Text=string.format('TRAINING NOTEBOOK  %d / %d',#notebook,#Combat.Lessons)
 for i,lesson in ipairs(Combat.Lessons) do
  local known=table.find(notebook,lesson.id)~=nil
  local entry=text(bookList,lesson.id,UDim2.new(),UDim2.new(1,-10,0,44),known and (string.upper(lesson.title) .. ': ' .. lesson.text) or '???  Keep training to discover this concept.',C.ink)
  entry.LayoutOrder=i
  entry.TextSize=12
  entry.TextXAlignment=Enum.TextXAlignment.Left
  entry.BackgroundTransparency=0
  entry.BackgroundColor3=known and Color3.fromRGB(255,251,232) or Color3.fromRGB(226,222,204)
  rounded(entry,6)
 end
end
local skillPanel,manualPanel,practicePanel,togglePractice
local function toggleNotebook(show)
 if show==nil then show=not book.Visible end
 book.Visible=show and mode=='Town' and not creating
 if book.Visible and skillPanel then skillPanel.Visible=false end
 if book.Visible and manualPanel then manualPanel.Visible=false end
 if book.Visible and practicePanel then practicePanel.Visible=false end
 if book.Visible then drawNotebook() end
end
notebookButton.Activated:Connect(function() toggleNotebook() end)
closeBook.Activated:Connect(function() toggleNotebook(false) end)

skillPanel=centered('SkillTree',720,410)
local skillTitle=text(skillPanel,'Title',UDim2.fromOffset(14,10),UDim2.new(1,-130,0,30),'SKILL TREE',C.ink,Enum.Font.Cartoon)
skillTitle.TextSize=22
skillTitle.TextXAlignment=Enum.TextXAlignment.Left
local closeSkills=button(skillPanel,'Close',UDim2.new(1,-104,0,10),UDim2.fromOffset(90,32),'CLOSE',C.coral)
local careerStatus=text(skillPanel,'CareerStatus',UDim2.fromOffset(14,43),UDim2.new(1,-28,0,21),'',C.ink,Enum.Font.GothamBold)
careerStatus.TextSize=11
careerStatus.TextXAlignment=Enum.TextXAlignment.Left
local skillNotice=text(skillPanel,'Notice',UDim2.fromOffset(14,64),UDim2.new(1,-28,0,19),'',C.ink)
skillNotice.TextSize=11
skillNotice.TextXAlignment=Enum.TextXAlignment.Left
local skillList=Instance.new('ScrollingFrame')
skillList.Name='Branches'
skillList.Position,skillList.Size=UDim2.fromOffset(14,88),UDim2.new(1,-28,1,-101)
skillList.BackgroundTransparency,skillList.BorderSizePixel=1,0
skillList.ScrollBarThickness=6
skillList.AutomaticCanvasSize=Enum.AutomaticSize.Y
skillList.CanvasSize=UDim2.new()
skillList.Parent=skillPanel
local skillLayout=Instance.new('UIListLayout')
skillLayout.Padding=UDim.new(0,5)
skillLayout.Parent=skillList

manualPanel=centered('AcademyManual',680,370)
local manualTitle=text(manualPanel,'Title',UDim2.fromOffset(14,10),UDim2.new(1,-130,0,30),'ACADEMY MANUAL',C.ink,Enum.Font.Cartoon)
manualTitle.TextSize=22
manualTitle.TextXAlignment=Enum.TextXAlignment.Left
local closeManual=button(manualPanel,'Close',UDim2.new(1,-104,0,10),UDim2.fromOffset(90,32),'CLOSE  [B]',C.coral)
local manualLesson=text(manualPanel,'Lesson',UDim2.fromOffset(14,45),UDim2.new(1,-28,0,28),'LESSON 1 / MAKING AN OPENING',C.ink,Enum.Font.GothamBold)
manualLesson.TextSize=13
local manualScene=text(manualPanel,'Scene',UDim2.fromOffset(14,77),UDim2.new(1,-28,0,73),
 'MATEO IS BALANCED AND WATCHING FOR YOUR SHOT\nWhat could help create an opening before your takedown?',C.ink)
manualScene.BackgroundTransparency=0
manualScene.BackgroundColor3=Color3.fromRGB(205,232,214)
manualScene.TextSize=14
rounded(manualScene,8)
local manualChoices={
 button(manualPanel,'HandFight',UDim2.new(0,14,0,160),UDim2.new(0.5,-19,0,50),'1. HAND FIGHT',C.teal),
 button(manualPanel,'Rush',UDim2.new(0.5,5,0,160),UDim2.new(0.5,-19,0,50),'2. RUSH IN',C.gold),
}
local manualFeedback=text(manualPanel,'Feedback',UDim2.fromOffset(14,220),UDim2.new(1,-28,0,72),'',C.ink)
manualFeedback.TextSize=13
local manualHint=text(manualPanel,'Hint',UDim2.new(0,14,1,-57),UDim2.new(1,-28,0,46),
 'A sprawl can defend a shot; this lesson is about setting one up.\n1–2 / CLICK or D-PAD + A: choose   B: close\nA game idea, not a substitute for coached practice.',C.ink)
manualHint.TextSize=10
local manualSelected=1
local function focusManual(index)
 manualSelected=(index-1)%#manualChoices+1
 for i,b in ipairs(manualChoices) do
  local stroke=b:FindFirstChildOfClass('UIStroke')
  stroke.Color=i==manualSelected and C.coral or C.ink
  stroke.Thickness=i==manualSelected and 4 or 2
 end
end

practicePanel=centered('PracticePanel',680,390)
local practiceTitle=text(practicePanel,'Title',UDim2.fromOffset(14,10),UDim2.new(1,-130,0,30),'GO TO CLASS',C.ink,Enum.Font.Cartoon)
practiceTitle.TextSize=22
practiceTitle.TextXAlignment=Enum.TextXAlignment.Left
local closePractice=button(practicePanel,'Close',UDim2.new(1,-104,0,10),UDim2.fromOffset(90,32),'CLOSE  [B]',C.coral)
local stripeStatus=text(practicePanel,'Stripes',UDim2.fromOffset(14,43),UDim2.new(1,-28,0,22),'',C.ink,Enum.Font.GothamBold)
stripeStatus.TextSize=12
local practiceTabs={
 button(practicePanel,'IntroTab',UDim2.new(0,14,0,70),UDim2.new(1/3,-12,0,38),'CLOSED GUARD',C.gold),
 button(practicePanel,'SweepTab',UDim2.new(1/3,3,0,70),UDim2.new(1/3,-6,0,38),'1ST STRIPE / SWEEP',C.gold),
 button(practicePanel,'PassTab',UDim2.new(2/3,3,0,70),UDim2.new(1/3,-17,0,38),'2ND STRIPE / PASS',C.gold),
}
local practiceScene=text(practicePanel,'Scene',UDim2.fromOffset(14,115),UDim2.new(1,-28,0,64),'',C.ink)
practiceScene.BackgroundTransparency=0
practiceScene.BackgroundColor3=Color3.fromRGB(205,232,214)
practiceScene.TextSize=13
rounded(practiceScene,8)
local startClass=button(practicePanel,'StartClass',UDim2.new(0,14,0,188),UDim2.new(1,-28,0,44),'START CLASS  [A / ENTER]',C.teal)
local practiceFeedback=text(practicePanel,'Feedback',UDim2.fromOffset(14,238),UDim2.new(1,-28,0,67),'',C.ink)
practiceFeedback.TextSize=13
local practiceHint=text(practicePanel,'Hint',UDim2.new(0,14,1,-57),UDim2.new(1,-28,0,46),
 '1–3 / D-PAD / L1–R1: select class   A / ENTER: start   B: close\nA playful game idea, not a substitute for coached practice.',C.ink)
practiceHint.TextSize=10
local practiceDrill='intro'
local practiceDrills={'intro','sweep','pass'}
local function drawPractice()
 local stripes=Progression.Stripes(profile)
 stripeStatus.Text=profile.training.exempt and 'RETURNING FIGHTER / SPARRING AVAILABLE'
  or string.format('BEGINNER CLASS / %d OF 2 STRIPES',stripes)
 practiceTabs[1].Text=profile.training.intro and 'CLOSED / COMPLETE' or 'CLOSED GUARD'
 practiceTabs[2].Text=profile.training.sweep and 'SWEEP / COMPLETE'
  or (not Progression.CanAttendClass(profile,'sweep') and 'SWEEP / LOCKED' or '1ST STRIPE / SWEEP')
 practiceTabs[3].Text=profile.training.pass and 'PASS / COMPLETE'
  or (not profile.training.sweep and not profile.training.exempt and 'PASS / LOCKED' or '2ND STRIPE / PASS')
 for i,drill in ipairs(practiceDrills) do
  practiceTabs[i].BackgroundColor3=practiceDrill==drill and C.teal or C.gold
 end
 practiceScene.Text=practiceDrill=='intro'
  and 'CLOSED-GUARD CLASS: Stand, open the guard, and enter headquarters with your partner.'
  or (practiceDrill=='sweep' and 'SWEEP CLASS: Drill from bottom open guard with a partner. Land two sweeps while Mateo coaches.'
  or 'TOREANDO CLASS: Go around your partner’s open guard. Land two outside passes while Mateo coaches.')
end

local battle=panel('Battle',1,352)
battle.Visible=false
local battleScale=Instance.new('UIScale')
battleScale.Parent=battle
local stats=text(battle,'Stats',UDim2.fromOffset(14,7),UDim2.new(1,-28,0,27),'',C.ink,Enum.Font.GothamBold)
stats.TextSize=14
local energy=text(battle,'Stamina',UDim2.fromOffset(14,36),UDim2.new(1,-28,0,21),'',C.ink)
energy.TextSize=12
local pBack=frame(battle,'YourEnergy',UDim2.new(0,14,0,61),UDim2.new(0.5,-21,0,10),Color3.fromRGB(213,211,189))
local pFill=frame(pBack,'Fill',UDim2.fromScale(0,0),UDim2.fromScale(1,1),C.teal)
local rBack=frame(battle,'RivalEnergy',UDim2.new(0.5,7,0,61),UDim2.new(0.5,-21,0,10),Color3.fromRGB(213,211,189))
local rFill=frame(rBack,'Fill',UDim2.fromScale(0,0),UDim2.fromScale(1,1),C.coral)
local log=text(battle,'ExchangeLog',UDim2.fromOffset(12,79),UDim2.new(1,-24,0,66),'',C.ink)
log.BackgroundTransparency=0
log.BackgroundColor3=Color3.fromRGB(255,251,232)
log.TextSize=13
rounded(log,8)
local coach=text(battle,'Coach',UDim2.fromOffset(12,149),UDim2.new(1,-24,0,34),'',C.ink)
coach.BackgroundTransparency=0
coach.BackgroundColor3=Color3.fromRGB(205,232,214)
coach.TextSize=12
coach.TextXAlignment=Enum.TextXAlignment.Left
rounded(coach,8)
local hint=text(battle,'Hint',UDim2.fromOffset(12,185),UDim2.new(1,-24,0,30),'',C.ink)
hint.TextSize=11
local actionGrid=frame(battle,'Actions',UDim2.fromOffset(12,218),UDim2.new(1,-24,0,108),C.cream)
actionGrid.BackgroundTransparency=1
local footer=text(battle,'Footer',UDim2.new(0,8,1,-23),UDim2.new(1,-16,0,18),'1-6 / CLICK: choose    D-PAD + A: choose    B: town',C.ink)
footer.TextSize=10
local arena=Instance.new('Folder')
arena.Name='LocalTrainingFighters'
arena.Parent=workspace
local rigs={World.Rig(World.Fighter(arena,'You',C.teal),0),World.Rig(World.Fighter(arena,'Mateo',C.coral),1.7)}
local instructor=World.Rig(World.Fighter(arena,'InstructorMateo',C.gold),2.7)
World.SetPose(instructor,'Standing',CFrame.lookAt(World.Arena+Vector3.new(4,0.9,1),World.Arena+Vector3.new(0,0.9,0)),true)
for _,part in ipairs(instructor.parts) do part.LocalTransparencyModifier=1 end
World.ShowPosition(rigs,{position='Standing',top=0},true)

local promotionPanel=centered('PromotionMontage',680,258)
local promotionHeader=text(promotionPanel,'Header',UDim2.fromOffset(18,16),UDim2.new(1,-36,0,30),'TIME ON THE MAT',C.ink,Enum.Font.Cartoon)
promotionHeader.TextSize=25
local promotionStage=text(promotionPanel,'Stage',UDim2.fromOffset(18,55),UDim2.new(1,-36,0,24),'',C.coral,Enum.Font.GothamBold)
promotionStage.TextSize=14
local promotionCaption=text(promotionPanel,'Caption',UDim2.fromOffset(18,86),UDim2.new(1,-36,0,62),'',C.ink)
promotionCaption.TextSize=15
local promotionGoal=text(promotionPanel,'Goal',UDim2.fromOffset(18,156),UDim2.new(1,-36,0,40),'',C.ink,Enum.Font.GothamBold)
promotionGoal.TextSize=13
local skipPromotionButton=button(promotionPanel,'Skip',UDim2.new(1,-154,1,-48),UDim2.fromOffset(136,34),'SKIP  [B / ESC]',C.gold)
skipPromotionButton.TextSize=11
local promotionRestore
local function finishPromotion()
 if not promotionActive then return end
 promotionActive=false
 promotionGeneration+=1
 promotionPanel.Visible=false
 if promotionRestore then
  Lighting.ClockTime=promotionRestore.clockTime
  battle.Visible=promotionRestore.battleVisible
  position.Visible=promotionRestore.positionVisible
  back.Visible=promotionRestore.backVisible
  promotionRestore=nil
 end
end
local function playPromotion()
 local promotion=promotionPending
 if not promotion or promotionActive then return end
 promotionPending=nil
 promotionActive=true
 promotionGeneration+=1
 local ticket=promotionGeneration
 promotionRestore={clockTime=Lighting.ClockTime,battleVisible=battle.Visible,
  positionVisible=position.Visible,backVisible=back.Visible}
 battle.Visible,position.Visible,back.Visible=false,false,false
 promotionPanel.Visible=true
 for i,moment in ipairs(promotion.moments) do
  if not promotionActive or ticket~=promotionGeneration then return end
  Lighting.ClockTime=moment.clock
  promotionStage.Text=string.format('%s  /  MONTH %d',moment.title,i*3)
  promotionCaption.Text=moment.text
  promotionGoal.Text=i==#promotion.moments and ('NEXT GOAL  /  ' .. promotion.goal) or 'TRAIN  /  RESET  /  RETURN'
  promotionPanel.BackgroundColor3=i==1 and Color3.fromRGB(255,244,218)
   or (i==2 and Color3.fromRGB(224,235,227) or Color3.fromRGB(223,235,245))
  World.PlayBeat(rigs[1],moment.action,1.3,os.clock())
  World.PlayBeat(rigs[2],i==2 and 'control' or 'rest',1.3,os.clock())
  task.wait(2.5)
 end
 if promotionActive and ticket==promotionGeneration then finishPromotion() end
end
skipPromotionButton.Activated:Connect(finishPromotion)
local function maybePlayPromotion()
 if promotionPending and state and state.phase=='Finished' then task.spawn(playPromotion) end
end

local function popup(rig,value,color)
 local torso=rig.model:FindFirstChild('Torso')
 if not torso then return end
 local board=Instance.new('BillboardGui')
 board.Size,board.StudsOffset,board.AlwaysOnTop=UDim2.fromOffset(160,60),Vector3.new(0,3,0),true
 board.Adornee,board.Parent=torso,gui.Parent
 local label=text(board,'Popup',UDim2.fromScale(0,0),UDim2.fromScale(1,1),value,color,Enum.Font.Cartoon)
 label.TextScaled,label.TextStrokeTransparency,label.TextStrokeColor3=true,0,C.ink
 local info=TweenInfo.new(1.3,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
 TweenService:Create(board,info,{StudsOffset=Vector3.new(0,6,0)}):Play()
 TweenService:Create(label,info,{TextTransparency=1,TextStrokeTransparency=1}):Play()
 task.delay(1.4,function() board:Destroy() end)
end
local function shake(amount,duration)
 shakeAmount,shakeUntil=amount,os.clock()+duration
end

local function request(verb,action,extra)
 if pending then return end
 pending=true
 requestId+=1
 local ticket=requestId
 local payload={verb=verb,action=action,revision=state and state.revision,matchId=matchId}
 for k,v in pairs(extra or {}) do payload[k]=v end
 remote:FireServer(payload)
 task.delay(5,function()
  if pending and requestId==ticket then
   pending=false
   if mode=='Match' then hint.Text='No response yet. Please try your choice again.'
   elseif creating then createError.Text='No response yet. Please try again.'
   elseif manualPanel.Visible then manualFeedback.Text='No response yet. Please try your choice again.'
   elseif practicePanel.Visible then practiceFeedback.Text='No response yet. Please try your choice again.'
   elseif loading.Visible then
    loadMessage.Text='No response yet. Please try again.'
    retryLoad.Visible=true
   else townMessage.Text='No response yet. Please try again.' end
  end
 end)
end
local function drawSkills()
 if not profile then return end
 for _,child in ipairs(skillList:GetChildren()) do if child:IsA('Frame') then child:Destroy() end end
 local belt=Progression.BeltById[profile.belt]
 local cap=Progression.SkillCap(profile.belt)
 if Progression.PromotionReady(profile) then
  careerStatus.Text=string.format('%s  /  L%d  /  %d SKILL PTS',
   string.upper(profile.belt),profile.level,profile.skillPoints)
  skillNotice.Text='Promotion ready: beat Mateo to earn Blue Belt.'
 elseif profile.level>=belt.maxLevel then
  careerStatus.Text=string.format('%s  /  L%d  /  %d SKILL PTS',
   string.upper(profile.belt),profile.level,profile.skillPoints)
  skillNotice.Text='The next belt requires competition progression, coming soon.'
 else
  local needed=Progression.XPToNextLevel(profile.level)-profile.xp
  careerStatus.Text=string.format('%s  /  L%d  /  %d XP NEXT  /  %d SP',
   string.upper(profile.belt),profile.level,needed,profile.skillPoints)
  skillNotice.Text='Complete a match to earn XP. Losses still earn XP.'
 end
 for i,branch in ipairs(Progression.Branches) do
  local rank=profile.ranks[branch.id] or 0
  local row=frame(skillList,branch.id,UDim2.new(),UDim2.new(1,-10,0,49),Color3.fromRGB(255,251,232))
  row.LayoutOrder=i
  rounded(row,7)
  local title=text(row,'BranchTitle',UDim2.fromOffset(8,3),UDim2.new(0.37,-8,0,18),branch.title,C.ink,Enum.Font.GothamBold)
  title.TextSize=12
  local rankLabel=text(row,'Rank',UDim2.new(0.37,0,0,3),UDim2.new(0.18,-4,0,18),'RANK ' .. rank .. ' / ' .. cap,C.ink)
  rankLabel.TextSize=11
  local rankInfo=rank<cap and branch.ranks[rank+1] or nil
  local detail=text(row,'Details',UDim2.fromOffset(8,22),UDim2.new(1,-118,0,23),
   rankInfo and rankInfo.description or 'All ranks available at this belt are trained.',C.ink)
  detail.TextSize=10
  detail.TextXAlignment=Enum.TextXAlignment.Left
  local canTrain=rank<cap and profile.skillPoints>0
  local upgrade=button(row,'Train',UDim2.new(1,-105,0,7),UDim2.fromOffset(96,35),
   rank>=cap and 'BELT CAP' or (canTrain and 'TRAIN +1' or 'NEED POINT'),canTrain and C.teal or Color3.fromRGB(219,216,198))
  upgrade.TextSize=10
  upgrade.Active=canTrain
  upgrade.AutoButtonColor=canTrain
  if canTrain then upgrade.Activated:Connect(function() request('Spend',nil,{branch=branch.id}) end) end
 end
end
local function toggleSkills(show)
 if show==nil then show=not skillPanel.Visible end
 skillPanel.Visible=show and mode=='Town' and not creating and loadState=='Ready' and profile~=nil
 if skillPanel.Visible then
  toggleNotebook(false)
  manualPanel.Visible=false
  practicePanel.Visible=false
  drawSkills()
 end
end
skillsButton.Activated:Connect(function() toggleSkills() end)
closeSkills.Activated:Connect(function() toggleSkills(false) end)
local function toggleManual(show)
 if show==nil then show=not manualPanel.Visible end
 manualPanel.Visible=show and mode=='Town' and not creating and loadState=='Ready' and profile~=nil
 if manualPanel.Visible then
  toggleNotebook(false)
  skillPanel.Visible=false
  practicePanel.Visible=false
  manualFeedback.Text=profile.manual.takedown and 'Lesson complete! You can play again anytime.'
   or 'Mateo: A good move starts with noticing what your partner is doing.'
  focusManual(1)
 end
end
local function chooseManual(index)
 focusManual(index)
 request('Manual',index==1 and 'handfight' or 'rush')
end
manualButton.Activated:Connect(function() toggleManual() end)
closeManual.Activated:Connect(function() toggleManual(false) end)
for i,choice in ipairs(manualChoices) do choice.Activated:Connect(function() chooseManual(i) end) end
togglePractice=function(show)
 if show==nil then show=not practicePanel.Visible end
 practicePanel.Visible=show and mode=='Town' and not creating and loadState=='Ready' and profile~=nil
 if practicePanel.Visible then
  toggleNotebook(false)
  skillPanel.Visible=false
  manualPanel.Visible=false
  practiceDrill=not Progression.CanAttendClass(profile,'sweep') and 'intro'
   or (profile.training.sweep and 'pass' or 'sweep')
  practiceFeedback.Text='Mateo: Pick a class and join your partner on the mat.'
  drawPractice()
 end
end
local function selectDrill(drill)
 local allowed,message=Progression.CanAttendClass(profile,drill)
 if not allowed then
  practiceFeedback.Text='Mateo: ' .. message
  return
 end
 practiceDrill=drill
 practiceFeedback.Text='Mateo: Take your time and look for opportunities with your partner.'
 drawPractice()
end
local function choosePractice()
 request('Class',nil,{drill=practiceDrill})
end
practiceButton.Activated:Connect(function() togglePractice() end)
closePractice.Activated:Connect(function() togglePractice(false) end)
for i,tab in ipairs(practiceTabs) do
 tab.Activated:Connect(function() selectDrill(practiceDrills[i]) end)
end
startClass.Activated:Connect(choosePractice)
local function startTraining()
 toggleNotebook(false)
 toggleManual(false)
 if profile and Progression.Stripes(profile)<2 then togglePractice(true)
 else togglePractice(false); request('Start') end
end
local function focus(index)
 if #options==0 then return end
 selected=(index-1)%#options+1
 for i,s in ipairs(strokes) do s.Color=i==selected and C.coral or C.ink; s.Thickness=i==selected and 4 or 1.5 end
 local o=options[selected]
 hint.Text=(o.opening and 'OPENING! This move gets a bonus right now. ' or '') .. o.detail .. (o.enabled and '' or ' Needs more stamina or control.')
end
local function choose(index)
 local option=options[index]
 if not option or busy then return end
 focus(index)
 if not option.enabled then return end
 request('Choose',option.id)
end
local function drawActions(packet)
 for _, b in ipairs(buttons) do b:Destroy() end
 table.clear(buttons); table.clear(strokes)
 if state.class and state.class.awaitingReset then
  options={}
  local nextRep=button(actionGrid,'NextRep',UDim2.fromScale(0.1,0.12),UDim2.fromScale(0.8,0.76),'RESET WITH PARTNER  [A / ENTER]',C.gold)
  nextRep.Activated:Connect(function() if not busy then request('NextClassRep') end end)
  table.insert(buttons,nextRep)
  hint.Text='Reset for the next repetition. You can try as many times as needed.'
  return
 end
 if state.phase=='Finished' then
  options={}
  local again=button(actionGrid,'Rematch',UDim2.fromScale(0.1,0.12),UDim2.fromScale(0.8,0.76),
   state.class and 'RETURN TO TOWN  [A / ENTER]' or 'ANOTHER ROUND  [A / ENTER]',C.gold)
  again.Activated:Connect(function() if not busy then request(state.class and 'Town' or 'Start') end end)
  table.insert(buttons,again)
  hint.Text=state.result .. ' ' .. (packet.careerNotice or (state.class and '' or 'Open the skill tree to review your career progress.'))
  return
 end
 options=Combat.Options(state,1)
 local columns=2
 local rows=math.ceil(#options/columns)
 for i,option in ipairs(options) do
  local col=(i-1)%columns
  local row=math.floor((i-1)/columns)
  local color=option.enabled and (option.opening and OPENING_COLOR or (i%2==1 and C.gold or Color3.fromRGB(181,219,206))) or Color3.fromRGB(219,216,198)
  local b=button(actionGrid,option.id,UDim2.new(col/columns,col*4,row/rows,row*3),UDim2.new(1/columns,-4,1/rows,-3),(option.opening and '★ ' or '') .. i .. '. ' .. option.label .. '  / ' .. option.cost .. ' STA',color)
  b.TextSize=12
  local s=b:FindFirstChildOfClass('UIStroke')
  table.insert(strokes,s)
  table.insert(buttons,b)
  b.Activated:Connect(function() choose(i) end)
  b.MouseEnter:Connect(function() focus(i) end)
 end
 focus(1)
end
back.Activated:Connect(function() request('Town') end)
train.Activated:Connect(startTraining)
local function confirmCreate()
 if createStep<3 then setCreateStep(createStep+1); return end
 if pending then return end
 local name=Appearance.Name(nameBox.Text)
 if not name then createError.Text='Enter a name of 2 to 24 characters.'; return end
 createError.Text='Creating fighter...'
 request('Create',Combat.Backgrounds[createChoice].id,{fighterType=Combat.Types[typeChoice].id,name=name,look=look})
end
createButton.Activated:Connect(confirmCreate)
table.insert(identityControls,{object=createButton,activate=confirmCreate})
local function focusIdentity(delta)
 identityFocus=(identityFocus-1+delta)%#identityControls+1
 for i,entry in ipairs(identityControls) do
  entry.object:FindFirstChildOfClass('UIStroke').Color=i==identityFocus and C.coral or C.ink
 end
end
createBack.Activated:Connect(function() setCreateStep(math.max(1,createStep-1)) end)
retryLoad.Activated:Connect(function() request('RetryLoad') end)
Prompts.PromptTriggered:Connect(function(prompt,who)
 if who and who~=player then return end
 if mode~='Town' or loadState~='Ready' then return end
 if creating then return end
 if prompt.Parent and prompt.Parent.Parent and prompt.Parent.Parent.Name=='Academy' then startTraining()
 else townMessage.Text=prompt.ObjectText end
end)
local function renderMatch(packet)
 local role=state.position=='Standing' and 'FACE TO FACE' or (state.top==1 and 'YOU: TOP' or 'YOU: BOTTOM')
 local typeRole=Combat.TypeRole(state,1)
 if typeRole==1 then role ..='  ▲ YOUR GAME' elseif typeRole==-1 then role ..='  ▼ OUT OF YOUR GAME' end
 position.Text=string.upper(state.position) .. ' / ' .. role
 stats.Text=state.class and string.format('%s CLASS  /  SUCCESSFUL REPS: %d / 2',
  state.class.drill=='intro' and 'CLOSED GUARD' or string.upper(state.class.drill),state.class.successes)
  or string.format('YOU  %d  :  %d  MATEO     |     EXCHANGE %d / %d',state.score[1],state.score[2],math.min(state.turn,state.maxTurns),state.maxTurns)
 local hook=state.underhook==1 and 'YOU' or (state.underhook==2 and (state.class and 'PARTNER' or 'MATEO') or 'NONE')
 energy.Text=string.format('STAMINA  %d / %d     |     CONTROL  %d / %d     |     UNDERHOOK: %s',state.stamina[1],state.stamina[2],state.control[1],state.control[2],hook)
 local info=TweenInfo.new(0.35,Enum.EasingStyle.Quad)
 TweenService:Create(pFill,info,{Size=UDim2.fromScale(state.stamina[1]/100,1)}):Play()
 TweenService:Create(rFill,info,{Size=UDim2.fromScale(state.stamina[2]/100,1)}):Play()
 log.Text=packet.message or state.last
 if state.threatOwner~=0 then log.Text ..='  SUBMISSION THREAT: ' .. (state.threatOwner==1 and 'YOU' or (state.class and 'PARTNER' or 'MATEO')) end
 local lesson=state.lessons and state.lessons[1] and Combat.LessonById[state.lessons[1]]
 coach.Text=state.class and ('MATEO: ' .. state.class.coaching)
  or (lesson and ('COACH / ' .. string.upper(lesson.title) .. ': ' .. lesson.text) or 'COACH: Watch what Mateo does. Every move has a counter, and mistakes create openings.')
 drawActions(packet)
 maybePlayPromotion()
end
-- Plays both chosen moves, then settles into the new position before revealing the next choices.
local function playExchange(previous,packet)
 sequence+=1
 local ticket=sequence
 busy=true
 local now=os.clock()
 local actions=state.lastActions
 World.PlayExchange(rigs,previous,state,0.7,now)
 log.Text=string.format('YOU: %s   vs   %s: %s',string.upper(Combat.Label(previous,actions[1])),state.class and 'PARTNER' or 'MATEO',string.upper(Combat.Label(previous,actions[2])))
 for _,b in ipairs(buttons) do b:Destroy() end
 table.clear(buttons); table.clear(strokes); options={}
 hint.Text='...'
 if actions[1]=='takedown' or actions[2]=='takedown' then task.delay(0.35,function() shake(0.35,0.3) end) end
 task.delay(0.6,function()
  if ticket~=sequence then return end
  World.ShowPosition(rigs,state)
  if state.position~=previous.position or state.top~=previous.top then shake(0.2,0.25) end
  for actor=1,2 do
   local gained=state.score[actor]-previous.score[actor]
   if gained>0 then popup(rigs[actor],'+' .. gained,C.gold) end
  end
  if state.threatOwner~=0 and previous.threatOwner==0 then popup(rigs[state.threatOwner],'THREAT!',C.coral) end
  if state.underhook~=0 and state.underhook~=previous.underhook then popup(rigs[state.underhook],'UNDERHOOK',C.teal) end
  if state.position=='Back Control' and previous.position~='Back Control' then popup(rigs[state.top],'BACK TAKE!',C.coral) end
  if state.opening then task.delay(0.25,function() popup(rigs[state.opening.actor],'OPENING!',OPENING_COLOR) end) end
  if state.phase=='Finished' then
   local winner=state.result:find('You') and 1 or (state.result:find('Mateo') and 2)
   if state.result:find('submission') and winner then
    World.PlayBeat(rigs[3-winner],'tap',1.4,os.clock())
    popup(rigs[3-winner],'TAP!',C.cream)
   end
   if winner then task.delay(0.5,function() World.PlayBeat(rigs[winner],'cheer',1.2,os.clock()) end) end
  end
 end)
 task.delay(1.15,function()
  if ticket~=sequence then return end
  busy=false
  renderMatch(packet)
 end)
end
remote.OnClientEvent:Connect(function(packet)
 if packet.saveUpdate then
  saveStatus.Text=packet.saveIssue or (packet.studio and 'STUDIO: progress resets when the test ends.' or '')
  saveStatus.Visible=saveStatus.Text~=''
  return
 end
 pending=false
 requestId+=1
 local previous,previousMatch=state,matchId
 local previousProfile=profile
 mode,state,matchId=packet.mode,packet.state,packet.matchId
 profile,notebook=packet.profile,packet.notebook or {}
 if previousProfile and profile and previousProfile.belt~=profile.belt then
  local promotion=Promotions[profile.belt]
  if promotion and promotion.from==previousProfile.belt then promotionPending=promotion end
 end
 loadState=packet.loadState
 local fighting=mode=='Match'
 for _,part in ipairs(instructor.parts) do part.LocalTransparencyModifier=fighting and state.class and 0 or 1 end
 creating=loadState=='Ready' and not fighting and profile==nil
 loading.Visible=loadState~='Ready'
 retryLoad.Visible=loadState=='Failed'
 if loading.Visible then loadMessage.Text=packet.message or 'Loading your fighter...' end
 town.Visible,battle.Visible,position.Visible=not fighting and not creating and not loading.Visible,fighting,fighting
 create.Visible=creating
 if creating and packet.message then createError.Text=packet.message end
 saveStatus.Text=packet.saveIssue or (packet.studio and 'STUDIO: progress resets when the test ends.' or '')
 saveStatus.Visible=saveStatus.Text~=''
 if fighting or creating or loading.Visible then book.Visible=false; skillPanel.Visible=false; manualPanel.Visible=false; practicePanel.Visible=false
 elseif book.Visible then drawNotebook()
 elseif skillPanel.Visible then drawSkills()
 elseif practicePanel.Visible then drawPractice() end
 if profile then
  local background=Combat.BackgroundById[profile.background]
  local fighterType=Combat.TypeById[profile.type or '']
  badge.Text=string.upper(profile.belt) .. ' BELT\n' .. string.upper(background and background.label or '')
   .. '\n' .. string.upper(fighterType and fighterType.label or '')
 end
 back.Visible,badge.Visible=fighting,not fighting
 if fighting then
  heading.Text=state.class and 'GROUNDWORK / CLASS' or 'GROUNDWORK ACADEMY'
  local mine,rival=Combat.TypeById[state.types and state.types[1] or ''],Combat.TypeById[state.types and state.types[2] or '']
  subtitle.Text=state.class and (profile.name .. ' & PARTNER  /  COACH MATEO')
   or ((packet.promotionTrial and 'PROMOTION TEST / ' or '')
   .. string.format('%s (%s) vs Mateo (%s)',profile.name,mine and mine.label or '?',rival and rival.label or '?'))
  local fresh=previousMatch~=matchId or not previous
  if fresh then
   World.StyleFighter(rigs[1].model,profile.look)
   sequence+=1
   busy=false
   for actor,entry in ipairs(World.Layout(state)) do
    local side=actor==1 and -1 or 1
    World.SetPose(rigs[actor],entry[1],entry[2]*CFrame.new(0,0,5+side*0.5),true)
    World.SetPose(rigs[actor],entry[1],entry[2])
   end
   renderMatch(packet)
  elseif state.revision~=previous.revision and state.lastActions then
   playExchange(previous,packet)
  elseif not busy then
   if state.class and state.revision~=previous.revision then World.ShowPosition(rigs,state) end
   renderMatch(packet)
  end
 else
  sequence+=1
  busy=false
  heading.Text='WILLOW TOWN'
  subtitle.Text=profile and (profile.name .. ' / ' .. Appearance.Fields[1].options[profile.look.presentation][1]) or 'A small town. A big journey.'
  if packet.message then
   townMessage.Text=packet.message
   if skillPanel.Visible then skillNotice.Text=packet.message end
   if manualPanel.Visible then manualFeedback.Text=packet.message end
   if practicePanel.Visible then practiceFeedback.Text=packet.message end
  end
 end
 gui:SetAttribute('Mode',mode)
 gui:SetAttribute('Position',state and state.position or 'Town')
end)
local function battleInput(_,inputState,input)
 if Input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
 if promotionActive then
  if inputState==Enum.UserInputState.Begin and
   (input.KeyCode==Enum.KeyCode.ButtonB or input.KeyCode==Enum.KeyCode.Escape
    or input.KeyCode==Enum.KeyCode.ButtonA or input.KeyCode==Enum.KeyCode.Return) then
   finishPromotion()
  end
  return Enum.ContextActionResult.Sink
 end
 if practicePanel.Visible then
  if inputState==Enum.UserInputState.Begin then
   local key=input.KeyCode
   if key==Enum.KeyCode.ButtonB or key==Enum.KeyCode.Escape or key==Enum.KeyCode.Backspace then togglePractice(false)
   elseif key==Enum.KeyCode.DPadRight or key==Enum.KeyCode.DPadDown or key==Enum.KeyCode.ButtonR1 then
    selectDrill(practiceDrills[math.min(#practiceDrills,(table.find(practiceDrills,practiceDrill) or 1)+1)])
   elseif key==Enum.KeyCode.DPadLeft or key==Enum.KeyCode.DPadUp or key==Enum.KeyCode.ButtonL1 then
    selectDrill(practiceDrills[math.max(1,(table.find(practiceDrills,practiceDrill) or 1)-1)])
   elseif key==Enum.KeyCode.One then selectDrill('intro')
   elseif key==Enum.KeyCode.Two then selectDrill('sweep')
   elseif key==Enum.KeyCode.Three then selectDrill('pass')
   elseif key==Enum.KeyCode.ButtonA or key==Enum.KeyCode.Return then choosePractice() end
  end
  return Enum.ContextActionResult.Sink
 end
 if manualPanel.Visible then
  if inputState==Enum.UserInputState.Begin then
   local key=input.KeyCode
   if key==Enum.KeyCode.ButtonB or key==Enum.KeyCode.Escape or key==Enum.KeyCode.Backspace then toggleManual(false)
   elseif key==Enum.KeyCode.DPadRight or key==Enum.KeyCode.DPadDown then focusManual(manualSelected+1)
   elseif key==Enum.KeyCode.DPadLeft or key==Enum.KeyCode.DPadUp then focusManual(manualSelected-1)
   elseif key==Enum.KeyCode.ButtonA or key==Enum.KeyCode.Return then chooseManual(manualSelected)
   elseif key==Enum.KeyCode.One then chooseManual(1)
   elseif key==Enum.KeyCode.Two then chooseManual(2) end
  end
  return Enum.ContextActionResult.Sink
 end
 if inputState==Enum.UserInputState.Begin and input.KeyCode==Enum.KeyCode.Escape then
  return Enum.ContextActionResult.Pass
 end
 if loadState~='Ready' then
  if retryLoad.Visible and inputState==Enum.UserInputState.Begin and (input.KeyCode==Enum.KeyCode.ButtonA or input.KeyCode==Enum.KeyCode.Return) then request('RetryLoad') end
  return Enum.ContextActionResult.Sink
 end
 if creating and mode=='Town' then
  if inputState==Enum.UserInputState.Begin then
   local key=input.KeyCode
   if createStep==3 then
    if key==Enum.KeyCode.DPadRight or key==Enum.KeyCode.DPadDown then focusIdentity(1)
    elseif key==Enum.KeyCode.DPadLeft or key==Enum.KeyCode.DPadUp then focusIdentity(-1)
    elseif key==Enum.KeyCode.ButtonA then focusIdentity(0); identityControls[identityFocus].activate()
    elseif key==Enum.KeyCode.Return then confirmCreate()
    elseif key==Enum.KeyCode.ButtonB or key==Enum.KeyCode.Backspace then setCreateStep(2) end
    return Enum.ContextActionResult.Sink
   end
   local pick=createStep==1 and pickBackground or pickType
   local current=createStep==1 and createChoice or typeChoice
   if key==Enum.KeyCode.DPadRight or key==Enum.KeyCode.DPadDown then pick(current+1)
   elseif key==Enum.KeyCode.DPadLeft or key==Enum.KeyCode.DPadUp then pick(current-1)
   elseif key==Enum.KeyCode.ButtonA or key==Enum.KeyCode.Return then confirmCreate()
   elseif key==Enum.KeyCode.ButtonB or key==Enum.KeyCode.Backspace then setCreateStep(1)
   else
    local keys={Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three}
    for i,k in ipairs(keys) do if key==k and (createStep==1 or i<=#Combat.Types) then pick(i); break end end
   end
  end
  return Enum.ContextActionResult.Sink
 end
 if mode~='Match' then return Enum.ContextActionResult.Pass end
 if inputState==Enum.UserInputState.Begin then
  local key=input.KeyCode
  if key==Enum.KeyCode.ButtonB then request('Town')
  elseif key==Enum.KeyCode.DPadRight or key==Enum.KeyCode.DPadDown then focus(selected+1)
  elseif key==Enum.KeyCode.DPadLeft or key==Enum.KeyCode.DPadUp then focus(selected-1)
  elseif state and state.class and state.class.awaitingReset then
   if key==Enum.KeyCode.ButtonA or key==Enum.KeyCode.Return then request('NextClassRep') end
  elseif state and state.phase=='Finished' then
   if key==Enum.KeyCode.ButtonA or key==Enum.KeyCode.Return then request(state.class and 'Town' or 'Start') end
  elseif key==Enum.KeyCode.ButtonA or key==Enum.KeyCode.Return then choose(selected)
  else
   local keys={Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,Enum.KeyCode.Five,Enum.KeyCode.Six}
   for i,k in ipairs(keys) do if key==k then choose(i); break end end
  end
 end
 return Enum.ContextActionResult.Sink
end
ContextActionService:BindActionAtPriority('GroundworkChoices',battleInput,false,3000,Enum.KeyCode.ButtonA,Enum.KeyCode.ButtonB,Enum.KeyCode.ButtonL1,Enum.KeyCode.ButtonR1,Enum.KeyCode.DPadLeft,Enum.KeyCode.DPadRight,Enum.KeyCode.DPadUp,Enum.KeyCode.DPadDown,Enum.KeyCode.Return,Enum.KeyCode.Escape,Enum.KeyCode.Backspace,Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,Enum.KeyCode.Five,Enum.KeyCode.Six)
Input.InputBegan:Connect(function(input,processed)
 if processed or mode~='Town' or creating or loadState~='Ready' then return end
 if practicePanel.Visible then
  if input.KeyCode==Enum.KeyCode.P then togglePractice(false) end
  return
 end
 if manualPanel.Visible then
  if input.KeyCode==Enum.KeyCode.M or input.KeyCode==Enum.KeyCode.ButtonR2 then toggleManual(false) end
  return
 end
 if input.KeyCode==Enum.KeyCode.T then startTraining()
 elseif input.KeyCode==Enum.KeyCode.N or input.KeyCode==Enum.KeyCode.ButtonY then toggleNotebook()
 elseif input.KeyCode==Enum.KeyCode.K or input.KeyCode==Enum.KeyCode.ButtonR1 then toggleSkills()
 elseif input.KeyCode==Enum.KeyCode.M or input.KeyCode==Enum.KeyCode.ButtonR2 then toggleManual()
 elseif input.KeyCode==Enum.KeyCode.P or input.KeyCode==Enum.KeyCode.ButtonL1 then togglePractice() end
end)
local lastMode
RunService:BindToRenderStep('GroundworkCamera',Enum.RenderPriority.Camera.Value+1,function(dt)
 local now=os.clock()
 if mode=='Match' then
  if state and state.class then World.Step({rigs[1],rigs[2],instructor},dt,now)
  else World.Step(rigs,dt,now) end
 end
 local camera=workspace.CurrentCamera
 if not camera then return end
 camera.CameraType=Enum.CameraType.Scriptable
 local viewport=camera.ViewportSize
 local aspect=viewport.X/math.max(1,viewport.Y)
 camera.FieldOfView=45
 local goal
 if mode=='Match' then
  -- Frame the fighters in the gap between the top labels and the battle panel, not the screen center.
  local inset=gui.IgnoreGuiInset and 0 or GuiService:GetGuiInset().Y
  local top=position.AbsolutePosition.Y+position.AbsoluteSize.Y+inset
  battleScale.Scale=math.clamp((viewport.Y-top-220-12)/352,0.7,1)
  local bottom=battle.Visible and battle.AbsolutePosition.Y+inset or viewport.Y
  local band=math.max(bottom-top,80)
  local zoom=math.max(1,1.2/aspect)*math.clamp(viewport.Y*0.45/band,1,2.5)
  local center=(rigs[1].root.Position+rigs[2].root.Position)/2
  local focus=Vector3.new(center.X*0.5+World.Arena.X*0.5,World.Arena.Y+1.6,center.Z*0.5+World.Arena.Z*0.5)
  local paired=rigs[1].pose=='HalfBottom' or rigs[1].pose=='HalfTop' or rigs[1].pose=='OpenBottom' or rigs[1].pose=='OpenTop'
   or rigs[1].pose=='HeadquartersBottom' or rigs[1].pose=='HeadquartersTop'
  local closeUp=paired and math.clamp((band/viewport.Y-0.15)/0.1,0,1) or 0
  local view=Vector3.new(6,11,22):Lerp(Vector3.new(3,12,16),closeUp)
  local drift=Vector3.new(math.sin(now*0.25)*1.5,0,0)
  local half=viewport.Y/2
  local tilt=math.atan(((top+bottom)/2-half)/half*math.tan(math.rad(camera.FieldOfView/2)))
  goal=CFrame.lookAt(focus+view*zoom+drift,focus)*CFrame.Angles(tilt,0,0)
 else
  local root=player.Character and player.Character:FindFirstChild('HumanoidRootPart')
  local target=root and Vector3.new(math.clamp(root.Position.X,-25,25),0,math.clamp(root.Position.Z,-22,24)) or Vector3.new(0,0,5)
  goal=CFrame.lookAt(target+Vector3.new(0,58,50)*math.max(1,0.9/aspect),target)
 end
 if not cameraCF or lastMode~=mode then cameraCF=goal
 else cameraCF=cameraCF:Lerp(goal,1-math.exp(-dt*(mode=='Match' and 4 or 8))) end
 lastMode=mode
 local final=cameraCF
 if now<shakeUntil then
  local a=shakeAmount*(shakeUntil-now)
  final*=CFrame.new(math.noise(now*25,1)*a,math.noise(now*25,2)*a,0)
 end
 camera.CFrame=final
end)
request('Ready')
