-- Local protocol extension402 ACK + authoritative cooldown / loaded-tile refresh.
-- Separate from all recovered source bytes; installed only by the loopback adapter.
local A=assert(g_LocalAdapter,'local adapter required')
local replace=assert(A.replace)
local pending,refresh={},{}
local resolved={}
local sync, syncSerial, syncArea, syncAt=nil,0,nil,0
A.pendingHarvest=pending
A.resourceCooldowns=A.resourceCooldowns or {}
A.harvestAccepted=0;A.harvestRejected=0;A.resourceRefreshAttempts=0
local function current(r)
  return r and r.landid==g_MainRole.LandID and r.threadid==g_MainRole.ThreadID
end
local function ready()
  return A.phase=='initializing' and g_MainRole.isRoleLogin and not g_MainRole.isSynchingPlayer
    and A.is_compat_server() and IronU.IsNetConnected() and LandWorker
end
local function server_time()
  return g_MainRole.GetServerTime and g_MainRole.GetServerTime() or g_MainRole.ServerTime
end
-- The mainland map files also contain authored animals and hittable trees.
-- Those entries now belong to the server catalog and must not create inert
-- local duplicates. This whitelist is checked against the catalog in tests.
local serverOwnedTemplates={
  [1012]=true,[1016]=true,[1018]=true,[1022]=true,[1023]=true,[1024]=true,
  [3000]=true,[3001]=true,[3012]=true,[3013]=true,[3015]=true,[3016]=true,
  [3017]=true,[3018]=true,[3900]=true,[6003]=true
}
A.serverOwnedElementTemplates=serverOwnedTemplates
local oldAddObj=g_LocalElement.AddObj
replace(g_LocalElement,'AddObj',function(self,pid,info)
  local line=tonumber(g_MainRole.ThreadID) or 0
  if g_MainRole.LandID==1 and line>=1 and line<=10
    and info and serverOwnedTemplates[info[1]] then return nil end
  return oldAddObj(self,pid,info)
end)
replace(g_LocalElement,'SaveCD',function() end)
replace(g_LocalElement,'LoadCD',function() end)
local oldIsCD=g_LocalElement.IsCD
replace(g_LocalElement,'IsCD',function(pid)
  if current(pending[pid]) then return true end
  local c=A.resourceCooldowns[pid]
  if current(c) then
    return c.available_at>server_time()
  end
  if resolved[pid] then return false end
  return oldIsCD and oldIsCD(pid) or false
end)
A.resource_preferences_isolated=true
function A.record_collect(o)
  local pid=tonumber(o.elementid)
  if not pid then return end
  -- Use the original upload path before collection, in TCP order, so the
  -- distance check sees the current world position instead of the last
  -- periodic movement frame. The server still applies its movement budget.
  if pid~=0 and A.movement and MainPlayerWorker and MainPlayerWorker.SynchPos then
    MainPlayerWorker:SynchPos(0,true)
  end
  if pid==0 then return end
  pending[pid]={landid=g_MainRole.LandID,threadid=g_MainRole.ThreadID,
    tid=o.tid,verification=o.verification}
end
replace(g_MsgHandle,402,function(o)
  local pid=tonumber(o.elementid)
  local p=pending[pid]
  local expiry=tonumber(o.cdtime)
  if (o.errorid==3 or o.errorid==4) then
    if not current(sync) or o.verification~=sync.token or not expiry or expiry<0
      or expiry~=math.floor(expiry) or expiry>server_time()+86410 then return false end
    if o.errorid==4 then return pid==0 end
    if not pid or pid<600000000 then return false end
    A.resourceCooldowns[pid]={landid=sync.landid,threadid=sync.threadid,
      elementid=pid,available_at=expiry}
    resolved[pid]=true;refresh[pid]=true
    return true
  end
  if not current(p) or o.tid~=p.tid or o.verification~=p.verification
    or (o.errorid~=1 and o.errorid~=2) or not expiry or expiry<0
    or expiry~=math.floor(expiry) or expiry>g_MainRole.ServerTime+86410 then return false end
  pending[pid]=nil
  A.resourceCooldowns[pid]={landid=p.landid,threadid=p.threadid,elementid=pid,available_at=expiry}
  resolved[pid]=true
  refresh[pid]=true
  if o.errorid==1 then A.harvestAccepted=A.harvestAccepted+1
  else A.harvestRejected=A.harvestRejected+1 end
  return true
end)
local function refresh_one(pid)
  local obj=g_Object.GetObj(pid)
  if g_LocalElement.IsCD(pid) then
    if obj then obj:Delete(true) end
    return
  end
  -- Use the original entry path: preserves its tile data, kill-grid checks,
  -- prefab loading, transforms and cache. Never creates an unloaded tile.
  for _,tile in pairs(LandWorker.ActiveTiles or {}) do
    local elements=g_TileElements[tile.tileID]
    if elements and elements[pid-600000000] then
      A.resourceRefreshAttempts=A.resourceRefreshAttempts+1
      g_LocalElement:OnEnterTile(tile.chunkID,tile.tileID,LandWorker.LaputaTiles[tile.tileID])
      return
    end
  end
end
function A.refresh_resources()
  if not ready() then return end
  local now=server_time()
  -- A line change can retain loaded tiles. Restore nodes hidden by the old
  -- line and discard its pending requests before applying the new snapshot.
  for pid,p in pairs(pending) do
    if not current(p) then pending[pid]=nil;resolved[pid]=true;refresh[pid]=true end
  end
  -- Reconcile after login, world/line changes, tile changes, and other
  -- players' collections. A late response from an old area is token rejected.
  local count,sum,square=0,0,0
  for _,tile in pairs(LandWorker.ActiveTiles or {}) do
    count=count+1;sum=sum+tile.tileID;square=square+tile.tileID*tile.tileID
  end
  local area=tostring(g_MainRole.LandID)..':'..tostring(g_MainRole.ThreadID)
    ..':'..tostring(count)..':'..tostring(sum)..':'..tostring(square)
  if g_MainRole.LandID==1 and count>0 and (area~=syncArea or now>=syncAt+5) then
    syncSerial=syncSerial+1;syncArea=area;syncAt=now
    sync={landid=g_MainRole.LandID,threadid=g_MainRole.ThreadID,
      token='local-resource-sync:'..area..':'..tostring(syncSerial)}
    g_SendMsg(402,{elementid=0,tid=0,errorid=0,cdtime=0,verification=sync.token})
  end
  for pid,c in pairs(A.resourceCooldowns) do
    if not current(c) or c.available_at<=now then
      A.resourceCooldowns[pid]=nil
      resolved[pid]=true
      refresh[pid]=true
    end
  end
  for pid in pairs(refresh) do
    refresh[pid]=nil
    refresh_one(pid)
  end
end
A.resourcePoll=LuaTimer.Add(1000,1000,function()
  local ok,err=pcall(A.refresh_resources)
  if not ok then
    A.errors[#A.errors+1]={id='resource-poll',error=tostring(err)}
    if #A.errors>30 then table.remove(A.errors,1) end
  end
  return true
end)
-- Server-committed harvest notifications; the periodic snapshot remains recovery.
local resourceHandler=g_MsgHandle[402]
A.resourcePushVersions={}
replace(g_MsgHandle,402,function(o)
  local pid=tonumber(o.elementid)
  if o.errorid==5 then
    if not A.is_compat_server() or not g_MainRole.isRoleLogin or not IronU.IsNetConnected() then return false end
    local land,line,revision=tostring(o.verification):match('^local%-resource%-push:(%d+):(%d+):(%d+)$')
    land,line,revision=tonumber(land),tonumber(line),tonumber(revision)
    local expiry=tonumber(o.cdtime)
    local now=g_MainRole.GetServerTime and g_MainRole.GetServerTime() or g_MainRole.ServerTime
    if land~=g_MainRole.LandID or line~=g_MainRole.ThreadID or not revision or revision<1
      or not pid or pid<600000000 or not expiry or expiry~=math.floor(expiry)
      or expiry<=now or expiry>now+86410 then return false end
    local key=land..':'..line..':'..pid
    if (A.resourcePushVersions[key] or 0)>=revision then return true end
    A.resourcePushVersions[key]=revision
    A.resourceCooldowns[pid]={landid=land,threadid=line,elementid=pid,available_at=expiry}
    A.resourcePushReceived=(A.resourcePushReceived or 0)+1
    local obj=g_Object.GetObj(pid)
    if obj then obj:Delete(true) end
    return true
  end
  local existing=pid and A.resourceCooldowns[pid]
  if o.errorid==3 and existing and existing.landid==g_MainRole.LandID
    and existing.threadid==g_MainRole.ThreadID and existing.available_at>(tonumber(o.cdtime) or 0) then return true end
  local result=resourceHandler(o)
  if result and pid and pid>0 and (o.errorid==1 or o.errorid==2 or o.errorid==3) and g_LocalElement.IsCD(pid) then
    local obj=g_Object.GetObj(pid)
    if obj then obj:Delete(true) end
  end
  return result
end)

return 'local-resource-ack-and-respawn-installed'

