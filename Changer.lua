-- Pirates | client-side cosmetic models for CLASSICAL SERVER
local players=game:GetService("Players")
local me=players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local content=game:GetService("ContentProvider")
local folder="PiratesClassic/"
local asset=getcustomasset or getsynasset
assert(asset and readfile,"Нужны getcustomasset и readfile")
local models=game:GetService("HttpService"):JSONDecode(readfile(folder.."models.json"))
local env=getgenv and getgenv() or _G
if env.PiratesClassicStop then env.PiratesClassicStop() end
local gui=Instance.new("ScreenGui")
gui.Name="PiratesClassic"
gui.ResetOnSpawn=false
gui.DisplayOrder=150
gui.Parent=me:WaitForChild("PlayerGui")
local root=Instance.new("Folder",workspace)
root.Name="PiratesClassicVisuals"
local active,links,cache={},{},{}
local target,choice,serial,closed=me.Name,nil,0,false
local function restore(a)
 local r=active[a]
 if not r then return end
 active[a]=nil
 for p,t in pairs(r.old) do if p.Parent then p.LocalTransparencyModifier=t end end
 r.container:Destroy()
end
local function reset()
 serial+=1
 choice=nil
 for a in pairs(active) do restore(a) end
end
local function stop()
 closed=true
 reset()
 for _,v in ipairs(links) do v:Disconnect() end
 gui:Destroy()
 root:Destroy()
 env.PiratesClassicStop=nil
end
env.PiratesClassicStop=stop
local function link(s,f) table.insert(links,s:Connect(f)) end
local panel=Instance.new("Frame",gui)
panel.Size=UDim2.fromOffset(288,302)
panel.Position=UDim2.new(0,24,.5,-151)
panel.BackgroundColor3=Color3.fromRGB(19,23,31)
Instance.new("UICorner",panel)
local function row(y,str,cb,x,w)
 local v=Instance.new(cb and "TextButton" or "TextLabel")
 v.Size=UDim2.fromOffset(w or 260,32)
 v.Position=UDim2.fromOffset(x or 14,y)
 v.BackgroundColor3=Color3.fromRGB(39,47,61)
 v.BackgroundTransparency=cb and 0 or 1
 v.TextColor3=Color3.fromRGB(231,237,246)
 v.TextSize=14
 v.Font=Enum.Font.GothamMedium
 v.Text=str
 v.TextWrapped=true
 v.Parent=panel
 Instance.new("UICorner",v)
 if cb then link(v.Activated,cb) end
 return v
end
row(8,"PIRATES   /   INSERT",nil,14,215).TextColor3=Color3.fromRGB(245,184,95)
row(8,"×",stop,240,34)
local status=row(251,"Выбери модель")
status.Size=UDim2.fromOffset(260,44)
status.TextSize=12
local function list()
 local t={me.Name,"*"}
 local group=workspace:FindFirstChild("Players")
 if group then for _,a in ipairs(group:GetChildren()) do
  if a.Name~=me.Name and a:FindFirstChild("Body") then table.insert(t,a.Name) end
 end end
 return t
end
local label=row(51,"Я · "..me.Name,nil,51,186)
local function cycle(d)
 local t=list()
 target=t[((table.find(t,target) or 1)-1+d)%#t+1]
 label.Text=target=="*" and "Все игроки" or target==me.Name and "Я · "..me.Name or target
 for a in pairs(active) do restore(a) end
end
row(51,"‹",function() cycle(-1) end,14,34)
row(51,"›",function() cycle(1) end,240,34)
local function prepare(name)
 if cache[name] then return cache[name] end
 local ids,urls,parts={},{},{}
 local function url(f)
  if not ids[f] then
   local id=asset(folder..f)
   assert(type(id)=="string" and #id>0,f)
   ids[f]=id
   table.insert(urls,id)
  end
  return ids[f]
 end
 for _,v in ipairs(models[name]) do
  table.insert(parts,{v[1],url(v[2]),url(v[3]),CFrame.new(v[4],v[5],v[6])})
 end
 local failed
 content:PreloadAsync(urls,function(id,s)
  if s~=Enum.AssetFetchStatus.Success then failed=id end
 end)
 assert(not failed,"Не загружен файл "..tostring(failed))
 cache[name]=parts
 return parts
end
local function selectModel(name)
 reset()
 local id=serial
 status.Text="Загрузка · "..name
 local ok,result=pcall(prepare,name)
 if closed or serial~=id then return end
 if not ok then
  warn("[Pirates] "..tostring(result))
  status.Text="Ошибка загрузки. Проверь файлы и консоль F9."
  return
 end
 choice=name
end
for i,name in ipairs({"Arctic","Guerilla","Leet","Phoenix"}) do
 row(98+40*math.floor((i-1)/2),name,function() selectModel(name) end,14+134*((i-1)%2),126)
end
row(191,"Вернуть исходный вид",function() reset() status.Text="Исходный вид" end)
row(225,"Локально  ·  вид от третьего лица").TextSize=12
link(input.InputBegan,function(key)
 if key.KeyCode==Enum.KeyCode.Insert and not input:GetFocusedTextBox() then panel.Visible=not panel.Visible end
end)
local function attach(a,body)
 local bones,old={},{}
 for _,p in ipairs(body:GetDescendants()) do
  if p:IsA("Bone") then bones[p.Name]=p
  elseif p:IsA("MeshPart") then old[p]=p.LocalTransparencyModifier end
 end
 if not next(old) then return end
 for _,v in ipairs(cache[choice]) do if not bones[v[1]] then return end end
 local group=Instance.new("Folder")
 group.Name=a.Name
 local r={body=body,container=group,old=old}
 for _,v in ipairs(cache[choice]) do
  local p=Instance.new("Part")
  p.Name=v[1]
  p.Anchored=true
  p.CanCollide=false
  p.CanQuery=false
  p.CanTouch=false
  p.Size=Vector3.one
  p.Color=Color3.new(1,1,1)
  p.Material=Enum.Material.SmoothPlastic
  local m=Instance.new("SpecialMesh")
  m.MeshType=Enum.MeshType.FileMesh
  m.MeshId=v[2]
  m.TextureId=v[3]
  m.Parent=p
  p.CFrame=bones[v[1]].TransformedWorldCFrame*v[4]
  p.Parent=group
  table.insert(r,{p,bones[v[1]],v[4]})
 end
 active[a]=r
 group.Parent=root
end
local nextScan=0
link(run.PreRender,function()
 if not choice then return end
 local playersFolder=workspace:FindFirstChild("Players")
 if os.clock()>=nextScan then
  nextScan=os.clock()+.4
  local count=0
  if playersFolder then
   for _,a in ipairs(playersFolder:GetChildren()) do
    if target=="*" or target==a.Name then
     local body=a:FindFirstChild("Body")
     if body and not active[a] then attach(a,body) end
     if active[a] then count+=1 end
    end
   end
  end
  status.Text=count>0 and (choice.." · игроков "..count) or "Жду Body и кости. Если себя нет, выбери игрока стрелками."
 end
 for a,r in pairs(active) do
  if not playersFolder or a.Parent~=playersFolder or r.body.Parent~=a or not r[1][2]:IsDescendantOf(r.body) then
   restore(a)
  else
   local cam=workspace.CurrentCamera
   local hide=a.Name==me.Name and cam and (cam.CFrame.Position-r.body:GetPivot().Position).Magnitude<1.5
   if a.Name==me.Name and cam then
    local proxy=a:FindFirstChild("Proxy")
    local head=proxy and proxy:FindFirstChild("Head")
    if head and (cam.CFrame.Position-head.Position).Magnitude<1.25 then hide=true end
   end
   for p in pairs(r.old) do if p.Parent then p.LocalTransparencyModifier=1 end end
   for _,v in ipairs(r) do
    v[1].Transparency=hide and 1 or 0
    v[1].CFrame=v[2].TransformedWorldCFrame*v[3]
   end
  end
 end
end)
