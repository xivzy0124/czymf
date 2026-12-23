-- Player-driven private lobby navigation and fatigue notification transitions.
-- No credentials are retained here; the launcher owns the in-memory HTTP session.
if g_PrivateSessionUI then return 'private-session-ui-installed' end
local S={version=2,fatigue={},transition=nil,requested=false,publicHooks={},models={npcs={},roles={}}}
g_PrivateSessionUI=S

-- Explicit composition: an installed inner wrapper stays installed when a
-- later compatible hook sits above it. A real native handler reload loses
-- the parent edge, so its required consumers are installed once again.
local function contains105(current,hook)
  if not hook then return false end
  local adapter=g_LocalAdapter
  return current==hook or adapter and adapter.hook_contains105 and adapter.hook_contains105(current,hook)or false
end
local function bind105(owner,key,wrapper,previous)
  local adapter=g_LocalAdapter
  if adapter and adapter.replace then adapter.replace(owner,key,wrapper,previous)
  else owner[key]=wrapper end
end

local sceneManager=Slua.GetClass('UnityEngine.SceneManagement.SceneManager')

local function real(value) return value and not g_IsNull(value) end
local function compat()
  local adapter=g_LocalAdapter
  return adapter and adapter.is_compat_server and adapter.is_compat_server()
end
local function loginScene()
  local root=GameObject.Find('UIRoot')
  local login=GameObject.Find('UIRoot/NewLogin')
  if not real(root) or not real(login) or not login.activeInHierarchy then return nil end
  if LandWorker and real(LandWorker.go) then return nil end
  local active=sceneManager.GetActiveScene()
  if not active.isLoaded or S.transition and S.departedScene==active.name then return nil end
  return login
end
local function bindSettings(settings)
  local ui=g_AccountLogin
  if not compat() or not ui or not settings or not real(settings.go) then return end
  for _,name in ipairs({'BtnChooseRole','BtnBack'}) do
    local button=settings.go.transform:Find(name)
    if button then ui.bindLocalButton(button.gameObject,function() S.requestReturn('lobby') end) end
  end
  settings.privateSessionButtons=settings.go
end
local function publicRemains(worker)
  local pid=tonumber(worker and worker.pid)
  return compat() and pid and pid>6100000000 and pid<6200000000 and worker.tid==20000
end
local function hideRemainsOneKey(worker)
  if publicRemains(worker) and real(worker.onekeyPickupBtn) then worker.onekeyPickupBtn:SetActive(false) end
end
local function installSettingsFactory()
  local base=g_WorkerBase
  if not base or S.workerBase==base then return end
  S.workerBase=base
  local previous=base.NewWorker
  base.NewWorker=function(name,...)
    local worker=previous(name,...)
    if name=='SettingWorker' or name=='CorpseWorker' then
      local old=getmetatable(worker) or {}
      local meta={};for key,value in pairs(old) do meta[key]=value end
      local assign=old.__newindex
      meta.__newindex=function(target,key,value)
        if name=='CorpseWorker' and key=='OneKeyPickupAll' and type(value)=='function' then
          local native=value
          value=function(self,...)
            if publicRemains(self) then return end
            return native(self,...)
          end
        elseif name=='CorpseWorker' and (key=='OnPreafabLoad' or key=='OnSynchBox') and type(value)=='function' then
          local native=value
          value=function(self,...)
            if publicRemains(self) and key=='OnSynchBox' then self.boxitems={} end
            local result=native(self,...)
            hideRemainsOneKey(self)
            return result
          end
        elseif name=='SettingWorker' and key=='OnPreafabLoad' and type(value)=='function' then
          local native=value
          value=function(self,...)
            local result=native(self,...)
            bindSettings(self)
            return result
          end
        end
        if type(assign)=='function' then return assign(target,key,value) end
        if type(assign)=='table' then assign[key]=value else rawset(target,key,value) end
      end
      setmetatable(worker,meta)
    end
    return worker
  end
end

function S.requestReturn(target)
  if S.requested or S.transition or not compat() then return end
  S.requested=true
  __compat_request(target=='login' and 'return-login' or 'return-lobby','','','')
end

function S.beginReturn(target)
  if S.transition then return 'return-pending' end
  local alreadyInLogin=loginScene()~=nil
  S.requested=false
  S.transition=target=='login' and 'login' or 'lobby'
  S.returnAt=Time.realtimeSinceStartup
  S.departedScene=not alreadyInLogin and sceneManager.GetActiveScene().name or nil
  local adapter=g_LocalAdapter
  if adapter then
    adapter.reconnectEnabled=false;adapter.completedWorldLogin=false
    adapter.resuming=false;adapter.resumeAuthenticated=false;adapter.resumeHandshakeSent=false
    adapter.loginInitializing=false;adapter.pendingRoleLogin=false;adapter.expectedInitStep=nil
    adapter.movement=false;adapter.phase='returning-lobby'
  end
  g_MainRole.TryConnectFunc=nil;g_MainRole.ReConnectFail=true;g_MainRole.bUploadPos=false
  if g_MainRole.InitMsgRetryTimer then
    LuaTimer.Delete(g_MainRole.InitMsgRetryTimer);g_MainRole.InitMsgRetryTimer=nil
  end
  -- Worker disposal emits gameplay packets. They belong to the departed world,
  -- and must neither reconnect nor enter the next role's initialization queue.
  local savedSend=g_SendMsg
  S.savedSend=savedSend
  S.returnSend=function(...)
    if S.transition then return false end
    return savedSend(...)
  end
  g_SendMsg=S.returnSend
  if g_AccountLogin then g_AccountLogin.beginTransport();g_AccountLogin.mode='returning-lobby' end
  g_MainRole.isRoleLogin=false;g_MainRole.isSynchingPlayer=false
  if g_ModDungeon then g_ModDungeon.WorldPlayerID=-1 end
  if alreadyInLogin then
    IronU.BreakConnect()
    return 'return-rebinding-existing-login-scene'
  end
  local cleaned=true
  if type(g_MainRole.OnLogOut)=='function' then cleaned=pcall(g_MainRole.OnLogOut) end
  IronU.BreakConnect()
  if g_ModDungeon and g_ModDungeon.QuitTeam then g_ModDungeon.QuitTeam() end
  IronU.QuitGameScene()
  S.cleanupFailed=not cleaned
  return 'return-waiting-scene'
end

function S.returnSceneReady()
  if not S.transition or Time.realtimeSinceStartup-S.returnAt<0.2 then return false end
  return loginScene()~=nil
end

function S.finishReturn()
  if not S.returnSceneReady() then return false end
  if not g_AccountLogin or not g_AccountLogin.rebind() then return false end
  if g_SendMsg==S.returnSend then g_SendMsg=S.savedSend end
  S.transition=nil;S.requested=false;S.savedSend=nil;S.returnSend=nil
  S.fatigue={}
  g_AccountLogin.mode='returning-account'
  return true
end

function S.failReturn(message)
  if g_SendMsg==S.returnSend then g_SendMsg=S.savedSend end
  S.transition=nil;S.requested=false;S.savedSend=nil;S.returnSend=nil
  if not g_AccountLogin or not g_AccountLogin.rebind() then return false end
  g_AccountLogin.auth(false)
  return g_AccountLogin.message(message)
end

local function fatiguePacket(previous,packet)
  if S.handlingFatigue or not compat() or not packet or packet.pid~=g_MainRole.PID then
    return previous(packet)
  end
  local energy,maximum
  for _,attribute in ipairs(packet.attribs or {}) do
    if attribute.id==g_share.FightAttrib_Fatigue then energy=tonumber(attribute.value) end
    if attribute.id==g_share.FightAttrib_MaxFatigue then maximum=tonumber(attribute.value) end
  end
  if not energy then return previous(packet) end
  maximum=maximum or tonumber(g_MainRole.GetFightAttrib(g_share.FightAttrib_MaxFatigue))
  local critical=tonumber(g_data.find_params(g_share.Param_Player_Fatigue_Critical))
  if not maximum or not critical or maximum<=critical then return previous(packet) end
  local low=critical+(maximum-critical)*0.2
  local recovered=critical+(maximum-critical)*0.4
  local adapter=g_LocalAdapter
  local baseline=packet.isupdate~=1 or adapter.loginInitializing or adapter.resuming
    or g_MainRole.isSynchingPlayer or not g_MainRole.isRoleLogin or S.transition~=nil
  local state=S.fatigue
  if state.pid~=packet.pid then state={pid=packet.pid};S.fatigue=state;baseline=true end
  -- Native OnFightAttrib would announce both tiers on two consecutive packets,
  -- including a full login snapshot. Keep its resource/UI consumption intact,
  -- and manage only these two notification latches around that call.
  local first,second=g_MainRole.ShowTired1,g_MainRole.ShowTired2
  g_MainRole.ShowTired1=true;g_MainRole.ShowTired2=true
  S.handlingFatigue=true
  local ok,result=pcall(previous,packet)
  S.handlingFatigue=false
  if not ok then
    g_MainRole.ShowTired1=first;g_MainRole.ShowTired2=second
    error(result)
  end
  local notice
  if baseline or state.energy==nil then
    state.low=energy<low;state.severe=energy<=critical
  elseif energy>recovered then
    state.low=false;state.severe=false
  elseif energy<state.energy then
    if energy<=critical and not state.severe then
      notice=g_ClientTextID.VearTired;state.low=true;state.severe=true
    elseif energy<low and not state.low then
      notice=g_ClientTextID.TooTired;state.low=true
    end
  end
  state.energy=energy
  g_MainRole.ShowTired1=state.low or false;g_MainRole.ShowTired2=state.severe or false
  if notice then g_ShowError(notice) end
  return result
end

local function replacePairs(existing,changes,key)
  local values={};local order={}
  for _,entry in ipairs(existing or {}) do
    local id=tostring(entry[key]);if values[id]==nil then order[#order+1]=id end
    values[id]=entry
  end
  for _,entry in ipairs(changes or {}) do
    local id=tostring(entry[key]);if values[id]==nil then order[#order+1]=id end
    values[id]=entry
  end
  local result={};for _,id in ipairs(order) do result[#result+1]=values[id] end
  return result
end
local function observerInfo(pid)
  if pid==g_MainRole.PID then return nil end
  local object=g_Object and g_Object.GetObj(pid)
  if object and object.type==g_share.OBJ_PLAYER and object.info then return object.info end
  return S.models.roles[tostring(pid)]
end
local function reconcileRoster(packet,addsKey,deletesKey,roster,full)
  local present={};for _,info in ipairs(packet[addsKey] or {}) do present[tostring(info.pid)]=true end
  local deletes={};local removed={}
  for _,pid in ipairs(packet[deletesKey] or {}) do deletes[#deletes+1]=pid;removed[tostring(pid)]=true end
  if full then
    for id,entry in pairs(roster) do
      if not present[id] and not removed[id] then deletes[#deletes+1]=entry.pid;removed[id]=true end
    end
  end
  for id in pairs(removed) do roster[id]=nil end
  for _,info in ipairs(packet[addsKey] or {}) do roster[tostring(info.pid)]=info end
  -- The native ID9 consumer ignores isupdate and only applies these explicit
  -- deletes/adds. Limit reconciliation to IDs this private socket introduced.
  packet[deletesKey]=deletes
  return packet
end
local function publicPacket(id,previous,packet)
  if not compat() or not packet then
    if previous then return previous(packet) end
    return packet
  end
  if id==2 then
    local adapter=g_LocalAdapter
    local signature=adapter.acceptedLoginSignature;local pending=adapter.pendingRoleLogin
    local result=packet
    if previous then result=previous(packet) end
    if packet.errorid==g_share.Error_OK and (pending or signature~=adapter.acceptedLoginSignature) then
      S.models.roleBaseline=true
    end
    return result
  elseif id==9 then
    for _,npc in ipairs(packet.adds or {}) do
      local pid=tonumber(npc.pid)
      if pid and pid>6100000000 and pid<6200000000 and tonumber(npc.tid)==20000 and g_MainRole then
        -- Only this reserved public-remains visual bypasses native PVE's owner
        -- opening check. The server owns range,instance,loot and concurrency.
        npc.masterid=g_MainRole.PID
      end
    end
    reconcileRoster(packet,'adds','npc_del',S.models.npcs,packet.isupdate==0)
  elseif id==17 then
    reconcileRoster(packet,'addroles','delroles',S.models.roles,S.models.roleBaseline)
    S.models.roleBaseline=false
  elseif id==191 then
    local info=packet.objtype==0 and observerInfo(packet.pid)
    if info then
      local fields={[19]='combatmode',[20]='isshowfashion',[21]='ridingtid',[22]='familyid',[44]='clothstyle',
        [48]='tribepid',[73]='doubleridemaster',[74]='doublerideguest',[107]='jumpsuitid',
        [136]='mutlirideguest2',[137]='mutlirideguest3'}
      for _,attribute in ipairs(packet.attribs or {}) do
        local field=fields[attribute.id];if field then info[field]=attribute.value end
      end
    end
  elseif id==31 then
    if packet.type==0 and packet.pid==g_MainRole.PID and packet.isupdate==0 then
      S.entryPhysicsPending=true
    end
    local info=packet.type==0 and observerInfo(packet.pid)
    if info then info.statustable=replacePairs(packet.isupdate==0 and {} or info.statustable,packet.statustable,'groupid') end
  elseif id==24 then
    local info=observerInfo(packet.pid)
    if info then
      local deleted={};for _,index in ipairs(packet.buffdel or {}) do deleted[tostring(index)]=true end
      local buffs={}
      if packet.isupdate~=0 then
        for _,buff in ipairs(info.buffids or {}) do if not deleted[tostring(buff.id)] then buffs[#buffs+1]=buff end end
      end
      local additions={};for _,buff in ipairs(packet.buffadd or {}) do additions[#additions+1]={id=buff.buffindex,value=buff.buffid} end
      info.buffids=replacePairs(buffs,additions,'id')
      local object=g_Object and g_Object.GetObj(packet.pid)
      if object and object.type==g_share.OBJ_PLAYER then object.buffids=info.buffids end
    end
  end
  if previous then return previous(packet) end
  return packet
end
local function installPublicConsumers()
  for _,messageId in ipairs({2,9,17,24,31,134,191,199,202}) do
    local previous=g_MsgHandle[messageId]
    if not contains105(previous,S.publicHooks[messageId]) then
      local id=messageId
      local hook=function(packet)
        if id==199 and compat() and packet and packet.infos and g_ModFriend and g_MainRole.PID>0 then
          -- Paired server199 is the complete recent conversation time range,
          -- including its entire first second. Rebuild that range from actual
          -- server rows to remove previously persisted duplicate127/199 entries.
          -- Preserve older local history and legitimate identical occurrences.
          local key=g_ModFriend.GetSaveKey(g_MainRole.PID,packet.targetpid)
          local cached=g_ModFriend.PrivateChatList and g_ModFriend.PrivateChatList[key]
          local earliest=nil
          for _,chat in ipairs(packet.infos) do
            if chat.channel==5 and ((chat.pid==g_MainRole.PID and chat.targetid==packet.targetpid)
              or (chat.pid==packet.targetpid and chat.targetid==g_MainRole.PID)) then
              local stamp=tonumber(chat.time)
              if stamp and (not earliest or stamp<earliest) then earliest=stamp end
            else earliest=nil;break end
          end
          if cached and earliest then
            local retained={}
            for _,chat in ipairs(cached.chatlist or {}) do
              if tonumber(chat.time) and tonumber(chat.time)<earliest then retained[#retained+1]=chat end
            end
            cached.chatlist=retained
          end
        end
        if id==202 and compat() and packet and g_TargetInfo and packet.targetid==g_TargetInfo.targetID then
          S.interboard={packet=packet,at=Time.realtimeSinceStartup,owner=g_MainRole.PID}
        end
        local result=publicPacket(id,previous,packet)
        if id==134 and compat() and packet and g_MainRole.AddPublicCD then
          -- The server sends actual remaining time. Native OnSynchCD ignores
          -- short corrections, which leaves a predicted timer already finished.
          local now=Time.realtimeSinceStartup
          for _,group in ipairs(packet.groups or {}) do
            local left=(tonumber(group.lefttime) or 0)/1000
            local duration=(tonumber(group.cdtime) or 0)/1000
            if left>0 and duration>0 then g_MainRole.AddPublicCD(group.id,duration,left,true,now) end
          end
        end
        return result
      end
      S.publicHooks[id]=hook;bind105(g_MsgHandle,id,hook,previous)
    end
  end
end

local function installAttackTiming()
  local worker=MainPlayerWorker
  if not worker or type(worker.DoAttack)~='function' or contains105(worker.DoAttack,S.attackTimingHook) then return end
  local previous=worker.DoAttack
  S.attackTimingHook=function(self,skill,...)
    local role=g_MainRole
    local rule=skill or (role and role.FindSkill and role.FindSkill(role.SkillID))
    if not compat() or not role or self.weaponType~=11 or not rule or not rule.is_weapon_skill then
      return previous(self,skill,...)
    end
    -- Native DoAttack delays125 by launch time, but subtracts netLag from
    -- launch+hit time for101. Compensation must never overtake its own125.
    -- Only scheduling reads netLag in that method; restore the real measurement
    -- before returning, including when native code raises an error.
    local hit=tonumber(rule.hit_time)
    if not hit or hit<=0 then hit=tonumber(self.attackPreSendTimeMax) end
    if not hit or hit<=0 then return previous(self,skill,...) end
    local measured=role.netLag
    local lag=tonumber(measured)
    if not lag or lag<math.max(0,hit-1) then return previous(self,skill,...) end
    role.netLag=math.max(0,hit-1)
    local ok,result=pcall(previous,self,skill,...)
    role.netLag=measured
    if not ok then error(result,0) end
    return result
  end
  bind105(worker,'DoAttack',S.attackTimingHook,previous)
end

local function installItemCooldownPolicy()
  if not g_data or type(g_data.find_item)~='function' or g_data.find_item==S.itemCooldownHook then return end
  local previous=g_data.find_item
  S.itemCooldownOriginal=S.itemCooldownOriginal or setmetatable({},{__mode='k'})
  S.itemCooldownHook=function(id,...)
    local data=previous(id,...)
    if type(data)~='table' then return data end
    local original=S.itemCooldownOriginal[data]
    if original then
      data.cd=original.cd;data.cd_group=original.group;data.cd_group_time=original.time
    end
    if not compat() or not data.can_use or data.can_wear then return data end
    if not original then
      original={cd=data.cd,group=data.cd_group,time=data.cd_group_time}
      S.itemCooldownOriginal[data]=original
    end
    -- ItemUseCooldownPolicy: configured native group, configured template,
    -- explicit zero, then local200ms. Values here are seconds (datafield).
    local cd=tonumber(original.cd) or -1
    local group=tonumber(original.group) or -1
    local duration=tonumber(original.time) or -1
    local template=tonumber(data.id) or tonumber(id)
    if group>0 and duration>0 then
      cd=duration
    elseif cd>0 then
      if group<=0 and template and template>0 and template<=1147483647 then group=1000000000+template end
      duration=cd
    elseif cd==0 or group>0 and duration==0 then
      cd=0;group=0;duration=0
    else
      cd=0.2;group=1000000000;duration=0.2
    end
    data.cd=cd;data.cd_group=group;data.cd_group_time=duration
    return data
  end
  g_data.find_item=S.itemCooldownHook
end
local function installHeldPrediction()
  if not compat() or not g_SendMsg or not g_MsgHandle then return end
  if not contains105(g_SendMsg,S.heldSender) then
    local send=g_SendMsg
    S.heldSender=function(id,message,...)
      if id==106 and message and message.opttype==10 and g_MainRole.isRoleLogin and not g_MainRole.isSynchingPlayer then
        local pending=S.heldPending or {};S.heldPending=pending
        pending[#pending+1]={request=message.itemid,desired=g_MainRole.WeaponID,at=Time.realtimeSinceStartup}
        if #pending>32 then table.remove(pending,1) end
      end
      return send(id,message,...)
    end
    bind105(_G,'g_SendMsg',S.heldSender,send)
  end
  for _,id in ipairs({7,106}) do
    local receive=g_MsgHandle[id]
    if not contains105(receive,S['heldHook'..id]) then
      local messageId=id
      local hook=function(packet)
        local pending=S.heldPending or {}
        if compat() and packet then
          if messageId==7 then
            if packet.isupdate==0 then S.heldPending={};S.heldAuthority=nil;pending={} end
            local held,skill
            for _,a in ipairs(packet.attribs or {}) do if a.id==16 then held=a.value elseif a.id==11 then skill=a.value end end
            if held~=nil then S.heldAuthority={held=held,skill=skill} end
            if #pending>0 and (held==nil or held~=pending[#pending].desired) then
              local filtered={};for key,value in pairs(packet) do filtered[key]=value end
              filtered.attribs={}
              for _,a in ipairs(packet.attribs or {}) do if a.id~=16 and a.id~=11 then filtered.attribs[#filtered.attribs+1]=a end end
              return receive(filtered)
            end
          elseif packet.opttype==10 then
            for index,entry in ipairs(pending) do if entry.request==packet.itemid then table.remove(pending,index);break end end
            local result=receive(packet)
            if #pending==0 and S.heldAuthority then
              local authority=S.heldAuthority;S.heldAuthority=nil
              local attrs={{id=16,value=authority.held,change=0,method=0}}
              if authority.skill then attrs[#attrs+1]={id=11,value=authority.skill,change=0,method=0} end
              g_MsgHandle[7]({isupdate=1,attribs=attrs})
            end
            return result
          end
        end
        return receive(packet)
      end
      S['heldHook'..id]=hook;bind105(g_MsgHandle,id,hook,receive)
    end
  end
end

function S.install()
  installSettingsFactory()
  installItemCooldownPolicy()
  if not g_MsgHandle or not g_msg or not g_MainRole then return end
  installPublicConsumers()
  installAttackTiming()
  installHeldPrediction()
  local id=g_msg.MSG_SYNCH_FIGHTATTRIB
  local previous=id and g_MsgHandle[id]
  if type(previous)=='function' and not contains105(previous,S.fightHook) then
    S.fightHook=function(packet) return fatiguePacket(previous,packet) end
    bind105(g_MsgHandle,id,S.fightHook,previous)
  end
end

local function recoverWalkingEntry()
  if not S.entryPhysicsPending or not compat() or not g_MainRole or not g_Loading or not g_Loading.isLoadOver then return end
  local adapter=g_LocalAdapter
  if not adapter.completedWorldLogin or adapter.loginInitializing or adapter.resuming
    or not g_MainRole.isRoleLogin or g_MainRole.isSynchingPlayer then return end
  local worker=MainPlayerWorker
  if not worker or not real(worker.go) or not real(worker.playerTrans) or not real(worker.moveCtrl)
    or not worker.MainPlayer or not worker.curRole or not worker.thirdRole
    or type(worker.ResetPlayer)~='function' then return end
  -- The authoritative login has already recalled the mount. Clear only the
  -- previous scene's ordinary walking controller state, once per full ID31.
  -- Native ResetPlayer restores gravity and the controller; native movement
  -- and actual scene collisions determine where the player lands.
  if g_MainRole.ClientStatus~=g_share.Client_Status_None or (g_MainRole.RideID or -1)>0
    or (g_MainRole.DriveNPCID or -1)>0 or (g_MainRole.SeatNPCID or -1)>0
    or (g_MainRole.IsDead and g_MainRole.IsDead()) or (g_MainRole.IsNearDead and g_MainRole.IsNearDead())
    or (worker.IsBuff and worker:IsBuff()) then
    S.entryPhysicsPending=false
    return
  end
  worker:ResetPlayer()
  worker.IsUpdateMove=true
  worker.MoveDir=Vector3.zero
  worker.MoveAngle=-1
  S.entryPhysicsPending=false
end

function S.poll()
  S.install()
  if S.transition then return 'returning-lobby' end
  recoverWalkingEntry()
  if S.heldPending and #S.heldPending>0 and Time.realtimeSinceStartup-S.heldPending[1].at>5 then
    S.heldPending={}
    local authority=S.heldAuthority;S.heldAuthority=nil
    if authority then
      local attrs={{id=16,value=authority.held,change=0,method=0}}
      if authority.skill then attrs[#attrs+1]={id=11,value=authority.skill,change=0,method=0} end
      g_MsgHandle[7]({isupdate=1,attribs=attrs})
    end
  end
  local board=S.interboard
  if board then
    local worker=UniversalInteractiveWorker
    if not compat() or not g_MainRole.isRoleLogin or board.owner~=g_MainRole.PID
      or Time.realtimeSinceStartup-board.at>3 or not g_TargetInfo or board.packet.targetid~=g_TargetInfo.targetID then
      S.interboard=nil
    elseif worker and real(worker.go) and type(worker.OnSynchTargetInfo)=='function' then
      S.interboard=nil
      -- Native F starts this worker asynchronously after sending196. A fast202
      -- can arrive before StartListenLuaEvents; replay only that current target.
      if worker.targetInfo~=board.packet then worker:OnSynchTargetInfo(board.packet) end
    end
  end
  local ui=g_AccountLogin
  local settings=SettingWorker
  if settings and real(settings.go) and settings.privateSessionButtons~=settings.go then bindSettings(settings) end
  -- Also recover native scene exits whose C# delegates retained an older button
  -- closure. A fresh role list is still required; a cached Ready is never reused.
  local adapter=g_LocalAdapter
  if compat() and ui and ui.mode=='closed' and adapter.completedWorldLogin and not adapter.resuming
    and not adapter.loginInitializing and not g_MainRole.isRoleLogin and loginScene() then
    S.requestReturn('lobby')
  end
  return 'session-ui-idle'
end

S.install()
return 'private-session-ui-ready'
