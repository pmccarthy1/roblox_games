local Appearance = require(script.Parent:WaitForChild('FighterAppearance'))
local World = {}
local C = {
 grass = Color3.fromRGB(143, 203, 119), darkGrass = Color3.fromRGB(91, 165, 100),
 cream = Color3.fromRGB(255, 242, 206), ink = Color3.fromRGB(53, 65, 89),
 teal = Color3.fromRGB(66, 182, 175), coral = Color3.fromRGB(238, 128, 112),
 gold = Color3.fromRGB(255, 206, 103), blue = Color3.fromRGB(120, 179, 218),
}
World.Colors = C
World.Arena = Vector3.new(0, 0, 180)

local function block(parent, name, size, cf, color, collide)
 local p = Instance.new('Part')
 p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
 p.Anchored, p.CanCollide = true, collide == true
 p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
 p.Material = Enum.Material.SmoothPlastic
 p.Parent = parent
 return p
end

local function sign(parent, text, position, size, color)
 local p = block(parent, 'Sign', size or Vector3.new(13, 2.4, 0.3), CFrame.new(position), color or C.cream, false)
 local gui = Instance.new('SurfaceGui')
 gui.Face, gui.PixelsPerStud = Enum.NormalId.Back, 40
 gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
 gui.Parent = p
 local label = Instance.new('TextLabel')
 label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
 label.Text, label.TextColor3 = text, C.ink
 label.Font, label.TextScaled = Enum.Font.Cartoon, true
 label.Parent = gui
 return p
end

local function prompt(parent, action, object)
 local p = Instance.new('ProximityPrompt')
 p.ActionText, p.ObjectText = action, object
 p.RequiresLineOfSight, p.MaxActivationDistance = false, 13
 p.KeyboardKeyCode, p.GamepadKeyCode = Enum.KeyCode.E, Enum.KeyCode.ButtonX
 p.Parent = parent
 return p
end

local function building(parent, name, x, z, color, roof, caption)
 local m = Instance.new('Model')
 m.Name, m.Parent = name, parent
 block(m, 'Walls', Vector3.new(20, 9, 15), CFrame.new(x, 5, z), color, true)
 block(m, 'Roof', Vector3.new(23, 3, 18), CFrame.new(x, 11, z), roof, true)
 block(m, 'RoofCap', Vector3.new(19, 1, 15), CFrame.new(x, 13, z), roof, true)
 block(m, 'Door', Vector3.new(3.4, 5.2, 0.3), CFrame.new(x, 3.2, z + 7.7), C.teal, false)
 for _, dx in ipairs({-6, 6}) do
  block(m, 'WindowFrame', Vector3.new(4.2, 3.8, 0.4), CFrame.new(x + dx, 5.5, z + 7.7), C.cream, false)
  block(m, 'Window', Vector3.new(3.4, 3, 0.5), CFrame.new(x + dx, 5.5, z + 7.9), C.blue, false)
  block(m, 'WindowCross', Vector3.new(0.2, 3, 0.6), CFrame.new(x + dx, 5.5, z + 8), C.cream, false)
 end
 sign(m, caption, Vector3.new(x, 8.6, z + 8), Vector3.new(17, 2, 0.4))
 return m, m.Door
end

function World.Build()
 local existing = workspace:FindFirstChild('GroundworkWorld')
 if existing then return existing end
 local root = Instance.new('Folder')
 root.Name = 'GroundworkWorld'
 block(root, 'Meadow', Vector3.new(122, 1, 108), CFrame.new(0, 0, 0), C.grass, true)
 block(root, 'MainPath', Vector3.new(16, 0.12, 100), CFrame.new(0, 0.57, 0), C.cream, true)
 block(root, 'CrossPath', Vector3.new(104, 0.12, 12), CFrame.new(0, 0.58, 10), C.cream, true)
 block(root, 'AcademyPath', Vector3.new(88, 0.12, 10), CFrame.new(0, 0.59, -14), C.cream, true)
 local _, academyDoor = building(root, 'Academy', 0, -33, C.cream, C.coral, 'GROUNDWORK ACADEMY')
 prompt(academyDoor, 'Train with Mateo', 'Academy')
 local _, homeDoor = building(root, 'Home', -35, 29, Color3.fromRGB(255, 219, 171), C.teal, 'YOUR HOME')
 prompt(homeDoor, 'Read', 'Home - fighter creation coming later')
 local _, shopDoor = building(root, 'GearShop', 35, 29, Color3.fromRGB(251, 221, 193), C.gold, 'PATCH & THREAD')
 prompt(shopDoor, 'Read', 'Cosmetic gear shop - coming later')
 local _, venueDoor = building(root, 'LocalOpen', -36, -32, Color3.fromRGB(215, 226, 249), Color3.fromRGB(151, 145, 208), 'WILLOW LOCAL OPEN')
 prompt(venueDoor, 'Read', 'Local competition - coming later')
 block(root, 'BusShelter', Vector3.new(15, 1, 8), CFrame.new(37, 7, -28), C.teal, true)
 for _, x in ipairs({31, 43}) do
  block(root, 'BusPost', Vector3.new(0.6, 7, 0.6), CFrame.new(x, 3.7, -28), C.cream, true)
 end
 block(root, 'Bench', Vector3.new(12, 0.7, 2.6), CFrame.new(37, 2, -28), C.coral, true)
 local stop = sign(root, 'NEXT STOP: REGIONALS', Vector3.new(37, 5.5, -23), Vector3.new(17, 2.8, 0.3), C.gold)
 prompt(stop, 'Read', 'Travel - qualify through future competitions')
 sign(root, 'WILLOW TOWN', Vector3.new(-16, 3.5, 4), Vector3.new(13, 3, 0.5), C.gold)
 for i, pos in ipairs({{-53,-43},{-52,-13},{-53,16},{-52,46},{52,-44},{53,-5},{53,16},{53,47},{-19,45},{19,45},{-19,-48},{19,-48}}) do
  local x, z = pos[1], pos[2]
  block(root, 'TreeTrunk' .. i, Vector3.new(1.7, 5, 1.7), CFrame.new(x, 3, z), Color3.fromRGB(151, 109, 77), true)
  local crown = block(root, 'TreeCrown' .. i, Vector3.new(9, 9, 9), CFrame.new(x, 8, z), i % 2 == 0 and C.darkGrass or Color3.fromRGB(116, 187, 116), true)
  crown.Shape = Enum.PartType.Ball
 end
 for i = 1, 24 do
  local x = (i % 2 == 0 and -1 or 1) * (12 + (i * 7) % 33)
  local z = -5 + (i * 13) % 23
  block(root, 'Flower' .. i, Vector3.new(0.7, 0.5, 0.7), CFrame.new(x, 0.9, z), i % 3 == 0 and C.coral or C.gold, false)
 end
 for _, x in ipairs({-60, 60}) do block(root, 'TownEdge', Vector3.new(1, 8, 108), CFrame.new(x, 4, 0), C.darkGrass, true).Transparency = 1 end
 for _, z in ipairs({-53, 53}) do block(root, 'TownEdge', Vector3.new(120, 8, 1), CFrame.new(0, 4, z), C.darkGrass, true).Transparency = 1 end
 local origin = World.Arena
 block(root, 'AcademyFloor', Vector3.new(48, 1, 34), CFrame.new(origin), Color3.fromRGB(248, 216, 166), true)
 for x = -2, 2 do
  for z = -1, 1 do
   block(root, 'MatTile', Vector3.new(5.95, 0.35, 5.95), CFrame.new(origin + Vector3.new(x * 6, 0.7, z * 6)), (x + z) % 2 == 0 and C.teal or Color3.fromRGB(95, 200, 187), true)
  end
 end
 for _, z in ipairs({-9.2, 9.2}) do block(root, 'MatBorder', Vector3.new(30.5, 0.4, 0.55), CFrame.new(origin + Vector3.new(0, 0.72, z)), C.coral, false) end
 for _, x in ipairs({-15.2, 15.2}) do block(root, 'MatBorder', Vector3.new(0.55, 0.4, 19), CFrame.new(origin + Vector3.new(x, 0.72, 0)), C.coral, false) end
 block(root, 'AcademyWall', Vector3.new(48, 13, 1), CFrame.new(origin + Vector3.new(0, 6, -17)), C.cream, true)
 block(root, 'WallStripe', Vector3.new(48, 2, 0.2), CFrame.new(origin + Vector3.new(0, 3, -16.4)), C.coral, false)
 sign(root, 'GROUNDWORK / EVERY CHAMPION STARTS HERE', origin + Vector3.new(0, 9.5, -16.2), Vector3.new(27, 3, 0.3), C.gold)
 for _, x in ipairs({-17, 17}) do
  block(root, 'AcademyWindow', Vector3.new(5, 5, 0.3), CFrame.new(origin + Vector3.new(x, 8, -16.3)), C.blue, false)
 end
 root.Parent = workspace
 local spawn = workspace:FindFirstChildOfClass('SpawnLocation')
 if spawn then
  spawn.CFrame = CFrame.new(0, 1.1, 12)
  spawn.Transparency, spawn.CanCollide = 1, false
  spawn.Neutral = true
 end
 return root
end

function World.Fighter(parent, name, color, look)
 local model = Instance.new('Model')
 model.Name = name
 local skin = Color3.fromRGB(229, 177, 139)
 local shapes = {
  Torso={Vector3.new(1.65, 1.7, 0.85), color},
  Head={Vector3.new(1.6, 1.55, 1.4), skin},
  Hair={Vector3.new(1.65, 0.55, 1.43), Color3.fromRGB(70, 58, 65)},
  Shorts={Vector3.new(1.7, 0.65, 0.95), C.ink},
  LeftEye={Vector3.new(0.15, 0.23, 0.08), C.ink}, RightEye={Vector3.new(0.15, 0.23, 0.08), C.ink},
  Mouth={Vector3.new(0.3, 0.08, 0.08), C.ink}, Patch={Vector3.new(0.55, 0.3, 0.08), C.cream},
 }
 for _, side in ipairs({'Left','Right'}) do
  shapes[side .. 'Arm'] = {Vector3.new(0.5, 0.7, 0.5), color}
  shapes[side .. 'Forearm'] = {Vector3.new(0.47, 0.66, 0.47), skin}
  shapes[side .. 'Hand'] = {Vector3.new(0.52, 0.5, 0.52), skin}
  shapes[side .. 'Leg'] = {Vector3.new(0.65, 0.7, 0.7), skin}
  shapes[side .. 'Shin'] = {Vector3.new(0.56, 0.69, 0.6), skin}
 end
 for key, definition in pairs(shapes) do
  local p = block(model, key, definition[1], CFrame.new(), definition[2], false)
  if key == 'Head' then p.Shape = Enum.PartType.Ball end
 end
 if look then World.StyleFighter(model, look) end
 model.Parent = parent
 return model
end

function World.StyleFighter(model, look)
 local skin, gear = Appearance.Colors(look)
 model.Head.Color, model.Torso.Color = skin, gear
 for _, side in ipairs({'Left','Right'}) do
  model[side .. 'Arm'].Color = gear
  for _, limb in ipairs({'Hand','Forearm','Leg','Shin'}) do model[side .. limb].Color = skin end
 end
 model:SetAttribute('HairOffset', Appearance.Hair(model.Hair, look))
end

function World.StyleTown(character, profile)
 local humanoid = character:FindFirstChildOfClass('Humanoid')
 local head = character:FindFirstChild('Head')
 if not humanoid or not head then return end
 local skin, gear = Appearance.Colors(profile.look)
 for _, item in ipairs(character:GetChildren()) do
  if item:IsA('Accessory') or item:IsA('Clothing') or item:IsA('ShirtGraphic') then item:Destroy() end
 end
 local body = character:FindFirstChildOfClass('BodyColors') or Instance.new('BodyColors')
 body.HeadColor3, body.LeftLegColor3, body.RightLegColor3 = skin, skin, skin
 body.TorsoColor3, body.LeftArmColor3, body.RightArmColor3 = gear, gear, gear
 body.Parent = character
 local hair = character:FindFirstChild('FighterHair') or block(character, 'FighterHair', Vector3.one, head.CFrame, skin, false)
 local offset = Appearance.Hair(hair, profile.look)
 hair.Size *= head.Size.X / 1.6
 if not hair:FindFirstChildOfClass('WeldConstraint') then
  hair.CFrame = head.CFrame * CFrame.new(offset.Position * (head.Size.Y / 1.55))
  hair.Anchored, hair.Massless, hair.CanTouch, hair.CanQuery = false, true, false, false
  local weld = Instance.new('WeldConstraint')
  weld.Part0, weld.Part1, weld.Parent = head, hair, hair
 end
 humanoid.DisplayName = profile.name
end

-- Pose angles are degrees. Pitch: + swings limbs forward / leans torso back. Roll: + splays limbs outward.
local BODY_KEYS = {'tx','ty','tz','tp','tw','tr','hp'}
local SIDES = {
 {'Left', -1, {'alp','alr','elp','elr'}, {'llp','llr','klp','klr'}},
 {'Right', 1, {'arp','arr','erp','err'}, {'lrp','lrr','krp','krr'}},
}
local KEYS = table.clone(BODY_KEYS)
local MIRROR_KEYS = {}
for limb = 3, 4 do
 for i, left in ipairs(SIDES[1][limb]) do
  local right = SIDES[2][limb][i]
  table.insert(KEYS, left)
  table.insert(KEYS, right)
  MIRROR_KEYS[left], MIRROR_KEYS[right] = right, left
 end
end
local MIRROR_SIGN = {tx=true, tw=true, tr=true}
World.Poses = {
 Standing={ty=2.35,tz=0,tp=-8,tr=0,hp=5,alp=55,arp=65,alr=10,arr=10,llp=14,lrp=-12,llr=8,lrr=8},
 Stance={ty=2.2,tz=0,tp=-18,tr=0,hp=12,alp=62,arp=58,alr=12,arr=12,llp=18,lrp=-18,llr=14,lrr=14},
 Seated={ty=1.25,tz=0.25,tp=28,tr=0,hp=-15,alp=55,arp=40,alr=12,arr=12,llp=70,lrp=95,llr=12,lrr=12},
 Guard={ty=0.64,tz=0.52,tp=79,hp=-45,alp=70,arp=70,alr=-15,arr=-15,elp=-46,erp=-46,
  llp=51,lrp=51,llr=9,lrr=9,klp=-42,krp=3,klr=-75,krr=-70},
 Flat={ty=0.55,tz=0.95,tp=86,tr=0,hp=-40,alp=85,arp=100,alr=18,arr=18,llp=6,lrp=14,llr=10,lrr=10},
 Kneeling={ty=1.53,tz=0.51,tp=-28,hp=20,alp=61,arp=61,alr=-12,arr=-12,elp=22,erp=22,elr=-12,err=-12,
  llp=111,lrp=111,llr=34,lrr=34,klp=-158,krp=-158,klr=24,krr=24},
 Pin={ty=1.25,tz=0,tp=-62,tr=0,hp=45,alp=95,arp=85,alr=20,arr=20,llp=-12,lrp=-12,llr=14,lrr=14},
 Mount={ty=2.0,tz=0,tp=-8,tr=0,hp=10,alp=55,arp=60,alr=8,arr=8,llp=-60,lrp=-60,llr=35,lrr=35},
}

-- Only half guard crosses a shin over the near knee. Open guard leaves room for a posted foot.
local halfBottom={ty=0.74,tz=0.51,tp=80,tw=19,hp=-43,
 alp=36,alr=10,elp=-1,elr=-45,arp=3,arr=28,erp=54,err=-30,
 llp=13,llr=33,klp=-153,klr=-45,lrp=55,lrr=53,krp=-126,krr=-47}
local halfTop={tx=0.5,ty=1.39,tz=0.42,tp=-65,hp=40,
 alp=97,alr=1,elp=15,elr=-17,arp=78,arr=18,erp=22,err=-43,
 llp=83,llr=37,klp=-97,klr=-4,lrp=81,lrr=24,krp=-79,krr=30}
local openBottom, openTop = table.clone(halfBottom), table.clone(halfTop)
openBottom.llp, openBottom.llr, openBottom.klp, openBottom.klr = 64, 23, -54, -5
openBottom.lrp, openBottom.lrr, openBottom.krp, openBottom.krr = 12, 75, -104, -29
openTop.llp, openTop.llr, openTop.klp, openTop.klr = 115, 63, -74, 0
World.Poses.HalfBottom, World.Poses.HalfTop = halfBottom, halfTop
World.Poses.OpenBottom, World.Poses.OpenTop = openBottom, openTop
local headquartersBottom, headquartersTop = table.clone(openBottom), table.clone(openTop)
headquartersBottom.llp, headquartersBottom.klp = 45, -95
headquartersTop.ty, headquartersTop.tp, headquartersTop.llp = 1.7, -40, 65
World.Poses.HeadquartersBottom, World.Poses.HeadquartersTop = headquartersBottom, headquartersTop
-- Each arm keyframe is shoulder pitch/roll followed by elbow pitch/roll.
local bottomHook = {side=2, reach={0,-11,32,13}, hold={13,-10,58,8}, yield={12,56,42,-49}, blocked={-14,3,95,-14}}
local topHook = {side=1, reach={92,19,35,8}, hold={89,21,55,-6}, yield={167,56,-64,-24}, blocked={93,25,47,-15}}
local HOOKS = {HalfBottom=bottomHook, HalfTop=topHook, OpenBottom=bottomHook, OpenTop=topHook,
 HeadquartersBottom=bottomHook, HeadquartersTop=topHook}
local CONTACT = {Guard=true, Kneeling=true, HalfBottom=true, HalfTop=true, OpenBottom=true, OpenTop=true,
 HeadquartersBottom=true, HeadquartersTop=true}

local function envelope(u) return math.sin(math.pi * math.clamp(u, 0, 1)) end
local function shake(u, speed) return math.sin(u * math.pi * speed) end

-- Each beat returns pose offsets (degrees / studs) and a root offset in the fighter's local space (-Z is forward).
World.Beats = {
 engage=function(u) local e=envelope(u) return {alp=35*e+15*shake(u,10)*e, arp=35*e-15*shake(u,10)*e, tp=-10*e}, Vector3.new(0,0,-0.9*e) end,
 takedown=function(u) local e=envelope(u) return {ty=-0.8*e, tp=-35*e, alp=30*e, arp=30*e, llp=25*e}, Vector3.new(0,0,-1.9*e) end,
 sit=function(u) local e=envelope(u) return {alp=25*e, arp=25*e}, Vector3.new() end,
 rest=function(u) local e=envelope(u) return {tp=10*e, alp=-40*e, arp=-40*e, ty=0.05*shake(u,6)}, Vector3.new(0,0,0.5*e) end,
 retain=function(u) local e=envelope(u) return {llp=30*shake(u,4)*e, lrp=-30*shake(u,4)*e}, Vector3.new(0,0,0.2*e) end,
 sweep=function(u) local e=envelope(u) return {tr=30*e, llp=50*e, lrp=40*e, ty=0.3*e}, Vector3.new(0.6*e,0,0) end,
 stand=function(u) local e=envelope(u) return {ty=0.6*e, tp=-20*e, alp=-40*e}, Vector3.new() end,
 recover=function(u) local e=envelope(u) return {tr=-20*e, llp=40*e, arp=30*e}, Vector3.new(0,0,0.7*e) end,
 frame=function(u) local e=envelope(u) return {alp=40*e, arp=40*e, tr=-12*e}, Vector3.new(0,0,0.35*e) end,
 escape=function(u) local e=envelope(u) return {tr=-30*e, alp=35*e, arp=35*e, llp=30*e}, Vector3.new(-0.4*e,0,0.8*e) end,
 pass=function(u) local e=envelope(u) return {tp=-15*e, ty=-0.2*e, alp=20*e, arp=20*e}, Vector3.new(1.4*e,0,-0.5*e) end,
 toreando=function(u) local e=envelope(u) return {tp=-20*e, tw=22*e, alp=38*e, arp=38*e, llp=22*e}, Vector3.new(3*e,0,-0.6*e) end,
 control=function(u) local e=envelope(u) return {ty=-0.2*e, tp=-14*e, alp=12*e, arp=12*e}, Vector3.new(0,0,-0.35*e) end,
 advance=function(u) local e=envelope(u) return {ty=0.4*e, tp=10*e, llr=25*e}, Vector3.new(0,0,-0.8*e) end,
 attack=function(u) local e=envelope(u) return {tp=-18*e, alp=45*e+10*shake(u,14)*e, arp=45*e-10*shake(u,14)*e}, Vector3.new(0,0,-0.4*e) end,
 defend=function(u) local e=envelope(u) return {alp=60*e, arp=60*e, hp=-25*e, alr=-15*e, arr=-15*e}, Vector3.new() end,
 pull=function(u) local e=envelope(u) return {alp=40*e, arp=40*e, llp=30*e}, Vector3.new(0,0,-0.4*e) end,
 posture=function(u) local e=envelope(u) return {tp=18*e, ty=0.25*e, hp=-10*e}, Vector3.new(0,0,0.2*e) end,
 standopen=function(u) local e=envelope(u) return {ty=0.9*e, tp=12*e, llp=-40*e, lrp=-40*e}, Vector3.new(0,0,0.3*e) end,
 breakdown=function(u) local e=envelope(u) return {alp=50*e, arp=50*e, llp=-25*e, lrp=-25*e}, Vector3.new(0,0,-0.3*e) end,
 hipbump=function(u) local e=envelope(u) return {tp=-40*e, ty=0.5*e, tr=25*e, arp=70*e}, Vector3.new(0,0,-0.6*e) end,
 underhook=function(u) local e=envelope(u) return {arp=70*e+15*shake(u,8)*e, arr=-25*e, tr=12*e}, Vector3.new(0,0,-0.4*e) end,
 kneecut=function(u) local e=envelope(u) return {tp=-22*e, ty=-0.3*e, llp=50*e, llr=-30*e, tr=-15*e}, Vector3.new(1.6*e,0,-0.7*e) end,
 granby=function(u) local e=envelope(u) return {tr=-80*e, llp=70*e, lrp=60*e, ty=0.2*e}, Vector3.new(-0.6*e,0,0.4*e) end,
 tap=function(u) local e=envelope(u) return {arp=-35*e + 30*math.abs(shake(u,8))*e}, Vector3.new() end,
 cheer=function(u) local e=envelope(u) return {alp=140*e, arp=140*e, ty=0.35*math.abs(shake(u,4))*e}, Vector3.new() end,
}

local function copy(pose, mirror)
 local out = {}
 for _, k in ipairs(KEYS) do
  local value = pose[k] or 0
  out[mirror and MIRROR_KEYS[k] or k] = mirror and MIRROR_SIGN[k] and -value or value
 end
 return out
end

local function hookKeys(hook, mirror)
 return SIDES[mirror and 3 - hook.side or hook.side][3]
end

function World.Rig(model, seed)
 local rig = {model=model, cur=copy(World.Poses.Standing), target=copy(World.Poses.Standing), pose='Standing',
  root=CFrame.new(), rootTarget=CFrame.new(), seed=seed or 0, beats={}, parts={}, cframes={}}
 for _, child in ipairs(model:GetChildren()) do
  if child:IsA('BasePart') then table.insert(rig.parts, child) end
 end
 return rig
end

function World.SetPose(rig, pose, rootCF, instant, mirror, grip)
 rig.pose = pose
 rig.mirror = mirror
 rig.target = copy(World.Poses[pose], mirror)
 if grip then
  local hook = HOOKS[pose]
  for i, key in ipairs(hookKeys(hook, mirror)) do rig.target[key] = hook[grip][i] end
 end
 rig.rootTarget = rootCF
 if instant then
  rig.cur, rig.root = copy(rig.target), rootCF
  table.clear(rig.beats)
  rig.hookMotion = nil
 end
 rig.model:SetAttribute('Pose', pose)
end

function World.PlayBeat(rig, name, duration, now, effort)
 if World.Beats[name] then
  table.insert(rig.beats, {fn=World.Beats[name], start=now, duration=duration or 0.6, effort=effort or 1, mirror=rig.mirror})
 end
end

function World.PlayExchange(rigs, previous, state, duration, now)
 local actions = state.lastActions
 local winner = 0
 if state.underhook ~= previous.underhook then winner = state.underhook end
 if state.position == 'Back Control' and previous.position ~= 'Back Control'
  and (actions[state.top] == 'underhook' or previous.underhook == state.top) then winner = state.top end
 for actor, rig in ipairs(rigs) do
  local hook = HOOKS[rig.pose]
  local action = actions[actor]
  if action ~= 'underhook' or not hook then
   local beat = action == 'pass' and previous.position == 'Open Guard' and 'toreando'
    or ((action == 'classstand' or action == 'classopen') and 'standopen'
    or (action == 'headquarters' and 'pass' or action))
   World.PlayBeat(rig, beat, duration, now, CONTACT[rig.pose] and 0.4 or 1)
  end
  if hook and (winner ~= 0 or action == 'underhook') then
   local keys, start, finish = hookKeys(hook, rig.mirror), {}, {}
   for i, key in ipairs(keys) do start[i], finish[i] = rig.cur[key], rig.target[key] end
   local reach = hook.blocked
   if winner == actor then
    reach, finish = previous.underhook == actor and hook.hold or hook.reach, hook.hold
   elseif winner ~= 0 then
    reach, finish = hook.yield, hook.yield
   elseif state.underhook ~= previous.underhook then
    local neutral = World.Poses[rig.pose]
    for i, key in ipairs(keys) do finish[i] = neutral[rig.mirror and MIRROR_KEYS[key] or key] or 0 end
   end
   rig.hookMotion = {keys=keys, from=start, start=now, duration=duration,
    reach=reach, finish=finish}
  end
 end
end

local rad = math.rad
local function joint(p, keys, side, index)
 return CFrame.Angles(rad(p[keys[index]]), 0, side * rad(p[keys[index + 1]]))
end

local function solve(rig, p, rootCF, out)
 local torso = rootCF * CFrame.new(p.tx, p.ty, p.tz) * CFrame.Angles(rad(p.tp), 0, rad(p.tr)) * CFrame.Angles(0, rad(p.tw), 0)
 local head = torso * CFrame.new(0, 1.5, 0) * CFrame.Angles(rad(p.hp), 0, 0)
 out.Torso, out.Head, out.Shorts = torso, head, torso * CFrame.new(0, -1, 0)
 out.Hair = head * (rig.model:GetAttribute('HairOffset') or CFrame.new(0, 0.62, 0.03))
 out.LeftEye, out.RightEye = head * CFrame.new(-0.3, 0.07, -0.65), head * CFrame.new(0.3, 0.07, -0.65)
 out.Mouth, out.Patch = head * CFrame.new(0, -0.28, -0.69), torso * CFrame.new(0.35, 0.25, -0.45)
 for _, side in ipairs(SIDES) do
  local name, x, arm, leg = side[1], side[2], side[3], side[4]
  local shoulder = torso * CFrame.new(x * 1.08, 0.6, 0) * joint(p, arm, x, 1)
  local elbow = shoulder * CFrame.new(0, -0.65, 0) * joint(p, arm, x, 3)
  out[name .. 'Arm'], out[name .. 'Forearm'] = shoulder * CFrame.new(0, -0.325, 0), elbow * CFrame.new(0, -0.3, 0)
  out[name .. 'Hand'] = elbow * CFrame.new(0, -0.7, 0)
  local hip = torso * CFrame.new(x * 0.45, -1.1, 0) * joint(p, leg, x, 1)
  local knee = hip * CFrame.new(0, -0.65, 0) * joint(p, leg, x, 3)
  out[name .. 'Leg'], out[name .. 'Shin'] = hip * CFrame.new(0, -0.325, 0), knee * CFrame.new(0, -0.325, 0)
 end
end

function World.PosePreview(model)
 local rig = World.Rig(model)
 local parts = {}
 solve(rig, rig.cur, rig.root, parts)
 for _, part in ipairs(rig.parts) do part.CFrame = parts[part.Name] end
end

local UPRIGHT = {Standing=true, Stance=true}
local ON_BACK = {Flat=true, Seated=true}
local pose, solved = {}, {}
-- Advances every rig one frame: eases toward targets, then layers idle motion, walking, and beats.
function World.Step(rigs, dt, now)
 local alpha = 1 - math.exp(-dt * 7)
 local parts, cframes = {}, {}
 for _, rig in ipairs(rigs) do
  for _, k in ipairs(KEYS) do
   rig.cur[k] += (rig.target[k] - rig.cur[k]) * alpha
   pose[k] = rig.cur[k]
  end
  local travel = (rig.rootTarget.Position - rig.root.Position).Magnitude
  rig.root = rig.root:Lerp(rig.rootTarget, alpha)
  local t, offset = now + rig.seed, Vector3.new()
  local contact = CONTACT[rig.pose]
  pose.ty += math.sin(t * 2.4) * (contact and 0.015 or 0.035)
  if UPRIGHT[rig.pose] then
   pose.ty += math.abs(math.sin(t * 3.1)) * 0.06
   pose.alp += math.sin(t * 3) * 9
   pose.arp -= math.sin(t * 3) * 9
   offset += Vector3.new(math.sin(t * 1.3) * 0.15, 0, 0)
  elseif ON_BACK[rig.pose] then
   pose.llp += math.sin(t * 2) * 6
   pose.lrp -= math.sin(t * 2) * 6
  end
  local walk = math.min(1, travel * 1.5)
  if walk > 0.05 and UPRIGHT[rig.pose] then
   pose.llp += math.sin(now * 11) * 32 * walk
   pose.lrp -= math.sin(now * 11) * 32 * walk
   pose.ty += math.abs(math.sin(now * 11)) * 0.12 * walk
  end
  for i = #rig.beats, 1, -1 do
   local beat = rig.beats[i]
   local u = (now - beat.start) / beat.duration
   if u >= 1 then table.remove(rig.beats, i)
   elseif u >= 0 then
    local delta, move = beat.fn(u)
    for k, v in pairs(delta) do
     local key = beat.mirror and MIRROR_KEYS[k] or k
     pose[key] += (beat.mirror and MIRROR_SIGN[k] and -v or v) * beat.effort
    end
    if beat.mirror then move = Vector3.new(-move.X, move.Y, move.Z) end
    offset += move * beat.effort
   end
  end
  local motion = rig.hookMotion
  if motion then
   local u = math.clamp((now - motion.start) / motion.duration, 0, 1)
   local first = u < 0.45
   local a, b = first and motion.from or motion.reach, first and motion.reach or motion.finish
   local blend = first and u / 0.45 or (u - 0.45) / 0.55
   blend = blend * blend * (3 - 2 * blend)
   for i, key in ipairs(motion.keys) do
    rig.cur[key] = a[i] + (b[i] - a[i]) * blend
    pose[key] = rig.cur[key]
   end
   if u == 1 then rig.hookMotion = nil end
  end
  solve(rig, pose, rig.root * CFrame.new(offset), solved)
  for _, part in ipairs(rig.parts) do
   if solved[part.Name] then
    table.insert(parts, part)
    table.insert(cframes, solved[part.Name])
   end
  end
 end
 workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Returns {pose, root CFrame, mirror?, grip?} for the player (1) and rival (2).
function World.Layout(state)
 local floor = World.Arena + Vector3.new(0, 0.9, 0)
 local function facing(from, to) return CFrame.lookAt(from, Vector3.new(to.X, from.Y, to.Z)) end
 if state.position == 'Standing' then
  return {
   {'Standing', facing(floor + Vector3.new(-2.4, 0, 0), floor)},
   {'Standing', facing(floor + Vector3.new(2.4, 0, 0), floor)},
  }
 end
 local bottomActor = 3 - state.top
 local dir = bottomActor == 1 and -1 or 1
 local layout = {}
 local bottomPose, topPose, bottomRoot, topRoot, mirror
 if state.position == 'Back Control' then
  local s = state.top == 1 and 1 or -1
  local ahead = floor + Vector3.new(s * 6, 0, 0)
  layout[state.top] = {'Seated', facing(floor + Vector3.new(-s * 0.7, 0, 0), ahead)}
  layout[bottomActor] = {'Seated', facing(floor + Vector3.new(s * 0.4, -0.05, 0), ahead)}
  return layout
 elseif state.position == 'Closed Guard' or state.position == 'Open Guard'
  or state.position == 'Half Guard' or state.position == 'Headquarters' then
  if state.position == 'Closed Guard' then
   bottomPose, topPose = 'Guard', state.class and state.class.drill == 'intro'
    and state.class.stage == 'open' and 'Standing' or 'Kneeling'
  elseif state.position == 'Open Guard' then bottomPose, topPose = 'OpenBottom', 'OpenTop'
  elseif state.position == 'Headquarters' then bottomPose, topPose = 'HeadquartersBottom', 'HeadquartersTop'
  else bottomPose, topPose = 'HalfBottom', 'HalfTop' end
  bottomRoot = facing(floor, floor + Vector3.new(-dir, 0, 0))
  topRoot = facing(floor, floor + Vector3.new(dir, 0, 0))
  mirror = bottomActor == 2
 else
  bottomPose = 'Flat'
  bottomRoot = facing(floor + Vector3.new(-dir * 0.6, 0, 0), floor + Vector3.new(-dir * 3, 0, 0))
  local chest = bottomRoot * CFrame.new(0, 0, 1.2)
  if state.position == 'Side Control' then
   topPose = 'Pin'
   local spot = chest.Position + Vector3.new(0, 0, -2)
   topRoot = facing(spot, spot + Vector3.new(0, 0, 1))
  else
   topPose = 'Mount'
   local hips = bottomRoot * CFrame.new(0, 0, 0.6)
   topRoot = facing(hips.Position, hips.Position + bottomRoot.LookVector * -1)
  end
 end
 local hook = HOOKS[bottomPose] and state.underhook
 layout[bottomActor] = {bottomPose, bottomRoot, mirror=mirror,
  grip=hook == bottomActor and 'hold' or (hook == state.top and 'yield' or nil)}
 layout[state.top] = {topPose, topRoot, mirror=mirror,
  grip=hook == state.top and 'hold' or (hook == bottomActor and 'yield' or nil)}
 return layout
end

function World.ShowPosition(rigs, state, instant)
 for actor, entry in ipairs(World.Layout(state)) do
  World.SetPose(rigs[actor], entry[1], entry[2], instant, entry.mirror, entry.grip)
 end
end

return World
