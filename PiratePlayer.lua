-- Leet | third-person only. Set TARGET to a username for a different player.
local env=getgenv and getgenv() or _G
local TARGET = env.PiratePlayerTarget or ""
if env.PirateVMStop then env.PirateVMStop() end
if env.PiratePlayerStop then env.PiratePlayerStop() return end
local me=game:GetService("Players").LocalPlayer
if TARGET=="" then TARGET=me.Name end
local run=game:GetService("RunService")
local asset=game:GetService("AssetService")
local content=game:GetService("ContentProvider")
local register=getcustomasset or getsynasset
local path="PiratePlayer1/"
local raw=readfile(path.."Leet.skin")
assert(#raw==540824 and raw:sub(1,4)=="SKN1","PiratePlayer: damaged skin")
local buf=buffer.fromstring(raw)
local offset=4
local function str()
 local last=assert(raw:find("\0",offset+1,true))
 local val=raw:sub(offset+1,last-1)
 offset=last
 return val
end
local function byte() offset+=1 return buffer.readu8(buf,offset-1) end
local function short() offset+=2 return buffer.readu16(buf,offset-2) end
local function float() offset+=4 return buffer.readf32(buf,offset-4) end
local function vec() return Vector3.new(float(),float(),float()) end
local bones,parts,pose={},{},{}
local folder=Instance.new("Folder")
folder.Name="LeetCosmetic"
local function prepare()
 for i=1,byte() do
  local name=str()
  local cf=CFrame.new(float(),float(),float(),float(),float(),float(),float(),float(),float(),float(),float(),float())
  bones[i]={name,cf:Inverse()}
 end
 for j=1,3 do
  local tex=register(path..str())
  local nv,nf=short(),short()
  local mesh=assert(asset:CreateEditableMesh(),"EditableMesh unavailable")
  local item={mesh=mesh,verts={}}
  parts[j]=item
  local vs,ns,uv={},{},{}
  local low,high=Vector3.one*100,-Vector3.one*100
  for k=1,nv do
   local p=vec()
   low=low:Min(p)
   high=high:Max(p)
   local normal=vec()
   uv[k]=mesh:AddUV(Vector2.new(float(),float()))
   local a,b,c=byte(),byte(),byte()
   local x,y=float(),float()
   item.verts[k]={p,a,b,c,x,y,math.max(0,1-x-y),normal}
  end
  item.center=(low+high)*.5
  for k,v in ipairs(item.verts) do
   vs[k]=mesh:AddVertex(v[1]-item.center)
   ns[k]=mesh:AddNormal(v[8])
   v[9]=vs[k]
   v[10]=ns[k]
  end
  for k=1,nf do
   local a,b,c=short()+1,short()+1,short()+1
   local face=mesh:AddTriangle(vs[a],vs[b],vs[c])
   mesh:SetFaceUVs(face,{uv[a],uv[b],uv[c]})
   mesh:SetFaceNormals(face,{ns[a],ns[b],ns[c]})
  end
  local p=asset:CreateMeshPartAsync(Content.fromObject(mesh))
  p.Parent=folder
  p.Name="Leet_"..j
  p.Anchored=true
  p.CanCollide=false
  p.CanQuery=false
  p.CanTouch=false
  p.Material=Enum.Material.Fabric
  p.Color=Color3.new(1,1,1)
  p.TextureID=tex
  item.part=p
  local img=Instance.new("ImageLabel")
  img.Image=tex
  local success=false
  content:PreloadAsync({img},function(_,s) success=s==Enum.AssetFetchStatus.Success end)
  img:Destroy()
  assert(success,"texture failed: "..tex)
 end
 assert(offset==#raw)
end
local rig
local function detach()
 folder.Parent=nil
 if rig then
  for p,t in pairs(rig.old) do if p.Parent then p.LocalTransparencyModifier=t end end
  rig=nil
 end
end
local hook="PiratePlayerLeet"
local stopped=false
local function stop()
 stopped=true
 run:UnbindFromRenderStep(hook)
 detach()
 folder:Destroy()
 for _,m in ipairs(parts) do m.mesh:Destroy() end
 env.PiratePlayerStop=nil
 print("[PiratePlayer] Off")
end
local ok,msg=pcall(prepare)
if not ok then stop() warn("[PiratePlayer] "..tostring(msg)) return end
env.PiratePlayerStop=stop
local function scan()
 local group=workspace:FindFirstChild("Players")
 local actor=group and group:FindFirstChild(TARGET)
 local body=actor and actor:FindFirstChild("Body")
 if not body then detach() return end
 local map,old={},{}
 for _,p in ipairs(body:GetDescendants()) do
  if p:IsA("Bone") then map[p.Name]=p
  elseif p:IsA("MeshPart") then old[p]=p.LocalTransparencyModifier end
 end
 if not next(old) then detach() return end
 for _,b in ipairs(bones) do
  if not map[b[1]] then detach() return end
 end
 if rig and rig.map.pelvis==map.pelvis then
  for p in pairs(old) do if rig.old[p]==nil then rig.old[p]=old[p] end end
  rig.map=map
  return
 end
 detach()
 rig={map=map,old=old,body=body,actor=actor}
 print("[PiratePlayer] Leet on "..actor.Name)
end
local function deform()
 for _,item in ipairs(parts) do
  local m=item.mesh
  for _,v in ipairs(item.verts) do
   local a,p,n=pose[v[2]],v[1],v[8]
   local point=a*p
   local normal=a:VectorToWorldSpace(n)
   if v[5]<.99999 then
    local b=pose[v[3]]
    point=point*v[5]+(b*p)*v[6]
    normal=normal*v[5]+b:VectorToWorldSpace(n)*v[6]
    if v[7]>.00001 then
     local c=pose[v[4]]
     point+=(c*p)*v[7]
     normal+=c:VectorToWorldSpace(n)*v[7]
    end
   end
   m:SetPosition(v[9],point-item.center)
   if normal.Magnitude>.001 then m:SetNormal(v[10],normal.Unit) end
  end
 end
end
local scanAt,updateAt=0,0
local function frame()
 local now=os.clock()
 if now>=scanAt then scanAt=now+.4 scan() end
 if not rig then return end
 local cam=workspace.CurrentCamera
 if not cam or not rig.body:IsDescendantOf(workspace) then detach() return end
 local map=rig.map
 local head=map.head_0.TransformedWorldCFrame.Position
 if (head-cam.CFrame.Position).Magnitude<1.3 then
  folder.Parent=nil
  for p,t in pairs(rig.old) do if p.Parent then p.LocalTransparencyModifier=t end end
  return
 end
 local root=map.pelvis.TransformedWorldCFrame*bones[1][2]
 if now>=updateAt or not folder.Parent then
  updateAt=now+1/30
  local inv=root:Inverse()
  for i,b in ipairs(bones) do
   local joint=map[b[1]]
   if not joint:IsDescendantOf(rig.body) then detach() return end
   pose[i]=inv*joint.TransformedWorldCFrame*b[2]
   if pose[i].Position.Magnitude>20 then detach() return end
  end
  deform()
 end
 for _,m in ipairs(parts) do m.part.CFrame=root*CFrame.new(m.center) end
 folder.Parent=workspace
 for p in pairs(rig.old) do if p.Parent then p.LocalTransparencyModifier=1 end end
end
run:BindToRenderStep(hook,Enum.RenderPriority.Last.Value+2,function()
 local success,e=pcall(frame)
 if not success then stop() warn("[PiratePlayer] "..tostring(e)) end
end)
task.delay(8,function()
 if not stopped and not rig then warn("[PiratePlayer] Waiting for Workspace.Players."..TARGET..".Body with third-person bones") end
end)
