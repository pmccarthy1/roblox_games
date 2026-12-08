local Appearance={}

Appearance.Fields={
 {key='presentation',label='Gender',options={{'Neutral'},{'Feminine'},{'Masculine'}}},
 {key='skin',label='Skin tone',options={{'Warm',Color3.fromRGB(229,177,139)},{'Light',Color3.fromRGB(252,216,190)},{'Tan',Color3.fromRGB(185,125,88)},{'Deep',Color3.fromRGB(110,69,50)}}},
 {key='hairStyle',label='Hair style',options={{'Crop',Vector3.new(1.65,0.55,1.43),Vector3.new(0,0.62,0.03)},{'Buzz',Vector3.new(1.45,0.22,1.32),Vector3.new(0,0.66,0.03)},{'High top',Vector3.new(1.4,0.85,1.35),Vector3.new(0,0.78,0.05)},{'Bun',Vector3.new(0.75,0.75,0.75),Vector3.new(0,0.68,0.52)},{'Shaved',Vector3.new(1,1,1),Vector3.zero}}},
 {key='hairColor',label='Hair color',options={{'Dark',Color3.fromRGB(70,58,65)},{'Brown',Color3.fromRGB(116,72,45)},{'Blond',Color3.fromRGB(224,178,87)},{'Auburn',Color3.fromRGB(156,63,43)}}},
 {key='gear',label='Rashguard',options={{'Teal',Color3.fromRGB(66,182,175)},{'Coral',Color3.fromRGB(238,128,112)},{'Navy',Color3.fromRGB(65,88,145)},{'Purple',Color3.fromRGB(136,93,175)}}},
}
Appearance.Names={'Alex Rivera','Sam Brooks','Jordan Reed','Casey Park','Taylor Chen','Morgan Vale','Riley Cruz','Avery Silva'}

function Appearance.Random(random)
 local result={}
 for _,field in ipairs(Appearance.Fields) do
  result[field.key]=random and random:NextInteger(1,#field.options) or 1
 end
 return result
end

function Appearance.Validate(value)
 if typeof(value)~='table' then return nil end
 local result={}
 for _,field in ipairs(Appearance.Fields) do
  local choice=value[field.key]
  if typeof(choice)~='number' or choice%1~=0 or not field.options[choice] then return nil end
  result[field.key]=choice
 end
 return result
end

function Appearance.Name(value)
 if typeof(value)~='string' or #value>96 or value:find('%c') then return nil end
 local trimmed=value:match('^%s*(.-)%s*$')
 local length=utf8.len(trimmed)
 if not length or length<2 or length>24 then return nil end
 return trimmed
end

function Appearance.Hair(part,look)
 local style=Appearance.Fields[3].options[look.hairStyle]
 part.Size,part.Color=style[2],Appearance.Fields[4].options[look.hairColor][2]
 part.Transparency=look.hairStyle==5 and 1 or 0
 return CFrame.new(style[3])
end

function Appearance.Colors(look)
 return Appearance.Fields[2].options[look.skin][2],Appearance.Fields[5].options[look.gear][2]
end

return Appearance
