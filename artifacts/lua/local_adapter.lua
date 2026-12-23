-- Reversible compatibility-server adapter. Kept separate from recovered bytes.
if g_LocalAdapter then return 'already-installed' end
local A={saved={}, phase='prepared', errors={}, received={}, dropped={}}
g_LocalAdapter=A
function A.is_compat_server()
  return g_LocalAdapter==A and g_MainRole
    and g_MainRole.ServerIP==tostring(A.serverIP or '127.0.0.1')
end
-- Reapply the selected native frame-rate tier after ordinary settings refreshes.
function A.set_fps()
  if A.refresh_frame_rate_policy then A.refresh_frame_rate_policy() end
end
A.set_fps()
A.fpsTimer=LuaTimer.Add(1000,1000,function()
  A.set_fps()
  if not A.movement and A.enable_movement then A.enable_movement() end
  if A.apply_render_scale then A.apply_render_scale() end
  if A.install_camera_input then if Application.platform~=RuntimePlatform.Android then A.install_camera_input() end end; if A.install_movement_timing then if Application.platform~=RuntimePlatform.Android then A.install_movement_timing() end end
  if A.install_family_entry then A.install_family_entry() end
  if A.install_activities then A.install_activities() end
  if A.install_market then A.install_market() end; if A.install_trade_pet_recall_guard then A.install_trade_pet_recall_guard() end
  if A.install_rescue_input_deadzone then A.install_rescue_input_deadzone() end
  if A.install_achievement_worker_factory then A.install_achievement_worker_factory() end
  if A.install_achievement_list then A.install_achievement_list() end
  -- Install the panel hooks before its OnStart sends the initial overview.
  return true
end)
-- Use the original CameraAdjust path: scale the world while keeping the UI
-- and PC mouse sensitivity unchanged. Apply once to each new world camera.
function A.set_render_scale(scale)
  assert(scale==.75 or scale==1,'render scale must be .75 or 1')
  A.renderScale=scale;A.renderCamera=nil
  return 'local-render-scale-selected'
end
function A.apply_render_scale()
  if not A.renderScale or A.phase~='initializing' or not g_MainRole.isRoleLogin
    or g_MainRole.isSynchingPlayer or not A.is_compat_server() then return end
  local camera=Camera.main
  if g_IsNull(camera) or camera==A.renderCamera then return end
  local adjust=camera.gameObject:GetComponent(CameraAdjust)
  if g_IsNull(adjust) then return end
  A.savedRenderScale=adjust.QualityScale
  IronU.ChangeQuality(A.renderScale)
  A.renderCamera=camera;A.renderScaleApplied=adjust.QualityScale
end
-- BEGIN EXPLICIT HOOK COMPOSITION V105
-- Registration ancestry, not inferred from function identity or debug APIs.
-- Only a wrapper that explicitly calls a previous function declares a parent.
local hookParents105=setmetatable({},{__mode='k'})
local hookStats105={linked=0,contained=0,reloads=0}
function A.link_hook105(wrapper,previous)
  if type(wrapper)=='function'and type(previous)=='function'and wrapper~=previous then
    if hookParents105[wrapper]~=previous then hookStats105.linked=hookStats105.linked+1 end
    hookParents105[wrapper]=previous
  end
  return wrapper
end
function A.hook_contains105(current,expected)
  if type(current)~='function'or type(expected)~='function'then return false end
  for depth=1,128 do
    if current==expected then hookStats105.contained=hookStats105.contained+1;return true end
    current=hookParents105[current]
    if current==nil then return false end
  end
  -- Unknown/over-budget composition is NOT assumed to contain a hook.
  return false
end
function A.hook_depth105(current)
  local depth=0
  while type(current)=='function'and depth<128 do
    depth=depth+1;current=hookParents105[current]
  end
  return depth
end
A.hookComposition105=hookStats105
local function replace(t,k,v,previous105)
  -- Keep the original reverse-order restore journal and shop record contract.
  -- A parent is explicit: a replacement/nop never pretends to call old code.
  if previous105~=nil then A.link_hook105(v,previous105)end
  A.saved[#A.saved+1]={t=t,k=k,v=t[k]}
  t[k]=v
end
-- END EXPLICIT HOOK COMPOSITION V105

local function nop() end
A.replace=replace
-- BEGIN LOCAL ACHIEVEMENT LIST
local l_IsNull=g_IsNull
local function showAchievementTaskInfo(self,infos)
    if not infos or not infos.info then return end
    local taskInfos={}
    for i=1,#infos.info do
        local info=infos.info[i]
        if not g_data.find_achievement(info.taskid) then return end
        taskInfos[i]=info
    end
    -- A delayed empty full sync must not replace an already populated page.
    if #taskInfos==0 and self.curShowTaskInfos and #self.curShowTaskInfos>0 then return end

    local taskholder = self:Find("TaskPanel/TaskScrollviewTrans/TaskScrollview",InfiniteUIScrollView)
    self.InfiniteScrollView = taskholder
    if not taskholder then 
        return
    end
    local allfinish = 0
    local secondtypeOverCount = {}
    local secondallCount = {}
    self.taskCells = {}
    self.curShowTaskInfos = taskInfos

    self.showSortTable = {}

    --print("infos.info数量：  "..#infos.info)
    for i = 1,#taskInfos do
        local info = taskInfos[i]
        local index = info.taskid
        local data = g_data.find_achievement(info.taskid)
        if self.sortType == 0 then
            index = data.sortid
        elseif self.sortType == 1 then
            local curcount = 0
            for i = 1,#info.infos do
                local info = info.infos[i]
                curcount = curcount + info.param2
            end
            local maxcount = 0
            if data.task_type >= 3 then
                maxcount = data.task_count
            else
                for i = 1,#data.task do
                    local needinfo = data.task[i]
                    maxcount =  needinfo.count
                end      
            end

            local curvalue = curcount/maxcount
            if curvalue > 0 then
                index = 100000 - math.ceil(curvalue * 1000) 
            else
                index = data.sortid * 1000000000
            end
            if info.status == g_share.Achievement_TaskStatus_Received then
                index = math.ceil(info.finishtime / 86400)
            elseif info.status == g_share.Achievement_TaskStatus_Finished then
                index = data.sortid
            end
        elseif self.sortType == 2 then
            local p = tonumber(data.point) or 0
            index = 10000 - p
            if info.status == g_share.Achievement_TaskStatus_Received then
                index = index + 10000000
            elseif info.status == g_share.Achievement_TaskStatus_Finished then
                index = index - 10000000
            end
        end
        info.SortIndex = index

        local secondid = data.page_type.secondtype
        local isfinish = info.status ~= g_share.Achievement_TaskStatus_None
        if isfinish then
            allfinish = allfinish + 1
            if not secondtypeOverCount[secondid] then
                secondtypeOverCount[secondid] = 1
            else
                secondtypeOverCount[secondid] = secondtypeOverCount[secondid] + 1
            end
        end
        if not secondallCount[secondid] then
            secondallCount[secondid] = 1
        else
            secondallCount[secondid] = secondallCount[secondid] + 1
        end 
    end
    
    table.sort(taskInfos, function(a, b)
        if tonumber(b.SortIndex) == tonumber(a.SortIndex) then
            return b.taskid > a.taskid
        end
        return tonumber(b.SortIndex) > tonumber(a.SortIndex)
    end)
    
    for i = 1,#taskInfos do
        table.insert(self.showSortTable, taskInfos[i].taskid)
    end

    self.basePanel:SetActive(false)
    self.taskPanel:SetActive(false)
    taskholder:ClearAll()
    self.taskPanel:SetActive(true)
    

    -- 组件滑动的时候单个cell的更新
    taskholder.luaOnGenerateSlot = function(key, go)
        if not l_IsNull(go) then
            help:SetActive(go, true)
            local info = taskInfos[key]
            local cell = go
            self.taskCells[info.taskid] = cell
            self.finishObj[info.taskid] = cell.transform:Find("IsOver").gameObject
        --print(tostring(info.taskid).."_任务："..tostring(cell.gameObject.name))
            self:ShowTaskCell(cell,info)
        end
    end

    for key=1,#self.showSortTable do
        taskholder:PushSlot(key)
    end

    self:Find("TaskPanel/SprNull"):SetActive(#taskInfos<= 0)

    -- LuaTimer.Add(100,function()
    --     local slider = self:Find("TaskPanel/ProgressBar",UISlider)
    --     if slider then
    --         slider.value = 0.2 
    --         if self:CustomShowTurnToTaskItem() == false then
    --             slider.value = 0       
    --         end
    --     end
    -- end)

    if self.cur2Type == 0 then
        table.foreach(self.tab2ButtonCells,function(id,cell)
            cell.transform:Find("Label").gameObject.transform.localPosition = Vector3(1,0,0)
            local count = secondtypeOverCount[id] or 0
            local allcount = secondallCount[id] or 0
            local str = ""
            if self.curBaseType ~= 56100 then -- 隐藏任务页签不显示数量

                str = count.."/"..allcount
                cell.transform:Find("Label").gameObject.transform.localPosition = Vector3(1,5.1,0)
            else
                if count > 0 then
                    str = count.."/"..count
                    cell.transform:Find("Label").gameObject.transform.localPosition = Vector3(1,5.1,0)
                end
            end
            local countobj = cell.transform:Find("LabCount").gameObject
            local labcount = countobj:GetComponent(UILabel)
            labcount.text = str
        end)
        local basecell = self.tab2ButtonCells[0]
        local count = 0
        if self.basetypeOverCount and self.basetypeOverCount[self.curBaseType] then
            count = self.basetypeOverCount[self.curBaseType]
        end
        
        local allcount = self.typeAchievementCount[self.curBaseType] or 0
        basecell.transform:Find("Label").gameObject.transform.localPosition = Vector3(1,0,0)
        local str = ""
        if self.curBaseType ~= 56100 then -- 隐藏任务页签不显示数量

            str = count.."/"..allcount
            basecell.transform:Find("Label").gameObject.transform.localPosition = Vector3(1,5.1,0)
        else
            if count > 0 then
                str = count.."/"..count
                basecell.transform:Find("Label").gameObject.transform.localPosition = Vector3(1,5.1,0)
            end
        end
        local countobj = basecell.transform:Find("LabCount").gameObject
        local labcount = countobj:GetComponent(UILabel)
        labcount.text = str
        self:UpDataButtonRedPoint()
    end

    local sortBase = self:Find("TaskPanel/TypeBase")
    self:Find("TaskPanel/TypeBase/Select"):SetActive(self.sortType == 0)
    self:SetOnClick(sortBase,function() 
        self.sortType = 0
        self:ShowTaskInfo(infos)
    end)

    local sortPer = self:Find("TaskPanel/TypePer")
    self:Find("TaskPanel/TypePer/Select"):SetActive(self.sortType == 1)
    self:SetOnClick(sortPer,function() 
        self.sortType = 1
        self:ShowTaskInfo(infos)
    end)

    local sortPoint = self:Find("TaskPanel/TypePoint")
    self:Find("TaskPanel/TypePoint/Select"):SetActive(self.sortType == 2)
    self:SetOnClick(sortPoint,function() 
        self.sortType = 2
        self:ShowTaskInfo(infos)
    end)    
    
    
end

local function achievementBounds(go,relative)
  local widgets=go:GetComponentsInChildren(UIWidget)
  local left,bottom,right,top=math.huge,math.huge,-math.huge,-math.huge
  for i=1,widgets.Length do
    if widgets[i].gameObject.activeInHierarchy then
      local corners=widgets[i].worldCorners
      for j=1,corners.Length do
        local p=relative:InverseTransformPoint(corners[j])
        left=math.min(left,p.x);bottom=math.min(bottom,p.y)
        right=math.max(right,p.x);top=math.max(top,p.y)
      end
    end
  end
  return left,bottom,right,top
end

function A.layout_achievement_overview(self)
  local go=self:Find('BasePanel/Table')
  if l_IsNull(go) or not next(self.taskCells or {}) then return end
  local tr=go.transform
  local base=self:Find('BasePanel').transform
  local viewport=tr.parent
  if viewport.name~='TableViewport' then
    viewport=GameObject('TableViewport').transform
    viewport:SetParent(tr.parent,false)
    viewport.localPosition=tr.localPosition
    viewport.localRotation=tr.localRotation
    viewport.localScale=tr.localScale
    tr:SetParent(viewport,false)
    tr.localPosition=Vector3(0,0,0)
    tr.localRotation=Quaternion.identity
    tr.localScale=Vector3(1,1,1)
  end
  self.localOverviewViewport=viewport
  local title=self:Find('BasePanel/Lab')
  local bg=self:Find('BasePanel/TextureBg2 (4)')
  local _,titleBottom=achievementBounds(title,base)
  local _,backgroundBottom=achievementBounds(bg,base)
  local left,contentBottom,right,top=achievementBounds(go,tr)
  if top==-math.huge or titleBottom==math.huge then return end
  local desiredTop=titleBottom-10
  local bottom=backgroundBottom+8
  local viewPos=viewport.localPosition
  viewport.localPosition=Vector3(viewPos.x,desiredTop-top,viewPos.z)
  local panel=viewport.gameObject:GetComponent(UIPanel) or viewport.gameObject:AddComponent(UIPanel)
  panel.clipping=3 -- UIDrawCall.Clipping.SoftClip
  panel.clipSoftness=Vector2(0,0)
  local rootPanel=self.go:GetComponent(UIPanel)
  panel.depth=rootPanel.depth+1
  panel.clipOffset=Vector2(0,0)
  panel.baseClipRegion=Vector4((left+right)/2,(desiredTop+bottom)/2-viewport.localPosition.y,
    right-left,desiredTop-bottom)
  local scroll=go:GetComponent(UIScrollView) or go:AddComponent(UIScrollView)
  scroll.movement=1 -- UIScrollView.Movement.Vertical
  scroll.restrictWithinPanel=true
  scroll.disableDragIfFits=true
  scroll.contentPivot=0 -- UIWidget.Pivot.TopLeft
  scroll.scrollWheelFactor=.25
  local holder=go:GetComponent(UISlotHolder)
  holder._Scroll=scroll
  local collider=viewport.gameObject:GetComponent(BoxCollider) or viewport.gameObject:AddComponent(BoxCollider)
  collider.center=Vector3(panel.baseClipRegion.x,panel.baseClipRegion.y,0)
  collider.size=Vector3(panel.baseClipRegion.z,panel.baseClipRegion.w,1)
  collider.isTrigger=true
  -- UISlotHolder spawns reusable cells before this runtime viewport exists.
  -- Move their draw calls off the worker's un-clipped panel explicitly.
  local widgets=go:GetComponentsInChildren(UIWidget)
  for i=1,widgets.Length do
    widgets[i]:RemoveFromPanel()
    panel:AddWidget(widgets[i])
    widgets[i]:SetDirty()
  end
  local drag=viewport.gameObject:GetComponent(UIDragScrollView) or viewport.gameObject:AddComponent(UIDragScrollView)
  drag.scrollView=scroll
  scroll:InvalidateBounds()
  scroll:ResetPosition()
  self.localOverviewScroll=scroll
end

function A.install_achievement_list()
  if not AchievementWorker or A.achievementWorker==AchievementWorker then return end
  local original=AchievementWorker.ShowTaskInfo
  if type(original)~='function' or type(AchievementWorker.ShowBaseTaskHolder)~='function'
    or type(AchievementWorker.SynchOverview)~='function' or type(AchievementWorker.Find)~='function' then return end
  replace(AchievementWorker,'ShowTaskInfo',function(self,infos)
    if not A.is_compat_server() then return original(self,infos) end
    return showAchievementTaskInfo(self,infos)
  end)
  local prefabLoad=AchievementWorker.OnPreafabLoad
  if type(prefabLoad)=='function' then
    replace(AchievementWorker,'OnPreafabLoad',function(self,...)
      self.localOverviewViewport=nil
      self.localOverviewHasContent=false
      return prefabLoad(self,...)
    end)
  end
  local overview=AchievementWorker.ShowBaseTaskHolder
  if type(overview)=='function' then
    replace(AchievementWorker,'ShowBaseTaskHolder',function(self,list,typesinfos)
      local count=list and #list or 0
      local result=overview(self,list,typesinfos)
      if A.is_compat_server() then
        self.localOverviewHasContent=count>0
        A.layout_achievement_overview(self)
      end
      return result
    end)
  end
  local synch=AchievementWorker.SynchOverview
  if type(synch)=='function' then
    replace(AchievementWorker,'SynchOverview',function(self,go,arg)
      if A.is_compat_server() and arg and arg.synch_type==4
        and (not arg.info or #arg.info==0) and self.localOverviewHasContent then
        return
      end
      return synch(self,go,arg)
    end)
  end
  if not A.achievementFindWorker or A.achievementFindWorker~=AchievementWorker then
    local find=AchievementWorker.Find
    replace(AchievementWorker,'Find',function(self,path,...)
      if type(path)=='string' and self.localOverviewViewport
        and not l_IsNull(self.localOverviewViewport)
        and (path=='BasePanel/Table' or path:sub(1,16)=='BasePanel/Table/') then
        path='BasePanel/TableViewport/Table'..path:sub(16)
      end
      return find(self,path,...)
    end)
    A.achievementFindWorker=AchievementWorker
  end
  A.achievementWorker=AchievementWorker
  A.achievementList=true
  if not l_IsNull(AchievementWorker.go) then
    A.layout_achievement_overview(AchievementWorker)
  end
end
A.install_achievement_list()
function A.install_achievement_worker_factory()
  if A.achievementFactoryHook or not g_WorkerBase or type(g_WorkerBase.NewWorker)~='function' then return end
  local newWorker=g_WorkerBase.NewWorker
  replace(g_WorkerBase,'NewWorker',function(name,...)
    local worker=newWorker(name,...)
    if name=='AchievementWorker' then
      local oldMeta=getmetatable(worker) or {}
      local meta={}
      for key,value in pairs(oldMeta) do
        if type(key)=='string' and key:sub(1,2)=='__' then meta[key]=value end
      end
      meta.__index=oldMeta.__index or oldMeta
      meta.__newindex=function(self,key,value)
        if key=='OnStart' and type(value)=='function' then
          local onStart=value
          value=function(self,...)
            A.install_achievement_list()
            return onStart(self,...)
          end
        end
        rawset(self,key,value)
      end
      setmetatable(worker,meta)
    end
    return worker
  end)
  A.achievementFactoryHook=true
end
A.install_achievement_worker_factory()
if LuaTimer and LuaTimer.Add then
  A.achievementInstallTimer=LuaTimer.Add(0,100,function()
    A.install_achievement_worker_factory()
    A.install_achievement_list()
    if A.achievementFactoryHook and A.achievementList then
      A.achievementInstallTimer=nil
      return false
    end
    return true
  end)
end
-- END LOCAL ACHIEVEMENT LIST
-- BEGIN LOCAL WORLD TRANSFER
-- The server authorizes ID290; the original VerifyOpt sends the authorized
-- ID2 login on the same socket. Preserve that native second step.
local oldVerify=g_MainRole.VerifyOpt
local function localVerify(o)
  if not A.is_compat_server() then return oldVerify(o) end
  if o and o.errorid==g_share.Error_OK then
    -- Clear a stale prior-transfer guard. The original handler sets it again
    -- only after this verification's ID2 request is actually emitted.
    g_MainRole.SendChangeLine=false
  end
  return oldVerify(o)
end
replace(g_MainRole,'VerifyOpt',localVerify)
if g_MsgHandle and g_msg and g_msg.MSG_TRANSFER_VERIFY then
  replace(g_MsgHandle,g_msg.MSG_TRANSFER_VERIFY,localVerify)
end
-- END LOCAL WORLD TRANSFER
-- Activity dates/prices come from the same committed native projection that
-- the service uses for settlement. Original rows remain immutable.
A.activityInfo={}
local function activityCopy(value)
  local copy={};for k,v in pairs(value or {}) do copy[k]=v end;return copy
end
function A.install_activities()
  if not A.is_compat_server() or not g_data or not g_MsgHandle then return end
  if not A.activityFind and type(g_data.find_activity)=='function' then
    local original=g_data.find_activity
    A.activityFind=function(id)
      local value=original(id)
      if not value or not A.is_compat_server() then return value end
      local meta=A.activityInfo[tonumber(id)]
      if not meta then return value end
      local copy=activityCopy(value)
      copy.starttime=meta.starts or value.starttime
      copy.endtime=meta.ends or value.endtime
      if meta.ends and meta.ends>0 then copy.keeptime=-1;copy.control_showtime=2 end
      if meta.free~=nil then copy.freetime=meta.free end
      if meta.single~=nil then
        copy.onepay={type=1,pay=meta.single};copy.pay={}
        for i,row in ipairs(value.pay or {}) do local c=activityCopy(row);if c[1]==1 then c[2]=meta.single end;copy.pay[i]=c end
      end
      if meta.multi~=nil then
        copy.tenpay={type=2,pay=meta.multi};copy.pay=copy.pay or {}
        if copy.pay==value.pay then local all={};for i,row in ipairs(value.pay or {}) do all[i]=activityCopy(row) end;copy.pay=all end
        for _,row in ipairs(copy.pay) do if row[1]==2 then row[2]=meta.multi end end
      end
      return copy
    end
    replace(g_data,'find_activity',A.activityFind)
  end
  if not A.activityBoxFind and type(g_data.find_activity_gachabox)=='function' then
    local original=g_data.find_activity_gachabox
    A.activityBoxFind=function(id)
      local value=original(id)
      if not value or not A.is_compat_server() then return value end
      local worker=ActivityWorker;local meta=worker and A.activityInfo[tonumber(worker.CurrActivityID)]
      local price=meta and meta.boxPrices and meta.boxPrices[tonumber(id)]
      if price==nil then return value end
      local copy=activityCopy(value);copy.unit_price=price;return copy
    end
    replace(g_data,'find_activity_gachabox',A.activityBoxFind)
  end
  local receive=g_MsgHandle[376]
  if type(receive)=='function' and receive~=A.activityReceive then
    local original=receive
    A.activityReceive=function(o)
      if A.is_compat_server() and o then
        if tonumber(o.synchtype)==1 then
          A.activityInfo={}
          if g_ModActivity then g_ModActivity.AllTypes={};g_ModActivity.RedPointShow={} end
          local worker=ActivityWorker
          if worker and worker.typeholder and g_IsReal(worker.go) then
            worker.typeholder:Clear();worker.curTyppeCells={};worker.curRedObjs={};worker.sortIndex=-1;worker.curSelectType=-1
          end
        end
        for _,info in ipairs(o.activitys or {}) do
          local meta={boxPrices={},weights={},previews={}}
          local previewRows={}
          for _,entry in ipairs(info.activityattri or {}) do
            local key,value=tonumber(entry.id),tonumber(entry.value)
            if key==900000001 then meta.starts=value elseif key==900000002 then meta.ends=value
            elseif key==900000003 then meta.free=value elseif key==900000011 then meta.single=value
            elseif key==900000012 then meta.multi=value elseif key==900000021 then meta.mandatory=value==1
            elseif key and key>900000100 and key<=900000104 then meta.boxPrices[key-900000100]=value
            elseif key and key>910000000 and key<920000000 then meta.weights[key-910000000]=value
            elseif key and key>=920000010 and key<921000000 then
              local index=math.floor((key-920000000)/10);local part=(key-920000000)%10
              previewRows[index]=previewRows[index] or {};previewRows[index][part]=value
            end
          end
          for _,row in pairs(previewRows) do
            local key=tostring(row[0])..':'..tostring(row[1])..':'..tostring(row[2])
            meta.previews[key]=meta.previews[key] or {};table.insert(meta.previews[key],{tid=row[3],count=row[4],requirement=row[5],bound=row[6]==1})
          end
          A.activityInfo[tonumber(info.id)]=meta
        end
        if g_ModActivity then
          if tonumber(o.synchtype)==1 then g_ModActivity.Infos={};g_ModActivity.TotleOnlines={};g_ModActivity.Prays={} end
          for _,info in ipairs(o.activitys or {}) do
            g_ModActivity.Infos[info.id]=info
            local definition=g_data.find_activity(info.id)
            if definition then
              if definition.activity_type==g_share.Activity_Type_Total_OnlineTime then g_ModActivity.TotleOnlines[info.id]=info
              elseif definition.activity_type==g_share.Activity_Type_Total_Pray then g_ModActivity.Prays[info.id]=info end
              if tonumber(o.synchtype)==g_msgfmt.mf_synch_activity_synch_add then
                local index=info.id*g_activitytype[3]
                if not g_ModActivity.AllTypes[index] then g_ModActivity.AllTypes[index]=index;g_PushEvent(g_EventID.Event_ActivityRed,true) end
              end
            end
          end
          g_ModActivity.RedPointShow={}
          g_ModActivity.NeedShowRed=g_ModActivityMainFormRedPointCheck()
          -- Deliver this state to the native activity UI without a returner HTTP request.
          if ActivityWorker and type(ActivityWorker.ActivityOnSynch)=='function' then
            ActivityWorker:ActivityOnSynch(nil,o)
            -- Native update(2) only refreshes order tasks. Other open panels
            -- must consume the just-committed activity state as well.
            if tonumber(o.synchtype)==2 then
              local w=ActivityWorker
              local selected=tonumber(w.curInfoid or (w.CuractivityInfo and w.CuractivityInfo.id))
              for _,info in ipairs(o.activitys or {}) do
                local definition=g_data.find_activity(info.id)
                local kind=definition and tonumber(definition.activity_type)
                if tonumber(info.id)==selected and (kind==4 or kind==9 or kind==12 or kind==14 or kind==15)
                  and not w.isDrawing and not w.ShowingEffect and type(w.ShowCurServerDataInfo)=='function' then
                  w:ShowCurServerDataInfo(3,info,false)
                end
              end
            end
          end
          return true
        end
      end
      return original(o)
    end
    replace(g_MsgHandle,376,A.activityReceive)
  end
  local worker=ActivityWorker
  if worker and type(worker.GetHasTheCurrentActivityEnded)=='function' and worker.GetHasTheCurrentActivityEnded~=A.activityEnd then
    local original=worker.GetHasTheCurrentActivityEnded
    A.activityEnd=function(self,...)
      local info=self.CuractivityInfo;local meta=info and A.activityInfo[tonumber(info.id)]
      if A.is_compat_server() and meta and meta.mandatory then return false end
      return original(self,...)
    end
    replace(worker,'GetHasTheCurrentActivityEnded',A.activityEnd)
  end
end
A.install_activities()
local function activityMeta()
  local w=ActivityWorker
  local id=w and (w.CurrActivityID or (w.CuractivityInfo and w.CuractivityInfo.id) or w.curInfoid)
  return id and A.activityInfo[tonumber(id)]
end
local function activityPreview(kind,id,aux)
  local key=tostring(kind)..':'..tostring(id)..':'..tostring(aux or 0)
  local current=activityMeta()
  if current and current.previews then return current.previews[key] end
  for _,meta in pairs(A.activityInfo or {}) do if meta.previews and meta.previews[key] then return meta.previews[key] end end
end
local function activityPreviewInstall()
  if not g_data or not A.is_compat_server() then return end
  A.activityPreviewFind=A.activityPreviewFind or {}
  for _,name in ipairs({'activity_draw','activity_task','activity_staytime','activity_month','activity_wheel','activity_gachabox'}) do
    local key='find_'..name
    if not A.activityPreviewFind[key] and type(g_data[key])=='function' then
      local original=g_data[key];local tableName=name
      local wrapper=function(id)
        local value=original(id)
        if not value or not A.is_compat_server() then return value end
        local copy=activityCopy(value)
        if tableName=='activity_draw' then
          local award=activityPreview(4,id,0)
          if award then copy.award={tid=award[1].tid,count=award[1].count} end
          local meta=activityMeta();local worker=ActivityWorker;local definition=worker and g_data.activity and g_data.activity[tonumber(worker.CurrActivityID)]
          if meta and definition and g_data.activity_draw then
            local sum=0;local weight=0
            for _,drawId in ipairs((definition[9] or {})[1] or {}) do
              local raw=g_data.activity_draw[drawId];local n=meta.weights[drawId]
              if n==nil then n=raw and tonumber(raw[4]) or 0 end
              sum=sum+n;if tonumber(drawId)==tonumber(id) then weight=n end
            end
            if sum>0 then copy.quality=activityCopy(value.quality or {});copy.quality.rate=weight/sum*10000 end
          end
        elseif tableName=='activity_task' or tableName=='activity_staytime' then
          local awards=activityPreview(3,id,0)
          if awards then
            if tableName=='activity_task' then copy.award={};for i,item in ipairs(awards) do copy.award[i]={id=item.tid,count=item.count} end
            else copy.award={tid=awards[1].tid,count=awards[1].count} end
            if awards[1].requirement and awards[1].requirement>=0 then
              if tableName=='activity_task' then copy.task=activityCopy(value.task);copy.task.count=awards[1].requirement
              else copy.staytime=activityCopy(value.staytime);copy.staytime.time=awards[1].requirement end
            end
          end
        elseif tableName=='activity_month' then
          for kind,field in pairs({[1]='achievement',[2]='award'}) do
            copy[field]={};for i,row in ipairs(value[field] or {}) do local c=activityCopy(row);local award=activityPreview(kind,row.day,0);if award then c.itemtid=award[1].tid;c.count=award[1].count end;copy[field][i]=c end
          end
        elseif tableName=='activity_wheel' then
          for kind,field in pairs({[1]='item_award',[2]='chips_award'}) do
            copy[field]={};for i,row in ipairs(value[field] or {}) do local c=activityCopy(row);local award=activityPreview(5,id,row[1]*10+kind);if award then if kind==1 then c[2]=award[1].tid;c[3]=award[1].count else c[2]=award[1].count end end;copy[field][i]=c end
          end
        elseif tableName=='activity_gachabox' then
          copy.item={};for i,row in ipairs(value.item or {}) do local c=activityCopy(row);local award=activityPreview(6,tonumber(id)*1000+row[1],0);if award then c[2]=award[1].tid;c[3]=award[1].count end;copy.item[i]=c end
        end
        return copy
      end
      A.activityPreviewFind[key]=wrapper;replace(g_data,key,wrapper)
    end
  end
end
-- Native map markers converted by mapbase's 0.1px/m, 2000px map.
-- Local area dimensions match tradeNpc_60; server independently checks them.
A.tradingAreas={{7509,25,8288},{6236,25,14169.5},{12781,25,12228}}
-- Exact current management trading geometry, not old map-icon centers.
A.worldEditorTradingPolicy={enabled=true,zones={{line=0,low=-2147483648,high=2147483647,shape={kind="Polygon",radius=0,points={{75177,82987},{75178,82701},{75179,82450},{75188,82429},{75209,82420},{75789,82422},{75810,82431},{75819,82452},{75817,82990},{75808,83011},{75787,83020},{75207,83017},{75186,83008}}},cuts={}},{line=0,low=-2147483648,high=2147483647,shape={kind="Polygon",radius=0,points={{127104,122630},{127113,122609},{127134,122600},{127714,122597},{127735,122606},{127744,122627},{127746,123165},{127737,123186},{127716,123195},{127136,123197},{127115,123188},{127106,123167},{127105,122916}}},cuts={}},{line=0,low=-2147483648,high=2147483647,shape={kind="Polygon",radius=0,points={{61703,141962},{61712,141941},{61733,141932},{62313,141925},{62334,141934},{62343,141955},{62346,142207},{62349,142493},{62340,142514},{62319,142523},{61739,142529},{61718,142520},{61709,142499}}},cuts={}},{line=0,low=185,high=345,shape={kind="Polygon",radius=0,points={{127163,122644},{127663,122644},{127663,123144},{127163,123144}}},cuts={}},{line=0,low=498,high=898,shape={kind="Polygon",radius=0,points={{48431,73698},{49631,73698},{49631,74898},{48431,74898}}},cuts={}},{line=0,low=181,high=341,shape={kind="Polygon",radius=0,points={{75229,82467},{75729,82467},{75729,82967},{75229,82967}}},cuts={}},{line=0,low=182,high=342,shape={kind="Polygon",radius=0,points={{61801,141978},{62301,141978},{62301,142478},{61801,142478}}},cuts={}}}}

function A.install_market()
  activityPreviewInstall()
  if not A.is_compat_server() or not g_MainRole or not g_MainRole.isRoleLogin
    or g_MainRole.IsLoading or g_IsNull(g_MainRole.MainRoleTrans) then return end
  local inside=false
  if tonumber(g_MainRole.LandID)==1 then
    local pos=g_ServerShiftPosV3(g_MainRole.MainRoleTrans.position)
    for _,area in ipairs(A.tradingAreas) do
      if math.abs(pos.x-area[1])<=25 and math.abs(pos.y-area[2])<=8 and math.abs(pos.z-area[3])<=25 then inside=true;break end
    end
  end
  -- NEXT WORLD TRADING POLICY OVERRIDE
  if A.worldEditorTradingContains then local insideTemplate=A.worldEditorTradingContains();if insideTemplate~=nil then inside=insideTemplate end end
  if not (tonumber(g_MainRole.familyTradeNpcPid) and tonumber(g_MainRole.familyTradeNpcPid)>0) then
    g_MainRole.IsInTradingArea=inside
  end
  if A.marketInside and not inside then
    IronU.DestroyWorker('AuctionWorker');IronU.DestroyWorker('AuctionCoinWorker');IronU.DestroyWorker('AuctionNoteWorker')
  end
  A.marketInside=inside
  if not A.marketRefreshCoins and type(g_RoleCoinExChange)=='function' then
    local refresh=g_RoleCoinExChange
    A.marketRefreshCoins=function()
      if not A.is_compat_server() then return refresh() end
      if A.marketRefreshPending then return end
      A.marketRefreshPending=true
      LuaTimer.Add(100,function()
        A.marketRefreshPending=false
        if A.is_compat_server() then refresh() end
        return false
      end)
    end
    replace(_G,'g_RoleCoinExChange',A.marketRefreshCoins)
  end
  if g_ModAuction and not A.marketDeposit then
    A.marketDeposit=function()
      local worker=AuctionCoinWorker
      local count=worker and tonumber(worker.changeRoleCoinCount)
      if not count or count<1 or count>999999 or count~=math.floor(count) then return end
      local message=g_msgfmt:mf_client_exchange_webcoin();message:set_id(-count)
      g_SendMsg(g_msg.MSG_EXCHANGE_WEBCOIN,message)
    end
    replace(g_ModAuction,'RequestCheckKey',A.marketDeposit)
  end
  if g_MsgHandle and g_MsgHandle[327]~=A.marketCurrencyReceive then
    local original=g_MsgHandle[327]
    A.marketCurrencyReceive=function(o)
      local worker=AuctionCoinWorker
      if worker then
        for _,name in ipairs({'AuctionSpNet','DianQuanSpNet'}) do if g_IsReal(worker[name]) then worker[name]:SetActive(false) end end
        for _,name in ipairs({'AuctionBtnOK','DianQuanBtnOK'}) do if g_IsReal(worker[name]) then worker[name]:SetActive(true) end end
        if g_IsReal(worker.go) then
          for _,path in ipairs({'PanelAuction/BtnNet','PanelDianQuan/BtnNet','PanelAuction/SpNet','PanelDianQuan/SpNet'}) do
            local node=worker.go.transform:Find(path);if g_IsReal(node) then node.gameObject:SetActive(false) end
          end
          for _,path in ipairs({'PanelAuction/BtnOK','PanelDianQuan/BtnOK'}) do
            local node=worker.go.transform:Find(path);if g_IsReal(node) then node.gameObject:SetActive(true) end
          end
        end
      end
      if o and tonumber(o.errorid)==1 and g_RoleCoinExChange then g_RoleCoinExChange() end
      if original then return original(o) end
      return true
    end
    replace(g_MsgHandle,327,A.marketCurrencyReceive)
  end
end
function A.install_family_entry()
  if not A.is_compat_server() or not FamilyWorker or g_IsNull(FamilyWorker.go)
    or FamilyWorker.go==A.familyEntryObject then return end
  local w=FamilyWorker
  local btn=w:Find('PanelFamily/NoFamilyPanel/BaseBtns/BtnCreate')
  if g_IsNull(btn) then return end
  w:SetOnClick(btn,function()
    if g_MainRole.FamilyID>0 then g_ShowError(g_share.Error_Family_Have);return end
    if g_MainRole.Level<g_data.find_params(g_share.Param_CreateFamily_Level or 186) then
      g_ShowError(g_share.Error_Family_CreateLevelLimit);return
    end
    IronU.StartWorker('FamilyCreatWorker')
  end)
  A.familyEntryObject=w.go
end
-- BEGIN LOCAL PET LIFECYCLE
-- Original empty183 leaves targetID/ServantTarget untouched. End the old
-- attack through OnAttackOver and reuse the NPC/pathfinder when retargeting.


-- Pet effect ownership v2: private descriptors contain no foreign visuals or hidden damage.
function A.install_pet_owned_buffs()
 local records={
[90720014]={5000,0,{{5,534,1500,0}},4,1},
[90720044]={5000,0,{{5,526,5,0},{5,527,5,0}},4,1},
[90720076]={5000,0,{{5,526,5,0},{5,527,5,0}},4,1},
[90720109]={5000,0,{{5,0,0,100}},4,1},
[90720139]={5000,0,{{5,512,0,100}},4,1},
[90720169]={5000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90720202]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90720228]={8000,1,{},4,1},
[90720263]={5000,1,{{5,512,0,-200}},4,1},
[90720296]={5000,1,{{5,504,0,-100}},4,1},
[90720328]={5000,1,{{5,504,0,-100}},4,1},
[90720358]={8000,1,{},4,1},
[90720485]={5000,1,{},4,1},
[90720517]={5000,1,{},4,1},
[90720548]={5000,1,{},4,1},
[90720580]={5000,1,{},4,1},
[90720650]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90720653]={5000,0,{{5,0,0,100}},4,1},
[90720682]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90720685]={5000,0,{{5,0,0,100}},4,1},
[90720707]={5000,1,{{36,-1,-1,3000}},4,1},
[90720739]={5000,1,{{36,-1,-1,3000}},4,1},
[90720772]={8000,1,{},4,1},
[90720773]={8000,1,{},4,1},
[90720804]={8000,1,{},4,1},
[90720805]={8000,1,{},4,1},
[90720840]={5000,1,{{5,504,0,-100}},4,1},
[90720865]={5000,1,{{71,-1,-1,3000}},4,1},
[90720869]={5000,1,{},4,1},
[90720897]={5000,1,{{71,-1,-1,3000}},4,1},
[90720901]={5000,1,{},4,1},
[90720965]={5000,1,{},4,1},
[90720968]={5000,1,{{5,504,0,-100}},4,1},
[90721001]={5000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90721003]={5000,0,{{5,512,0,100}},4,1},
[90721033]={5000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90721035]={5000,0,{{5,512,0,100}},4,1},
[90721195]={5000,0,{{5,512,0,100}},4,1},
[90721227]={5000,0,{{5,512,0,100}},4,1},
[90721476]={8000,1,{},4,1},
[90721509]={5000,1,{},4,1},
[90721511]={5000,1,{{5,512,0,-200}},4,1},
[90721708]={5000,0,{{5,526,5,0},{5,527,5,0}},4,1},
[90721740]={5000,0,{{5,526,5,0},{5,527,5,0}},4,1},
[90721988]={8000,1,{},4,1},
[90722021]={5000,1,{},4,1},
[90722024]={5000,1,{{5,504,0,-100}},4,1},
[90722051]={5000,1,{{36,-1,-1,3000}},4,1},
[90722059]={5000,0,{{5,512,0,100}},4,1},
[90722116]={5000,1,{},4,1},
[90722148]={5000,1,{},4,1},
[90722180]={5000,1,{},4,1},
[90722187]={5000,0,{{5,512,0,100}},4,1},
[90722212]={5000,1,{},4,1},
[90722219]={5000,0,{{5,512,0,100}},4,1},
[90722244]={5000,1,{},4,1},
[90722251]={5000,0,{{5,512,0,100}},4,1},
[90722279]={5000,1,{{5,512,0,-200}},4,1},
[90722507]={5000,0,{{5,512,0,100}},4,1},
[90722539]={5000,0,{{5,512,0,100}},4,1},
[90722570]={3000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90722602]={3000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90722886]={5000,1,{},4,1},
[90722895]={5000,1,{},4,1},
[90722920]={5000,1,{{5,504,0,-100}},4,1},
[90723136]={3000,1,{{68,-1,-1,3000}},4,1},
[90723168]={5000,1,{{68,-1,-1,3000}},4,1},
[90723200]={5000,1,{{68,-1,-1,3000}},4,1},
[90723425]={5000,1,{{71,-1,-1,3000}},4,1},
[90723568]={5000,1,{{5,504,0,-100}},4,1},
[90723592]={8000,1,{{5,504,0,-100}},4,1},
[90723600]={8000,1,{{5,504,0,-100}},4,1},
[90723629]={5000,0,{{5,0,0,100}},4,1},
[90723785]={5000,0,{{5,209,0,100},{5,325,0,100}},4,1},
[90723817]={5000,0,{{5,209,0,100},{5,325,0,100}},4,1},
[90723849]={5000,0,{{5,209,0,100},{5,325,0,100}},4,1},
[90723913]={5000,0,{{5,209,0,100},{5,325,0,100}},4,1},
[90723945]={5000,0,{{5,209,0,100},{5,325,0,100}},4,1},
[90723977]={5000,0,{{5,209,0,100},{5,325,0,100}},4,1},
[90724033]={5000,1,{{71,-1,-1,3000}},4,1},
[90724047]={5000,1,{},4,1},
[90724065]={5000,1,{{71,-1,-1,3000}},4,1},
[90724079]={5000,1,{},4,1},
[90724097]={5000,1,{{71,-1,-1,3000}},4,1},
[90724111]={5000,1,{},4,1},
[90724128]={5000,1,{{68,-1,-1,3000}},4,1},
[90724129]={5000,1,{{71,-1,-1,3000}},4,1},
[90724130]={5000,1,{{73,-1,-1,3000}},4,1},
[90724131]={5000,1,{{36,-1,-1,3000}},4,1},
[90724133]={5000,1,{},4,1},
[90724160]={5000,1,{{68,-1,-1,3000}},4,1},
[90724161]={5000,1,{{71,-1,-1,3000}},4,1},
[90724162]={5000,1,{{73,-1,-1,3000}},4,1},
[90724163]={5000,1,{{36,-1,-1,3000}},4,1},
[90724165]={5000,1,{},4,1},
[90724192]={5000,1,{{68,-1,-1,3000}},4,1},
[90724193]={5000,1,{{71,-1,-1,3000}},4,1},
[90724194]={5000,1,{{73,-1,-1,3000}},4,1},
[90724195]={5000,1,{{36,-1,-1,3000}},4,1},
[90724197]={5000,1,{},4,1},
[90724389]={5000,1,{},4,1},
[90724464]={5000,1,{{5,504,0,-100}},4,1},
[90724480]={5000,1,{{68,-1,-1,3000}},4,1},
[90724512]={5000,1,{{68,-1,-1,3000}},4,1},
[90724585]={5000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90724588]={5000,0,{{5,526,5,0},{5,527,5,0}},4,1},
[90724614]={5000,1,{},4,1},
[90724648]={5000,1,{{5,504,0,-100}},4,1},
[90724680]={5000,1,{{5,504,0,-100}},4,1},
[90724710]={5000,1,{},4,1},
[90724712]={5000,1,{{5,504,0,-100}},4,1},
[90724774]={5000,1,{},4,1},
[90724816]={5000,1,{{5,504,0,-100}},4,1},
[90724838]={5000,1,{},4,1},
[90724841]={5000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90724842]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90724880]={5000,1,{{5,504,0,-100}},4,1},
[90724898]={8000,1,{{73,-1,-1,3000}},4,1},
[90724930]={8000,1,{{73,-1,-1,3000}},4,1},
[90724962]={8000,1,{{73,-1,-1,3000}},4,1},
[90725002]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90725034]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90725066]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90725096]={8000,1,{{5,504,0,-100}},4,1},
[90725099]={8000,0,{{5,512,0,100}},4,1},
[90725128]={8000,1,{{5,504,0,-100}},4,1},
[90725131]={8000,0,{{5,512,0,100}},4,1},
[90725160]={8000,1,{{5,504,0,-100}},4,1},
[90725163]={8000,0,{{5,512,0,100}},4,1},
[90725192]={8000,1,{{5,504,0,-100}},4,1},
[90725195]={8000,0,{{5,512,0,100}},4,1},
[90725257]={5000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90725258]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90725359]={5000,1,{},4,1},
[90725472]={5000,1,{{68,-1,-1,3000}},4,1},
[90725515]={5000,0,{{5,512,0,100}},4,1},
[90725520]={5000,1,{{5,504,0,-100}},4,1},
[90725547]={5000,0,{{5,512,0,100}},4,1},
[90725552]={5000,1,{{5,504,0,-100}},4,1},
[90725576]={8000,1,{{5,504,0,-100}},4,1},
[90725584]={8000,1,{{5,504,0,-100}},4,1},
[90725608]={8000,1,{{5,504,0,-100}},4,1},
[90725616]={8000,1,{{5,504,0,-100}},4,1},
[90726048]={5000,1,{{68,-1,-1,3000}},4,1},
[90726080]={5000,1,{{68,-1,-1,3000}},4,1},
[90726183]={5000,1,{{5,512,0,-200}},4,1},
[90726464]={5000,1,{{68,-1,-1,3000}},4,1},
[90726539]={5000,0,{{5,512,0,100}},4,1},
[90726565]={5000,1,{},4,4},
[90726597]={5000,1,{},4,4},
[90726629]={5000,1,{},4,4},
[90726657]={3000,1,{{71,-1,-1,3000}},4,1},
[90726661]={3000,1,{},4,1},
[90726689]={5000,1,{{71,-1,-1,3000}},4,1},
[90726693]={5000,1,{},4,1},
[90726721]={5000,1,{{71,-1,-1,3000}},4,1},
[90726725]={5000,1,{},4,1},
[90726760]={5000,1,{{5,504,0,-100}},4,1},
[90726792]={5000,1,{{5,504,0,-100}},4,1},
[90726824]={5000,1,{{5,504,0,-100}},4,1},
[90726856]={5000,1,{{5,504,0,-100}},4,1},
[90726885]={5000,1,{},4,1},
[90727024]={5000,1,{{5,504,0,-100}},4,1},
[90727044]={5000,1,{},4,1},
[90727072]={5000,1,{{68,-1,-1,3000}},4,1},
[90727076]={5000,1,{},4,1},
[90727147]={5000,0,{{5,512,0,100}},4,1},
[90727175]={5000,1,{{5,512,0,-200}},4,1},
[90727264]={5000,1,{{68,-1,-1,3000}},4,1},
[90727296]={5000,1,{{68,-1,-1,3000}},4,1},
[90727328]={5000,1,{{68,-1,-1,3000}},4,1},
[90727370]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90727402]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90727434]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90727472]={5000,1,{{5,504,0,-100}},4,1},
[90727488]={5000,1,{{68,-1,-1,3000}},4,1},
[90727535]={5000,1,{},4,1},
[90727567]={5000,1,{},4,1},
[90727591]={5000,1,{{5,512,0,-200}},4,1},
[90727617]={5000,1,{{71,-1,-1,3000}},4,1},
[90727648]={5000,1,{{68,-1,-1,3000}},4,1},
[90727691]={5000,0,{{5,512,0,100}},4,1},
[90727723]={5000,0,{{5,512,0,100}},4,1},
[90727755]={5000,0,{{5,512,0,100}},4,1},
[90728075]={5000,0,{{5,512,0,100}},4,1},
[90728107]={5000,0,{{5,512,0,100}},4,1},
[90728139]={5000,0,{{5,512,0,100}},4,1},
[90728160]={5000,1,{{68,-1,-1,3000}},4,1},
[90728234]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90728238]={5000,0,{{5,534,1500,0}},4,1},
[90728266]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90728270]={5000,0,{{5,534,1500,0}},4,1},
[90728327]={5000,1,{{5,512,0,-200}},4,1},
[90728359]={5000,1,{{5,512,0,-200}},4,5},
[90728391]={5000,1,{{5,512,0,-200}},4,5},
[90728486]={5000,1,{},4,1},
[90728496]={5000,1,{{5,504,0,-100}},4,1},
[90728516]={5000,1,{},4,1},
[90728580]={3000,1,{},4,1},
[90728586]={3000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90728717]={5000,0,{{5,0,0,100}},4,1},
[90728749]={5000,0,{{5,0,0,100}},4,1},
[90728781]={5000,0,{{5,0,0,100}},4,1},
[90728813]={5000,0,{{5,0,0,100}},4,1},
[90729128]={500,1,{{5,504,0,-100}},4,1},
[90729160]={700,1,{{5,504,0,-100}},4,1},
[90729192]={900,1,{{5,504,0,-100}},4,1},
[90729224]={1200,1,{{5,504,0,-100}},4,1},
[90729291]={5000,0,{{5,512,0,100}},4,1},
[90729323]={5000,0,{{5,512,0,100}},4,1},
[90729355]={5000,0,{{5,512,0,100}},4,1},
[90729492]={5000,0,{{5,317,13,0}},4,1},
[90729524]={5000,0,{{5,317,25,0}},4,1},
[90729556]={5000,0,{{5,317,50,0}},4,1},
[90729588]={5000,0,{{5,317,50,0}},4,1},
[90730156]={5000,0,{{5,526,5,0},{5,527,5,0}},4,1},
[90730281]={5000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90730283]={5000,0,{{5,512,0,100}},4,1},
[90730346]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90730379]={5000,0,{{5,512,0,100}},4,1},
[90730401]={1500,1,{{71,-1,-1,1500}},4,1},
[90730403]={1500,1,{{36,-1,-1,1500}},4,1},
[90730435]={5000,1,{{36,-1,-1,3000}},4,1},
[90730464]={5000,1,{{68,-1,-1,3000}},4,1},
[90730465]={5000,1,{{71,-1,-1,3000}},4,1},
[90730505]={5000,0,{{5,500,0,100},{5,501,0,100}},4,4},
[90730537]={5000,0,{{5,500,0,100},{5,501,0,100}},4,4},
[90730569]={5000,0,{{5,500,0,100},{5,501,0,100}},4,4},
[90730601]={5000,0,{{5,500,0,100},{5,501,0,100}},4,4},
[90730634]={3000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90730666]={3000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90730698]={3000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90730720]={5000,1,{{68,-1,-1,3000}},4,1},
[90730727]={5000,1,{{5,512,0,-200}},4,1},
[90730752]={5000,1,{{68,-1,-1,3000}},4,1},
[90730759]={5000,1,{{5,512,0,-200}},4,1},
[90730784]={5000,1,{{68,-1,-1,3000}},4,1},
[90730791]={5000,1,{{5,512,0,-200}},4,1},
[90730816]={5000,1,{{68,-1,-1,3000}},4,1},
[90730823]={5000,1,{{5,512,0,-200}},4,1},
[90730912]={5000,1,{{68,-1,-1,3000}},4,1},
[90730985]={5000,0,{{5,209,0,100},{5,325,0,100}},4,1},
[90730986]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90731017]={5000,0,{{5,209,0,100},{5,325,0,100}},4,1},
[90731018]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90731049]={5000,0,{{5,209,0,100},{5,325,0,100}},4,1},
[90731050]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90731080]={5000,1,{{5,504,0,-100}},4,1},
[90731144]={5000,1,{{5,504,0,-100}},4,1},
[90731176]={5000,1,{{5,504,0,-100}},4,1},
[90731200]={5000,1,{{68,-1,-1,3000}},4,1},
[90731201]={5000,1,{{71,-1,-1,3000}},4,1},
[90731207]={5000,1,{{5,512,0,-200}},4,1},
[90731242]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,3},
[90731264]={5000,1,{{68,-1,-1,3000}},4,1},
[90731305]={8000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90731368]={8000,1,{{5,504,0,-100}},4,10},
[90731369]={8000,0,{{5,500,0,100},{5,501,0,100}},4,10},
[90731370]={8000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,10},
[90731396]={5000,1,{},4,1},
[90731399]={5000,1,{{5,512,0,-200}},4,1},
[90731463]={5000,1,{{5,512,0,-200}},4,1},
[90731565]={5000,0,{{5,0,0,100}},4,1},
[90731566]={5000,0,{{5,534,1500,0}},4,1},
[90731657]={3000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90731658]={3000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90731689]={3000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90731690]={3000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90731721]={3000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90731722]={3000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90732001]={2000,1,{{71,-1,-1,2000}},4,1},
[90732032]={1500,1,{{68,-1,-1,1500}},4,1},
[90732103]={5000,1,{{5,512,0,-200}},4,1},
[90732164]={8000,1,{},4,5},
[90732196]={5000,1,{},4,1},
[90732427]={5000,0,{{5,512,0,100}},4,1},
[90732459]={5000,0,{{5,512,0,100}},4,1},
[90732491]={5000,0,{{5,512,0,100}},4,1},
[90732549]={5000,1,{},4,1},
[90732551]={5000,1,{{5,512,0,-200}},4,1},
[90732552]={5000,1,{{5,504,0,-100}},4,1},
[90732560]={5000,1,{{5,504,0,-100}},4,1},
[90732581]={5000,1,{},4,1},
[90732583]={5000,1,{{5,512,0,-200}},4,1},
[90732584]={5000,1,{{5,504,0,-100}},4,1},
[90732592]={5000,1,{{5,504,0,-100}},4,1},
[90732613]={5000,1,{},4,1},
[90732615]={5000,1,{{5,512,0,-200}},4,1},
[90732616]={5000,1,{{5,504,0,-100}},4,1},
[90732624]={5000,1,{{5,504,0,-100}},4,1},
[90732650]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90732653]={5000,0,{{5,0,0,100}},4,1},
[90732682]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90732685]={5000,0,{{5,0,0,100}},4,1},
[90732714]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90732717]={5000,0,{{5,0,0,100}},4,1},
[90732749]={3000,0,{{5,0,0,100}},4,1},
[90732752]={3000,1,{{5,504,0,-100}},4,1},
[90732781]={3000,0,{{5,0,0,100}},4,1},
[90732784]={3000,1,{{5,504,0,-100}},4,1},
[90732813]={3000,0,{{5,0,0,100}},4,1},
[90732816]={3000,1,{{5,504,0,-100}},4,1},
[90732845]={3000,0,{{5,0,0,100}},4,1},
[90732848]={3000,1,{{5,504,0,-100}},4,1},
[90732941]={5000,0,{{5,0,0,100}},4,1},
[90732993]={5000,1,{{71,-1,-1,3000}},4,1},
[90733060]={5000,1,{},4,1},
[90733088]={5000,1,{{68,-1,-1,3000}},4,1},
[90733193]={5000,0,{{5,209,0,100},{5,325,0,100}},4,1},
[90733229]={5000,0,{{5,0,0,100}},4,1},
[90733258]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90733290]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90733568]={5000,1,{{68,-1,-1,3000}},4,1},
[90733600]={5000,1,{{68,-1,-1,3000}},4,1},
[90733632]={5000,1,{{68,-1,-1,3000}},4,1},
[90733664]={3000,1,{{68,-1,-1,3000}},4,1},
[90733696]={3000,1,{{68,-1,-1,3000}},4,1},
[90733728]={5000,1,{{68,-1,-1,3000}},4,1},
[90733760]={3000,1,{{68,-1,-1,3000}},4,1},
[90733792]={3000,1,{{68,-1,-1,3000}},4,1},
[90733824]={3000,1,{{68,-1,-1,3000}},4,1},
[90733856]={3000,1,{{68,-1,-1,3000}},4,1},
[90733984]={3000,1,{{68,-1,-1,3000}},4,1},
[90734016]={5000,1,{{68,-1,-1,3000}},4,1},
[90734025]={5000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90734026]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90734029]={5000,0,{{5,0,0,100}},4,1},
[90734064]={5000,1,{{5,504,0,-100}},4,1},
[90734096]={5000,1,{{5,504,0,-100}},4,1},
[90734100]={5000,0,{{5,317,50,0}},4,1},
[90734101]={5000,0,{{5,357,50,0}},4,1},
[90734102]={5000,0,{{5,361,50,0}},4,1},
[90734122]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90734144]={5000,1,{{68,-1,-1,3000}},4,1},
[90734152]={5000,1,{{5,504,0,-100}},4,1},
[90734185]={5000,0,{{5,500,0,100},{5,501,0,100}},4,1},
[90734218]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90734250]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[90734282]={5000,0,{{5,504,0,100},{5,210,0,100},{5,326,0,100}},4,1},
[276346699]={5000,0,{{5,512,0,100}},4,1},
[276346923]={5000,0,{{5,512,0,100}},4,1},
[276355403]={5000,0,{{5,512,0,100}},4,1}
 }
 local old=g_data.find_buff
 local cache={}
 A.replace(g_data,'find_buff',function(id,...)
  local r=records[id]
  if not r then return old(id,...) end
  if cache[id] then return cache[id] end
  local b={id=id,name='',name_id=-1,icon='',time=r[1],is_debuff=r[2],last_effect_attr=r[3],trigger_effect_attr={},message_id=0,overlying_method=r[4],overlying_time_max=r[1],overlying_num_max=r[5],group_id=-1,priorty=0,delete_flags=1,is_show_icon=false,tips=0}
  for _,field in ipairs({'tps_effect_start_head','tps_effect_start_body','tps_effect_start_foot','tps_effect_last_head','tps_effect_last_body','tps_effect_last_foot','tps_effect_end_head','tps_effect_end_body','tps_effect_end_foot','fps_effect_start','fps_effect_last','fps_effect_end','tps_effect_start_pfx','tps_effect_last_pfx','tps_effect_end_pfx','tps_effect_start_weapon','tps_effect_last_weapon','tps_effect_end_weapon'}) do b[field]='' end
  cache[id]=b
  return b
 end)
end
A.install_pet_owned_buffs()
function A.install_pet_lifecycle()
  if A.petLifecycle or not g_NPC or not g_NPC.GetAI then return end
  local function ownerAirborne()
    local status=g_MainRole and g_MainRole.ClientStatus
    return status==900 or status==901 or status==928 or status==933 or status==934
  end
  local oldPetOpt=g_SendPetOptMsg
  if oldPetOpt then
    A.replace(_G,'g_SendPetOptMsg',function(pid,opt,iparam,sparam,tid,pettype,...)
      local record=g_ModPet and g_ModPet.Pets and g_ModPet.Pets[pid]
      local template=tid and g_data.find_pet(tid)
      local fight=pettype==g_share.Pet_Fight or record and record.type==g_share.Pet_Fight
        or template and template.pet_type==g_share.Pet_Fight
      if A.is_compat_server() and opt==g_msgfmt.mf_pet_opt_opt_summon_out and fight and ownerAirborne() then
        g_ShowError(19705)
        return
      end
      return oldPetOpt(pid,opt,iparam,sparam,tid,pettype,...)
    end)
  end
  local pet=g_NPC.GetAI('pet')
  if not pet then return end
  local function controlled(self)
    return A.is_compat_server() and self.masterid==g_MainRole.PID
  end
  -- g_NPC.GetAI('pet') returns the shared AI prototype in the original
  -- client.  The target/cast fields live on the active NPC instance, so a
  -- ServantTarget write must resolve that instance before releasing a stale
  -- cast.  Some client builds expose PetPID directly while others expose the
  -- server NPC PID as 1200000000 + PetPID; accept both forms.
  local function activePet()
    local pid=tonumber(g_MainRole.PetPID or -1) or -1
    if pid>0 and g_Object and g_Object.GetObj then
      local obj=g_Object.GetObj(pid)
      if obj and obj.masterid==g_MainRole.PID then return obj end
      obj=g_Object.GetObj(1200000000+pid)
      if obj and obj.masterid==g_MainRole.PID then return obj end
    end
    if pet and pet.masterid==g_MainRole.PID then return pet end
    return nil
  end
  local function release(self)
    self:OnAttackOver(false)
    self:SetTarget(-1)
    self.localCastDeadline=nil
    self.moveBlockTime=0
    self.localReturnSince=Time.realtimeSinceStartup
  end
  -- Keep observation on the actual instance; a changed hint does not cancel
  -- the native rule that a live enemy stays selected until a real exit.
  local function reconcileTargetChange(self)
    if not controlled(self) then return end
    local current=tonumber(self.targetID or -1) or -1
    self.localAdapterTargetID=current
  end
  -- MainPlayerWorker changes the servant hint on owner hits. Preserve an
  -- existing live target instead of releasing its cast on every owner hit.
  local oldSetServantTarget=g_NPC.SetServantTarget
  if oldSetServantTarget then
    A.replace(g_NPC,'SetServantTarget',function(id,...)
      id=tonumber(id) or -1
      local livePet=activePet()
      local current=livePet and tonumber(livePet.targetID or -1) or -1
      local target=current>0 and g_Object.GetObj(current) or nil
      -- Native pet:SetTarget retains a live enemy. A player's next hit is
      -- only an acquisition hint; it cannot cancel the current pet battle.
      if id>0 and current>0 and id~=current and target and target.status and target:IsAlive()
        and not g_NPC.IsInvincibleToNPC(target.status) and not g_NPC.IsSafeToNPC(target.status) then
        return oldSetServantTarget(current,...)
      end
      return oldSetServantTarget(id,...)
    end)
  end
  local oldForceCD=g_SkillUnit and g_SkillUnit.ForceSetSkillCD
  if oldForceCD then
    A.replace(g_SkillUnit,'ForceSetSkillCD',function(self,id,time,nexttime,...)
      if self._skills and nexttime and nexttime>0 then
        -- Native ForceSetSkillCD subtracts a rounded server second. Pet
        -- cooldown correction needs the existing precise server clock so a
        -- correction cannot repeatedly make the next cast half a second early.
        -- The same SkillUnit also controls hostile NPCs; their absolute351
        -- clock must use the same precision as pets and frame receipt times.
        nexttime=nexttime+g_MainRole.GetServerTime()-g_MainRole.GetServerTime(true)
      end
      return oldForceCD(self,id,time,nexttime,...)
    end)
  end
  local oldServerPos=pet.SetServerPos
  if oldServerPos then
    A.replace(pet,'SetServerPos',function(self,pos,force,...)
      -- ID12 keeps the owner as controller. The shipped pet method ignores
      -- non-forced server positions for its own controller, so explicitly
      -- apply this server correction through the original force path.
      return oldServerPos(self,pos,force or (controlled(self) and self:IsMyControl()),...)
    end)
  end
  local oldUse=pet.UseSkill
  local oldTargetTransform=pet.GetTargetTransform
  if oldTargetTransform then
    A.replace(pet,'GetTargetTransform',function(self,...)
      if controlled(self) and (self.skillType==g_share.SkillTarget_Master or self.skillType==g_share.SkillTarget_Friend)
        and l_IsReal(g_MainRole.MainRoleObj) and not g_MainRole.IsDead() then
        return g_MainRole.MainRoleTrans,g_PlayerColliderRadius,g_MainRole.Role.height,g_MainRole.Status
      end
      return oldTargetTransform(self,...)
    end)
  end
  if oldUse then
    A.replace(pet,'UseSkill',function(self,skill,...)
      if controlled(self) then
        -- A missing animation "over" callback must not lock the pet forever.
        -- Respect declared charge/combo time before ending a stale cast.
        self.localCastDeadline=Time.realtimeSinceStartup+
          math.max(3,(skill.charge_time or 0)+(skill.combo_time or 0)+1)
      end
      return oldUse(self,skill,...)
    end)
  end
  local oldThreat=pet.OnThreatsSynch
  A.replace(pet,'OnThreatsSynch',function(self,o)
    if controlled(self) then
      local target=o.forcepid or 0
      if target<=0 and #(o.value or {})==0 then
        g_NPC.SetServantTarget(-1)
        release(self)
      elseif target>0 and target~=self.targetID then
        release(self)
        g_NPC.SetServantTarget(target)
      end
    end
    -- A few shipped pet AI variants do not implement OnThreatsSynch.  The
    -- compatibility hook still has to acknowledge the hatred frame, but it
    -- must not call a nil original function and abort the NPC update loop.
    if oldThreat then
      return oldThreat(self,o)
    end
    return nil
  end)
  local oldStrategy=pet.MyControlStrategy
  A.replace(pet,'MyControlStrategy',function(self)
    if controlled(self) then
      if ownerAirborne() then
        if not self.localOwnerAirborne then release(self) end
        self.localOwnerAirborne=true
        -- Wait for authoritative recall; never reuse the owner's air position
        -- as either a ground recovery point or a follow destination.
        return
      end
      self.localOwnerAirborne=nil
      reconcileTargetChange(self)
      -- Mixed support/attack pets must be able to use a ready owner/friend
      -- skill while idle. The stock pet branch only checks skills with an
      -- enemy, although GetTargetTransform already supports the master.
      if (self.targetID or -1)<=0 and not self.isCastingSkill and self.skillUnit then
        local ready=self.skillUnit:GetReadySkill(g_CurrentTime)
        local skill=ready and g_data.find_skill(ready)
        if skill and (skill.target_type==g_share.SkillTarget_Master or skill.target_type==g_share.SkillTarget_Friend) then
          self:CheckUseSkill()
        end
      end
      local servantID=g_NPC.ServantTarget or -1
      local servant=g_Object.GetObj(servantID)
      local target=g_Object.GetObj(self.targetID)
      local maxDis=g_data.find_params(g_share.Param_Pet_SummonBack_Distance)
      local master=g_MainRole.MainRoleTrans
      local stunned=self.status.passive==g_share.Move_Status_Faint
        or self:GetBuffEffectStatus(g_share.Effect_PlayerFaint)
      -- MainPlayerWorker can change ServantTarget locally before an ID183
      -- hatred frame arrives. The original pet:SetTarget refuses to replace
      -- a live target, so end the old attack first and let the original
      -- strategy apply the new target during this same update.
      if servantID>0 and servantID~=self.targetID and target and target:IsAlive() then
        g_NPC.SetServantTarget(self.targetID)
      end
      if self.isCastingSkill and not stunned then
        self.localCastDeadline=self.localCastDeadline or Time.realtimeSinceStartup+3
        if Time.realtimeSinceStartup>self.localCastDeadline then release(self) end
      elseif not self.isCastingSkill then self.localCastDeadline=nil end
      local invalid=self.targetID>0 and (not target or not target:IsAlive())
      if not g_IsNull(master) and not g_IsNull(self.transform) then
        local ownerDis=(self.transform.position-master.position).sqrMagnitude
        if not ownerAirborne() and not stunned and (ownerDis>maxDis*maxDis or
          ((self.moveBlockTime or 0)>2 and ownerDis>25 and (self.targetID or -1)<=0
            and Time.realtimeSinceStartup-(self.localReturnSince or 0)>=2)) then
          -- Owner position is already a valid occupied world position. Reuse
          -- this NPC and upload the corrected transform through original AI.
          g_NPC.SetServantTarget(-1)
          release(self)
          self.transform.position=master.position
          self.moveBlockTime=0
          self:AddToSynchPosList()
        end
        if servant and not g_IsNull(servant.transform)
          and (servant.transform.position-master.position).sqrMagnitude>maxDis*maxDis then
          g_NPC.SetServantTarget(-1)
        end
        invalid=invalid or ownerDis>maxDis*maxDis
        if target and not g_IsNull(target.transform) then
          invalid=invalid or (target.transform.position-master.position).sqrMagnitude>maxDis*maxDis
        end
      end
      if invalid then
        if g_NPC.ServantTarget==self.targetID then g_NPC.SetServantTarget(-1) end
        release(self)
      elseif self.stopMoving and not self.isCastingSkill
        and self.status.passive~=g_share.Move_Status_Faint
        and not self:GetBuffEffectStatus(g_share.Effect_PlayerFaint) then
        self:StopMoving(false)
      end
    end
    return oldStrategy(self)
  end)
  -- Combat pets are not all instantiated with the plain ``pet`` AI.  The
  -- support/minion variants inherit some methods but override
  -- MyControlStrategy, so wrapping only the base prototype leaves their
  -- stale cast/stopMoving state untouched after a retarget.
  local function installVariant(ai)
    if not ai or ai==pet or ai.localAdapterPetLifecycle then return end
    local variantThreat=ai.OnThreatsSynch
    A.replace(ai,'OnThreatsSynch',function(self,o)
      if controlled(self) then
        local target=tonumber(o and o.forcepid or 0) or 0
        if target<=0 and #(o and o.value or {})==0 then
          g_NPC.SetServantTarget(-1)
          release(self)
        elseif target>0 and target~=self.targetID then
          release(self)
          g_NPC.SetServantTarget(target)
        end
      end
      if variantThreat then return variantThreat(self,o) end
      return nil
    end)
    local variantStrategy=ai.MyControlStrategy
    if variantStrategy then
      A.replace(ai,'MyControlStrategy',function(self)
        if controlled(self) then
          if ownerAirborne() then
            if not self.localOwnerAirborne then release(self) end
            self.localOwnerAirborne=true
            return
          end
          self.localOwnerAirborne=nil
          reconcileTargetChange(self)
          if self.isCastingSkill then
            self.localCastDeadline=self.localCastDeadline or Time.realtimeSinceStartup+3
            if Time.realtimeSinceStartup>self.localCastDeadline then release(self) end
          elseif self.localCastDeadline then
            self.localCastDeadline=nil
          end
          if self.stopMoving and not self.isCastingSkill
            and self.status and self.status.passive~=g_share.Move_Status_Faint
            and not self:GetBuffEffectStatus(g_share.Effect_PlayerFaint) then
            self:StopMoving(false)
          end
        end
        return variantStrategy(self)
      end)
    end
    ai.localAdapterPetLifecycle=true
  end
  installVariant(g_NPC.GetAI('pet_support'))
  installVariant(g_NPC.GetAI('pet_minion'))
  A.petLifecycle=true
end
A.install_pet_lifecycle()
-- END LOCAL PET LIFECYCLE
-- BEGIN LOCAL CAMERA INPUT
-- Conserve mouse displacement while spreading batched input over a few
-- render frames. The 16ms time constant is independent of the FPS cap.
function A.new_camera_filter()
  local f={x=0,y=0,tau=.016}
  function f:reset() self.x=0;self.y=0 end
  function f:step(x,y,dt)
    if dt<=0 or dt>.1 or x~=x or y~=y or math.abs(x)==math.huge or math.abs(y)==math.huge then
      self:reset();return 0,0
    end
    self.x=self.x+x;self.y=self.y+y
    local alpha=1-math.exp(-dt/self.tau)
    local dx,dy=self.x*alpha,self.y*alpha
    self.x=self.x-dx;self.y=self.y-dy
    if math.abs(self.x)<.00001 then dx=dx+self.x;self.x=0 end
    if math.abs(self.y)<.00001 then dy=dy+self.y;self.y=0 end
    return dx,dy
  end
  return f
end
function A.install_camera_input()
  if not g_IsUsingPCOperate or not MainForm or not MainForm.PCMouseLogic
    or A.cameraInputWorker==MainForm then return end
  local state={filter=A.new_camera_filter(),captured=false,skip=0}
  A.cameraInput=state
  A.replace(MainForm,'PCMouseLogic',function(self)
    local hide=self:IsHideMouse()
    if hide~=self.lastIsHideMouse then
      self.lastIsHideMouse=hide
      if hide then self.hidOrShowTime=Time.realtimeSinceStartup end
    end
    local capture=hide and Application.isFocused
    local lock=capture and 1 or 0
    local changed=capture~=state.captured or Cursor.lockState~=lock
    if Cursor.visible==capture then Cursor.visible=not capture end
    if Cursor.lockState~=lock then Cursor.lockState=lock end
    if changed then
      state.filter:reset();state.skip=1
      g_Camera.mouseX=0;g_Camera.mouseY=0
    end
    state.captured=capture
    if not capture or changed then return end
    -- Cursor locking can recenter the pointer on the following native frame.
    if state.skip>0 then state.skip=state.skip-1;return end
    if state.view~=g_Camera.viewType then
      state.filter:reset();state.view=g_Camera.viewType
    end
    local x,y=CrossPlatformInputManager.ScreenMouseX,CrossPlatformInputManager.ScreenMouseY
    local dx,dy=state.filter:step(x*30,y*30,Time.unscaledDeltaTime)
    if dx~=0 or dy~=0 then g_Camera:MoveAngle(dx,dy) end
  end)
  A.cameraInputWorker=MainForm
  A.cameraInputVersion=1
end
-- END LOCAL CAMERA INPUT
-- Local shortcut pages must not overwrite PlayerPrefs for an official PID.
if g_ModShortCut then
  local keys={[0]=g_CountTable.new(),[1]=g_CountTable.new(),[101]=g_CountTable.new()}
  replace(g_ModShortCut,'realKeys',keys)
  replace(g_ModShortCut,'Keys',keys[0])
  replace(g_ModShortCut,'CurKeyPage',0)
  replace(g_ModShortCut,'CustomIndexs',{})
  replace(g_ModShortCut,'SwitchPage',function()
    g_ModShortCut.CurKeyPage=1-g_ModShortCut.CurKeyPage
  end)
  A.shortcut_preferences_isolated=true
end
function A.set_resource_cooldowns(rows)
  A.resourceCooldowns={}
  for _,r in ipairs(rows) do A.resourceCooldowns[r.elementid]=r end
end
if StartWebRequestFactory then
  local original=StartWebRequestFactory
  replace(_G,'StartWebRequestFactory',setmetatable({RequestRoleReturn=nop},{__index=original}))
end
function A.restore()
  if A.fpsTimer then LuaTimer.Delete(A.fpsTimer); A.fpsTimer=nil end
  if A.achievementInstallTimer then LuaTimer.Delete(A.achievementInstallTimer); A.achievementInstallTimer=nil end
  if A.poll then LuaTimer.Delete(A.poll); A.poll=nil end
  if A.resourcePoll then LuaTimer.Delete(A.resourcePoll); A.resourcePoll=nil end
  if A.savedRenderScale and not g_IsNull(A.renderCamera) then
    IronU.ChangeQuality(A.savedRenderScale)
  end
  for i=#A.saved,1,-1 do
    local s=A.saved[i]; s.t[s.k]=s.v
  end
  g_LocalAdapter=nil
  return 'lua-restored; original world objects require normal scene reload'
end
-- Prevent automatic reconnection and identity-bearing uploads while synthetic.
for _,k in ipairs({'OnDisConnect','OnReConnectFail','OnReConnectOK','Reconnect',
                   'RoleAPIUploadRoleInfo'}) do replace(g_MainRole,k,nop) end
for _,k in ipairs({'g_RequestWebGameRoleHaiWai','g_SendBDCEventRoleLogin',
 'g_SendBDCCustomEvent','g_SendOnceCustomEvent','g_UploadClientInfo',
 'g_UploadSDKClientInfo','g_SendUploadUsecriptInfo','g_SendUdpMsg'}) do
  if type(_G[k])=='function' then replace(_G,k,nop) end
end
if g_ModHallFriend and g_ModHallFriend.UpdateMyUpdStatus then
  replace(g_ModHallFriend,'UpdateMyUpdStatus',nop)
end
-- Keep old table references rooted only in memory, then use fresh caches.
for _,k in ipairs({'UID','PID','UserName','RoleName','Role','MainRoleObj',
 'MainRoleTrans','AllRoles','LoginKey','isRoleLogin','isSynchingPlayer',
 'TryConnectFunc','ReConnectFail','FightAttribs','FightAttrSkills','Status',
 'CurrStatus','Buff','Areas','MsgQueue','Roletid','PosX','PosY','PosZ',
 'LandID','ThreadID','ServerIP','ClothStyle','FamilyID','TribeID','PetPID',
 'LastPetPid','LastRidingPid','LastRidingTid','LastWaterRidingPid',
 'RideID','WeaponID','IsInTradingArea','TradeBankCoin','Coin'}) do
  replace(g_MainRole,k,g_MainRole[k])
end
for k,v in pairs(g_ModProp) do
  if type(v)~='function' then replace(g_ModProp,k,v) end
end
local oldsend=g_SendMsg
replace(_G,'g_SendMsg',function(id,o)
  -- Normal gameplay messages must reach the compatibility server in every
  -- phase.  Only the two already intentional local filters remain: the
  -- synthetic login probe (486), and movement uploads until movement is
  -- enabled after login.
  if (id==486 or id==100) and not A.movement then
    A.dropped[id]=(A.dropped[id] or 0)+1
    return false
  end
  if id==402 and A.record_collect then A.record_collect(o) end
  return oldsend(id,o)
end)
function A.enable_movement()
  if A.phase~='initializing' or not g_MainRole.isRoleLogin or g_MainRole.isSynchingPlayer then
    return 'not-ready'
  end
  if not IronU.IsNetConnected() or not A.is_compat_server() then return 'not-compat-server' end
  A.movement=true
  g_MainRole.bUploadPos=true
  return 'local-movement-enabled'
end
local oldDelay=g_MainRole.DelaySettingLoginMsg
replace(g_MainRole,'DelaySettingLoginMsg',function(o)
  A.phase='initializing'
  return oldDelay(o)
end)
-- The shipped world OnPullPos clears all blocks and LandWorker ignores
-- forbid_loading in the world. A nearby local movement correction needs
-- neither a new origin nor the scene-loading queue.
function A.apply_position_correction(o)
  if not o or o.forbid_loading~=1 or o.sence_type~=0 or not o.pos
    or not A.is_compat_server() or not g_MainRole.isRoleLogin
    or g_MainRole.IsLoading or g_MainRole.isPlayMap or not LandWorker
    or g_IsNull(g_MainRole.MainRoleTrans) then return false end
  local pos=Vector3(o.pos.x/10,o.pos.y/10,o.pos.z/10)
  local target=g_ClientShiftPos(pos.x,pos.y,pos.z)
  local current=g_MainRole.MainRoleTrans.position
  if (target-current).sqrMagnitude>4096 then return false end
  g_MainRole.PosX=pos.x;g_MainRole.PosY=pos.y;g_MainRole.PosZ=pos.z
  g_MainRole.UpdateMainRolePos(target)
  LandWorker:CheckBlock(pos,false)
  g_MainRole.bUploadPos=true
  A.positionCorrections=(A.positionCorrections or 0)+1
  g_PushEvent(g_EventID.Event_ResetInteractionAnim)
  g_PushEvent(g_EventID.Event_PullPlayerOver)
  return true
end
local oldOnMsg=g_ModMsg.OnMsg
replace(g_ModMsg,'OnMsg',function(id,buffer)
  A.received[id]=(A.received[id] or 0)+1
  if id==23 or id==6 or id==16 then
    local parsed,o=pcall(protobuf.decode,g_msg.parse[id],buffer)
    if parsed and o and o.errorid and o.errorid~=1 then
      A.serverErrors=A.serverErrors or {}
      table.insert(A.serverErrors,{id=id,request=o.msgid,step=o.step,errorid=o.errorid})
      if #A.serverErrors>20 then table.remove(A.serverErrors,1) end
    end
  end
  if id==516 then
    local o=protobuf.decode(g_msg.parse[id],buffer)
    if A.apply_position_correction(o) then return end
  end
  local ok,result=pcall(oldOnMsg,id,buffer)
  if not ok then
    A.errors[#A.errors+1]={id=id,error=tostring(result)}
    if #A.errors>30 then table.remove(A.errors,1) end
    return
  end
  return result
end)
local function login(role)
  g_MainRole.AllRoles={role}
  g_MainRole.Roletid=role.tid
  A.phase='login-requested'
  oldsend(2,{pid=role.pid,userid=A.uid,username=A.account,
             landid=role.landid,threadid=role.threadid,platform_id=0})
end
replace(g_MsgHandle,5,function(o)
  if #o.roles>0 then login(o.roles[1])
  else
    A.phase='creating-role'
    oldsend(3,{accountname=A.account,uid=A.uid,rolename='LocalExplorer',roletid=1})
  end
  return true
end)
replace(g_MsgHandle,3,function(o)
  if o.errorid~=1 or not o.roleinfo then A.phase='create-failed';return false end
  login(o.roleinfo)
  return true
end)
function A.reset(account,uid,serverIP)
  A.phase='resetting'; A.account=account; A.uid=uid
  A.serverIP=serverIP or '127.0.0.1'
  if g_MainRole.InitMsgRetryTimer then
    LuaTimer.Delete(g_MainRole.InitMsgRetryTimer);g_MainRole.InitMsgRetryTimer=nil
  end
  g_MainRole.TryConnectFunc=nil;g_MainRole.ReConnectFail=true
  g_MainRole.isRoleLogin=false;g_MainRole.isSynchingPlayer=false
  g_MainRole.LoginKey=0;g_MainRole.PID=0;g_MainRole.UID=uid
  g_MainRole.bUploadPos=false
  g_MainRole.UserName=account;g_MainRole.AllRoles={}
  g_MainRole.FightAttribs={};g_MainRole.FightAttrSkills={}
  g_MainRole.Status=g_StatusFlags.new();g_MainRole.CurrStatus={}
  g_MainRole.Buff={};g_MainRole.Areas={};g_MainRole.MsgQueue=g_Queue.new()
  g_MainRole.ClothStyle=1010101;g_MainRole.FamilyID=-1;g_MainRole.TribeID=-1
  g_MainRole.PetPID=-1;g_MainRole.LastPetPid=-1
  g_MainRole.LastRidingPid=-1;g_MainRole.LastRidingTid=-1
  g_MainRole.LastWaterRidingPid=-1;g_MainRole.RideID=-1;g_MainRole.WeaponID=-1
  g_MainRole.IsInTradingArea=false;g_MainRole.TradeBankCoin=0
  g_ModProp.Clear()
  g_MainRole.ServerIP=A.serverIP
  A.phase='waiting-transport'
end
function A.authenticate(account,uid,password)
  A.phase='authenticating'
  oldsend(4,{accountname=account,uid=uid,password=password})
  return A.phase
end
-- Appended inside the verified adapter's local A/replace scope.
-- Restore the shipped short-outage handshake only after a real world login.
local reconnectCallbacks={}
local function beginResume()
  A.resuming=true;A.resumeAuthenticated=false;A.movement=false
  A.resumeHandshakeSent=false
  A.expectedInitStep=nil;A.pendingRoleLogin=false
  A.phase='recovering';g_MainRole.bUploadPos=false
end
local function requireLogin()
  -- Native socket delegates can still invoke older failure closures. Keep the
  -- first private-login prompt and its callback until this process is replaced.
  if A.resumeFailed then return end
  A.resuming=true;A.resumeAuthenticated=false;A.movement=false
  A.resumeFailed=true;A.reconnectEnabled=false;A.phase='resume-login-required'
  g_MainRole.TryConnectFunc=nil;g_MainRole.ReConnectFail=true
  g_MainRole.bUploadPos=false
  g_AccountLogin.confirmResume(function()
    if A.restartLoginRequested then return end
    A.restartLoginRequested=true
    -- Leave NGUI's current callback before calling the launcher bridge.
    LuaTimer.Add(200,function() __compat_request('recover-login','','','');return false end)
  end)
end
A.require_login=requireLogin
for _,saved in ipairs(A.saved) do
  if saved.t==g_MainRole and (saved.k=='OnDisConnect' or saved.k=='OnReConnectFail'
    or saved.k=='OnReConnectOK' or saved.k=='Reconnect') and type(saved.v)=='function' then
    reconnectCallbacks[saved.k]=saved.v
  end
end
for name,native in pairs(reconnectCallbacks) do
  local callbackName,callback=name,native
  replace(g_MainRole,callbackName,function(...)
    if not A.reconnectEnabled then return end
    if callbackName=='OnDisConnect' or callbackName=='OnReConnectOK' and not A.resuming then
      -- Native socket callbacks may retain an earlier Lua disconnect closure.
      -- Establish the gate again before OnReConnectOK tears down old workers:
      -- their close handlers send focus/heartbeat/interaction requests.
      beginResume()
    elseif callbackName=='OnReConnectFail' and not g_MainRole.TryConnectFunc
      or callbackName=='Reconnect' and A.resuming and not g_MainRole.TryConnectFunc then
      return requireLogin()
    end
    return callback(...)
  end)
end
local previousReconnectResponse=g_MsgHandle[g_msg.MSG_RECONNECT]
replace(g_MsgHandle,g_msg.MSG_RECONNECT,function(o)
  A.resumeAuthenticated=o and o.errorid==g_share.Error_OK
  if not A.resumeAuthenticated then return requireLogin() end
  if A.resumeAuthenticated then A.phase='waiting-resume-login' end
  return previousReconnectResponse(o)
end)
-- Recovery must be armed as soon as a real role is selected. A server-side
-- failure between the final initialization ACK and enable_movement previously
-- reopened a socket while this gate was still disabled.
local previousLoginResponse=g_MsgHandle[g_msg.MSG_LOGIN]
replace(g_MsgHandle,g_msg.MSG_LOGIN,function(o)
  if o and o.errorid==g_share.Error_OK then
    local pos=o.posinfo
    local signature=tostring(o.pid)..':'..tostring(o.threadid)..':'..tostring(o.landid)..':'..
      tostring(pos and pos.x)..':'..tostring(pos and pos.y)..':'..tostring(pos and pos.z)
    -- Native OnLogin schedules a scene reset after one second. A duplicate
    -- successful response must not schedule a second reset during that cycle.
    if not A.pendingRoleLogin and A.acceptedLoginSignature==signature then return true end
    A.acceptedLoginSignature=signature;A.pendingRoleLogin=false;A.expectedInitStep=nil
    A.reconnectEnabled=true;A.loginInitializing=true
    A.movement=false;g_MainRole.bUploadPos=false
  elseif o then
    A.pendingRoleLogin=false;A.expectedInitStep=nil
    A.loginInitializing=false;A.movement=false;g_MainRole.bUploadPos=false
    if A.resuming or A.completedWorldLogin then return requireLogin() end
  end
  return previousLoginResponse(o)
end)
-- Only HandleInitMsg owns the login queue. Other UI requests also use ID6
-- (for example family applications); their replies cannot advance that queue.
local previousHandleInit=g_MainRole.HandleInitMsg
replace(g_MainRole,'HandleInitMsg',function(...)
  local wasSending=A.sendingLoginInit
  A.sendingLoginInit=true
  local ok,result=pcall(previousHandleInit,...)
  A.sendingLoginInit=wasSending
  if not ok then error(result) end
  return result
end)
local previousInitializationResponse=g_MsgHandle[g_msg.MSG_REQUEST_ROLEINFO]
replace(g_MsgHandle,g_msg.MSG_REQUEST_ROLEINFO,function(o)
  -- The packaged native callback advances its queue on every successful ACK.
  -- Accept only the step actually outstanding on this connection; otherwise a
  -- late retry ACK can pop a second step and desynchronize the whole login.
  if not o or A.expectedInitStep==nil or o.step~=A.expectedInitStep then return true end
  A.expectedInitStep=nil
  if o.errorid~=g_share.Error_OK then
    A.loginInitializing=false;A.movement=false;g_MainRole.bUploadPos=false
  end
  if o and o.errorid==g_share.Error_OK and o.step==g_share.RoleInfo_AllOver then
    A.loginInitializing=false
  end
  return previousInitializationResponse(o)
end)
local previousSend=g_SendMsg
replace(_G,'g_SendMsg',function(id,...)
  -- Unauthenticated recovery must not replay stale gameplay. The fresh
  -- initialization snapshots restore authoritative inventory and world state.
  if A.reconnectEnabled and (not IronU.IsNetConnected() or
      not A.resuming and A.completedWorldLogin and not A.loginInitializing and not g_MainRole.isRoleLogin) then
    beginResume()
  end
  if A.resuming then
    if not A.resumeAuthenticated and id~=g_msg.MSG_RECONNECT then return false end
    if id==g_msg.MSG_RECONNECT then
      if A.resumeHandshakeSent then return false end
      A.resumeHandshakeSent=true
    end
    -- Following ID43, only login and snapshot requests belong on the new
    -- session until the native initialization finishes. In particular, an
    -- old heartbeat key must not race with the fresh ID7 login-key snapshot.
    if A.resumeAuthenticated and id~=g_msg.MSG_LOGIN and id~=g_msg.MSG_REQUEST_ROLEINFO then return false end
  end
  local payload=select(1,...)
  if id==g_msg.MSG_LOGIN then A.pendingRoleLogin=true end
  if id==g_msg.MSG_REQUEST_ROLEINFO and payload and A.sendingLoginInit then A.expectedInitStep=payload.step end
  return previousSend(id,...)
end)
local previousEnableMovement=A.enable_movement
function A.enable_movement()
  local result=previousEnableMovement()
  if result=='local-movement-enabled' then
    A.completedWorldLogin=true
    A.reconnectEnabled=true;A.resuming=false;A.resumeAuthenticated=false;A.resumeFailed=false;A.resumeHandshakeSent=false
    g_MainRole.ReConnectFail=false
  end
  return result
end
local previousReset=A.reset
function A.reset(...)
  A.expectedInitStep=nil;A.sendingLoginInit=false;A.pendingRoleLogin=false;A.acceptedLoginSignature=nil
  A.reconnectEnabled=false;A.completedWorldLogin=false;A.loginInitializing=false;A.resuming=false;A.resumeAuthenticated=false;A.resumeFailed=false;A.resumeHandshakeSent=false;A.restartLoginRequested=false
  return previousReset(...)
end

-- ID16 has no shipped normal-world reply handler. Do not restore control
-- until both a successful reply and the authoritative alive snapshot arrive.
local revivalSend=g_SendMsg
replace(_G,'g_SendMsg',function(id,...)
  if id==g_msg.MSG_REQ_REBORN and A.is_compat_server() then
    A.revivalPending=true;A.revivalAccepted=false
  end
  return revivalSend(id,...)
end)
local function finishRevival()
  if not A.revivalPending or not A.revivalAccepted or g_MainRole.IsDead()
    or not g_MainRole.isRoleLogin or g_MainRole.IsLoading then return end
  A.revivalPending=false;A.revivalAccepted=false
  if ReviveWorker then IronU.DestroyWorker('ReviveWorker') end
  -- OnDead deliberately locks MainPlayerWorker. The normal-world reply has
  -- no native handler to perform this reset (arena revival has its own path).
  g_PushEvent(g_EventID.Event_ResetPlayer)
  g_MainRole.SetStartMainForm(true)
  if not MainForm then IronU.StartWorker('MainForm') end
  if MapWorker then
    MapWorker.isSendingRevive=false
    MapWorker:ChangeMapMode(MapWorker.MODE_MINIMAP)
  end
  g_MainRole.bUploadPos=true
  A.revivalCompleted=(A.revivalCompleted or 0)+1
end
local revivalReply=g_MsgHandle[g_msg.MSG_REQ_REBORN]
replace(g_MsgHandle,g_msg.MSG_REQ_REBORN,function(o)
  if revivalReply then revivalReply(o) end
  if not A.revivalPending or not A.is_compat_server() then return end
  if not o or o.errorid~=g_share.Error_OK then
    A.revivalPending=false;A.revivalAccepted=false
    if MapWorker then MapWorker.isSendingRevive=false end
    if o and o.errorid then g_ShowError(o.errorid) end
    return
  end
  A.revivalAccepted=true
  finishRevival()
end)
local revivalOnMsg=g_ModMsg.OnMsg
replace(g_ModMsg,'OnMsg',function(id,buffer)
  local result=revivalOnMsg(id,buffer)
  if id==31 or id==516 or id==16 then finishRevival() end
  return result
end)
local revivalReset=A.reset
function A.reset(...)
  A.revivalPending=false;A.revivalAccepted=false
  return revivalReset(...)
end

-- Keep native input, sequence generation and position reporting. Only reduce the
-- reporting interval and remote-avatar interpolation for this backend.
function A.install_movement_timing()
  local movementWorker=MainPlayerWorker
  if not movementWorker or A.movementTimedWorker==movementWorker
    or type(movementWorker.CheckSynchPosInterval)~='function' then return end
  local movementInterval=movementWorker.CheckSynchPosInterval
  replace(movementWorker,'CheckSynchPosInterval',function(self,...)
    if not A.is_compat_server() then return movementInterval(self,...) end
    self.moveUploadChecker:Reset(0.1)
  end)
  movementWorker.moveUploadChecker:Reset(0.1)
  A.movementTimedWorker=movementWorker
end
if Application.platform~=RuntimePlatform.Android then A.install_movement_timing() end
local loadOtherInfo=g_OtherRole.LoadInfo
replace(g_OtherRole,'LoadInfo',function(self,...)
  local result=loadOtherInfo(self,...)
  if A.is_compat_server() then
    self.SmoothMove_World._smoothTime=0.1
    self.SmoothMove_World._smoothPool=math.min(self.SmoothMove_World._smoothPool,0.1)
    self.SmoothMove_Local._smoothTime=0.1
    self.SmoothMove_Local._smoothPool=math.min(self.SmoothMove_Local._smoothPool,0.1)
    self.SmoothMove_World._nextBuffered=self.pid~=g_MainRole.PID
    self.SmoothMove_Local._nextBuffered=self.pid~=g_MainRole.PID
  end
  return result
end)

-- A small presentation buffer absorbs packet-spacing jitter. Never extrapolate
-- through obstacles or change the owner/controller's authoritative movement.
local nativeInit=g_SmoothPosSynch.InitTransform
replace(g_SmoothPosSynch,'InitTransform',function(self,...)
  self._nextSamples=nil
  return nativeInit(self,...)
end)
local nativeLoad=g_SmoothPosSynch.LoadCurPos
replace(g_SmoothPosSynch,'LoadCurPos',function(self,...)
  self._nextSamples=nil
  return nativeLoad(self,...)
end)
local nativeSynch=g_SmoothPosSynch.OnSynch
replace(g_SmoothPosSynch,'OnSynch',function(self,pos,angle)
  if not self._nextBuffered or not A.is_compat_server() then return nativeSynch(self,pos,angle) end
  if not pos then return end
  local now=Time.realtimeSinceStartup
  local q=self._nextSamples
  if not q then
    q={};self._nextSamples=q
    if self._curPos then q[1]={t=now-0.1,p=Vector3.Clone(self._curPos),r=self._curAngle or angle or 0} end
  end
  local last=q[#q]
  if last and (pos-last.p).sqrMagnitude>4096 then
    q={};self._nextSamples=q;last=nil
  end
  -- Redundant survival/AOI packets must not restart motion interpolation.
  if last and Vector3.SimpleCompare(last.p,pos) and (not angle or angle==last.r) and now-last.t<0.3 then return end
  q[#q+1]={t=now,p=Vector3.Clone(pos),r=angle or (last and last.r) or 0}
  while #q>32 do table.remove(q,1) end
end)
local nativeSmooth=g_SmoothPosSynch.SmoothMove
replace(g_SmoothPosSynch,'SmoothMove',function(self,trans,frameTime)
  if not self._nextBuffered or not A.is_compat_server() then return nativeSmooth(self,trans,frameTime) end
  if g_IsNull(trans) then return false end
  local q=self._nextSamples
  if not q or #q==0 then return false end
  local targetTime=Time.realtimeSinceStartup-0.15
  while #q>2 and q[2].t<=targetTime do table.remove(q,1) end
  local a,b=q[1],q[2] or q[1]
  local f=b.t>a.t and math.max(0,math.min(1,(targetTime-a.t)/(b.t-a.t))) or 1
  -- The shipped g_StaticLerpVecter3 mutates its first argument. Snapshot
  -- endpoints must stay immutable across frames, or interpolation accelerates
  -- toward the next packet and pauses until another one arrives.
  local p=Vector3(a.p.x+(b.p.x-a.p.x)*f,a.p.y+(b.p.y-a.p.y)*f,a.p.z+(b.p.z-a.p.z)*f)
  local r=a.r+((b.r-a.r+180)%360-180)*f
  local old=self._isLocal and trans.localPosition or trans.position
  if self._isLocal then trans.localPosition=p else trans.position=p end
  if self._isLocal then trans.localEulerAngles=g_SharedAngle(r) else trans.eulerAngles=g_SharedAngle(r) end
  self._curPos=Vector3.Clone(p);self._curAngle=r
  local dx,dy,dz=p.x-old.x,p.y-old.y,p.z-old.z
  return dx*dx+dy*dy+dz*dz>0.000001
end)

-- mount-cooldown-adapter-v1. Reconnect projection only; does not grant skills.
-- Uses existing 351 field meanings (milliseconds/absolute server deadline).
if not g_NextMountCooldownAdapter and g_AddMsgHandle then
    g_NextMountCooldownAdapter = true
    g_AddMsgHandle(351, function(arg)
        if not arg or not g_MainRole or arg.pid ~= g_MainRole.PID or not MainPlayerWorker then return end
        local skill = tonumber(arg.skillid) or 0
        local family, tier, step = 0, 0, 0
        if g_ModTalent and g_ModTalent.GetActionTypeAndSkillIndex then
            family, tier, step = g_ModTalent.GetActionTypeAndSkillIndex(skill)
        end
        if g_RideLandSprint and skill == g_RideLandSprint.DefaultSwimSpriteSkill then family, step = 3, 1 end
        if not family or family < 1 or family > 6 then return end
        local remaining = math.max(0, (tonumber(arg.time) or 0) / 1000)
        if (tonumber(arg.skill_nexttime) or 0) > 0 and g_MainRole.GetServerTime then
            remaining = math.max(0, arg.skill_nexttime / 1000 - g_MainRole.GetServerTime(true))
        end
        local stamp = Time.realtimeSinceStartup
        if family == 1 then
            MainPlayerWorker.preLandSprintCD = remaining
            MainPlayerWorker.rideLandSprintTime_start = stamp
            MainPlayerWorker.priLandSprintSkillIndex = step or 0
            g_PushEvent(g_EventID.Event_ShowRideLandSprintCD, { time = remaining, duration = remaining, CDIndex = 1 })
        elseif family == 3 then
            MainPlayerWorker.preWaterSprintCD = remaining
            MainPlayerWorker.rideWaterSprintTime_start = stamp
            MainPlayerWorker.priWaterSprintSkillIndex = step or 0
            g_PushEvent(g_EventID.Event_ShowHideJumpCD, { time = 0, duration = remaining, CDIndex = 1 })
        elseif family == 6 then
            MainPlayerWorker.preFlySprintCD = remaining
            MainPlayerWorker.rideFlySprintTime_start = stamp
        elseif family == 5 then
            MainPlayerWorker.preFlyFallCD = remaining
            MainPlayerWorker.rideFlyfallTime_start = stamp
        end
    end)
end


-- Compatibility-server combat projection. Separate from recovered source.
-- BEGIN BOUNDED PERFORMANCE LOG ROTATION V119
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local maxBytes=2097152
  A.writePerformanceLog119=function(line)
    local destination=g_IsUsingPCOperate and'reverse_work/performance_events.log'or(tostring(Application.persistentDataPath)..'/performance_events.log')
    local file=io.open(destination,'a');if not file then return false end
    local length=file:seek('end');if not length then file:close();return false end
    if length+#line>maxBytes then
      file:close()
      -- Retain exactly one previous diagnostic segment. Never keep silently
      -- returning a days-old full log while a new session is being investigated.
      os.remove(destination..'.previous')
      local ok=os.rename(destination,destination..'.previous');if not ok then return false end
      file=io.open(destination,'a');if not file then return false end;length=0
    end
    if length==0 then file:write('v=119 kind=diagnostic-segment utc='..os.date('!%Y-%m-%dT%H:%M:%SZ')..' clientRelease=119 boundedSegments=2\n')end
    file:write(line);file:close();return true
  end
end
-- END BOUNDED PERFORMANCE LOG ROTATION V119

-- BEGIN WEAPON COMBAT RECOVERY V2
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local policy={[11]={minimumOrdinaryTargets=2}}
  local installed=setmetatable({},{__mode='k'})
  local function pack(...) return {n=select('#',...),...} end
  -- Other consumers also wrap DoAttack (send ordering, rune/form guards and
  -- session navigation). An outer wrapper is not a lost hook. Inspect only
  -- function upvalues, with a fixed budget; never grow a wrapper every poll.
  local function contains(current,wanted)
    if current==wanted then return true end
    if not wanted then return false end
    if not debug or type(debug.getupvalue)~='function' then return nil end
    local pending,seen,count={current},{},0
    while #pending>0 do
      local func=table.remove(pending)
      if func==wanted then return true end
      if type(func)=='function' and not seen[func] then
        seen[func]=true;count=count+1
        if count>64 then return nil end
        for index=1,64 do
          local ok,name,value=pcall(debug.getupvalue,func,index)
          if not ok then return nil end
          if not name then break end
          if value==wanted then return true end
          if type(value)=='function' and not seen[value] then pending[#pending+1]=value end
          if index==64 then return nil end
        end
      end
    end
    return false
  end
  local function enabled()
    return g_LocalAdapter==A and A.is_compat_server() and g_MainRole
      and g_MainRole.isRoleLogin and not g_MainRole.isSynchingPlayer
  end
  local function weapon()
    if not enabled() or not g_data or not g_data.find_item then return nil end
    return g_data.find_item(g_MainRole.WeaponTID)
  end
  local function ordinary(data,skillid)
    if not data or not g_MainRole.ObtainWeaponEntryData then return nil end
    local groups=g_MainRole.ObtainWeaponEntryData(data.weapon_skill or {}) or {}
    for _,group in pairs(groups) do
      if group[1]==1 then
        for i=2,#group do if group[i]==skillid then return group end end
      end
    end
    return nil
  end
  local function chargeStages(data)
    if not data or not g_MainRole.ObtainWeaponEntryData then return nil end
    for _,group in pairs(g_MainRole.ObtainWeaponEntryData(data.weapon_skill or {}) or {}) do
      if group[1]==3 then return group end
    end
  end
  local function derivedSkill(id,data)
    local item=g_ModProp.GetItemInfo(g_MainRole.WeaponID)
    local affixes={}
    for _,group in ipairs(item and item.intensifyattribs or {}) do
      if group.group>=10000 then for _,value in ipairs(group.attribs or {}) do affixes[#affixes+1]=value.id end end
    end
    return g_SkillAttr:New(id,affixes,data and data.id)
  end
  local function observeHeld(self)
    local held=tonumber(g_MainRole.WeaponID) or g_MainRole.WeaponID
    if self.localCombatHeld~=held then
      self.localCombatHeld=held;self.localCombatNextAt=nil;self.localCombatRecovery=nil
      self.localCombatLastStart=nil;self.localCombatLastSeconds=nil;self.localCombatLastSkill=nil
    end
  end
  local function sample(self,data,id,now,seconds)
    -- Passive scalar-only evidence: no IDs of players/items, names, target
    -- positions, packets, credentials or network traffic. At most 48 starts
    -- per adapter lifetime and 64 KiB on disk; no per-frame logging or timers.
    if not data or not policy[data.weapon_action_group] then return end
    local count=A.weaponCadenceSamples or 0
    if count>=48 then return end
    A.weaponCadenceSamples=count+1
    local line=string.format('v=3 time=%.3f group=%d skill=%d previous=%d startGapMs=%.1f previousRecoveryMs=%.1f recoveryMs=%.1f nextInMs=%.1f',
      now,data.weapon_action_group,id,self.localCombatLastSkill or 0,
      self.localCombatLastStart and (now-self.localCombatLastStart)*1000 or -1,
      (self.localCombatLastSeconds or 0)*1000,seconds*1000,
      math.max(0,(self.localCombatNextAt or now)-now)*1000)
    A.weaponCadenceRecent=A.weaponCadenceRecent or {}
    local recent=A.weaponCadenceRecent;recent[#recent+1]=line
    if #recent>24 then table.remove(recent,1) end
    if not g_IsUsingPCOperate or not io or not io.open then return end
    pcall(function()
      -- Launcher spawns czymf.exe with the client directory as its CWD. Do
      -- not keep the retired verification-r14-user absolute path here.
      local file=io.open('reverse_work/weapon_cadence_events.log','a')
      if not file then return end
      if (file:seek('end') or 65536)<65536 then file:write(line..'\n') end
      file:close()
    end)
  end
  local function projectTargets()
    local data=weapon()
    local family=data and policy[data.weapon_action_group]
    local skill=g_MainRole and g_MainRole.skillAttr
    if family and skill and ordinary(data,g_MainRole.SkillID) then
      -- Change only the derived held skill. Do not rewrite original tables or
      -- turn the optional item603 roll into a fabricated persistent property.
      skill.max_target_num=math.max(tonumber(skill.max_target_num) or 1,family.minimumOrdinaryTargets or 1)
    end
  end
  local oldRefresh=g_MainRole.RefreshSkillAttr
  A.replace(g_MainRole,'RefreshSkillAttr',function(...)
    local result=oldRefresh(...)
    if enabled() then projectTargets() end
    return result
  end)
  local oldSync=g_MainRole.OnSynchSkillCDChange
  A.replace(g_MainRole,'OnSynchSkillCDChange',function(arg)
    local result=oldSync(arg)
    if enabled() and arg and arg.change_type==3 and (arg.skillid or 0)>0 then
      local raw=g_data.find_skill(arg.skillid)
      local index=raw and raw.combo_index
      if index and (index[2] or 0)>=1000 and (index[1] or 0)>0 then
        local left=(arg.time or 0)/1000
        if (arg.skill_nexttime or 0)>0 then left=arg.skill_nexttime/1000-g_MainRole.GetServerTime(true) end
        A.weaponAbilityRestore=A.weaponAbilityRestore or {}
        A.weaponAbilityRestore[index[1]]=Time.realtimeSinceStartup+math.max(0,left)
        if MainPlayerWorker and MainPlayerWorker.SetSkillCDTable then MainPlayerWorker:SetSkillCDTable(math.max(0,left),index[1]) end
      end
      local data=weapon()
      local groups=g_MainRole.ObtainWeaponEntryData(data and data.weapon_skill or {}) or {}
      for _,group in pairs(groups) do
        if group[1]==2 then
          for i=2,math.min(4,#group) do
            if group[i]==arg.skillid then
              local left=(arg.time or 0)/1000
              if (arg.skill_nexttime or 0)>0 then left=arg.skill_nexttime/1000-g_MainRole.GetServerTime(true) end
              A.weaponAbilityRestore=A.weaponAbilityRestore or {}
              A.weaponAbilityRestore[data.weapon_action_group]=Time.realtimeSinceStartup+math.max(0,left)
              if MainPlayerWorker and MainPlayerWorker.SetSkillCDTable then
                MainPlayerWorker:SetSkillCDTable(math.max(0,left),data.weapon_action_group)
              end
            end
          end
        end
      end
    end
    return result
  end)
  function A.install_weapon_combat(target,lifecycle)
    local worker=target or MainPlayerWorker
    if not worker or type(worker.DoAttack)~='function'
      or type(worker.SetSkillCD)~='function' or type(worker.IsSkillCD)~='function' then return end
    A.weaponCombatWorker=worker
    local hooks=installed[worker]
    if not hooks then hooks={};installed[worker]=hooks end
    local function install(name,create)
      local current=worker[name]
      if type(current)~='function' then return end
      local present=contains(current,hooks[name])
      -- Without introspection, arbitrary outer wrappers are ambiguous. Only
      -- rebind those on a real lifecycle boundary, not once every second.
      if present or present==nil and hooks[name] and not lifecycle then return end
      local hook=create(current);hooks[name]=hook
      A.replace(worker,name,hook)
    end
    install('SetSkillCD',function(oldSet) return function(self,duration,...)
      local profile=self.localCombatRecovery
      local active=enabled()
      local nextAt=self.localCombatNextAt
      if active then
        local now=Time.realtimeSinceStartup
        if profile then
          nextAt=math.max(nextAt or 0,profile.started+profile.seconds)
        end
        -- A later movement/target/animation event may ask for 0.1/0.2s. It
        -- cannot truncate an already started outgoing stage (especially E).
        duration=math.max(tonumber(duration) or 0,(nextAt or now)-now)
      end
      local result=pack(oldSet(self,duration,...))
      if active and profile then profile.armed=true;self.localCombatNextAt=nextAt end
      return unpack(result,1,result.n)
    end end)
    install('IsSkillCD',function(oldIs) return function(self,time,...)
      if enabled() then observeHeld(self) end
      if enabled() and self.localCombatNextAt and
        Time.realtimeSinceStartup<self.localCombatNextAt+(tonumber(time) or 0) then return true end
      return oldIs(self,time,...)
    end end)
    install('OnMultiActionClickAttack',function(oldClick) return function(self,...)
        if enabled() then observeHeld(self) end
        if enabled() and self.localCombatNextAt and Time.realtimeSinceStartup<self.localCombatNextAt then return end
        return oldClick(self,...)
    end end)
    install('DoAttack',function(oldDoAttack) return function(self,skill,iscomboskill,...)
      if not enabled() then return oldDoAttack(self,skill,iscomboskill,...) end
      if self.localCombatDispatching then return oldDoAttack(self,skill,iscomboskill,...) end
      observeHeld(self)
      skill=skill or g_MainRole.FindSkill(g_MainRole.SkillID)
      if not skill then return oldDoAttack(self,skill,iscomboskill,...) end
      projectTargets()
      local id=tonumber(skill.id or skill.skillId) or g_MainRole.SkillID
      local data=weapon()
      local stages=chargeStages(data)
      if stages then
        -- EndSkillCharge selects the released sniper phase after reading its
        -- local skill variable. Use that selected derived phase for the send.
        local incoming,current=false,false
        for i=2,#stages do
          incoming=incoming or stages[i]==id
          current=current or stages[i]==g_MainRole.SkillID
        end
        if incoming and current and id~=g_MainRole.SkillID then
          skill=g_MainRole.FindSkill(g_MainRole.SkillID);id=g_MainRole.SkillID
        end
      end
      local group=ordinary(data,id)
      local raw=g_data.find_skill(id)
      local now=Time.realtimeSinceStartup
      -- Ordinary click recovery is the outgoing stage, never the 0.2 fallback.
      -- Timed combo children remain scheduled by the original DoAttack timer.
      local seconds=raw and tonumber(raw.combo_time) or 0
      if group and seconds<=0 and raw.combo_skill then seconds=(tonumber(raw.combo_skill[2]) or 0)/1000 end
      if group and not iscomboskill and self.localCombatNextAt and now<self.localCombatNextAt then return end
      local saved=self.localCombatRecovery
      local profile=group and seconds>0 and {seconds=seconds,started=now} or nil
      self.localCombatRecovery=profile
      -- Keep traceback-free error propagation and restore the override even if
      -- the original worker fails. Only native SetSkillCD arms this recovery:
      -- an early native return must not manufacture a cast/consume a swing.
      self.localCombatDispatching=true
      local result=pack(pcall(oldDoAttack,self,skill,iscomboskill,...))
      self.localCombatDispatching=nil
      self.localCombatRecovery=saved
      if profile and profile.armed then
        sample(self,data,id,now,seconds)
        self.localCombatLastStart=now;self.localCombatLastSeconds=seconds;self.localCombatLastSkill=id
      end
      if not result[1] then error(result[2],0) end
      return unpack(result,2,result.n)
    end end)
    install('GetSnipeBowChargeAllPhaseTime',function(oldChargeTotal) return function(self,...)
      local data=enabled() and weapon()
      local stages=chargeStages(data)
      if not stages then return oldChargeTotal(self,...) end
      local total=0
      for i=2,#stages do
        local skill=derivedSkill(stages[i],data)
        total=total+(skill and skill.charge_time or 0)
      end
      return total
    end end)
    for family,ends in pairs(A.weaponAbilityRestore or {}) do
      if ends>Time.realtimeSinceStartup then worker:SetSkillCDTable(ends-Time.realtimeSinceStartup,family) end
    end
  end
  local oldInstall=A.install_movement_timing
  A.replace(A,'install_movement_timing',function(...)
    if oldInstall then oldInstall(...) end
    A.install_weapon_combat()
  end)
  local oldListen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    -- The native method applies registered worker overrides. Install AFTER
    -- that boundary, otherwise the same object can silently lose its gates.
    local result=pack(oldListen(self,...))
    if self.name=='MainPlayerWorker' and A.is_compat_server() then A.install_weapon_combat(self,true) end
    return unpack(result,1,result.n)
  end)
  local overwrite=g_OverWriteWorker
  if type(overwrite)=='function' then A.replace(_G,'g_OverWriteWorker',function(name,callback,...)
    if name~='MainPlayerWorker' or type(callback)~='function' then return overwrite(name,callback,...) end
    return overwrite(name,function(self,...)
      local result=pack(callback(self,...))
      if A.is_compat_server() then A.install_weapon_combat(self,true) end
      return unpack(result,1,result.n)
    end,...)
  end) end
  A.install_weapon_combat()
  projectTargets()
  A.weaponCadenceVersion=3
end
-- END WEAPON COMBAT RECOVERY V2



-- Preserve the recovered weapon sender and its exact message objects.
-- BEGIN WEAPON SEND ORDER V3
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local useContexts=setmetatable({},{__mode='k'})
  local hitContexts=setmetatable({},{__mode='k'})
  local active=setmetatable({},{__mode='k'})
  local pending=setmetatable({},{__mode='k'})
  local installed=setmetatable({},{__mode='k'})
  local hitTables=setmetatable({},{__mode='k'})
  local function enabled()
    return g_LocalAdapter==A and A.is_compat_server() and g_MainRole
      and g_MainRole.isRoleLogin and not g_MainRole.isSynchingPlayer
  end
  local function isDelayed(self,skill)
    return self.weaponType==11 and skill and skill.is_weapon_skill
  end
  local function pack(...) return {n=select('#',...),...} end
  local sender=g_SendMsg
  A.replace(_G,'g_SendMsg',function(messageId,message,...)
    local context=type(message)=='table' and
      (messageId==g_msg.MSG_REQ_USESKILL and useContexts[message] or
       messageId==g_msg.MSG_REQ_ATTACK and hitContexts[message]) or nil
    if not context then return sender(messageId,message,...) end
    if messageId==g_msg.MSG_REQ_ATTACK then
      hitContexts[message]=nil
      if not context.useSent then
        -- DoAttack subtracts netLag from the101 timer, but delays125 until
        -- trajectory_effect_delay. At high lag101 can overtake its own125.
        -- Retain this exact hit only until that same use has been sent.
        local args=pack(...)
        context.hits[#context.hits+1]=function()
          return sender(messageId,message,unpack(args,1,args.n))
        end
        A.weaponBufferedHits=(A.weaponBufferedHits or 0)+1
        return
      end
      return sender(messageId,message,...)
    end
    useContexts[message]=nil
    local result=pack(sender(messageId,message,...))
    context.useSent=true
    local hits=context.hits;context.hits={}
    -- Each125 is emitted once by the original timer. No synthetic use,
    -- changed skill ID, skipped collision or extra ammunition request.
    for i=1,#hits do hits[i]() end
    return unpack(result,1,result.n)
  end)
  function A.install_weapon_send_order(target)
    local worker=target or MainPlayerWorker
    if not worker or installed[worker] or type(worker.DoAttack)~='function'
      or type(worker.HitFuncs)~='table' then return end
    installed[worker]=true
    local functions=worker.HitFuncs
    if not hitTables[functions] then
      hitTables[functions]=true
      for mode,hitFunction in pairs(functions) do
        if type(hitFunction)=='function' then
          local original=hitFunction
          A.replace(functions,mode,function(self,skill,use,...)
            local hit=original(self,skill,use,...)
            if enabled() and isDelayed(self,skill) then
              local context=active[self] or pending[self] and pending[self][skill.id]
              -- A channel can refresh its hit selection inside the delayed
              --125 timer, after DoAttack has returned. Bind that returned hit
              -- to the still pending pulse rather than to the current skill.
              if context and not context.useSent and context.skill==skill.id then
                if type(use)=='table' then useContexts[use]=context end
                if type(hit)=='table' then hitContexts[hit]=context end
              end
            end
            return hit
          end)
        end
      end
    end
    local attack=worker.DoAttack
    A.replace(worker,'DoAttack',function(self,skill,isCombo,...)
      if not enabled() then return attack(self,skill,isCombo,...) end
      skill=skill or g_MainRole.FindSkill(g_MainRole.SkillID)
      if not isDelayed(self,skill) then return attack(self,skill,isCombo,...) end
      local previous=active[self]
      local context={skill=skill.id,useSent=false,hits={}}
      local queue=pending[self]
      if not queue then queue={};pending[self]=queue end
      -- One entry per declared delayed skill, never a packet history.
      queue[skill.id]=context;active[self]=context
      local result=pack(pcall(attack,self,skill,isCombo,...))
      active[self]=previous
      if not result[1] then error(result[2]) end
      return unpack(result,2,result.n)
    end)
  end
  local movement=A.install_movement_timing
  A.replace(A,'install_movement_timing',function(...)
    if movement then movement(...) end
    A.install_weapon_send_order()
  end)
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    if self.name=='MainPlayerWorker' and A.is_compat_server() then A.install_weapon_send_order(self) end
    return listen(self,...)
  end)
  A.install_weapon_send_order()
  A.weaponSendOrderVersion=3
end
-- END WEAPON SEND ORDER V3

-- BEGIN WEAPON BINDING CONSUMER V4
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local logPath=nil
  local refs,nextRef={},0
  local recent={}
  local lastLog={}
  local function compatible()
    return g_LocalAdapter==A and A.is_compat_server() and g_MainRole
  end
  local function enabled()
    return compatible()
      and g_MainRole.isRoleLogin and not g_MainRole.isSynchingPlayer
  end
  local function item()
    return g_ModProp and g_ModProp.GetItemInfo(g_MainRole.WeaponID)
  end
  local function reference(id)
    if not id or id<=0 then return id==-1 and 'none' or 'absent' end
    if refs[id] then return refs[id] end
    nextRef=nextRef+1
    if nextRef%32==0 then refs={} end
    refs[id]='r'..nextRef
    return refs[id]
  end
  local function log(kind,request,operation)
    if not logPath or not enabled() then return end
    local now=Time.realtimeSinceStartup
    local held=item()
    local data=held and g_data.find_item(held.tid)
    local class=kind..'/'..tostring(operation or -1)
    if kind=='out125' and lastLog[class] and now-lastLog[class]<2 then return end
    lastLog[class]=now
    local skill0=-1
    if held and held.GetAttrib then skill0=held:GetAttrib(g_share.Item_ClientAttrib_SkillID) or -1 end
    local line=string.format('time=%.3f event=%s held=%s item=%d action=%d cachedItem=%d skill=%d requested=%d itemSkill=%d op=%d',
      now,kind,reference(g_MainRole.WeaponID),held and held.tid or -1,data and data.weapon_action_group or -1,
      g_MainRole.WeaponTID or -1,g_MainRole.SkillID or -1,request or -1,skill0,operation or -1)
    recent[#recent+1]=line
    if #recent>12 then table.remove(recent,1) end
    -- File contains only this allowlist of local scalar state; never IDs,
    -- identities, packets, inventory bodies, tokens, names or server addresses.
    if not io or not io.open then return end
    pcall(function()
      local file=io.open(logPath,'a')
      if not file then return end
      local length=file:seek('end') or 65536
      if length<65536 then file:write(line..'\n') end
      file:close()
    end)
  end
  local function refreshTemplate()
    local held=item()
    g_MainRole.WeaponTID=held and held.tid or -1
  end
  local select=g_MainRole.SetSkillID
  A.replace(g_MainRole,'SetSkillID',function(skill,...)
    -- Native SetSkillID's crossbow override consults WeaponTID before
    -- MainPlayerWorker.OnChangeWeapon has necessarily refreshed it. Derive
    -- that cache from the actual currently selected instance first.
    if compatible() then refreshTemplate() end
    return select(skill,...)
  end)
  local change=g_MainRole.OnChangeWeapon
  A.replace(g_MainRole,'OnChangeWeapon',function(value,...)
    local result=change(value,...)
    if compatible() then refreshTemplate() end
    return result
  end)
  local receive=g_MsgHandle and g_MsgHandle[g_msg.MSG_PLAYER_SYNCH] or g_MainRole.OnPlayerAttrib
  local function receiveBinding(message,...)
    local desired,selected=nil,nil
    if compatible() and message then
      for _,attribute in ipairs(message.attribs or {}) do
        if attribute.id==16 then selected=attribute.value end
        if attribute.id==11 then desired=attribute.value end
      end
      if selected~=nil then
        -- Some existing native full snapshots order11 before16. Use the
        -- authoritative16 before deriving11; the original parser still
        -- consumes every attribute and produces its normal event exactly once.
        g_MainRole.WeaponID=selected;refreshTemplate()
      end
    end
    local result=receive(message,...)
    if enabled() and (selected~=nil or desired~=nil) then log('in7',desired,-1) end
    return result
  end
  A.replace(g_MainRole,'OnPlayerAttrib',receiveBinding)
  -- ModMsg.OnMsg consumes the registered function object, so replacing the
  -- named method alone would leave the real native handler on the old callback.
  if g_MsgHandle then A.replace(g_MsgHandle,g_msg.MSG_PLAYER_SYNCH,receiveBinding) end
  local send=g_SendMsg
  A.replace(_G,'g_SendMsg',function(id,message,...)
    if enabled() and message then
      if id==106 and message.opttype==10 then log('out106',-1,message.opttype)
      elseif id==125 and message.type==g_share.OBJ_PLAYER and message.skillid==1 then log('out125',message.skillid,-1) end
    end
    return send(id,message,...)
  end)
  A.weaponBindingRecent=recent
  A.weaponBindingConsumerVersion=4
end
-- END WEAPON BINDING CONSUMER V4

-- BEGIN PLAYER RELATIONS V5
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local function enabled()return g_LocalAdapter==A and A.is_compat_server() and g_MainRole end
  local function relation(self)
    return (g_MainRole.FamilyID or -1)>0 and self.familiyid==g_MainRole.FamilyID or
      (g_MainRole.TribeID or -1)>0 and self.tribepid==g_MainRole.TribeID
  end
  local texture=nil
  local function swordTexture()
    if texture then return texture end
    local bytes=IronU.LoadFile(assert(__private_client_root)..'pvp_sword_mask.png')
    if not bytes then return nil end
    texture=Texture2D(2,2,TextureFormat.ARGB32,false)
    texture:LoadImage(bytes)
    return texture
  end
  local function show(self)
    local sprite=self.nameLabelPVPSprite
    if not sprite or g_IsNull(sprite) then return end
    local widget=self.compatPvpSword
    if not widget or g_IsNull(widget) then
      local image=swordTexture()
      if not image then return end
      local go=GameObject('CompatPvpSword')
      go.layer=sprite.gameObject.layer
      go.transform:SetParent(sprite.transform,false)
      go.transform.localPosition=Vector3.zero
      go.transform.localRotation=Quaternion.identity
      go.transform.localScale=Vector3.one
      widget=go:AddComponent(UITexture)
      widget.mainTexture=image;widget.width=sprite.width;widget.height=sprite.height
      widget.depth=sprite.depth+1;self.compatPvpSword=widget
    end
    sprite.enabled=false
    widget.color=relation(self) and Color.green or g_RedNameColor
    widget.gameObject:SetActive(self.combatMode==g_share.CombatMode_PVP)
    if self.SprcombatMode and not g_IsNull(self.SprcombatMode) then
      self.SprcombatMode:SetActive(self.combatMode==g_share.CombatMode_PVP)
    end
  end
  local oldUpdate=g_OtherRole.UpdateCombatMode
  A.replace(g_OtherRole,'UpdateCombatMode',function(self,mode,...)
    if enabled() then g_MainRole.IsPVPServer=true end
    local result=oldUpdate(self,mode,...)
    if enabled() then
      -- Native UpdateCombatMode retains same-family/tribe protection and
      -- one-sided PVP-server hostility. Correct the visible glyph's colour.
      if relation(self) then self.nameColor=Color.green;self:UpdateNameColor() end
      show(self)
    end
    return result
  end)
  local oldReset=g_Object.ReSetSprcombatMode
  A.replace(g_Object,'ReSetSprcombatMode',function(self,...)
    local result=oldReset(self,...)
    if enabled() and self.type==g_share.OBJ_PLAYER and self.pid~=g_MainRole.PID then show(self) end
    return result
  end)
  local oldInit=g_Object.InitNameLabel
  A.replace(g_Object,'InitNameLabel',function(self,...)
    local result=oldInit(self,...)
    if enabled() and self.type==g_share.OBJ_PLAYER and self.pid~=g_MainRole.PID then
      self:UpdateCombatMode(self.combatMode)
    end
    return result
  end)
  local oldAttrib=g_MsgHandle[g_msg.MSG_PLAYER_SYNCH]
  A.replace(g_MsgHandle,g_msg.MSG_PLAYER_SYNCH,function(message,...)
    local result=oldAttrib(message,...)
    if enabled() then
      for _,attribute in ipairs(message.attribs or {}) do
        if attribute.id==19 or attribute.id==22 or attribute.id==48 or attribute.id==30 then
          g_OtherRole:Foreach(function(role)role:UpdateCombatMode(role.combatMode)end)
          break
        end
      end
    end
    return result
  end)
  A.playerRelationsVersion=5
end
-- END PLAYER RELATIONS V5

-- BEGIN INVENTORY UI BINDINGS V1
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local function enabled()
    return g_LocalAdapter==A and A.is_compat_server()
  end

  if g_ModShortCut and g_msg and g_MsgHandle then
    local id=g_msg.MSG_SYNCH_SHORTCUTS
    local sync=g_MsgHandle[id] or g_ModShortCut.OnSynch
    local function receive(message,...)
      if not enabled() then return sync(message,...) end
      local page=g_ModShortCut.CurKeyPage==1 and 1 or 0
      -- The original decoder fills both pages and custom slots. Its legacy
      -- PlayerPrefs read must not replace the compatibility session's page.
      local result=sync(message,...)
      g_ModShortCut.CurKeyPage=page
      return result
    end
    A.replace(g_ModShortCut,'OnSynch',receive)
    A.replace(g_MsgHandle,id,receive)
  end

  local function slotKey(go)
    if g_IsNull(go) then return nil end
    return go:GetInstanceID()
  end

  local function retire(worker,cell)
    if not cell then return end
    local id=cell.itemid
    local slots=worker.localInventorySlots
    local key=cell.localInventorySlotKey
    if key and slots[key]==cell then slots[key]=nil end
    if worker.ShowingItems[id]==cell then
      worker.ShowingItems[id]=nil
      worker.CurWeaponCells[id]=nil
    end
    if worker.CurPretectItems[id]==cell then
      worker.CurPretectItems[id]=nil
      worker.CurPretectTimes[id]=nil
    end
    worker:RemoveCDCell(cell)
    -- A retired wrapper can still be held by a native callback. Detach all
    -- controls so it can never repaint the next occupant of this Unity slot.
    cell.Controls={}
    cell.go=nil
    cell.transform=nil
    cell.localInventorySlotKey=nil
  end

  local function clear(worker)
    for _,cell in pairs(worker.localInventorySlots) do retire(worker,cell) end
  end

  local function claim(worker,cell,go)
    local key=slotKey(go)
    if not key then return end
    local slots=worker.localInventorySlots
    local occupant=slots[key]
    if occupant and occupant~=cell then retire(worker,occupant) end
    local previous=worker.ShowingItems[cell.itemid]
    if previous and previous~=cell then retire(worker,previous) end
    local oldKey=cell.localInventorySlotKey
    if oldKey~=key then
      if oldKey and slots[oldKey]==cell then slots[oldKey]=nil end
      cell.Controls={}
    end
    cell.go=go
    cell.transform=go.transform
    cell.localInventorySlotKey=key
    slots[key]=cell
    if cell.itemid and cell.itemid>0 and g_ModProp.GetItemInfo(cell.itemid) then
      worker.ShowingItems[cell.itemid]=cell
      local tip=cell.transform:Find('equipedTip')
      if g_IsReal(tip) then worker.CurWeaponCells[cell.itemid]=tip.gameObject end
    end
  end

  local function current(worker,index,go)
    local item=worker.showGridsSort and worker.showGridsSort[index]
    local key=slotKey(go)
    if not item or not item.tid or not key then return nil end
    local cell=worker.localInventorySlots[key]
    if not cell or cell.itemid~=item.itemid or worker.ShowingItems[item.itemid]~=cell then
      cell=g_ItemCell.new(go,item.itemid,item.tid)
      worker:PushItemCell(cell,go)
    end
    return cell
  end

  function A.install_inventory_ui(worker)
    worker=worker or BagWorker
    if not enabled() or not worker or worker.localInventoryUiVersion==1 then return end
    if worker.name~='BagWorker' or type(worker.PushItemCell)~='function'
      or type(worker.Showitems)~='function' then return end
    worker.localInventoryUiVersion=1
    worker.localInventorySlots={}
    local push=worker.PushItemCell
    worker.PushItemCell=function(self,cell,go,...)
      if enabled() then
        claim(self,cell,go)
        if not cell.localInventoryBind then
          local bind=cell.BindDefaultCtls
          cell.localInventoryBind=true
          cell.BindDefaultCtls=function(value,...)
            -- Native quantity updates can move an existing cell directly.
            -- Reconcile ownership before binding its new control references.
            if enabled() then claim(self,value,value.go) end
            return bind(value,...)
          end
        end
      end
      return push(self,cell,go,...)
    end
    local show=worker.Showitems
    worker.Showitems=function(self,...)
      if enabled() then clear(self) end
      return show(self,...)
    end
    local select=worker.UpdateShowCallBack
    if type(select)=='function' then
      worker.UpdateShowCallBack=function(self,index,go,...)
        if not enabled() then return select(self,index,go,...) end
        local cell=current(self,index,go)
        if cell then cell:SetSelected(cell.itemid==self.curSelItemID) end
      end
    end
    local tips=worker.UnpdateShowItemShortTips
    if type(tips)=='function' then
      worker.UnpdateShowItemShortTips=function(self,index,go,...)
        if not enabled() then return tips(self,index,go,...) end
        local cell=current(self,index,go)
        if cell then cell:SetShorttipsShow(g_ModProp.GetItemInfo(cell.itemid)) end
      end
    end
    local dispose=worker.OnDispose
    worker.OnDispose=function(self,...)
      clear(self)
      return dispose(self,...)
    end
    -- A prefab can bind its initial rows before OnStart begins listening.
    -- Discard those untracked wrappers, then bind only the visible rows.
    for _,cell in pairs(worker.ShowingItems) do retire(worker,cell) end
    if worker.showGridsSort and g_IsReal(worker.InfiniteScrollView) then
      help:UIInFiniteScrollUpdateAllCurShow(worker.InfiniteScrollView,function(index,go)
        current(worker,index,go)
      end)
    end
  end

  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    if self.name=='BagWorker' then A.install_inventory_ui(self) end
    return listen(self,...)
  end)
  A.install_inventory_ui()
  A.inventoryUiConsumerVersion=1
end
-- END INVENTORY UI BINDINGS V1

-- item-missing-transform-forms-v1; authorized local cosmetic definitions from original NPC models.
if not g_NextItemMissingForms and g_data and g_data.find_transform then
  g_NextItemMissingForms=true
  local native=g_data.find_transform
  local definitions={
    [35027]={id=35027,name="银矿",models={[0]="Assets/_RESOURCES/MODEL/MINERAL/silvermine_001.prefab"},min=0.8,max=1.2,seconds=600,radius=0.7,height=1.6},
    [35028]={id=35028,name="金矿",models={[0]="Assets/_RESOURCES/MODEL/MINERAL/goldmine_001.prefab"},min=0.8,max=1.2,seconds=600,radius=0.83,height=1.6},
    [35029]={id=35029,name="落地灯",models={[0]="Assets/_RESOURCES/MODEL/INTERACTION/floorlamp_001.prefab",[1]="Assets/_RESOURCES/MODEL/INTERACTION/floorlamp_002.prefab"},min=0.8,max=1.2,seconds=600,radius=0.52,height=2},
    [35030]={id=35030,name="落地福灯",models={[0]="Assets/_RESOURCES/MODEL/INTERACTION/FURNITURE/light_fu_001.prefab",[1]="Assets/_RESOURCES/MODEL/INTERACTION/FURNITURE/light_fu_002.prefab"},min=0.8,max=1.2,seconds=600,radius=0.2,height=0.1},
    [35042]={id=35042,name="猪",models={[0]="Assets/_RESOURCES/MODEL/MONSTERS/LIVESTOCK/pig_001.prefab"},min=0.8,max=1.2,seconds=600,radius=0.7,height=1.26},
    [35043]={id=35043,name="棕马",models={[0]="Assets/_RESOURCES/MODEL/MONSTERS/MOUNTS/horse_001.prefab"},min=0.8,max=1.2,seconds=600,radius=1.4,height=2},
    [35044]={id=35044,name="蓝马",models={[0]="Assets/_RESOURCES/MODEL/MONSTERS/MOUNTS/horse_002.prefab"},min=0.8,max=1.2,seconds=600,radius=1.4,height=2.8},
    [35045]={id=35045,name="红马",models={[0]="Assets/_RESOURCES/MODEL/MONSTERS/MOUNTS/horse_003.prefab"},min=0.8,max=1.2,seconds=600,radius=1.4,height=2.8},
    [35046]={id=35046,name="陆行鸟",models={[0]="Assets/_RESOURCES/MODEL/MONSTERS/MOUNTS/chocobo_001.prefab"},min=0.8,max=1.2,seconds=600,radius=0.8,height=2.8},
    [35047]={id=35047,name="公牛",models={[0]="Assets/_RESOURCES/MODEL/MONSTERS/BEAST/bull_001.prefab"},min=0.8,max=1.2,seconds=600,radius=1.2,height=1.72},
    [35048]={id=35048,name="绿蜥蜴",models={[0]="Assets/_RESOURCES/MODEL/MONSTERS/BEAST/lizard_green_001.prefab"},min=0.8,max=1.2,seconds=600,radius=0.5,height=1.7},
    [35049]={id=35049,name="红蜥蜴",models={[0]="Assets/_RESOURCES/MODEL/MONSTERS/BEAST/lizard_red_001.prefab"},min=0.8,max=1.2,seconds=600,radius=0.5,height=1.7},
    [35050]={id=35050,name="黄蜥蜴",models={[0]="Assets/_RESOURCES/MODEL/MONSTERS/BEAST/lizard_yellow_001.prefab"},min=0.8,max=1.2,seconds=600,radius=0.5,height=1.7},
    [35051]={id=35051,name="蓝蜥蜴",models={[0]="Assets/_RESOURCES/MODEL/MONSTERS/BEAST/lizard_blue_001.prefab"},min=0.8,max=1.2,seconds=600,radius=0.5,height=1.7},
    [35052]={id=35052,name="豆娃",models={[0]="Assets/_RESOURCES/MODEL/MONSTERS/ELITE/douwa_002.prefab"},min=0.8,max=1.2,seconds=600,radius=0.26,height=0.95}
  }
  local cache={}
  g_data.find_transform=function(id)
    local value=native(id)
    if value and value.model and value.time then return value end
    local d=definitions[tonumber(id)]
    if not d then return value end
    if cache[id] then return cache[id] end
    local f={itemid=d.id,name=d.name,min_size=d.min,max_size=d.max,time=d.seconds,skill={-1,-1},radius=d.radius,height=d.height,effect={},interactions={},icons={},model={}}
    for status,model in pairs(d.models) do f.model[status]={path=model} end
    function f:modelPath(status) local m=self.model[status or 0];return m and m.path end
    function f:modelPathSplit(status) local model=self:modelPath(status);return model and model:match("([^/]+)%.prefab$") end
    function f:iconName(order) return nil end
    function f:effectParam() return nil end
    function f:getInteractByOrder(order) return nil end
    cache[id]=f
    return f
  end
end

-- item-objective-choice-v1; source deployment only; never executed by maintenance tooling.
do
    local choices = {
    [21001] = "冒险者,以活人之身踏入英灵圣殿需要证明你的智慧与勇气,选择你的英勇之旅完成它获得前往圣殿的资格。\n选择勇气之旅:击败毒液龙王证明你的勇气。\n选择智慧之旅:寻找传说中的珍肴,能引诱红色的巨兽世间少有,寻找5个来证明你的智慧。\n销毁道具后等待2分钟后可以重新领取任务,领取时任务将随机。\n本服智慧提交：罕见饲喂肉 × 5",
    [21002] = "冒险者,以活人之身踏入英灵圣殿需要证明你的智慧与勇气,选择你的英勇之旅完成它获得前往圣殿的资格。\n选择勇气之旅:击败冰毒液龙王证明你的勇气。\n选择智慧之旅:寻找5株雪境植物来证明你的智慧,听闻它覆霜而生,不染尘埃。\n销毁道具后等待2分钟后可以重新领取任务,领取时任务将随机。\n本服智慧提交：霜冻之花 × 5",
    [21003] = "冒险者,以活人之身踏入英灵圣殿需要证明你的智慧与勇气,选择你的英勇之旅完成它获得前往圣殿的资格。\n选择勇气之旅:击败冰毒液龙证明你的勇气。\n选择智慧之旅:寻找5颗雪境植物来证明你的智慧,听闻清脆香甜,还有一层冰冻外壳。\n销毁道具后等待2分钟后可以重新领取任务,领取时任务将随机。\n本服智慧提交：冰河松果 × 5",
    [21097] = "冒险者,以活人之身踏入英灵圣殿需要证明你的智慧与勇气,选择你的英勇之旅完成它获得前往圣殿的资格。\n选择勇气之旅:击败岩火剑齿虎王证明你的勇气。\n选择智慧之旅:寻找5个带有梦幻气息的彩色泡沫,来证明你的智慧。\n本服智慧提交：梦幻水母 × 5",
    [21098] = "冒险者,以活人之身踏入英灵圣殿需要证明你的智慧与勇气,选择你的英勇之旅完成它获得前往圣殿的资格。\n选择勇气之旅:击败北境雪人证明你的勇气。\n选择智慧之旅:寻找5颗包裹着寒冰的矿石,冰冷坚硬,诞生于极寒地带,来证明你的智慧。\n本服智慧提交：北境寒冰 × 5",
    }
    local previousUse = g_ModProp.Use
    g_ModProp.Use = function(itemid, needTarget, count)
        local item = g_ModProp.GetItemInfo(itemid)
        local description = item and choices[item.tid]
        if not description then return previousUse(itemid, needTarget, count) end
        if tonumber(count or 1) ~= 1 then return g_ShowError(87) end
        local function submit(selection)
            local current = g_ModProp.GetItemInfo(itemid)
            if not current or current.tid ~= item.tid or g_MainRole.SendChangeLine then return end
            if not g_MainRole.CanIUseProps(current.tid) then return g_ShowError(466026) end
            local data = g_data.find_item(current.tid)
            if not data then return end
            local message = g_msgfmt:mf_gridopt()
            message:set_itemid(itemid)
            message:set_count(1)
            message:set_opttype(g_msgfmt.mf_gridopt_opttype_use)
            message:add_params(selection)
            if data.cast_time and data.cast_time > 0 then message.casttime = data.cast_time * 1000 end
            g_SendMsg(g_msg.MSG_REQ_ITEMOPT, message)
        end
        g_PushEvent(g_EventID.Event_ShowMsgBox, {
            str = description,
            labbtn1 = "勇气之旅", funct = function() submit(1) end,
            labbtn2 = "智慧之旅", funct2 = function() submit(2) end
        })
    end
end

-- transformation-interaction-cooldown-v1; source deployment only, never run by maintenance tooling.
do
    -- Original MainRole.AddTransformSkillCD reads undefined CDList. A committed
    -- 386 acknowledgement starts its actual native option timer and saves it.
    g_MainRole.AddTransformSkillCD = function(option)
        local form = g_MainRole.TransformID
        if not form or form <= 0 then return end
        local data = g_data.find_transform(form)
        local action = data and data:getInteractByOrder(option)
        if not action then return end
        local seconds = tonumber(action.cd or action[5]) or 0
        if seconds <= 0 then return end
        g_MainRole.Transform_SavedSkillCDS = g_MainRole.Transform_SavedSkillCDS or {}
        g_MainRole.Transform_SkillCD = g_MainRole.Transform_SkillCD or {}
        g_MainRole.Transform_SavedSkillCDS[option] = g_MainRole.ServerTime + seconds
        g_MainRole.Transform_SkillCD[option] = {
            over = Time.realtimeSinceStartup + seconds, cd = seconds, transformid = form
        }
        g_MainRole.SaveTransformSkillCD()
        g_PushEvent(g_EventID.Event_Update_CD)
    end
end

-- BEGIN HOME CONSOLE CONSUMERS V1
-- Source-only compatibility consumers. Publication tooling never invokes these.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  -- NEXT HOME SHIELD CLOCK V21: private normal activation3h + recharge24h.
  -- Original new-home protection remains independent (param157).
  local nativeFindParams=g_data.find_params
  A.replace(g_data,'find_params',function(id,...)
    if A.is_compat_server() then
      if tonumber(id)==71 then return 10800 end
      if tonumber(id)==70 then return 86400 end
    end
    return nativeFindParams(id,...)
  end)
  local patched=setmetatable({},{__mode='k'})
  local panelPatched=setmetatable({},{__mode='k'})

  local function refreshBagCounts(templates)
    if not g_ModProp or type(g_ModProp.ForeachGrids)~='function' then return end
    local totals={}
    for tid in pairs(templates) do totals[tid]=0 end
    g_ModProp.ForeachGrids(function(_,item)
      if not item then return end
      local tid,count=tonumber(item.tid),tonumber(item.count)
      if totals[tid]~=nil and count and count>0 then totals[tid]=totals[tid]+count end
    end)
    for tid,count in pairs(totals) do g_ModProp.Counts[tid]=count end
  end

  local function replacePanelMethod(worker,key,decorate)
    local original=worker[key]
    if type(original)~='function' then return end
    local replacement=decorate(original)
    A.replace(worker,key,replacement)
    -- ListenEvent stores the function itself before OnStart. Replace those
    -- stored callbacks too, before StartListenLuaEvents registers the worker.
    for _,listeners in pairs({worker._LuaEventListeners,worker._EventKeys}) do
      for id,callback in pairs(listeners or {}) do
        if callback==original then A.replace(listeners,id,replacement) end
      end
    end
  end

  local function refreshSelectedTalent(self)
    local tid=tonumber(self.curShowInfotid)
    local cell=tid and self.talentObjs and self.talentObjs[tid]
    local data=tid and g_data.find_talent(tid)
    if not data or not g_IsReal(cell) or not g_IsReal(self.go) then return end
    local panel=self:Find('RightPannel/InfoPanel')
    if not g_IsReal(panel) or not panel.activeSelf then return end
    local previousTid,previousRank=self.curUnlockTid,self.curUnlockLv
    self.curUnlockTid=-1
    self.curUnlockLv=0
    local ok,failure=pcall(self.ShowCurSelectedTalentInfo,self,tid,data,cell)
    self.curUnlockTid,self.curUnlockLv=previousTid,previousRank
    if not ok then error(failure) end
  end

  local function invitationKey(family,target)
    return tostring(family)..':'..tostring(target)
  end

  local function clearFamilyInvitationViews(self,kind)
    for button,binding in pairs(self._homeInvitationViews or {}) do
      if binding.kind==kind or not g_IsReal(button) then self._homeInvitationViews[button]=nil end
    end
  end

  local function bindFamilyInvitation(self,button,target,label,kind)
    local binding={button=button,label=label,target=target,family=g_ModFamily.Pid,sent=false,kind=kind}
    self._homeInvitationViews=self._homeInvitationViews or {}
    self._homeInvitationViews[button]=binding
    return binding
  end

  local function sendFamilyInvitation(self,binding)
    if binding.sent or binding.family~=g_ModFamily.Pid or not g_IsReal(self.go) then return end
    local key=invitationKey(binding.family,binding.target)
    self._homeInvitationPending=self._homeInvitationPending or {}
    if self._homeInvitationPending[key] then return end
    local pending={}
    self._homeInvitationPending[key]=pending
    -- Keep the button and its normal label until the server accepts. The
    -- pending entry coalesces repeated clicks, including a one-key request.
    g_ModFamily.RequestOpt(g_msgfmt.mf_family_opt_opt_family_invitation,binding.target,-1,'',binding.family)
    LuaTimer.Add(15000,function()
      if self._homeInvitationPending and self._homeInvitationPending[key]==pending then
        self._homeInvitationPending[key]=nil
      end
    end)
  end

  local requestFamilyRecruitment

  local function recruitmentNotice(self,text)
    if not g_IsReal(self.go) then return end
    local empty=self:Find('InviteListPanel/LabNull')
    if not g_IsReal(empty) then return end
    local label=empty:GetComponent(UILabel)
    if not label then return end
    if not self._homeRecruitEmptyText then self._homeRecruitEmptyText=label.text end
    label.text=text or self._homeRecruitEmptyText
    if text then empty:SetActive(true) end
  end

  local function bindNearbyFamilyInvitations(original,self,go,event85,...)
    event85=event85 or {}
    event85.infos=event85.infos or {}
    local rows={}
    clearFamilyInvitationViews(self,'nearby')
    -- Let the native renderer bind its normal list first. UISlotHolder exposes
    -- its visible rows by zero-based index; no temporary SetOnClick override
    -- may interrupt construction of the recruitment panel itself.
    recruitmentNotice(self,nil)
    local result=original(self,go,event85,...)
    if not event85._homeLoading then self._homeRecruitLoading=nil end
    local holder=self:Find('InviteListPanel/MemberHolder',UISlotHolder)
    if holder then
      for index,info in ipairs(event85.infos) do
        local cell=holder:GetVisibleChildByIndex(index-1)
        if g_IsReal(cell) then
          local button=cell.transform:Find('BtnOK')
          local label=cell.transform:Find('LabInvited')
          if g_IsReal(button) and g_IsReal(label) then
            local binding=bindFamilyInvitation(self,button.gameObject,info.pid,label.gameObject,'nearby')
            rows[#rows+1]=binding
            self:SetOnClick(button.gameObject,function() sendFamilyInvitation(self,binding) end)
          end
        end
      end
    end
    self:SetOnClick(self:Find('InviteListPanel/BtnOneKey'),function()
      for _,binding in ipairs(rows) do sendFamilyInvitation(self,binding) end
    end)
    self:SetOnClick(self:Find('InviteListPanel/BtnRefresh'),function()
      if (self.nearroleRefreshtime or 0)>0 then return end
      requestFamilyRecruitment(self)
      self.nearroleRefreshtime=5
    end)
    return result
  end

  requestFamilyRecruitment=function(self)
    if not g_IsReal(self.go) then return end
    if (tonumber(g_MainRole.FamilyPower) or 0)<=g_share.Power_Title_User then
      g_ShowError(g_share.Error_Authority_Lack)
      return
    end
    if self._homeRecruitLoading then return end
    local pending={family=g_ModFamily.Pid,go=self.go}
    self._homeRecruitLoading=pending
    -- Open the native panel immediately, with a loading/empty state. Candidate
    -- data still comes exclusively from the real 140/40 -> 281 request.
    self:SynchNearRoleList(self.go,{infos={},_homeLoading=true})
    recruitmentNotice(self,'正在加载可招募成员…')
    g_ModFamily.RequestOpt(g_msgfmt.mf_family_opt_opt_family_recruit)
    LuaTimer.Add(10000,function()
      if self._homeRecruitLoading==pending then
        self._homeRecruitLoading=nil
        if self.go==pending.go and g_ModFamily.Pid==pending.family then
          recruitmentNotice(self,'未收到招募列表，请点击刷新重试')
        end
      end
    end)
  end

  local function installPanels(worker)
    if not worker or panelPatched[worker] then return end
    if worker.name=='FamilyWorker' then
      panelPatched[worker]=true
      replacePanelMethod(worker,'SetOnClick',function(original)
        return function(self,button,callback,...)
          if g_IsReal(button) then
            local recruit=button.transform:Find('RecruitMember')
            local basic=button.transform:Find('BasicInformation')
            if g_IsReal(recruit) and recruit.gameObject.activeSelf and g_IsReal(basic) and not basic.gameObject.activeSelf then
              local open=function() requestFamilyRecruitment(self) end
              original(self,recruit.gameObject,open)
              return original(self,button,open,...)
            end
          end
          return original(self,button,callback,...)
        end
      end)
      replacePanelMethod(worker,'SynchNearRoleList',function(original)
        return function(self,go,event85,...)
          return bindNearbyFamilyInvitations(original,self,go,event85,...)
        end
      end)
      replacePanelMethod(worker,'OnSynchFriendInfoList',function(original)
        return function(self,go,event85,...)
          local result=original(self,go,event85,...)
          if not event85 or event85.type~=g_msgfmt.mf_friend_info_type_searchresult or not g_IsReal(self.SearchResult) then return result end
          clearFamilyInvitationViews(self,'search')
          local members=event85.members or {}
          local member=members[#members]
          if not member then return result end
          local button=self.SearchResult.transform:Find('PersonCell/BtnRequest')
          if not g_IsReal(button) then return result end
          local binding=bindFamilyInvitation(self,button.gameObject,member.pid,nil,'search')
          self:SetOnClick(button.gameObject,function()
            if member.familyname~='' then g_ShowError(49625) return end
            sendFamilyInvitation(self,binding)
          end)
          return result
        end
      end)
      replacePanelMethod(worker,'OnReturnOpt',function(original)
        return function(self,go,event85,...)
          local result=original(self,go,event85,...)
          if event85 and event85.opttype==g_msgfmt.mf_family_opt_opt_family_recruit then
            if event85.errorid~=g_share.Error_OK then
              self._homeRecruitLoading=nil
              recruitmentNotice(self,'招募列表获取失败，请点击刷新重试')
            end
            return result
          end
          if not event85 or event85.opttype~=g_msgfmt.mf_family_opt_opt_family_invitation then return result end
          local key=invitationKey(event85.familyid,event85.targetpid)
          local pending=self._homeInvitationPending and self._homeInvitationPending[key]
          if self._homeInvitationPending then self._homeInvitationPending[key]=nil end
          local changed=false
          for button,binding in pairs(self._homeInvitationViews or {}) do
            if invitationKey(binding.family,binding.target)==key and binding.family==g_ModFamily.Pid and g_IsReal(button) then
              if event85.errorid==g_share.Error_OK then
                changed=changed or not binding.sent
                binding.sent=true
                if g_IsReal(binding.label) then
                  button:SetActive(false)
                  binding.label:SetActive(true)
                end
              elseif not binding.sent and g_IsReal(binding.label) then
                button:SetActive(true)
                binding.label:SetActive(false)
              end
            end
          end
          -- ModFamily.OnOptRetun already renders an actual refusal (including
          -- the departure CD). Show success only for this accepted operation.
          if event85.errorid==g_share.Error_OK and (pending or changed) then g_ShowError(32058) end
          return result
        end
      end)
    elseif worker.name=='NewTalent' then
      panelPatched[worker]=true
      replacePanelMethod(worker,'InitBaseInfos',function(original)
        return function(self,...)
          local result=original(self,...)
          -- The shipped prefab contains preview values (4, 199/200 and 3/3).
          -- Bind every node first, then paint the authoritative module cache
          -- before OnStart requests its fresh full snapshot. A missed/delayed
          -- panel notification must never leave those preview values visible.
          local params=g_data.find_params_array(g_share.ArrayParam_Talent)
          self.useItemMaxCount=params[1]
          self:ShowAllInfos()
          self.curTlv=g_ModTalent.Lv
          return result
        end
      end)
      replacePanelMethod(worker,'ShowCurSelectedTalentInfo',function(original)
        return function(self,tid,data,cell,...)
          local templates={}
          for _,rank in ipairs(data.item_id or {}) do
            for _,cost in ipairs(rank[2] or {}) do
              local item=tonumber(cost[1])
              if item and item>0 then templates[item]=true end
            end
          end
          refreshBagCounts(templates)
          original(self,tid,data,cell,...)
          -- Explain the actual locked condition instead of leaving an inert
          -- grey button after the preceding node has already reached its cap.
          local blocked=self:Find('RightPannel/InfoPanel/Btn/Notunlocked')
          self:SetOnClick(blocked,function()
            if (tonumber(g_ModTalent.Lv) or 0)<(tonumber(data.lv) or 1) then
              g_ShowError('需要内丹'..tostring(data.lv)..'级（当前'..tostring(g_ModTalent.Lv)..'级）')
            else
              g_ShowError('请先将前置节点全部凝满')
            end
          end)
        end
      end)
      replacePanelMethod(worker,'OnSynch',function(original)
        return function(self,go,event85,...)
          if event85 and g_IsReal(self.go) and self.talentObjs then
            -- ModTalent has already applied the authoritative rank before
            -- dispatching this worker event. Paint counts, node masks and the
            -- selected detail before the old callback runs success effects.
            -- Its selected-node path paints children before its animation;
            -- an interrupted effect must not leave this node at 0/2 or 1/2.
            self:ShowAllInfos()
            self.curTlv=g_ModTalent.Lv
            refreshSelectedTalent(self)
          end
          -- Retain the original success notification and effect exactly once.
          return original(self,go,event85,...)
        end
      end)
      replacePanelMethod(worker,'OnPropSynch',function(original)
        return function(self,...)
          local result=original(self,...)
          refreshSelectedTalent(self)
          return result
        end
      end)
    elseif worker.name=='FamilyUpgradeWorker' then
      panelPatched[worker]=true
      -- ID193 is also sent after inventory/full-family refreshes. Keep the
      -- authoritative packet outside one worker's lifetime, and use numeric
      -- template keys on both Lua/protobuf runtimes. Never use the request
      -- echo (ID194) as the donated total.
      local function normalizeCosts(arg)
        if not arg or arg.errorid~=nil and tonumber(arg.errorid)~=tonumber(g_share.Error_OK) then return nil end
        local values={}
        for _,cost in ipairs(arg.values or {}) do
          local tid,count=tonumber(cost.id),tonumber(cost.value)
          if tid and tid>0 and count and count>=0 then
            values[#values+1]={id=tid,value=count}
          end
        end
        return {errorid=g_share.Error_OK,values=values}
      end
      local function identity()
        return tostring(g_ModFamily.Pid),tonumber(g_ModFamily.Level)
      end
      if not A.familyUpgradeReceive then
        local previous=g_MsgHandle[g_msg.MSG_SYNCH_FAMILY_LEVELCOSTS]
        A.familyUpgradeReceive=function(arg)
          local result=previous and previous(arg)
          if result==false then return false end
          local costs=normalizeCosts(result and result~=true and result or arg)
          if costs then
            local family,level=identity()
            A.familyUpgradeState={family=family,level=level,costs=costs}
            -- An open worker can have a callback captured before this
            -- compatibility decorator. Update it directly as well; the native
            -- message event remains registered and receives normalized values.
            local active=FamilyUpgradeWorker
            if active and g_IsReal(active.go) and active.costsHolder then
              active:UpdateLevelCosts(active.go,costs)
            end
            return costs
          end
          return result
        end
        A.replace(g_MsgHandle,g_msg.MSG_SYNCH_FAMILY_LEVELCOSTS,A.familyUpgradeReceive)
      end
      local function refreshNeeds()
        local family=g_data.find_family(g_ModFamily.Level)
        local templates={}
        for _,need in ipairs(family and family.material or {}) do
          local tid=tonumber(need.tid or need[1])
          if tid and tid>0 then templates[tid]=true end
        end
        refreshBagCounts(templates)
      end
      local function currentCosts(self)
        local family,level=identity()
        if self.nativeUpgradeMaterialFamily~=family or self.nativeUpgradeMaterialLevel~=level then
          self.nativeUpgradeMaterials={values={}}
          self.nativeUpgradeMaterialFamily=family
          self.nativeUpgradeMaterialLevel=level
        end
        local state=A.familyUpgradeState
        if state and state.family==family and state.level==level then
          self.nativeUpgradeMaterials=state.costs
        end
        return self.nativeUpgradeMaterials or {values={}}
      end
      replacePanelMethod(worker,'ShowFamilyInfo',function(original)
        return function(self,...)
          local previous=self.nativeUpgradeLevel
          local level=tonumber(g_ModFamily.Level)
          local changed=previous~=level
          local result=original(self,...)
          self.nativeUpgradeLevel=level
          if changed then
            self:UpdateLevelCosts(self.go,nil)
            -- Covers a level changed by another family member as well as the
            -- current actor. This is the original read-only materials request.
            g_ModFamily.RequestOpt(g_msgfmt.mf_family_opt_opt_requestlevelcosts)
          end
          return result
        end
      end)
      replacePanelMethod(worker,'UpdateLevelCosts',function(original)
        return function(self,go,event85,...)
          local cached=currentCosts(self)
          local normalized=normalizeCosts(event85)
          if normalized then
            self.nativeUpgradeMaterials=normalized
            local family,level=identity()
            A.familyUpgradeState={family=family,level=level,costs=normalized}
            cached=self.nativeUpgradeMaterials
          end
          self.oneKeySubmitList={}
          self.nativeUpgradeWaiting=false
          refreshNeeds()
          -- Native costs come from the authored family table and are visible
          -- immediately. A missing/delayed donation packet must not erase the
          -- entire lower panel or both actions for an ordinary family member.
          return original(self,go,cached,...)
        end
      end)
      replacePanelMethod(worker,'OnPropsSynch',function(original)
        return function(self,...)
          return self:UpdateLevelCosts(self.go,nil)
        end
      end)
      replacePanelMethod(worker,'OnStart',function(original)
        return function(self,...)
          local result=original(self,...)
          -- Bind the final decorated methods after original registration;
          -- creation order differs between the two platform worker loaders.
          for _,binding in ipairs({
            {g_msg.MSG_SYNCH_PROPS,self.OnPropsSynch},
            {g_msg.MSG_SYNCH_FAMILYINFO,self.ShowFamilyInfo},
            {g_msg.MSG_SYNCH_FAMILY_LEVELCOSTS,self.UpdateLevelCosts},
            {g_msg.MSG_CHANGE_FAMILY_INFO,self.ShowFamilyInfo}
          }) do
            self._LuaEventListeners[binding[1]]=binding[2]
            g_ForceListenEvent(binding[1],self,binding[2])
          end
          self:UpdateLevelCosts(self.go,nil)
          return result
        end
      end)
    end
  end
  local function install(worker)
    if not worker or worker.name~='LaputaProtectWorker' or patched[worker] then return end
    patched[worker]=true
    local original=worker.ShowCosts
    A.replace(worker,'ShowCosts',function(self,...)
      if not A.is_compat_server() then return original(self,...) end
      local family=g_data.find_family(g_ModFamily.Level)
      if not family or not self.costsHolder then return end
      self.costEnough=true
      -- Original ShowPortectTime clears the holder before calling ShowCosts.
      -- Rebuild from the same original per-level costs that the server charges.
      for _,need in ipairs(family.protect or {}) do
        local tid=tonumber(need.tid or need[1])
        local count=tonumber(need.count or need[2])
        if tid and tid>0 and count and count>0 then
          local have=g_ModProp.ItemCount(tid)
          local child=self.costsHolder:PushChild(tid)
          local cell=g_ItemCell.new(child,-1,tid)
          cell:Bind(g_ItemCell.Ctl_QualitySprite,'')
          cell:Bind(g_ItemCell.Ctl_IconSprite,'icon')
          cell:Bind(g_ItemCell.Ctl_NameLabel,'name')
          cell:Bind(g_ItemCell.Ctl_CountNeedMaxLabel,'count')
          cell:SetCount(have,count)
          cell:ShowItemInfo()
          if have<count then self.costEnough=false end
        end
      end
      self.costsHolder:Reposition()
    end)
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    if A.is_compat_server() then install(self) installPanels(self) end
    return listen(self,...)
  end)
  if LaputaProtectWorker then install(LaputaProtectWorker) end
  if A.is_compat_server() then
    if FamilyWorker then installPanels(FamilyWorker) end
    if NewTalent then installPanels(NewTalent) end
    if FamilyUpgradeWorker then installPanels(FamilyUpgradeWorker) end
  end
end
-- END HOME CONSOLE CONSUMERS V1
-- item-career-consumers-v3; source deployment only, never run by maintenance tooling.
do
    local function listen(id, handler)
        local previous = g_MsgHandle[id]
        A.replace(g_MsgHandle, id, function(value)
            local result
            if previous then result = previous(value) end
            handler(result and result ~= true and result or value)
            return result
        end)
    end
    -- Native descriptors define scalar exp. These shipped Lua factories omit
    -- their object/return and mistakenly declare exp as an array.
    A.replace(g_msgfmt, "mf_seasonbattle_playerjobInfo", function(self, t)
        local o = self._new(t)
        self:_initField(o, "current_id", "int32")
        self:_initField(o, "sumexp", "int32")
        self:_initField(o, "lastfreshtime", "int64")
        self:_initArray(o, "sumitemcnt", "mf_idvalue_int")
        self:_initArray(o, "job_infos", "mf_seasonbattle_jobinfo")
        return o
    end)
    A.replace(g_msgfmt, "mf_seasonbattle_jobinfo", function(self, t)
        local o = self._new(t)
        self:_initField(o, "id", "int32")
        self:_initField(o, "level", "int32")
        self:_initField(o, "exp", "int32")
        self:_initArray(o, "receivelevelitem", "mf_idparam32_list")
        return o
    end)
    local missingSeasons = {
        [14] = {id=14,name="S13赛季-10月22日上午10点-12月3日上午9点59分（6周，42天）",camp_id={9,7,8},start_time=1792634400,end_time=1796263140,season_item={{81001,81556,5,100},{81002,81557,10,-1},{81003,81558,20,-1},{81008,81559,-1,-1}},personal_reward={{30,99,{{40072,1}}},{100,149,{{40072,1},{40370,1}}},{150,9999999,{{40072,1},{40370,1},{40673,1}}}},ranking_id={{1,{530,531,532,533,534,535}},{2,{536,537,538,539,540,541}},{3,{542,543,544,545,546,547,548}},{4,{549,550,551,552,553,554,555}},{5,{556,557,558,559,560,561,562,563}},{6,{564,565,566,567,568,569,570}}},percent_id=14,fast_item_id=181040,lowest_point=30,background_pic="Assets/_RESOURCES/TEXTURE/bg_CampSelection7.png",job={1,2,3,4}},
    }
    local findSeason = g_data.find_seasonbattle_season
    A.replace(g_data, "find_seasonbattle_season", function(id)
        return findSeason(id) or missingSeasons[id]
    end)
    local function prepareCareerWorker()
        if not SeasonJobWorker or not SeasonJobWorker.go then return end
        if SeasonJobWorker.localItemCareerPrepared == A then return end
        A.replace(SeasonJobWorker, "localItemCareerPrepared", A)
        -- Authorized local server policy: careers can be selected independently.
        -- The panel uses actual career state and does not invent camp membership.
        A.replace(SeasonJobWorker, "StartJudgeRequireInfo", function(self)
            if not g_ModSeasonBattle.SeasonData then
                local time = g_MainRole.GetServerTime()
                g_data.ForeachData("seasonbattle_season", function(id, data)
                    if data.start_time <= time and data.end_time > time then
                        g_ModSeasonBattle.SeasonIndex = id
                        g_ModSeasonBattle.StartTime = data.start_time
                        g_ModSeasonBattle.EndTime = data.end_time
                        g_ModSeasonBattle.SeasonData = data
                    end
                end)
                for id, data in pairs(missingSeasons) do
                    if data.start_time <= time and data.end_time > time then
                        g_ModSeasonBattle.SeasonIndex = id
                        g_ModSeasonBattle.StartTime = data.start_time
                        g_ModSeasonBattle.EndTime = data.end_time
                        g_ModSeasonBattle.SeasonData = data
                    end
                end
            end
            if not g_ModSeasonBattle.SeasonData then return end
            self.go:SetActive(true)
            g_PushEvent(g_EventID.Event_ShowOrHideMainForm, false)
            g_PCStopInput(false)
            g_Camera:EnableBlur(true)
            if g_ModSeasonBattle.CurJobId and g_ModSeasonBattle.CurJobId > 0 then
                self:ShowOccupationPanel()
            else
                self:ShowCareerChoicePanel()
            end
        end)
    end
    listen(g_msg.MSG_SYNCH_SEASONBATTLE_JOBINFO, function(data)
        -- Login and earned experience also push 678. Installing the panel
        -- consumer must not open the UI, blur the camera or stop movement.
        if data then prepareCareerWorker() end
    end)
    local items = {
        [93001] = {job=1,name="除魔师"},
        [93002] = {job=1,name="除魔师"},
        [93003] = {job=1,name="除魔师"},
        [93004] = {job=2,name="农夫"},
        [93005] = {job=2,name="农夫"},
        [93006] = {job=2,name="农夫"},
        [93007] = {job=3,name="探险家"},
        [93008] = {job=3,name="探险家"},
        [93009] = {job=3,name="探险家"},
        [93010] = {job=4,name="商人"},
        [93011] = {job=4,name="商人"},
    }
    local oldUse = g_ModProp.Use
    local pending
    A.replace(g_ModProp, "Use", function(itemid, needTarget, count)
        local item = g_ModProp.GetItemInfo(itemid)
        local rule = item and items[item.tid]
        if not rule or g_ModSeasonBattle.CurJobId == rule.job then
            return oldUse(itemid, needTarget, count)
        end
        g_PushEvent(g_EventID.Event_ShowMsgBox, {
            str = "将当前职业切换为" .. rule.name .. "后使用？已获得的职业等级会保留。",
            funct = function()
                pending = { item = itemid, template = item.tid, job = rule.job,
                    owner = g_MainRole.PID, count = count or 1, at = Time.realtimeSinceStartup }
                local message = g_msgfmt:mf_seasonbattle_job_opt()
                message:set_opttype(2)
                message:set_jobid(rule.job)
                g_SendMsg(g_msg.MSG_REQ_SEASONBATTLE_JOB_OPT, message)
            end
        })
    end)
    listen(g_msg.MSG_REQ_SEASONBATTLE_JOB_OPT, function(data)
        if data and data.opttype == 1 and data.errorid == 1 then
            prepareCareerWorker()
            if SeasonJobWorker and SeasonJobWorker.go then
                SeasonJobWorker:StartJudgeRequireInfo()
            end
        end
        if not pending or not data or data.opttype ~= 2 or data.jobid ~= pending.job then return end
        local request = pending
        pending = nil
        if data.errorid ~= 1 or request.owner ~= g_MainRole.PID or Time.realtimeSinceStartup - request.at > 30 then return end
        local item = g_ModProp.GetItemInfo(request.item)
        if item and item.tid == request.template then oldUse(request.item, false, request.count) end
    end)
end

-- item-pocket-consumers-v2; source only, maintenance never executes Lua.
do
    local function listen(id, handler)
        local previous = g_MsgHandle[id]
        A.replace(g_MsgHandle, id, function(value)
            local result
            if previous then result = previous(value) end
            handler(result and result ~= true and result or value)
            return result
        end)
    end
    local info
    local pending
    local previousUse = g_ModProp.Use
    local function isHorn(item)
        local row = item and g_data.find_item(item.tid)
        if not row then return false end
        for _, effect in ipairs(row.effect or {}) do
            if effect.trigger == g_share.Trigger_Use and effect.effectid == g_share.Effect_CallLuaFunc
                and effect.value == 100523 then return true end
        end
        return false
    end
    A.replace(g_ModProp, "Use", function(itemid, target, count)
        local item = g_ModProp.GetItemInfo(itemid)
        if not isHorn(item) then return previousUse(itemid, target, count) end
        pending = {item=itemid, template=item.tid, target=target, count=count or 1,
            owner=g_MainRole.PID, at=Time.realtimeSinceStartup, phase="query"}
        local request = g_msgfmt:mf_pocket_opt()
        request:set_opt(1)
        g_SendMsg(g_msg.MSG_POCKET_OPT, request)
    end)
    listen(g_msg.MSG_SYNCH_POCKET_INFO, function(value)
        info = value
        if not pending or pending.phase ~= "query" then return end
        local request = pending
        if request.owner ~= g_MainRole.PID or Time.realtimeSinceStartup-request.at > 30 then pending=nil return end
        local item = g_ModProp.GetItemInfo(request.item)
        if not item or item.tid ~= request.template then pending=nil return end
        if not value or value.level <= 0 then
            pending=nil
            IronU.StartWorker("ContractWorker")
            return
        end
        request.phase="use"
        previousUse(request.item, request.target, request.count)
    end)
    listen(g_msg.MSG_REQ_ITEMOPT, function(value)
        if not pending or pending.phase ~= "use" or not value or value.itemid ~= pending.item then return end
        local request=pending
        pending=nil
        if value.errorid ~= g_share.Error_OK or request.owner ~= g_MainRole.PID
            or Time.realtimeSinceStartup-request.at > 30 or not info then return end
        -- Open only for this explicit successful horn use, after the server
        -- has committed the private spirit. Ordinary446 refreshes stay silent.
        IronU.StartWorker("PocketSpaceWorker", info)
    end)
end

-- item-missing-titles-v1; exact authored effect IDs/text, local plain title presentation.
do
    local titles = {
        {2082, "专业碰瓷", 3040083},
        {2083, "蚕宝宝", 3040084},
        {2084, "盘丝洞主", 3040085},
        {2096, "老板坐车吗", 3040097},
        {2194, "豆娃又被踩死啦", 3040195},
    }
    for _, title in ipairs(titles) do
        if not g_data.personalized[title[1]] then
            g_data.personalized[title[1]] = string.format(
                'return {%d,%q,%d,-1,"",{},-1,4,"","",0,"","",0,{},{},"",""}',
                title[1], title[2], title[3])
        end
    end
end

-- BEGIN VEHICLE CONSUMERS V1
do
    local A=assert(g_LocalAdapter,'local adapter required')
    local function sameVector(left,right)
        if left==nil or right==nil then return left==right end
        return left.x==right.x and left.y==right.y and left.z==right.z
    end
    local function sameVehicleModel(obj,info,tid)
        if not obj or obj.isDelete or not info or not obj.info or obj.tid~=(tid or info.tid) then return false end
        local row=g_data.find_npc(obj.tid)
        if not row or not row.vehicle_id or not g_data.find_vehicle(row.vehicle_id) then return false end
        local old=obj.info
        for _,key in ipairs({'masterid','laputapid','matrixid','modelstatus','mirror','driverpettid'}) do
            if old[key]~=info[key] then return false end
        end
        return sameVector(old.scale,info.scale)
    end
    if g_NPC and type(g_NPC.AddObj)=='function' then
        local add=g_NPC.AddObj
        A.replace(g_NPC,'AddObj',function(self,pid,info,tid,go,fromHome)
            local obj=g_Object.GetObj(pid)
            local value=tonumber(pid)
            if not value or value<=1000000000 or value>=1100000000
                or fromHome or go or not sameVehicleModel(obj,info,tid) then
                return add(self,pid,info,tid,go,fromHome)
            end
            -- Native AddObj always Delete()s an existing object. Vehicle
            -- Delete ejects every rider and sends155/1536, so a repeated9
            -- must update this same model without that lifecycle transition.
            local old=obj.info
            if tonumber(info.version or 0)<tonumber(old.version or 0) then return obj end
            -- An idle vehicle has controllerID=-1. Native remote driving returns
            -- immediately in that state, so drivePosInfo cannot apply a placement
            -- move. With no crew, use native AddObj to rebuild this same entity at
            -- its committed position/rotation; occupied updates keep their model.
            local moved=not sameVector(old.pos,info.pos) or not sameVector(old.rotation,info.rotation)
            if moved and (tonumber(old.controllerid) or -1)<0 and (tonumber(info.controllerid) or -1)<0
                and #(old.sitinfos or {})==0 and #(info.sitinfos or {})==0 then
                return add(self,pid,info,tid,go,fromHome)
            end
            obj.info=info
            obj.version=info.version
            obj.masterName2=info.mastername
            if info.name and info.name~='' then obj.name=info.name end
            obj.deleteTime=info.deletetime
            obj.recoverTime=info.recovertime
            obj.isShowNamePanelInLaputa=info.isshowname==1
            obj.pettid=info.driverpettid
            if obj.serverPosInfo and info.pos then
                obj.serverPosInfo:LoadServerVector3(info.pos,info.rotation)
            end
            for _,attribute in ipairs(info.attribs or {}) do
                obj.fightAttribs[attribute.id]=attribute.value
            end
            if obj.SetController then obj:SetController(info.controllerid or -1)
            else obj.controllerID=info.controllerid or -1 end
            if g_IsReal(obj.go) then
                obj:OnStatus(info.statustable or {})
                if info.pos and info.rotation and obj.controllerID~=g_MainRole.PID then
                    obj.drivePosInfo={npcid=pid,pos=info.pos,rotation=info.rotation,drift=0,brake=0,knock=0}
                end
                if obj.UpdateNameLabel and old.name~=info.name then obj:UpdateNameLabel(false) end
                local driver=g_MainRole.Status and g_MainRole.Status.drive
                if g_MainRole.DriveNPCID==pid and driver and driver>=g_share.Drive_Status_Drive
                    and driver<=g_share.Drive_Status_Passenger6 and MainPlayerWorker
                    and g_IsReal(g_MainRole.MainRoleTrans) then
                    local seat=driver==g_share.Drive_Status_Drive and (obj.driverRoot or obj.transform:Find('driver'))
                        or g_OtherRole.GetStatusPassenger(obj.passengerRoot or obj,driver)
                    if g_IsReal(seat) and g_MainRole.MainRoleTrans.parent~=seat then MainPlayerWorker:SynchDriveStatus() end
                end
            elseif obj.status then
                -- The original asynchronous model callback reads obj.info.
                -- Keep its latest controller/status while its model loads.
                obj.status:Load(info.statustable or {},true)
            end
            return obj
        end)
    end
    local function updateBoom(self)
        if not self.startFireBoom then self.nextBoomFrame=nil return end
        local now=Time.realtimeSinceStartup
        local previous=self.nextBoomFrame or now
        self.nextBoomFrame=now
        -- Real elapsed time keeps 30/60/144Hz clients on the same authored
        -- 35m/s +16m/s^2 trajectory. A background pause does not teleport.
        local remaining=math.min(math.max(now-previous,0),0.1)
        while remaining>0 and self.startFireBoom do
            local dt=math.min(remaining,0.03)
            remaining=remaining-dt
            if not self.lastForwardDir then
                self.lastForwardDir=g_MainRole.MainRoleTrans.forward
            end
            self.dropSpeedBoom=(self.dropSpeedBoom or 0)+16*dt
            local speed=tonumber(g_data.find_client_param(32))
            local moveDir=self.lastForwardDir*speed+Vector3.down*self.dropSpeedBoom
            self:Move(moveDir*dt)
            g_MainRole.UpdateMainRolePos()
            self.startCheckFall=false
            if not self.isflying then
                self:restPlayerAnima('Fly')
                self.isflying=true
                g_IsStartStopInput=false
            end
            self.checkGroudedTime=(self.checkGroudedTime or 0)+dt
            if self.IsGrounded and self.checkGroudedTime>=0.3 then
                self.startFireBoom=false
                self.drop_Speed=0
                self.lastForwardDir=nil
                self:restPlayerAnima(-1)
                self.isflying=false
                self.checkGroudedTime=0
                self.dropSpeedBoom=0
                self.nextBoomFrame=nil
                g_MainRole.SetClientStatus(g_share.Client_Status_None)
                g_PushEvent(g_EventID.Event_ShowHideFishUI,true)
                local request=g_msgfmt:mf_singleint64()
                request:set_id(g_MainRole.PID)
                g_SendMsg(g_msg.MSG_RABBITCANNON_LAND,request)
                g_IsStartStopInput=true
            end
        end
    end
    local function fuelLimit()
        local worker=FuelWorker
        if worker and worker.strworkername=='FuelBoxWorker' then
            return tonumber(g_data.find_params(g_share.Param_Npc_FuelTimeLimit))*3600
        end
    end
    local function refreshFuelBagCounts(worker,request)
        if not worker or not g_ModProp or type(g_ModProp.Counts)~='table'
            or type(g_ModProp.ForeachGrids)~='function' then return end
        local pid=request and request.pid or worker.pid
        local obj=pid and g_Object.GetObj(pid)
        local tid=obj and obj.tid or worker.tid
        local row=tid and g_data.find_npc(tid)
        if not row then return end
        local totals={}
        for _,effect in ipairs(row.effect or {}) do
            if effect.trigger==g_share.Trigger_InSmeltFuel
                and (effect.effectid==g_share.Effect_ChangeSmeltTime or effect.effectid==g_share.Effect_ChangeFuel)
                and (tonumber(effect.value) or 0)>0 then
                local fuel=tonumber(effect.triggerparam)
                if fuel and fuel>0 then totals[fuel]=0 end
            end
        end
        -- The native bag shows Grids, but FuelWorker enumerates Counts. A grid
        -- replacement need not carry the separate acquisition-count delta. Sum
        -- only this NPC's declared fuels from actual bag instances, including
        -- all bound/unbound stacks, before native list/quantity callbacks run.
        g_ModProp.ForeachGrids(function(_,item)
            if not item then return end
            local fuel,count=tonumber(item.tid),tonumber(item.count)
            if fuel and totals[fuel]~=nil and count and count>0 then
                totals[fuel]=totals[fuel]+count
            end
        end)
        for fuel,count in pairs(totals) do
            if tonumber(g_ModProp.Counts[fuel])~=count then
                print('Native fuel bag count refreshed; item '..fuel..'; bag '..count)
                g_ModProp.Counts[fuel]=count
            end
        end
    end
    local function wrapFuel(fn,method)
        return function(...)
            local args={...}
            local worker=method=='OnSubmitOver' and FuelWorker or args[1]
            local request=method=='OnStart' and args[3] or nil
            refreshFuelBagCounts(worker,request)
            local previous=g_data.find_params
            g_data.find_params=function(id,...)
                if id==93 then
                    local limit=fuelLimit()
                    if limit then return limit end
                end
                return previous(id,...)
            end
            local result={pcall(function() return fn(unpack(args)) end)}
            g_data.find_params=previous
            if not result[1] then error(result[2]) end
            return unpack(result,2)
        end
    end
    local function install(worker,name)
        if name=='MainPlayerWorker' and worker then
            A.replace(worker,'updateBoomPos',updateBoom)
        elseif name=='FuelWorker' and worker and not worker.nativeVehicleFuel then
            rawset(worker,'nativeVehicleFuel',true)
            for _,key in ipairs({'OnStart','OnSynchProps','OnSubmitOver'}) do
                if type(worker[key])=='function' then A.replace(worker,key,wrapFuel(worker[key],key)) end
            end
        end
    end
    install(MainPlayerWorker,'MainPlayerWorker')
    install(FuelWorker,'FuelWorker')
    local create=g_WorkerBase.NewWorker
    A.replace(g_WorkerBase,'NewWorker',function(name,...)
        local worker=create(name,...)
        if name=='MainPlayerWorker' or name=='FuelWorker' then
            local previous=getmetatable(worker) or {}
            local meta={}
            for key,value in pairs(previous) do meta[key]=value end
            meta.__newindex=function(self,key,value)
                if name=='MainPlayerWorker' and key=='updateBoomPos' then value=updateBoom
                elseif name=='FuelWorker' and type(value)=='function' and (key=='OnStart' or key=='OnSynchProps' or key=='OnSubmitOver') then value=wrapFuel(value,key) end
                if type(previous.__newindex)=='function' then return previous.__newindex(self,key,value) end
                rawset(self,key,value)
            end
            setmetatable(worker,meta)
        end
        return worker
    end)
    -- The native update uses a free `frameTime` variable in its one-second
    -- fuel checker. Supply the measured frame only for this original method.
    if g_NPC and type(g_NPC.CheckVehicleMove)=='function' then
        local check=g_NPC.CheckVehicleMove
        A.replace(g_NPC,'CheckVehicleMove',function(self,...)
            local before=frameTime
            frameTime=g_FrameTime or Time.deltaTime
            local args={...}
            local values={pcall(function() return check(self,unpack(args)) end)}
            frameTime=before
            if not values[1] then error(values[2]) end
            return unpack(values,2)
        end)
    end
end
-- END VEHICLE CONSUMERS V1
-- item-material-view-consumers-v1; original description/recipe graph, explicit local inspection action.
do
    local function listen(id, handler)
        local previous=g_MsgHandle[id]
        A.replace(g_MsgHandle,id,function(value)
            local result
            if previous then result=previous(value) end
            handler(result and result~=true and result or value)
            return result
        end)
    end
    local use = g_ModProp.Use
    local pending
    local function definition(item)
        if not item then return end
        local data=g_data.find_item(item.tid)
        if not data or data.consume then return end
        for _, effect in ipairs(data.effect or {}) do
            if effect.trigger == g_share.Trigger_Use and effect.effectid == g_share.Effect_CallLuaFunc
                and effect.value == 2024 and effect.target == 1 then
                local desc=g_LanguageText(data.description_text_id)
                if desc and (string.find(desc,"可用于合成制作",1,true) or string.find(desc,"隐藏着一段心酸的过往",1,true)) then return data,desc end
            end
        end
    end
    A.replace(g_ModProp,"Use",function(itemid,target,count)
        local item=g_ModProp.GetItemInfo(itemid)
        local data,desc=definition(item)
        if data then pending={item=itemid,template=item.tid,owner=g_MainRole.PID,at=Time.realtimeSinceStartup,description=desc} end
        return use(itemid,target,count)
    end)
    listen(g_msg.MSG_REQ_ITEMOPT,function(reply)
        if not pending or not reply or reply.itemid~=pending.item then return end
        local request=pending;pending=nil
        if reply.errorid~=g_share.Error_OK or request.owner~=g_MainRole.PID or Time.realtimeSinceStartup-request.at>30 then return end
        local current=g_ModProp.GetItemInfo(request.item)
        if not current or current.tid~=request.template then return end
        local options={}
        g_data.ForeachData("engrams",function(id,data)
            for _, cost in ipairs(data.material or {}) do
                if cost[1]==request.template then
                    options[#options+1]={id=id,name=g_LanguageText(data.name_text),count=cost[2]}
                    break
                end
            end
        end)
        table.sort(options,function(a,b)return a.id<b.id end)
        if #options==0 then
            g_PushEvent(g_EventID.Event_ShowMsgBox,{str=request.description})
        else
            local index=1
            local function choose()
                local recipe=options[index]
                g_PushEvent(g_EventID.Event_ShowMsgBox,{str=request.description.."\n\n"..recipe.name.."（"..index.."/"..#options.."）\n所需当前材料："..recipe.count,
                    labbtn1="查看配方",labbtn2="下一项",
                    funct=function()IronU.StartWorker("EngramTypeWorker",recipe.id*100)end,
                    leftClickNoCloseUI=true,funct2=function()index=index%#options+1;choose()end})
            end
            choose()
        end
    end)
end

-- BEGIN FLOATING HOME CONSUMERS V1
do
    local A=assert(g_LocalAdapter,'local adapter required')
    local function initializeAreaPermission()
        if not g_Placement then return end
        -- Match MainRole.OnSyncArea's default and its AND over the actual
        -- active area set. Do not synthesize an enter/leave message or erase
        -- area metadata. The native placement checks still decide the site.
        local floating=true
        for id,active in pairs((g_MainRole and g_MainRole.Areas) or {}) do
            if active then
                local area=g_data.find_area(id)
                if area then floating=floating and area.skyland end
            end
        end
        g_Placement.AreaCanPlaceFloatingLaputa=floating
    end
    if g_Placement and g_Placement.AreaCanPlaceFloatingLaputa==nil then initializeAreaPermission() end
    if g_Placement and type(g_Placement.StartPlaceFloatingLaputa)=='function' then
        local start=g_Placement.StartPlaceFloatingLaputa
        A.replace(g_Placement,'StartPlaceFloatingLaputa',function(self,...)
            if self.AreaCanPlaceFloatingLaputa==nil then initializeAreaPermission() end
            return start(self,...)
        end)
    end
    if type(A.reset)=='function' then
        local reset=A.reset
        A.replace(A,'reset',function(...)
            local values={reset(...)}
            initializeAreaPermission()
            return unpack(values)
        end)
    end
end
-- END FLOATING HOME CONSUMERS V1
-- item-recall-walking-v2; user rule, ordinary walking keeps native recall/item-transfer casts.
do
    local casting = g_ModProp.propCastingInfo
    local start = casting.StartPropCast
    local function walkingRecall(data)
        for _, effect in ipairs(data and data.effect or {}) do
            if effect.trigger == g_share.Trigger_Use and effect.effectid == g_share.Effect_CallLuaFunc
                and effect.value == 2007 and effect.target == 1 then return true end
        end
        return false
    end
    local function walkingData(data)
        local adjusted = {}
        for key, value in pairs(data) do adjusted[key] = value end
        local flags = adjusted.cast_interuptflag or 0
        if g_CheckFlag(flags, g_share.BuffRemove_Move) then flags = flags - 2 ^ g_share.BuffRemove_Move end
        adjusted.cast_interuptflag = flags
        adjusted.localWalkingTransferPolicy = A
        return adjusted
    end
    local function walkingCast(data)
        return data and data.localWalkingTransferPolicy == A or walkingRecall(data)
    end
    A.replace(casting, "StartPropCast", function(self, itemid, data)
        if not walkingRecall(data) then return start(self, itemid, data) end
        local adjusted = walkingData(data)
        start(self, itemid, adjusted)
        if self.isPropCasting and self.itemID == itemid and self.data == adjusted then
            -- The original final3s upload pause is intended for stationary
            -- casts. Keep authoritative ordinary walking uploads for this rule.
            self.isStopSendPos = false
        end
    end)
    local other = casting.StartOtherCast
    local function itemPanel(worker)
        return worker and worker.IsItemTransmit == true and not worker.IsMechaTransfer and
            ((worker.MODE_TRANSMIT ~= nil and worker.mode == worker.MODE_TRANSMIT) or
                (worker.MODE_TRANSMIT_MechaOpt ~= nil and worker.mode == worker.MODE_TRANSMIT_MechaOpt))
    end
    A.replace(casting, "StartOtherCast", function(self, callback, data)
        -- MapWorker.OnItemTransmit passes g_ItemTransmitData for both same-line
        -- and verified cross-line travel. ConfirmTransmission has an alternate
        -- item mode that uses the default cast data; retain its original callback.
        local itemTransfer = (g_ItemTransmitData ~= nil and data == g_ItemTransmitData) or
            ((data == nil or data == g_OtherCastData) and (itemPanel(MapWorker) or itemPanel(TransmitWorker)))
        if not itemTransfer then return other(self, callback, data) end
        local adjusted = walkingData(data or g_OtherCastData)
        other(self, callback, adjusted)
        if self.isPropCasting and self.itemID == -1 and self.data == adjusted then
            self.isStopSendPos = false
        end
    end)
    -- V24: do not invent a blanket cast cancellation for every client-status
    -- transition. Original movement/jump/swim/attack/damage/ride flags and real
    -- scene-transfer ownership still decide interruption. See channelV24.

end


-- BEGIN NEXT PLACEMENT CANCELLATION V1
-- Complete the native cancellation contract for every caller (riding, status
-- changes, death and scene transitions), independent of UI listener order.
do
    local adapter = assert(g_LocalAdapter, 'Local adapter must be installed first')
    local placement = assert(g_Placement, 'Native placement must be loaded first')
    local cancel = assert(placement.OnCancel, 'Native placement cancellation is required')
    local pushTip = assert(placement.PushErrorTip, 'Native placement tips are required')
    local cancelling = false

    adapter.replace(placement, 'PushErrorTip', function(self, ...)
        -- ClearPlacement sets placeStep to zero before publishing its old error
        -- list. That event would make MainForm's placement panel visible again,
        -- including when ShowBtnConfirm(false) calls OnCancel a second time.
        if self.placeStep == 0 then return end
        return pushTip(self, ...)
    end)

    adapter.replace(placement, 'OnCancel', function(self, ...)
        if cancelling then return end
        -- The model can still be loading; cancellation belongs to the placement
        -- operation, not to the lifetime of its green preview transform.
        local wasPlacing = (self.placeStep ~= nil and self.placeStep ~= 0) or self.transform ~= nil
        cancelling = true
        local ok, result = pcall(cancel, self, ...)
        cancelling = false
        if not ok then error(result, 0) end
        if wasPlacing then
            -- Clear cached hint rows with the now-empty native error collection
            -- before hiding the panel, so the next placement has no stale tips.
            g_PushEvent(g_EventID.Event_UpDatePlacementTabel, self.CurrentErrors)
            -- Use native events so each UI layout closes confirm/return/rotate/
            -- align controls, placement tips and temporary placement permissions.
            -- Native ShowBtnConfirm also refreshes skill and weapon controls.
            g_PushEvent(g_EventID.Event_ShowBtnConfirm, false)
            g_PushEvent(g_EventID.Event_ShowOperateButton, g_MainRole.IsAlive())
        end
        return result
    end)
    adapter.placementCancellationVersion = 1
end
-- END NEXT PLACEMENT CANCELLATION V1
-- item-action-feedback-v1; actual committed vital gains are delivered by the server.
do
    local previousListen = g_WorkerBase.ListenEvent
    local installed = setmetatable({}, {__mode="k"})
    local wrapped = setmetatable({}, {__mode="k"})
    local function receive(callback)
        if wrapped[callback] then return callback end
        local function committedItemUse(self, go, reply)
            if not reply then return end
            local data = reply.tid and g_data.find_item(reply.tid)
            if reply.errorid == g_share.Error_OK and reply.opttype == g_msgfmt.mf_gridopt_opttype_use then
                if not data then return end
                for _, effect in ipairs(data.effect or {}) do
                    if effect.trigger == g_share.Trigger_Use and effect.effectid == g_share.Effect_FightAttrib
                        and effect.param >= 201 and effect.param <= 204 then
                        -- WarningWorker.ShowItemUse reads nominal template values.
                        -- Committed145 now displays the actual capped/bulk result;
                        -- keep other native callbacks and error handling intact.
                        return
                    end
                end
            end
            return callback(self, go, reply)
        end
        wrapped[committedItemUse] = callback
        return committedItemUse
    end
    A.replace(g_WorkerBase, "ListenEvent", function(self, id, callback)
        if self.name == "WarningWorker" and id == g_msg.MSG_REQ_ITEMOPT and callback then
            local replacement = receive(callback)
            installed[self] = {previous=wrapped[callback] or callback, replacement=replacement}
            callback = replacement
        end
        return previousListen(self, id, callback)
    end)
    local worker = WarningWorker
    if worker and worker._LuaEventListeners then
        local callback = worker._LuaEventListeners[g_msg.MSG_REQ_ITEMOPT]
        if callback then
            local replacement = receive(callback)
            installed[worker] = {previous=callback, replacement=replacement}
            A.replace(worker._LuaEventListeners, g_msg.MSG_REQ_ITEMOPT, replacement)
            g_ForceListenEvent(g_msg.MSG_REQ_ITEMOPT, worker, replacement)
        end
    end
    local restore = A.restore
    A.replace(A, "restore", function(...)
        for owner, callbacks in pairs(installed) do
            if owner._LuaEventListeners and owner._LuaEventListeners[g_msg.MSG_REQ_ITEMOPT] == callbacks.replacement then
                owner._LuaEventListeners[g_msg.MSG_REQ_ITEMOPT] = callbacks.previous
                g_ForceListenEvent(g_msg.MSG_REQ_ITEMOPT, owner, callbacks.previous)
            end
        end
        return restore(...)
    end)
end


-- BEGIN NEXT MONSTER RETURN V1
function A.install_monster_return()
  if A.monsterReturn or not g_NPC or not g_NPC.SetServerPos or not g_NPC.OnCacheModelLoad then return end
  local function returning(self)
    local id=tonumber(self.pid or 0) or 0
    return A.is_compat_server() and id>=1300000000 and id<1400000000
      and (tonumber(self.masterid or -1) or -1)<=0 and self.status
      and self.status.move==g_share.Move_Status_GoHome
  end
  local setPosition=g_NPC.SetServerPos
  A.replace(g_NPC,'SetServerPos',function(self,pos,force,...)
    if not force and pos and returning(self) and g_IsNull(self.transform) then
      -- ID9 remains the current spawn position while the model is loading.
      -- Native SetServerPos would replace serverPosInfo before returning on a
      -- missing transform; its later model callback would then spawn at home.
      self.nextMonsterReturnPos={x=pos.x,y=pos.y,z=pos.z,r=pos.r,d=pos.d}
      return
    end
    self.nextMonsterReturnPos=nil
    return setPosition(self,pos,force,...)
  end)
  local modelLoaded=g_NPC.OnCacheModelLoad
  A.replace(g_NPC,'OnCacheModelLoad',function(self,...)
    local result=modelLoaded(self,...)
    local pos=self.nextMonsterReturnPos
    if pos and returning(self) and not g_IsNull(self.transform) then
      self.nextMonsterReturnPos=nil
      setPosition(self,pos,false)
    end
    return result
  end)
  local status=g_NPC.OnStatus
  A.replace(g_NPC,'OnStatus',function(self,...)
    local result=status(self,...)
    if not returning(self) then self.nextMonsterReturnPos=nil end
    return result
  end)
  A.monsterReturn=true
end
A.install_monster_return()
-- END NEXT MONSTER RETURN V1




-- BEGIN NEXT ACHIEVEMENT CONSUMER V8
-- Native achievement consumers for the next-server package. No synthesized
-- task rows, client-reported progress or runtime probes are introduced here.
do
  local A=assert(g_LocalAdapter,'Local adapter must be installed first')
  local isNull=g_IsNull
  local function finite(n) return type(n)=='number' and n==n and n>-math.huge and n<math.huge end
  local function saved(worker,key)
    for _,entry in ipairs(A.saved or {}) do
      if entry.t==worker and entry.k==key then return entry.v end
    end
    return worker[key]
  end
  local function cancel(self)
    if self.nextAchievementLayout and LuaTimer and LuaTimer.Delete then LuaTimer.Delete(self.nextAchievementLayout) end
    self.nextAchievementLayout=nil
  end
  local function report(self,code)
    self.achievementLayoutError=code
    A.errors=A.errors or {}
    if #A.errors>=32 then table.remove(A.errors,1) end
    A.errors[#A.errors+1]='achievement: '..code
  end
  local function bounds(go,relative)
    if isNull(go) or not go.activeInHierarchy then return nil end
    local widgets=go:GetComponentsInChildren(UIWidget)
    local l,b,r,t=math.huge,math.huge,-math.huge,-math.huge
    for i=1,widgets.Length do
      local widget=widgets[i]
      if widget.gameObject.activeInHierarchy and widget.enabled then
        local corners=widget.worldCorners
        for j=1,corners.Length do
          local p=relative:InverseTransformPoint(corners[j])
          if not finite(p.x) or not finite(p.y) then return nil end
          l=math.min(l,p.x);b=math.min(b,p.y);r=math.max(r,p.x);t=math.max(t,p.y)
        end
      end
    end
    if not finite(l) or not finite(b) or not finite(r) or not finite(t) or r<=l or t<=b then return nil end
    return l,b,r,t
  end
  local function label(self,text,show)
    local go=self:Find('BasePanel/LabNull')
    if isNull(go) then return end
    local component=go:GetComponent(UILabel)
    if not isNull(component) then
      self.nativeAchievementEmptyText=self.nativeAchievementEmptyText or component.text
      component.text=text or self.nativeAchievementEmptyText
    end
    go:SetActive(show)
  end
  local function unclipped(self)
    if not isNull(self.localOverviewViewport) then
      local panel=self.localOverviewViewport.gameObject:GetComponent(UIPanel)
      if not isNull(panel) then panel.clipping=0 end
    end
  end
  local function bindDrag(go,scroll)
    local drag=go:GetComponent(UIDragScrollView) or go:AddComponent(UIDragScrollView)
    drag.scrollView=scroll;drag.enabled=true
  end
  local function bindRows(go,scroll)
    -- UICamera dispatches to the collider hit by the pointer. A handler only
    -- on an ancestor misses presses on row/reward-button colliders.
    local colliders=go:GetComponentsInChildren(BoxCollider,true)
    for i=1,colliders.Length do bindDrag(colliders[i].gameObject,scroll) end
  end
  local function sameBounds(a,b)
    return a and b and math.abs(a[1]-b[1])<.01 and math.abs(a[2]-b[2])<.01
      and math.abs(a[3]-b[3])<.01 and math.abs(a[4]-b[4])<.01
  end
  local function layout(self)
    if isNull(self.go) then return true end
    local baseGo=self:Find('BasePanel')
    if isNull(baseGo) then return false end
    if not baseGo.activeSelf then return true end
    if not baseGo.activeInHierarchy then return false end
    if not self.localOverviewHasContent then return true end
    local go=self:Find('BasePanel/Table')
    if isNull(go) then report(self,'missing-native-holder');return true end
    local base=baseGo.transform
    local title=self:Find('BasePanel/Lab')
    local bg=self:Find('BasePanel/TextureBg2 (4)')
    local _,titleBottom=bounds(title,base)
    local backgroundLeft,backgroundBottom,backgroundRight=bounds(bg,base)
    local l,b,r,t=bounds(go,go.transform)
    if not finite(titleBottom) or not finite(backgroundBottom) or not finite(backgroundLeft) or not finite(backgroundRight)
      or not finite(l) or not finite(t) then
      unclipped(self);return false
    end
    -- UISlotHolder may defer its grid/table Reposition. Wait for two stable
    -- frames before anchoring the actual first row, including its scale.
    local measured={l,b,r,t}
    if sameBounds(self.overviewPendingBounds,measured) then
      self.overviewStableFrames=(self.overviewStableFrames or 0)+1
    else self.overviewPendingBounds=measured;self.overviewStableFrames=0 end
    if self.overviewStableFrames<2 then return false end
    local desiredTop=titleBottom-10
    local bottom=backgroundBottom+8
    local left=backgroundLeft+8;local right=backgroundRight-8
    local width=right-left
    local height=desiredTop-bottom
    if not finite(width) or not finite(height) or width<=1 or height<=1 then unclipped(self);return false end
    local tr=go.transform
    local viewport=tr.parent
    local offset=0
    if self.overviewLayoutRoot==self.go and self.localOverviewViewport==viewport and not self.overviewResetTop then
      offset=math.max(0,viewport.localPosition.y)
    end
    if viewport.name~='TableViewport' then
      viewport=GameObject('TableViewport').transform
      viewport.gameObject.layer=go.layer
      viewport:SetParent(base,false)
      -- Preserve the native holder's transform; the viewport itself uses the
      -- base panel's units for bounds, clipping, positioning and input.
      tr:SetParent(viewport,true)
    end
    self.localOverviewViewport=viewport
    local scroll=viewport.gameObject:GetComponent(UIScrollView)
    if not isNull(scroll) then scroll:DisableSpring();scroll.currentMomentum=Vector3(0,0,0) end
    viewport.localPosition=Vector3(0,0,0);viewport.localRotation=Quaternion.identity;viewport.localScale=Vector3(1,1,1)
    local contentLeft,contentBottom,contentRight,contentTop=bounds(go,base)
    if not finite(contentLeft) or not finite(contentTop) then unclipped(self);return false end
    local position=tr.localPosition
    tr.localPosition=Vector3(position.x+left-contentLeft,position.y+desiredTop-contentTop,position.z)
    local region=Vector4((left+right)/2,(desiredTop+bottom)/2,width,height)
    if not finite(region.x) or not finite(region.y) then unclipped(self);return false end
    -- UIScrollView.Awake obtains GetComponent<UIPanel>() on its own object
    -- and sets that panel's clipping. Keep both components on the viewport;
    -- putting the scroll on Table adds a second panel with a different region
    -- and draw depth. Configure clipping after AddComponent has run Awake.
    local panel=viewport.gameObject:GetComponent(UIPanel) or viewport.gameObject:AddComponent(UIPanel)
    scroll=scroll or viewport.gameObject:AddComponent(UIScrollView)
    scroll.movement=1;scroll.restrictWithinPanel=true;scroll.disableDragIfFits=true
    scroll.contentPivot=0;scroll.scrollWheelFactor=.25
    panel.clipping=3;panel.clipSoftness=Vector2(0,0);panel.clipOffset=Vector2(0,0)
    panel.depth=self.go:GetComponent(UIPanel).depth+1;panel.baseClipRegion=region
    -- Reposition must not reset an in-progress scroll on every type4 update.
    go:GetComponent(UISlotHolder)._Scroll=nil
    -- The blank-area hit target stays fixed below the title while the native
    -- scroll moves its own panel/clipOffset. Row/button hits bind separately.
    local input=self.overviewInput
    if isNull(input) then
      input=GameObject('TableScrollInput');input.layer=go.layer;input.transform:SetParent(base,false)
      self.overviewInput=input
    end
    input.transform.localPosition=Vector3(region.x,region.y,0)
    local surface=input:GetComponent(UIWidget) or input:AddComponent(UIWidget)
    surface.pivot=4;surface.width=math.floor(width+.5);surface.height=math.floor(height+.5)
    local background=bg:GetComponent(UIWidget)
    surface.depth=not isNull(background) and background.depth+1 or 1
    local collider=input:GetComponent(BoxCollider) or input:AddComponent(BoxCollider)
    collider.center=Vector3(0,0,0);collider.size=Vector3(width,height,1);collider.isTrigger=true
    local widgets=go:GetComponentsInChildren(UIWidget)
    for i=1,widgets.Length do widgets[i]:RemoveFromPanel();panel:AddWidget(widgets[i]);widgets[i]:SetDirty() end
    bindDrag(input,scroll);bindRows(go,scroll)
    scroll:InvalidateBounds();scroll:UpdateScrollbars(true)
    offset=math.min(offset,math.max(0,contentTop-contentBottom-height))
    if offset>0 then scroll:MoveRelative(Vector3(0,offset,0)) end
    scroll:UpdateScrollbars(true)
    self.overviewLayoutRoot=self.go;self.overviewResetTop=false
    self.localOverviewScroll=scroll;self.achievementLayoutError=nil
    return true
  end
  local function schedule(self)
    cancel(self)
    if not self.localOverviewHasContent then return end
    self.overviewPendingBounds=nil;self.overviewStableFrames=0
    -- NGUI bounds can still be zero/uninitialized in the network callback.
    -- Measure after a frame, coalesce updates and bound the retry.
    local root=self.go;local attempts=0
    self.nextAchievementLayout=LuaTimer.Add(16,16,function()
      if self.go~=root or isNull(root) then self.nextAchievementLayout=nil;return false end
      attempts=attempts+1
      local done=false
      local ok,err=pcall(function() done=layout(self) end)
      if not ok then
        unclipped(self);report(self,'native-layout-error');self.nextAchievementLayout=nil
        if type(g_LuaErrorFunc)=='function' then g_LuaErrorFunc(err) end
        return false
      end
      if done then self.nextAchievementLayout=nil;return false end
      if attempts>=60 then
        unclipped(self);report(self,'layout-bounds-unavailable');self.nextAchievementLayout=nil;return false
      end
      return true
    end)
  end
  -- Existing wrappers call this entry as well. No clipping is enabled until
  -- all measured bounds are valid, including the background's lower edge.
  A.layout_achievement_overview=schedule
  local function install(self)
    if self.nativeAchievementConsumerV5 then return end
    self.nativeAchievementConsumerV5=true
    local holder=saved(self,'ShowBaseTaskHolder')
    local synch=saved(self,'SynchOverview')
    local opt=saved(self,'OptReturn')
    local details=self.ShowTaskInfo
    local dispose=self.OnDispose
    assert(type(holder)=='function' and type(synch)=='function' and type(opt)=='function','Native achievement callbacks are missing')
    self.ShowTaskInfo=function(worker,infos)
      if A.is_compat_server() and infos and infos.info and #infos.info==0 then
        -- The previous adapter preserved a stale page on every empty response.
        -- Clear only for an actual full reply, never for an absent/unloaded one.
        worker.curShowTaskInfos={};worker.showSortTable={};worker.taskCells={}
      end
      return details(worker,infos)
    end
    self.ShowBaseTaskHolder=function(worker,list,typesinfos)
      if not A.is_compat_server() then return holder(worker,list,typesinfos) end
      cancel(worker)
      list=list or {}
      local tableGo=worker:Find('BasePanel/Table')
      if not isNull(tableGo) then tableGo:GetComponent(UISlotHolder)._Scroll=nil end
      local reuse=worker.overviewRowsRoot==worker.go and worker.overviewRowIds and #worker.overviewRowIds==#list
      if reuse then
        for i,info in ipairs(list) do
          if worker.overviewRowIds[i]~=info.taskid or isNull((worker.overviewCells or {})[info.taskid]) then reuse=false;break end
        end
      end
      local result
      if reuse then
        -- Native type4 also carries ordinary progress updates. Keep the pressed
        -- colliders alive so those updates cannot interrupt a user's drag.
        for _,info in ipairs(list) do worker:ShowTaskCell(worker.overviewCells[info.taskid],info) end
      else
        result=holder(worker,list,typesinfos or {})
        worker.overviewRowIds={};worker.overviewCells={};worker.overviewRowsRoot=worker.go
        for i,info in ipairs(list) do
          worker.overviewRowIds[i]=info.taskid;worker.overviewCells[info.taskid]=(worker.taskCells or {})[info.taskid]
        end
      end
      worker.localOverviewHasContent=#list>0
      if not worker.localOverviewHasContent and not isNull(worker.overviewInput) then worker.overviewInput:SetActive(false)
      elseif not isNull(worker.overviewInput) then worker.overviewInput:SetActive(true) end
      if not reuse or worker.overviewResetTop or worker.overviewLayoutRoot~=worker.go then schedule(worker) end
      return result
    end
    self.SynchOverview=function(worker,go,arg)
      if not A.is_compat_server() or not arg then return synch(worker,go,arg) end
      if arg.synch_type==3 then worker.overviewResetTop=true end
      worker.nativeAchievementLoaded=true;worker.nativeAchievementLoading=false
      -- Bypass the old adapter's rule that swallowed empty type4 replies.
      local result=synch(worker,go,arg)
      for _,path in ipairs({'BasePanel/AllInfo/AcCount','TaskPanel/AcCount'}) do
        local target=worker:Find(path)
        if not isNull(target) then target:GetComponent(UILabel).text=tostring(arg.point or 0) end
      end
      worker.receiveids={};worker.noGetids={}
      for _,id in ipairs(arg.receiveids or {}) do worker.receiveids[id]=id end
      for _,id in ipairs(arg.finishids or {}) do if not worker.receiveids[id] then worker.noGetids[id]=id end end
      worker.allCupPoint=arg.point or 0
      worker.getCupIDs={}
      for _,id in ipairs(arg.cupinfo or {}) do worker.getCupIDs[id]=id end
      for id,cell in pairs(worker.CupCells or {}) do
        local definition=g_data.find_achievement_cup(id)
        if definition and not isNull(cell) then worker:ShowCusCell(cell,definition) end
      end
      worker.basetypeOverCount={}
      for _,entry in ipairs(arg.typefinished or {}) do worker.basetypeOverCount[entry.id]=entry.value end
      worker.hideAllCount=0;worker.hideoverCount=0
      for id,cell in pairs(worker.tabButtonCells or {}) do
        if not isNull(cell) then
          local count=worker.basetypeOverCount[id] or 0
          local total=worker.typeAchievementCount[id] or 0
          local text=count..'/'..total
          if id==56100 then
            worker.hideAllCount=total;worker.hideoverCount=count
            text=count>0 and count..'/'..count or ''
          end
          cell.transform:Find('LabCount'):GetComponent(UILabel).text=text
        end
      end
      local countLabel=worker:Find('BtnBase/LabCount',UILabel)
      if not isNull(countLabel) then countLabel.text=tostring(arg.totalfinished or 0)..'/'..
        tostring((worker.allAchievementCount or 0)-worker.hideAllCount+worker.hideoverCount) end
      worker:UpDataButtonRedPoint()
      local empty=not arg.info or #arg.info==0
      if empty then
        cancel(worker)
        local text=nil
        if arg.isfinishall~=1 then text='暂无可显示的成就' end
        label(worker,text,true)
      else label(worker,nil,false) end
      return result
    end
    self.OptReturn=function(worker,go,arg)
      if A.is_compat_server() and arg and arg.errorid~=g_share.Error_OK and worker.nativeAchievementLoading then
        worker.nativeAchievementLoading=false;label(worker,'成就加载失败，请重新打开',true)
      end
      return opt(worker,go,arg)
    end
    self.OnDispose=function(worker,...)
      cancel(worker);worker.nativeAchievementLoading=false;worker.nativeAchievementLoaded=false
      return dispose(worker,...)
    end
    -- WorkerBase caches function objects, so replace the bindings before its
    -- StartListenLuaEvents registers them; replacing methods alone is too late.
    self._LuaEventListeners[g_msg.MSG_SYNCH_ACHIEVEMENT_OVERVIEW]=self.SynchOverview
    self._LuaEventListeners[g_msg.MSG_ACHIEVEMENT_OPT]=self.OptReturn
  end
  local begin=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    if self.name=='AchievementWorker' and A.is_compat_server() then
      -- Finish the previous adapter's late worker hooks before replacing
      -- native callbacks, so its periodic installer cannot overwrite V2.
      if A.install_achievement_list then A.install_achievement_list() end
      install(self);cancel(self);self.nativeAchievementLoading=true;self.nativeAchievementLoaded=false
      label(self,nil,false)
      local base=self:Find('BasePanel');local tasks=self:Find('TaskPanel')
      if not isNull(base) then base:SetActive(true) end
      if not isNull(tasks) then tasks:SetActive(false) end
      label(self,'正在加载成就…',true)
    end
    return begin(self,...)
  end)
  local commonId=g_msg.MSG_COMMON_MANUAL_SYNCH
  local common=g_MsgHandle[commonId]
  if type(common)=='function' then
    A.replace(g_MsgHandle,commonId,function(arg)
      if A.is_compat_server() and arg and arg.synchtype==1 and g_ModHandBook and g_ModHandBook.serverData[arg.type] then
        -- Native full-sync empties AlchemyUnlocks but leaves its Unlocks map.
        -- Clear only the authoritative page before applying this full reply.
        g_ModHandBook.serverData[arg.type].Unlocks={}
      end
      return common(arg)
    end)
  end
  local capabilityFields={'warpet','ridpet','pdpet'}
  local capabilityNames={'战宠','骑宠','生产宠'}
  local companionNavigation=nil
  local companionNavigationSerial=0
  local applyCompanionNavigation
  local function handbookFacts(data)
    local page=data and g_ModHandBook and g_ModHandBook.serverData[data.page]
    local gains={}
    if not page or data.page~=1 then return page,gains end
    for _,entry in ipairs((page.Gains or {})[data.id] or {}) do
      local kind=tonumber(entry.id);local time=tonumber(entry.value)
      if kind and kind>=1 and kind<=3 and kind==math.floor(kind) and time and time>=0
        and (tonumber(data[capabilityFields[kind]]) or -1)>0 then gains[kind]=time end
    end
    return page,gains
  end
  local function setActive(go,active) if not isNull(go) then go:SetActive(active) end end
  local function chooseHandbookTab(worker,target)
    if isNull(target) then return end
    if not isNull(worker.lastTab) then
      local selected=worker.lastTab.transform:Find('Selelted')
      if not isNull(selected) then selected:GetComponent(UISprite).spriteName='yeqian4' end
    end
    local selected=target.transform:Find('Selelted')
    if not isNull(selected) then selected:GetComponent(UISprite).spriteName='yeqian2' end
    worker.lastTab=target
  end
  local function acquiredPreview(worker,data)
    local page,gains=handbookFacts(data)
    if not page or (page.Unlocks or {})[data.id]~=nil or not next(gains) then return end
    local names={}
    for kind=1,3 do if gains[kind]~=nil then names[#names+1]=capabilityNames[kind] end end
    -- This is obtained capability, not a completed scan. Show its real model
    -- and an explicit state while keeping all undiscovered information hidden.
    setActive(worker:Find('Qingbao/Center/LockPic'),false)
    local status=worker:Find('Qingbao/Center/Lock',UILabel)
    if not isNull(status) then status.text=table.concat(names,'、')..'已获得 · 情报未扫描' end
    local time=worker:Find('Qingbao/Bottom/ScrollView/Table/Attr1/Conent',UILabel)
    if not isNull(time) then time.text='情报未收录（'..table.concat(names,'、')..'已获得）' end
  end
  local function ownershipTabs(worker,data)
    local page,gains=handbookFacts(data)
    if not page or data.page~=1 then return end
    local scanned=(page.Unlocks or {})[data.id]~=nil
    local available=scanned or next(gains)~=nil
    worker.petInfo=gains
    local buttons={worker.tabwarpet,worker.tabridepet,worker.tabpdpet}
    for kind=1,3 do
      setActive(buttons[kind],available and (tonumber(data[capabilityFields[kind]]) or -1)>0)
      setActive((worker.manualInfoTabLock or {})[kind],gains[kind]==nil)
      local fresh=(page.GainNewIds or {})[data.id]
      setActive((worker.manualInfoTabRed or {})[kind],fresh and fresh[kind] and gains[kind]~=nil or false)
    end
    setActive(worker:Find('Tab'),available)
    setActive(worker:Find('TabUnlock'),not available)
    if available then
      local grid=worker:Find('Tab',UIGrid)
      if not isNull(grid) then grid:Reposition() end
    end
    if worker.nativeHandbookId==data.id and worker.nativeHandbookScanned~=scanned and worker.lastShowPanel==worker.qingbaoPanel then
      if scanned then worker:ShowQingBao(data,true) else worker:ShowUnlock(data) end
    end
    worker.nativeHandbookId=data.id;worker.nativeHandbookScanned=scanned
    if worker.lastShowPanel==worker.qingbaoPanel then acquiredPreview(worker,data) end
    local panels={worker.warpetPanel,worker.ridePanel,worker.pdPanel}
    local dates={'Zhanchong/Top/LockTime/Time','Qichong/Top/LockTime/Time','Shenchanchong/Top/LockTime/Time'}
    for kind=1,3 do
      if worker.lastShowPanel==panels[kind] and gains[kind]~=nil then
        local label=worker:Find(dates[kind],UILabel)
        if not isNull(label) then label.text=gains[kind]>0 and os.date('%Y/%m/%d',gains[kind]) or '获得时间未知' end
      end
    end
  end
  local function monsterPanel(native)
    return function(worker,data,selectedTab)
      local result=native(worker,data,selectedTab)
      if not A.is_compat_server() or not data or data.page~=1 then return result end
      ownershipTabs(worker,data)
      worker:SetOnClick(worker.tabqingbao,function()
        chooseHandbookTab(worker,worker.tabqingbao)
        local page=handbookFacts(data)
        if page and (page.Unlocks or {})[data.id]~=nil then worker:ShowQingBao(data,true) else worker:ShowUnlock(data) end
      end)
      local buttons={worker.tabwarpet,worker.tabridepet,worker.tabpdpet}
      local show={'ShowZhanChong','ShowQiChong','ShowShenChanChong'}
      for kind=1,3 do
        local capability=kind
        worker:SetOnClick(buttons[capability],function()
          local page,gains=handbookFacts(data)
          if gains[capability]==nil then g_ShowError(53041);return end
          worker.petInfo=gains;chooseHandbookTab(worker,buttons[capability])
          local fresh=(page.GainNewIds or {})[data.id]
          if fresh and fresh[capability] then
            fresh[capability]=nil
            if next(fresh)==nil then page.GainNewIds[data.id]=nil end
            setActive((worker.manualInfoTabRed or {})[capability],false)
            -- Keep the original op2/type capability and durable server clear.
            worker:SendOpt(data.id,2,capability)
          end
          worker[show[capability]](worker,data)
          ownershipTabs(worker,data)
        end)
      end
      return result
    end
  end
  local function monsterLocked(native)
    return function(worker,data,...)
      local result=native(worker,data,...)
      if A.is_compat_server() then acquiredPreview(worker,data) end
      return result
    end
  end
  local function selectManualCell(worker,id)
    local selected=nil
    for _,item in pairs(worker.rightShowCells or {}) do
      local binding=item.handbookBinding
      if binding and (worker.handbookCellBindings or {})[binding.key]==binding then
        local matches=binding.manual==id
        setActive(item.select,matches)
        if matches and not isNull(item.select) then selected=item.select end
      end
    end
    worker.currentSelectedId=id;worker.lastSelect=selected
  end
  local function acknowledgeManual(worker,data)
    local page=g_ModHandBook and g_ModHandBook.serverData[data.page]
    if not page then return end
    if (page.UnlockNewIds or {})[data.id] or (page.PartUnlockNewIds or {})[data.id] then
      if page.UnlockNewIds then page.UnlockNewIds[data.id]=nil end
      if page.PartUnlockNewIds then page.PartUnlockNewIds[data.id]=nil end
      local item=(worker.rightShowCells or {})[data.id]
      if item and item.id==data.id and item.handbookBinding and
        (worker.handbookCellBindings or {})[item.handbookBinding.key]==item.handbookBinding then worker:SetCellRed(item,data) end
      worker:SendOpt(data.id,1)
      worker:SendNewOpt(data.id,g_msgfmt.mf_common_manual_opt_remove_redpoint,data.page)
      worker:ChangeTabRed(data.page);worker:InitNeedJumpIndex(false)
    end
  end
  local function handbookCell(native)
    return function(worker,index,go,...)
      local data=(worker.rightData or {})[index]
      if not A.is_compat_server() or not data or data.page~=1 then return native(worker,index,go,...) end
      local selected=worker.currentSelectedId
      -- Native RefreshRightCell schedules clickFunc after 100ms for the
      -- selected row. Its control may have been recycled by then. Use native
      -- rendering, but never simulate a delayed click for selection.
      worker.currentSelectedId=0
      local ok,result=pcall(native,worker,index,go,...)
      worker.currentSelectedId=selected
      if not ok then error(result) end
      local page,gains=handbookFacts(data)
      local item=(worker.rightShowCells or {})[data.id]
      if item then
        setActive(item.mask,(page.Unlocks or {})[data.id]==nil and next(gains)==nil)
      end
      local root=worker.go
      local manual=data.id
      local key=go:GetInstanceID()
      local binding={root=root,manual=manual,go=go,key=key}
      worker.handbookCellBindings=worker.handbookCellBindings or {}
      local previous=worker.handbookCellBindings[key]
      if previous and previous.manual~=manual then
        local old=(worker.rightShowCells or {})[previous.manual]
        if old and old.handbookBinding==previous then
          if worker.lastSelect==old.select then worker.lastSelect=nil end
          worker.rightShowCells[previous.manual]=nil
        end
      end
      worker.handbookCellBindings[key]=binding
      if item then
        item.handbookBinding=binding
        setActive(item.select,selected==manual)
        if selected==manual then worker.lastSelect=item.select end
      end
      worker:SetOnClick(go,function()
        if worker.go~=root or isNull(root) or not root.activeInHierarchy or isNull(go) or not go.activeInHierarchy
          or (worker.handbookCellBindings or {})[key]~=binding or worker.currentPage~=1 then return end
        local cell=(worker.rightShowCells or {})[manual]
        if not cell or cell.handbookBinding~=binding then return end
        if HandBookMonsterPage and HandBookMonsterPage.isLoadingMod then return end
        companionNavigation=nil
        local current=g_data.find_manual(manual)
        if not current then return end
        selectManualCell(worker,manual)
        worker:ShowManualDetail(current)
        acknowledgeManual(worker,current)
      end)
      return result
    end
  end
  local function handbookWarp(native)
    return function(worker,event85,...)
      if A.is_compat_server() and type(event85)=='table' then
        local data=g_data.find_manual(event85[1])
        if data and data.page==1 then worker.currentSelectedId=data.id end
      end
      return native(worker,event85,...)
    end
  end
  local function handbookLeftPanel(native)
    return function(worker,page,...)
      if not A.is_compat_server() then return native(worker,page,...) end
      -- The original module-local _currentLeft can outlive the prefab. Never
      -- skip showing the current instance because an earlier instance used it.
      for kind,panel in pairs(worker.leftPanels or {}) do setActive(panel,kind==page) end
    end
  end
  local function handbookRightPage(native)
    return function(worker,page,...)
      local result=native(worker,page,...)
      if A.is_compat_server() then
        setActive(worker.rightPrePanel,page==-1)
        setActive(worker.rightDetailPanel,page~=-1)
      end
      return result
    end
  end
  local function handbookDetail(native)
    return function(worker,data,selectedTab)
      if not A.is_compat_server() or not data or data.page~=1 then return native(worker,data,selectedTab) end
      local root=worker.go
      worker.handbookDetailSerial=(worker.handbookDetailSerial or 0)+1
      local serial=worker.handbookDetailSerial
      local render=function()
        if isNull(root) or worker.go~=root or worker.handbookDetailSerial~=serial or worker.currentSelectedId~=data.id then return end
        local child=(worker.independentPanels or {})[data.page]
        if not child or isNull(child.go) then return end
        for page,panel in pairs(worker.independentPanels) do
          if page~=data.page and panel.Hide then panel:Hide() end
        end
        worker:ShowLeftPanel(0)
        worker.currentStatus=1;worker._currentDetailPage=data.page
        -- Also show a cached child of the same category. Its previous Hide
        -- state must not leave only the category overview visible on re-entry.
        child:Show();child:ShowPanel(data,selectedTab)
        selectManualCell(worker,data.id)
        acknowledgeManual(worker,data)
        if companionNavigation and companionNavigation.manual==data.id and companionNavigation.root==root then companionNavigation=nil end
      end
      local child=(worker.independentPanels or {})[data.page]
      if child and not isNull(child.go) then return render() end
      worker.handbookPendingDetails=worker.handbookPendingDetails or {}
      local pending=worker.handbookPendingDetails[data.page]
      worker.handbookPendingDetails[data.page]={root=root,render=render}
      if pending and pending.root==root then return end
      worker:CreateDetailPanel(data.page,function()
        local current=(worker.handbookPendingDetails or {})[data.page]
        if not current or current.root~=root then return end
        worker.handbookPendingDetails[data.page]=nil
        current.render()
      end)
    end
  end
  local function companionManual(info,kind)
    local pet=info and g_data.find_pet(info.tid)
    local selected=nil
    for _,link in ipairs(pet and pet.manual_conteast or {}) do
      local data=g_data.find_manual(link[1])
      if tonumber(link[2])==kind and data and data.page==1 then
        selected=data
        if tonumber(data[capabilityFields[kind]])==tonumber(info.tid) then return data end
      end
    end
    return selected
  end
  applyCompanionNavigation=function(worker)
    local request=companionNavigation
    if not request then return end
    if Time.realtimeSinceStartup-request.at>30 then companionNavigation=nil;return end
    local info=g_ModPet and g_ModPet.Pets[request.pet]
    if not info then companionNavigation=nil;return end
    local data=companionManual(info,request.kind)
    if not data then companionNavigation=nil;return end
    if not worker or isNull(worker.go) or not worker.go.activeInHierarchy
      or not worker.InfiniteUIScrollView or not worker.leftPanels or not worker.rightManualTabSelected then return end
    if not g_ModHandBook or not g_ModHandBook.serverData or not g_ModHandBook.serverData[data.page]
      or not g_ModHandBook.manualsByPage or not g_ModHandBook.manualsByPage[data.page] then return end
    if worker.handbookAppliedNavigation==request.serial and worker.handbookAppliedNavigationRoot==worker.go then return end
    local child=(worker.independentPanels or {})[data.page]
    if worker.currentSelectedId==data.id and child and not isNull(child.go) and child.go.activeInHierarchy
      and child.data and child.data.id==data.id and not isNull((worker.leftPanels or {})[0])
      and worker.leftPanels[0].activeInHierarchy then
      selectManualCell(worker,data.id);companionNavigation=nil;return
    end
    request.manual=data.id;request.root=worker.go
    worker.handbookAppliedNavigation=request.serial;worker.handbookAppliedNavigationRoot=worker.go
    worker.currentPage=data.page;worker.currentStatus=1
    for page,tab in pairs(worker.rightManualTabSelected) do setActive(tab,page==data.page) end
    setActive(worker.rightPrePanel,false);setActive(worker.rightDetailPanel,true)
    local filter=(worker.independentPanels or {})[-2]
    if filter and filter.Hide then filter:Hide() end
    local rows,filtered=worker:GetFilteredData(data.page,data.id)
    worker:RefreshRightPanel(rows,filtered,data.id,data.page)
    selectManualCell(worker,data.id)
    worker:ShowLeftPanel(0)
    worker:ShowManualDetail(data,0)
  end
  local function openCompanionHandbook(worker)
    local info=g_ModPet and g_ModPet.Pets[worker.curShowPetPID]
    local kind=worker.name=='RidePetWorker' and 2 or 1
    local data=companionManual(info,kind)
    if not data then g_ShowError(53041);return end
    companionNavigationSerial=companionNavigationSerial+1
    companionNavigation={serial=companionNavigationSerial,pet=worker.curShowPetPID,kind=kind,manual=data.id,at=Time.realtimeSinceStartup}
    IronU.StartWorker('HandBookWorker',{data.id,0})
  end
  local function handbookStarted(native)
    return function(worker,go,event85,...)
      if companionNavigation and Time.realtimeSinceStartup-companionNavigation.at>30 then companionNavigation=nil end
      if A.is_compat_server() and companionNavigation then
        local info=g_ModPet and g_ModPet.Pets[companionNavigation.pet]
        local data=companionManual(info,companionNavigation.kind)
        if data then event85={data.id,0} end
      end
      local result=native(worker,go,event85,...)
      if A.is_compat_server() then applyCompanionNavigation(worker) end
      return result
    end
  end
  local function partnerBookClick(native)
    return function(worker,go,callback,...)
      if A.is_compat_server() and (worker.name=='PetWorker' or worker.name=='RidePetWorker') and not isNull(worker.go)
        and go==worker:Find('ShowPanel/BtnPanel/BtnBook') then
        callback=function() openCompanionHandbook(worker) end
      elseif worker.name=='HandBookWorker' and type(callback)=='function' then
        local click=callback
        callback=function(...) companionNavigation=nil;return click(...) end
      end
      return native(worker,go,callback,...)
    end
  end
  local function partnerStarted(native)
    return function(worker,...)
      local result=native(worker,...)
      if A.is_compat_server() and not isNull(worker.go) then
        local button=worker:Find('ShowPanel/BtnPanel/BtnBook')
        if not isNull(button) then worker:SetOnClick(button,function() openCompanionHandbook(worker) end) end
      end
      return result
    end
  end
  local handbookMethods={
    HandBookMonsterPage={ShowPanel=monsterPanel,ShowUnlock=monsterLocked},
    HandBookWorker={OnStart=handbookStarted,RefreshRightCell=handbookCell,WarpToSelected=handbookWarp,ShowLeftPanel=handbookLeftPanel,
      SwitchRightPage=handbookRightPage,ShowManualDetail=handbookDetail},
    PetWorker={OnStart=partnerStarted},RidePetWorker={OnStart=partnerStarted},
  }
  local function installHandbook(worker,name)
    if not worker or not handbookMethods[name] or worker.nativeHandbookConsumerV8 then return end
    worker.nativeHandbookConsumerV8=true
    for key,wrap in pairs(handbookMethods[name] or {}) do
      -- Do not shadow inherited lifecycle methods before the original script
      -- assigns its own implementation; those assignments must reach the hook.
      if type(rawget(worker,key))=='function' then A.replace(worker,key,wrap(worker[key])) end
    end
  end
  local navigationBase=nil
  local function installNavigationLifecycle()
    local base=g_WorkerBase
    if not base or base==navigationBase or type(base.SetOnClick)~='function' or type(base.StartUp)~='function'
      or type(base.OnDispose)~='function' then return end
    navigationBase=base
    A.replace(base,'SetOnClick',partnerBookClick(base.SetOnClick))
    local startup=base.StartUp
    A.replace(base,'StartUp',function(worker,...)
      local result=startup(worker,...)
      if A.is_compat_server() and worker.name=='HandBookWorker' then applyCompanionNavigation(worker) end
      return result
    end)
    local dispose=base.OnDispose
    A.replace(base,'OnDispose',function(worker,...)
      if worker.name=='HandBookWorker' then
        companionNavigation=nil;worker.handbookCellBindings=nil;worker.handbookPendingDetails=nil
        worker.handbookDetailSerial=(worker.handbookDetailSerial or 0)+1
      end
      return dispose(worker,...)
    end)
  end
  installNavigationLifecycle()
  for name in pairs(handbookMethods) do installHandbook(_G[name],name) end
  local manualId=g_msg.MSG_SYNCH_PETMANUAL
  local manualSync=g_MsgHandle[manualId]
  if type(manualSync)=='function' then
    A.replace(g_MsgHandle,manualId,function(arg)
      local result=manualSync(arg)
      if not A.is_compat_server() or not arg or arg.synchtype~=1 then return result end
      local book=HandBookWorker
      if book and not isNull(book.go) and book.go.activeInHierarchy and book.currentPage==1 then
        for _,item in pairs(book.rightShowCells or {}) do
          local data=item.data
          local page,gains=handbookFacts(data)
          if page and data.page==1 then
            setActive(item.mask,(page.Unlocks or {})[data.id]==nil and next(gains)==nil)
            book:SetCellRed(item,data)
          end
        end
        book:InitNeedJumpIndex(false);book:ChangeTabRed(1)
      end
      local monster=HandBookMonsterPage
      if monster and not isNull(monster.go) and monster.go.activeInHierarchy and monster.data then ownershipTabs(monster,monster.data) end
      if companionNavigation then applyCompanionNavigation(HandBookWorker) end
      return result
    end)
  end
  local function fishDisplay(native)
    return function(self,data,...)
      local result=native(self,data,...)
      if not A.is_compat_server() or not data or not g_ModHandBook then return result end
      local page=g_ModHandBook.serverData[4]
      local discovered=page and page.Unlocks and page.Unlocks[data.id]
      local recorded=false
      for _,record in ipairs(page and page.fishUnlocks or {}) do if record.fishid==data.id then recorded=true;break end end
      if discovered~=nil and not recorded then
        -- Discovery is an actual persisted fact; length and medal records are
        -- absent. Display that distinction instead of inventing a zero length
        -- or letting the native fish-only record lookup hide all discovery.
        self.isunlock=true
        help:SetActive(self.LockPic,false)
        help:SetActive({self.Level_btn,self.Level_1,self.Level_2,self.level_Con},false)
        self.record_text.text=g_LanguageText(5000012)..':?'
        self.unlock_text.text=tonumber(discovered)>0 and os.date('%Y/%m/%d',tonumber(discovered)) or '?'
        local item=g_data.find_item(data.item)
        if item then
          self.name_text.TextID=item.name_text_id
          self.des_text.text=g_LanguageText(item.description_text_id)
        end
        self.area_text.text=g_LanguageText(data.area)
        self.quality_text.text='?'
        help:SetActive(self.quality_con,false)
      end
      return result
    end
  end
  local function installFish(worker)
    if worker and type(worker.ShowPanel)=='function' and not worker.nativeFishDiscoveryV3 then
      worker.nativeFishDiscoveryV3=true
      worker.ShowPanel=fishDisplay(worker.ShowPanel)
    end
  end
  installFish(HandBookFishPage)
  local create=g_WorkerBase.NewWorker
  A.replace(g_WorkerBase,'NewWorker',function(name,...)
    local worker=create(name,...)
    installHandbook(worker,name)
    if name=='HandBookFishPage' or handbookMethods[name] then
      local previous=getmetatable(worker) or {}
      local meta={}
      for key,value in pairs(previous) do meta[key]=value end
      meta.__newindex=function(self,key,value)
        if key=='ShowPanel' and type(value)=='function' then
          if name=='HandBookFishPage' then rawset(self,'nativeFishDiscoveryV3',true);value=fishDisplay(value) end
        end
        local wrap=(handbookMethods[name] or {})[key]
        if wrap and type(value)=='function' then value=wrap(value) end
        if type(previous.__newindex)=='function' then return previous.__newindex(self,key,value) end
        rawset(self,key,value)
      end
      setmetatable(worker,meta)
    end
    return worker
  end)
  local installLists=A.install_achievement_list
  A.install_achievement_list=function(...)
    local result=installLists(...)
    installNavigationLifecycle()
    for name in pairs(handbookMethods) do installHandbook(_G[name],name) end
    if A.is_compat_server() and companionNavigation then applyCompanionNavigation(HandBookWorker) end
    return result
  end
  A.achievementConsumerVersion=8
end

-- END NEXT ACHIEVEMENT CONSUMER V8
-- Keep the trade-zone interaction but skip its native automatic pet dismissal.
function A.install_trade_pet_recall_guard()
  if not A.is_compat_server() then return end
  if g_SendPetOptMsg and not A.tradePetOptGuard then
    local oldPetOpt=g_SendPetOptMsg
    A.replace(_G,'g_SendPetOptMsg',function(pid,opt,...)
      local current=tonumber(g_MainRole and g_MainRole.PetPID or -1) or -1
      if A.is_compat_server() and A.tradePetRecallSuppressed and current>0
        and tonumber(pid)==current and opt==g_msgfmt.mf_pet_opt_opt_summon_back
        and(not A.worldEditorTradingContains or A.worldEditorTradingContains()~=true)then return end
      return oldPetOpt(pid,opt,...)
    end)
    A.tradePetOptGuard=true
  end
  if type(g_ShowError)=='function' and not A.tradePetErrorGuard then
    local oldShowError=g_ShowError
    A.replace(_G,'g_ShowError',function(id,...)
      if A.is_compat_server() and A.tradePetRecallSuppressed and tonumber(id)==47560 then return end
      return oldShowError(id,...)
    end)
    A.tradePetErrorGuard=true
  end
  A.tradePetAiGuards=A.tradePetAiGuards or {}
  if g_NPC and g_NPC.GetAI then
    for _,name in ipairs({'tradeNpc','tradeNpc_60','familytradeNpc'}) do
      local ai=g_NPC.GetAI(name)
      if ai and ai.AuraCheck and not A.tradePetAiGuards[name] then
        local oldAuraCheck=ai.AuraCheck
        A.replace(ai,'AuraCheck',function(self,...)
          if not A.is_compat_server() then return oldAuraCheck(self,...) end
          local previous=A.tradePetRecallSuppressed
          A.tradePetRecallSuppressed=true
          local ok,result=pcall(oldAuraCheck,self,...)
          A.tradePetRecallSuppressed=previous
          if not ok then error(result,0) end
          return result
        end)
        A.tradePetAiGuards[name]=true
      end
    end
  end
  if g_MainRole and g_MainRole.CallOutBattlePet and not A.tradePetCallOutGuard then
    local oldCallOut=g_MainRole.CallOutBattlePet
    A.replace(g_MainRole,'CallOutBattlePet',function(pid,tid,...)
      if not A.is_compat_server() or not g_MainRole.IsInTradingArea then return oldCallOut(pid,tid,...) end
      g_ShowError(47560);return
    end)
    A.tradePetCallOutGuard=true
  end
  A.tradePetGuardReady=A.tradePetOptGuard and A.tradePetErrorGuard and A.tradePetCallOutGuard
    and (A.tradePetAiGuards.tradeNpc or A.tradePetAiGuards.tradeNpc_60)
end
A.tradePetRecallSuppressed=false
A.install_trade_pet_recall_guard()

-- Rescue is a 5-second native cast. Ignore only tiny analog drift while it is
-- active; meaningful movement and every non-movement interrupt stay native.
function A.install_rescue_input_deadzone()
  if A.rescueInputDeadzoneInstalled or not g_MainRole or not g_ModProp or not A.replace then return end
  local casting=g_ModProp.propCastingInfo
  local oldQuit=g_MainRole.QuitRescue
  local oldCheck=g_MainRole.CheckInterrupt
  local movementFlag=g_share and g_share.BuffRemove_Move
  if not casting or type(oldQuit)~='function' or type(oldCheck)~='function' or movementFlag==nil then return end
  local function earlyRescueCast()
    local duration=tonumber(casting.data and casting.data.cast_time) or 0
    return A.is_compat_server() and g_MainRole.IsRescue and casting.isPropCasting
      and Time.realtimeSinceStartup-(casting.startTime or 0)<duration
  end
  local function inputIsNeutral()
    local horizontal=tonumber(g_MainRole.Horizontal()) or 0
    local vertical=tonumber(g_MainRole.Vertical()) or 0
    return math.abs(horizontal)<=.08 and math.abs(vertical)<=.08
  end
  A.replace(g_MainRole,'CheckInterrupt',function(kind,...)
    if earlyRescueCast() and kind==movementFlag and inputIsNeutral() then
      if g_MainRole.isTryingEscape then
        g_MainRole.isTryingEscape=false
        g_MainRole.TryEscapeBlockClickTime=nil
      end
      return false
    end
    local previous=A.rescueInterruptKind
    A.rescueInterruptKind=kind
    local ok,result=pcall(oldCheck,kind,...)
    A.rescueInterruptKind=previous
    if not ok then error(result,0) end
    return result
  end)
  A.replace(g_MainRole,'QuitRescue',function(...)
    local reason=A.rescueInterruptKind
    if earlyRescueCast() and inputIsNeutral() and (reason==nil or reason==movementFlag) then return end
    return oldQuit(...)
  end)
  A.rescueInputDeadzoneInstalled=true
end
A.install_rescue_input_deadzone()

-- BEGIN NEXT ACTIVITY CONSUMERS V2
do
  local install=A.install_activities
  A.install_activities=function(...)
    install(...)
    if not A.is_compat_server() or not g_data then return end
    local w=ActivityWorker
    if w and w~=A.nativeActivityWorker and type(w.ShowCurServerDataInfo)=='function' then
      local show=w.ShowCurServerDataInfo
      A.replace(w,'ShowCurServerDataInfo',function(self,kind,info,reposition)
        -- Keep the native async load, panel visibility and selection lifecycle.
        -- V3 repairs the four-pool initializer before that native render runs.
        return show(self,kind,info,reposition)
      end)
      A.nativeActivityWorker=w
    end
    if not A.activityFestivalFind and type(g_data.find_activity_festival)=='function' then
      local find=g_data.find_activity_festival
      A.activityFestivalFind=function(id)
        local value=find(id)
        if not A.is_compat_server() or not value then return value end
        local copy=activityCopy(value);copy.reward_item={}
        for i,row in ipairs(value.reward_item or {}) do
          local reward=activityPreview(7,row.day,0);local item=activityCopy(row)
          if reward then item.itemid=reward[1].tid;item.count=reward[1].count end
          copy.reward_item[i]=item
        end
        return copy
      end
      A.replace(g_data,'find_activity_festival',A.activityFestivalFind)
    end
    if not A.activityExchangeFind and type(g_data.find_activity_exchange)=='function' then
      local find=g_data.find_activity_exchange
      A.activityExchangeFind=function(id)
        local value=find(id);local reward=activityPreview(8,id,0)
        if not A.is_compat_server() or not value or not reward then return value end
        local copy=activityCopy(value);copy.reward_item={}
        for i,item in ipairs(reward) do copy.reward_item[i]={itemid=item.tid,count=item.count} end
        return copy
      end
      A.replace(g_data,'find_activity_exchange',A.activityExchangeFind)
    end
    if not A.activityGroupFind and type(g_data.find_good_group)=='function' then
      local find=g_data.find_good_group
      A.activityGroupFind=function(id)
        local value=find(id);local current=ActivityWorker
        local aid=current and tonumber(current.curInfoid or current.CurrActivityID)
        local meta=aid and A.activityInfo[aid];local definition=aid and g_data.find_activity(aid)
        local references=definition and definition.Newactivity_parameter
        if not A.is_compat_server() or not value or not meta or not references or #references~=1
          or #references[1]~=1 or tonumber(references[1][1])~=tonumber(id) then return value end
        local copy=activityCopy(value);copy.time_start=meta.starts or value.time_start;copy.time_end=meta.ends or value.time_end
        return copy
      end
      A.replace(g_data,'find_good_group',A.activityGroupFind)
    end
    if not A.activityCurrencyPrompt and type(g_OKCancelBox)=='function' then
      local prompt=g_OKCancelBox
      A.activityCurrencyPrompt=function(textid,text,onConfirm,...)
        local current=ActivityWorker
        local aid=current and tonumber(current.curInfoid or current.CurrActivityID)
        local definition=aid and g_data.find_activity(aid)
        if A.is_compat_server() and tonumber(textid)==3090039 and definition and tonumber(definition.activity_type)==6 then
          local role=g_MainRole.PID
          onConfirm=function()
            if not A.is_compat_server() or g_MainRole.PID~=role then return end
            if current and current.name then IronU.DisposeWorker(current.name) end
            if A.open_shop then A.open_shop() else g_OpenShopWorker() end
            local tries=0
            LuaTimer.Add(100,100,function()
              tries=tries+1
              if not A.is_compat_server() or g_MainRole.PID~=role then return false end
              local shop=ShopWorker
              if shop and not g_IsNull(shop.go) and shop.goodlist then
                for _,product in pairs(shop.goodlist) do
                  if tonumber(product.goodsid)==899 then
                    shop.curSelectGoodid=product.goodsid;shop.curGoodsInfo=product
                    if shop.HideSearchSuggest then shop:HideSearchSuggest() end
                    shop:ShowGoodsInfoPanel();return false
                  end
                end
              end
              return tries<30
            end)
          end
        end
        return prompt(textid,text,onConfirm,...)
      end
      A.replace(_G,'g_OKCancelBox',A.activityCurrencyPrompt)
    end
  end
  A.install_activities()
end
-- END NEXT ACTIVITY CONSUMERS V2
-- BEGIN NEXT NATIVE MOUNT ACTIONS V1
do
    local A=assert(g_LocalAdapter,'Local adapter required')
    local isNull=g_IsNull
    local installed=setmetatable({},{__mode='k'})
    local function compatible() return A.is_compat_server() end
    local function guest() return g_MainRole.IsOnGuestRide and g_MainRole.IsOnGuestRide() end
    local actionMap={}
    g_data.ForeachData('talent_skill',function(id,info)
        for tier,group in pairs(info.skillGroup or {}) do
            for position,skill in ipairs(group) do
                if position>1 then actionMap[skill]={id,tier,position-1} end
            end
        end
    end)
    A.replace(g_ModTalent,'GetActionTypeAndSkillIndex',function(skill)
        local entry=actionMap[skill]
        if entry then return entry[1],entry[2],entry[3] end
        if g_RideLandSprint and skill==g_RideLandSprint.DefaultSwimSpriteSkill then
            return g_share.RideTalent_WaterDoubleSwim,0,1
        end
        -- Native lookup returns its last visited family even when no skill
        -- matched. Intrinsic mount skills must not mutate a talent dash timer.
        return 0,0,0
    end)
    local function refresh()
        if MainForm and not isNull(MainForm.go) then
            MainForm:RefreshPetSkill()
            MainForm:ShowRideDownBtn()
        end
    end
    local function form(self,id,value)
        local previous=self.rideSkillAnimatorControlState
        local original=A.nativeMountAttrib
        local result=original(self,id,value)
        if compatible() and id==g_share.ClientAttrib_PetSpiritColor and self:RideIsHaveSKill(self.rideID)
            and not isNull(self.rideAnimator) and previous and previous~=(value==1 and 2 or 1) then
            -- Native151 records the form but only applies it when loading the
            -- model. Apply a changed live form once; repeated snapshots never
            -- toggle it, including the owner's optimistic local animation.
            self.rideSkillAnimatorControlState=previous
            self:ChangeRideSkillAnimControl()
            self:SetRideSkillAnim(1)
        end
        return result
    end
    A.nativeMountAttrib=g_OtherRole.OnClientAttribSynch
    A.replace(g_OtherRole,'OnClientAttribSynch',form)

    local receive=g_MsgHandle[g_msg.MSG_PLAYER_SYNCH]
    local function receivePlayer(message,...)
        local result=receive(message,...)
        if compatible() and message and g_MainRole.Role then
            for _,attribute in ipairs(message.attribs or {}) do
                if attribute.id==g_share.ClientAttrib_PetSpiritColor then
                    g_MainRole.Role:OnClientAttribSynch(attribute.id,attribute.value)
                end
            end
        end
        return result
    end
    A.replace(g_MainRole,'OnPlayerAttrib',receivePlayer)
    A.replace(g_MsgHandle,g_msg.MSG_PLAYER_SYNCH,receivePlayer)

    local animation=g_OtherRole.RideSkillChangeRoleAnimation
    A.replace(g_OtherRole,'RideSkillChangeRoleAnimation',function(self,...)
        local result=animation(self,...)
        if compatible() and self.pid==g_MainRole.PID then refresh() end
        return result
    end)
    local function install(worker)
        if not worker or installed[worker] then return end
        if worker.name=='MainPlayerWorker' then
            installed[worker]=true
            local attack=worker.DoAttack
            A.replace(worker,'DoAttack',function(self,skill,...)
                local selected=skill or g_MainRole.FindSkill(g_MainRole.SkillID)
                if compatible() and selected and selected.type==g_share.Skill_Type_RidePet
                    and selected.action_type==g_share.WeaponType_PetSkillAction1 then
                    -- OnRideSkillChange sends its own complete125 immediately
                    -- after DoAttack. A cosmetic form has no hit/damage request.
                    self:SetSkillCD(0.2)
                    g_MainRole.AddSkillCD()
                    return
                end
                return attack(self,skill,...)
            end)
            return
        end
        if worker.name~='MainForm' then return end
        installed[worker]=true
        local nativeRefresh=worker.RefreshPetSkill
        A.replace(worker,'RefreshPetSkill',function(self,...)
            if not compatible() then return nativeRefresh(self,...) end
            -- Both the parent button and its child icon must follow the current
            -- mount. A stale table or callback cannot survive switch/dismount.
            self.RideSkills={}
            local result=nativeRefresh(self,...)
            if guest() then self.RideSkills={} end
            for index=1,3 do
                local root=self:Find('TouchOperate/PetSkill'..index)
                if isNull(root) then root=self:Find('RightAnchor/RightPanel/TouchOperate/PetSkill'..index) end
                if not isNull(root) then root:SetActive(self.RideSkills[index]~=nil) end
            end
            return result
        end)
        local nativeButtons=worker.ShowRideDownBtn
        A.replace(worker,'ShowRideDownBtn',function(self,...)
            if not compatible() then return nativeButtons(self,...) end
            for _,button in pairs({self.btnHoverObj,self.btnLandAccelerationObj,self.btnSprint_sky,self.btnFall_sky}) do
                if not isNull(button) then button:SetActive(false) end
            end
            local result=nativeButtons(self,...)
            local pet=g_ModPet.Pets[g_MainRole.RideID]
            local function capability(attribute)
                return pet and not guest() and pet:GetBaseAttrib(attribute)>0
            end
            if not capability(g_share.Pet_Attrib_FlySpeed) then
                for _,button in pairs({self.btnHoverObj,self.btnSprint_sky,self.btnFall_sky}) do
                    if not isNull(button) then button:SetActive(false) end
                end
            end
            if not capability(g_share.Pet_Attrib_Speed) and not isNull(self.btnLandAccelerationObj) then
                self.btnLandAccelerationObj:SetActive(false)
            end
            self:RefreshPetSkill()
            return result
        end)
        local press=worker.OnPressRideAttack
        A.replace(worker,'OnPressRideAttack',function(self,down,index,...)
            if compatible() then
                self:RefreshPetSkill()
                if guest() or not self.RideSkills[index] then return end
            end
            return press(self,down,index,...)
        end)
    end
    install(MainForm)
    install(MainPlayerWorker)
    local listen=g_WorkerBase.StartListenLuaEvents
    A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
        install(self)
        return listen(self,...)
    end)
    local talentId=g_msg.MSG_SYNCH_RIDEPETTALENT_SKILL
    local talent=g_MsgHandle[talentId]
    local function talentReceived(message,...)
        local result=talent(message,...)
        if compatible() then refresh() end
        return result
    end
    A.replace(g_ModTalent,'AsnchRidePetSkill',talentReceived)
    A.replace(g_MsgHandle,talentId,talentReceived)
    -- Native351 retains absolute server deadlines. The earlier adapter updates
    -- movement timers; refresh the matching aerial/icon presentation as well.
    local cooldown=g_MsgHandle[351]
    A.replace(g_MsgHandle,351,function(message,...)
        local result=cooldown(message,...)
        if not compatible() or not message or message.pid~=g_MainRole.PID then return end
        local skill=tonumber(message.skillid) or 0
        local definition=g_data.find_skill(skill)
        if definition and definition.type==g_share.Skill_Type_RidePet then
            g_MainRole.OnSynchSkillCDChange(message)
        end
        local family=g_ModTalent.GetActionTypeAndSkillIndex(skill)
        local left=math.max(0,(tonumber(message.time) or 0)/1000)
        if (tonumber(message.skill_nexttime) or 0)>0 then
            left=math.max(0,message.skill_nexttime/1000-g_MainRole.GetServerTime(true))
        end
        if family==g_share.RideTalent_SkyDash or family==g_share.RideTalent_SkyFalling then
            local kind=family==g_share.RideTalent_SkyDash and g_CustomBtnCDType.Btn_FlySprint or g_CustomBtnCDType.Btn_FlyFall
            g_PushEvent(g_EventID.Event_ShowCustomCD_ByParam,{time=left,duration=left,btnType=kind,CDIndex=1})
        end
        if MainForm and not isNull(MainForm.go) then MainForm:UpdateRideSkillCD() end
        return result
    end)
    A.nativeMountActionsVersion=1
end
-- END NEXT NATIVE MOUNT ACTIONS V1
-- BEGIN NEXT ACTIVITY FEEDBACK V3
do
  local installed=setmetatable({},{__mode='k'})
  local pending=nil
  local function showFloats(changes)
    if #changes>0 and WarningWorker and type(WarningWorker.ShowPropChange)=='function' then
      WarningWorker:ShowPropChange(nil,{changes=changes})
    end
  end
  local function flush()
    local notice=pending;pending=nil
    if not notice or not A.is_compat_server() or g_MainRole.PID~=notice.role then return end
    local changes={}
    for id,count in pairs(notice.changes) do changes[#changes+1]={id=id,value=count} end
    table.sort(changes,function(a,b) return a.id<b.id end)
    showFloats(changes)
  end
  local function installActivity(worker)
    if not worker or installed[worker] or worker.name~='ActivityWorker'
      or type(worker.ShowFourPrizePoolsPanel)~='function' then return end
    installed[worker]=true
    local four=worker.ShowFourPrizePoolsPanel
    A.replace(worker,'ShowFourPrizePoolsPanel',function(self,data,info,...)
      -- Original ShowFourPrizePoolsPanel calls UpdateCoins BEFORE assigning
      -- this value. A first opening otherwise aborts on number-minus-nil.
      self.gacha_AlreadyExchangeWaterDrop=tonumber(info and info.param2) or 0
      return four(self,data,info,...)
    end)
    local result=worker.ParyItemGetShowPanel
    if type(result)=='function' then
      A.replace(worker,'ParyItemGetShowPanel',function(self,...)
        local value=result(self,...)
        if pending and pending.worker==self then flush() end
        return value
      end)
    end
  end
  local install=A.install_activities
  A.install_activities=function(...)
    install(...)
    if A.is_compat_server() then installActivity(ActivityWorker) end
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    installActivity(self)
    return listen(self,...)
  end)
  installActivity(ActivityWorker)

  local send=g_SendMsg
  A.replace(_G,'g_SendMsg',function(id,message,...)
    if A.is_compat_server() and id==375 and message and tonumber(message.opt)==5 then
      local definition=g_data.find_activity(tonumber(message.id))
      local worker=ActivityWorker
      if definition and (definition.activity_type==5 or definition.activity_type==6) and worker then
        installActivity(worker)
        if pending then flush() end
        local allowed={}
        local function prize(value)
          if type(value)=='table' then for _,entry in ipairs(value) do prize(entry) end;return end
          local draw=g_data.find_activity_draw(tonumber(value))
          if draw and draw.award and tonumber(draw.award.tid) then allowed[tonumber(draw.award.tid)]=true end
        end
        prize(definition.Newactivity_parameter or {})
        pending={role=g_MainRole.PID,activity=tonumber(message.id),worker=worker,
          allowed=allowed,changes={},started=Time.realtimeSinceStartup}
        local notice=pending
        LuaTimer.Add(100,100,function()
          if pending~=notice then return false end
          if not A.is_compat_server() or g_MainRole.PID~=notice.role then pending=nil;return false end
          if g_IsNull(worker.go) or Time.realtimeSinceStartup-notice.started>15 then flush();return false end
          return true
        end)
      end
    end
    return send(id,message,...)
  end)

  -- ModProp has already applied the authoritative ID104 when this UI event is
  -- raised. Defer only matching positive icon floats until the native result
  -- panel opens; never defer inventory, currency, costs, or the network ACK.
  local push=g_PushEvent
  A.replace(_G,'g_PushEvent',function(id,message,...)
    if pending and A.is_compat_server() and pending.role==g_MainRole.PID and id==g_msg.MSG_SYNCH_PROPS
      and message and message.changes then
      local visible={};local captured=false
      for _,change in ipairs(message.changes) do
        local tid,count=tonumber(change.id),tonumber(change.value)
        if tid and count and count>0 and pending.allowed[tid] then
          pending.changes[tid]=(pending.changes[tid] or 0)+count;captured=true
        else visible[#visible+1]=change end
      end
      if captured then
        local copy={};for key,value in pairs(message) do copy[key]=value end
        copy.changes=visible
        return push(id,copy,...)
      end
    end
    return push(id,message,...)
  end)
  local receive=g_MsgHandle[375]
  A.replace(g_MsgHandle,375,function(message,...)
    local result=receive and receive(message,...)
    if pending and message and tonumber(message.id)==pending.activity and tonumber(message.opt)==5
      and tonumber(message.errorid)~=g_share.Error_OK then flush() end
    return result
  end)
  A.activityFeedbackVersion=3
end
-- END NEXT ACTIVITY FEEDBACK V3

-- BEGIN NEXT RUNE BUFF MARKET V1
do
  local installed=setmetatable({},{__mode='k'})
  local function compatible() return A.is_compat_server() end
  local function stopExchange(worker)
    if not worker or g_IsNull(worker.go) then return end
    for _,name in ipairs({'AuctionSpNet','DianQuanSpNet'}) do
      if not g_IsNull(worker[name]) then worker[name]:SetActive(false) end
    end
    for _,path in ipairs({'PanelAuction/BtnNet','PanelDianQuan/BtnNet','PanelAuction/SpNet','PanelDianQuan/SpNet'}) do
      local node=worker.go.transform:Find(path)
      if not g_IsNull(node) then node.gameObject:SetActive(false) end
    end
    for _,path in ipairs({'PanelAuction/BtnOK','PanelDianQuan/BtnOK'}) do
      local node=worker.go.transform:Find(path)
      if not g_IsNull(node) then node.gameObject:SetActive(true) end
    end
    worker.maxBankCoin=math.floor((tonumber(g_MainRole.TradeBankCoin) or 0)/10000)
    if not g_IsNull(worker.labrolecoin) then worker.labrolecoin.text=tostring(worker.maxBankCoin) end
    -- Inputs are whole points/gold. The 10000 factor is copper accounting,
    -- never a conversion rate or a silver/copper-to-point operation.
    if not g_IsNull(worker.labGetRoleCoin) then worker.labGetRoleCoin.text=tostring(worker.changeRoleCoinCount or 1) end
    if not g_IsNull(worker.labGetCoin) then worker.labGetCoin.text=tostring(worker.changeCoinCount or 1) end
  end
  local function install(worker)
    if not worker or installed[worker] then return end
    if worker.name=='AuctionCoinWorker' then
      installed[worker]=true
      A.install_market()
      return
    end
    if worker.name~='MainForm' or type(worker.SynchBuffs)~='function' or type(worker.ShowBuffs)~='function' then return end
    installed[worker]=true
    local previousKeys={}
    local stable=nil
    local show=worker.ShowBuffs
    A.replace(worker,'ShowBuffs',function(self,...)
      if stable and compatible() and self.newBuffs then
        for index in pairs(stable) do self.newBuffs[index]=nil end
      end
      return show(self,...)
    end)
    local synchronize=worker.SynchBuffs
    A.replace(worker,'SynchBuffs',function(self,go,message,...)
      if not compatible() or not message or message.pid~=g_MainRole.PID then return synchronize(self,go,message,...) end
      local current={};stable={}
      for index,buff in pairs(g_MainRole.Buff or {}) do
        local key=table.concat({tostring(buff.buffid),tostring(buff.createtime),tostring(buff.livetime),
          tostring(buff.buffcnt),tostring(buff.hostid)},'/')
        current[index]=key
        if previousKeys[index]==key then stable[index]=true end
      end
      -- Membership, stack count and real lifetime changes still follow native
      -- rendering. An elapsed resttime alone never repeats the acquisition pop.
      local ok,result=pcall(synchronize,self,go,message,...)
      stable=nil
      if not ok then error(result) end
      previousKeys=current
      return result
    end)
    -- ListenEvent caches the function before StartListenLuaEvents runs.
    -- Update that native callback table as well as the public method.
    if worker._LuaEventListeners and worker._LuaEventListeners[g_msg.MSG_SYNCH_BUFF]==synchronize then
      A.replace(worker._LuaEventListeners,g_msg.MSG_SYNCH_BUFF,worker.SynchBuffs)
    end
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    install(self)
    return listen(self,...)
  end)
  install(MainForm)

  local send=g_SendMsg
  A.replace(_G,'g_SendMsg',function(id,message,...)
    local worker=AuctionCoinWorker
    if compatible() and id==327 and worker and not g_IsNull(worker.go) then
      if worker.nextCurrencyPending then return false end
      worker.nextCurrencyPending={at=Time.realtimeSinceStartup}
      local requestAt=worker.nextCurrencyPending
      LuaTimer.Add(12000,function()
        if compatible() and worker.nextCurrencyPending==requestAt and not g_IsNull(worker.go) then
          worker.nextCurrencyPending=nil;stopExchange(worker)
          g_ShowError('兑换结果暂未确认，请查看余额后再操作。')
        end
        return false
      end)
    end
    return send(id,message,...)
  end)
  local receive=g_MsgHandle[327]
  A.replace(g_MsgHandle,327,function(message,...)
    local worker=AuctionCoinWorker
    if compatible() and worker then worker.nextCurrencyPending=nil end
    local result=receive and receive(message,...)
    if compatible() then stopExchange(worker) end
    return result
  end)
  -- The earlier mount-only351 handler replaces the original global callback.
  -- Restore native non-mount/group cooldown consumption exactly once, while
  -- retaining the existing mount movement/icon adapter for mount skills.
  local cooldownReceive=g_MsgHandle[351]
  A.replace(g_MsgHandle,351,function(message,...)
    if compatible() and message and message.pid==g_MainRole.PID then
      local definition=g_data.find_skill(tonumber(message.skillid) or 0)
      if not definition or definition.type~=g_share.Skill_Type_RidePet then
        g_MainRole.OnSynchSkillCDChange(message)
      end
    end
    if cooldownReceive then return cooldownReceive(message,...) end
  end)
  A.runeBuffMarketVersion=1
end
-- END NEXT RUNE BUFF MARKET V1

-- Frame rate follows the shared native-settings tier policy below.

-- Native movement cadence, actual trading-house bounds and action stage lists.
-- Installed by the ordinary player client only. Maintenance never invokes it.
do
  local function enabled() return A.is_compat_server() end
  local function mainlandTrade()
    if A.worldEditorTradingContains then local value=A.worldEditorTradingContains();if value~=nil then return value end end
    if not g_MainRole or tonumber(g_MainRole.LandID)~=1 or g_IsNull(g_MainRole.MainRoleTrans) then return false end
    local p=g_ServerShiftPosV3(g_MainRole.MainRoleTrans.position)
    for _,area in ipairs(A.tradingAreas or {}) do
      if math.abs(p.x-area[1])<=25 and math.abs(p.y-area[2])<=8 and math.abs(p.z-area[3])<=25 then return true end
    end
    return false
  end
  local function familyTrade()
    local id=tonumber(g_MainRole and g_MainRole.familyTradeNpcPid or -1) or -1
    if id<=0 or not g_Object or not g_Object.GetObj then return false end
    local npc=g_Object.GetObj(id)
    return npc and npc.transform and not g_IsNull(npc.transform) or false
  end
  local function fixTradeState()
    if not enabled() or not g_MainRole or not g_MainRole.isRoleLogin or g_MainRole.IsLoading then return end
    if not familyTrade() then g_MainRole.IsInTradingArea=mainlandTrade() end
  end
  local phaseChildren
  local function actionPhases()
    if phaseChildren or not g_data or not g_data.action then return phaseChildren end
    phaseChildren={}
    for key in pairs(g_data.action) do
      local row=g_data.find_action(key)
      local nextId=row and tonumber(row.nextaction) or 0
      if nextId>0 and nextId~=tonumber(key) then phaseChildren[nextId]=true end
      local initial=row and tonumber(row.initialaction) or 0
      if initial>0 and initial~=tonumber(key) then phaseChildren[tonumber(key)]=true end
    end
    return phaseChildren
  end
  local function install()
    if not enabled() then return end
    local worker=MainPlayerWorker
    if worker and worker.CheckSynchPosInterval and not worker.__nextMovementCadenceV1 then
      local old=worker.CheckSynchPosInterval
      A.replace(worker,'CheckSynchPosInterval',function(self,...)
        if not enabled() then return old(self,...) end
        -- Keep the original normal cadence and remove its density-driven 1s
        -- fallback. Each accepted frame is a durable position transaction.
        self.moveUploadChecker:Reset(0.4)
      end)
      worker.moveUploadChecker:Reset(0.4)
      worker.__nextMovementCadenceV1=true
    end
    if g_OtherRole and g_OtherRole.InitServerPos and not A.remoteInterpolationV1 then
      local old=g_OtherRole.InitServerPos
      A.replace(g_OtherRole,'InitServerPos',function(self,...)
        if enabled() and g_MainRole and self.pid~=g_MainRole.PID and self.SmoothMove_World then
          local smooth=self.SmoothMove_World
          smooth._smoothTime=0.5
        end
        return old(self,...)
      end)
      A.remoteInterpolationV1=true
    end
    local actions=NewActionWorker
    if actions and actions.IsCondition and not actions.__nextStageListV1 and actionPhases() then
      local old=actions.IsCondition
      A.replace(actions,'IsCondition',function(self,data,condition,...)
        if enabled() and data and phaseChildren[tonumber(data.id)] then return false end
        return old(self,data,condition,...)
      end)
      actions.__nextStageListV1=true
    end
    A.actualTradeAuraGuards=A.actualTradeAuraGuards or {}
    if g_NPC and g_NPC.GetAI then
      for _,name in ipairs({'tradeNpc','tradeNpc_60'}) do
        local ai=g_NPC.GetAI(name)
        if ai and ai.AuraCheck and not A.actualTradeAuraGuards[name] then
          local old=ai.AuraCheck
          A.replace(ai,'AuraCheck',function(self,...)
            if not enabled() then return old(self,...) end
            -- Both original NPC variants write a global UI flag. A foreign
            -- variant near a lighthouse must not turn safety into market access.
            if g_NPC.AuraCheck then g_NPC.AuraCheck(self,...) end
            fixTradeState()
          end)
          A.actualTradeAuraGuards[name]=true
        end
      end
    end
    fixTradeState()
  end
  local oldMarket=A.install_market
  A.install_market=function(...)
    if oldMarket then oldMarket(...) end
    install()
  end
  A.swimSyncAreasActionsVersion=1
end

-- Mail presentation only; every claim stays on the original server request path.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local function enabled() return g_LocalAdapter==A and A.is_compat_server() end
  local warnings={}
  local function warn(kind,id,tid)
    local key=kind..':'..tostring(tid or 0)
    if warnings[key] then return end
    local count=0;for _ in pairs(warnings) do count=count+1 end
    if count>=16 then return end
    warnings[key]=true
    print('[private-mail] '..kind..' mail='..tostring(id)..' template='..tostring(tid or 0))
  end
  local function child(cell,name) return cell.transform:Find(name) end
  local function buttons(self,id,pending)
    local get=self:Find('MailPanel/MailInfo/get/BtnGet')
    local part=self:Find('MailPanel/MailInfo/get/BtnPartGet')
    local delete=self:Find('MailPanel/MailInfo/BtnDelete')
    local info=self.mailinfos[id]
    get:SetActive(pending>0)
    part:SetActive(pending>1)
    delete:SetActive(pending==0 and info.deletestate==0)
    self:SetOnClick(get,function()
      if self.curmailid~=id then return end
      local msg=g_msgfmt:mf_mail_opt()
      msg:set_mailid(id);msg:set_opttype(g_msgfmt.mf_mail_opt_opt_receive)
      g_SendMsg(g_msg.MSG_MAIL_OPT,msg);g_PushEvent(g_EventID.Event_NetTip,' ')
    end)
    self:SetOnClick(delete,function()
      if self.curmailid~=id then return end
      local msg=g_msgfmt:mf_mail_opt()
      msg:set_mailid(id);msg:set_opttype(g_msgfmt.mf_mail_opt_opt_delete)
      g_SendMsg(g_msg.MSG_MAIL_OPT,msg);g_PushEvent(g_EventID.Event_NetTip,'')
    end)
    self:Find('MailPanel/MailInfo/get',UITable):Reposition()
  end
  local function entries(info)
    local result={}
    local function add(tid,count,index,received,kind,grid)
      if not count or count<=0 then return end
      result[#result+1]={tid=tonumber(tid),count=count,index=index,isRecv=tonumber(received) or 0,type=kind,info=grid,order=#result+1}
    end
    for _,v in ipairs(info.attach or {}) do
      if v.item_tid==g_data.find_params(g_share.Param_TradeBank_Coin_PropTID) then
        local count=tonumber(v.item_cnt) or 0
        add(6117,math.floor(count/10000),v.index,v.is_recv,1)
        add(6118,math.floor(count/100)%100,v.index,v.is_recv,1)
        add(6119,count%100,v.index,v.is_recv,1)
      else add(v.item_tid,tonumber(v.item_cnt),v.index,v.is_recv,1) end
    end
    for _,v in ipairs(info.grids or {}) do add(v.tid,tonumber(v.count),v.itemid,v.mail_item_is_recv,2,v) end
    table.sort(result,function(a,b)
      if a.isRecv==b.isRecv then return a.order<b.order end
      return a.isRecv<b.isRecv
    end)
    return result
  end
  local function attachments(self,id)
    local info=self.mailinfos[id]
    if not info then return end
    local list=entries(info)
    local holder=self:Find('MailPanel/MailInfo/ItemsScrollView'):GetComponent(UISlotHolder)
    holder:Clear();holder._Scroll:SetDragAmount(0,0,false,false)
    local generation={root=self.go,id=id,role=g_MainRole.PID}
    self.nextMailPresentation=generation
    local pending=0;local unresolved={}
    local function bind(cell,value)
      -- A pooled cell's default "999" must never survive a missing template
      -- or an asynchronous atlas callback.
      local label=child(cell,'LabCount'):GetComponent(UILabel)
      label.text=tostring(value.count)
      child(cell,'selected').gameObject:SetActive(value.isRecv==1 or info.state==g_share.Mail_Have_Read_Have_Rec)
      local pet=child(cell,'Icon/petIcon')
      if pet then pet.gameObject:SetActive(false) end
      local icon=child(cell,'Icon'):GetComponent(UISprite)
      local item=g_data.find_item(value.tid)
      if not item then
        icon.spriteName='';icon.enabled=false
        cell:GetComponent(UISprite).spriteName=''
        self:SetOnClick(cell,function() end)
        return false
      end
      cell:GetComponent(UISprite).spriteName=g_GetQualityFrame(item.quality)
      icon.spriteName=item.icon
      icon.enabled=icon.isValid
      if pet and value.info then
        local ok=pcall(g_ItemCell.UpdatePetcageItem,item,value.info,pet.gameObject)
        if not ok then warn('pet-attachment-render',id,value.tid) end
      end
      self:SetOnClick(cell,function()
        if self.nextMailPresentation~=generation then return end
        if value.info then IronU.StartWorker('ItemTipsWorker',g_Item.new(value.info))
        else IronU.StartWorker('ItemTipsWorker',value.tid) end
      end)
      return icon.isValid
    end
    for i,value in ipairs(list) do
      if value.isRecv==0 and info.state<g_share.Mail_Have_Read_Have_Rec then pending=pending+1 end
      local cell=holder:PushChild(i)
      local ok,done=pcall(bind,cell,value)
      if not ok then warn('attachment-render',id,value.tid) end
      if not ok or not done then unresolved[#unresolved+1]={cell=cell,value=value} end
    end
    holder:Reposition()
    buttons(self,id,pending)
    if pending>1 then
      self:SetOnClick(self:Find('MailPanel/MailInfo/get/BtnPartGet'),function()
        if self.curmailid~=id or MsgMaterialBoxWorker then return end
        local available={}
        for _,value in ipairs(list) do if value.isRecv==0 then available[#available+1]=value end end
        IronU.StartWorker('MsgMaterialBoxWorker',{type=6,info=available,callback=function(selected)
          if self.nextMailPresentation~=generation then return end
          local selection={}
          for _,value in pairs(selected) do selection[#selection+1]={id=value.type,value=value.index} end
          if #selection==0 then g_ShowError(7009006);return end
          local msg=g_msgfmt:mf_mail_opt()
          msg:set_mailid(id);msg:set_opttype(g_msgfmt.mf_mail_opt_opt_part_recv);msg:set_part_recv(selection)
          g_SendMsg(g_msg.MSG_MAIL_OPT,msg);g_PushEvent(g_EventID.Event_NetTip,' ')
        end})
      end)
    end
    if #unresolved==0 then return end
    local attempts=0
    LuaTimer.Add(100,100,function()
      if not enabled() or self.nextMailPresentation~=generation or self.curmailid~=id
        or self.go~=generation.root or g_IsNull(self.go) or g_MainRole.PID~=generation.role then return false end
      attempts=attempts+1
      local left={}
      for _,entry in ipairs(unresolved) do
        if not g_IsNull(entry.cell) then
          local ok,done=pcall(bind,entry.cell,entry.value)
          if not ok then warn('attachment-render',id,entry.value.tid) end
          if not ok or not done then left[#left+1]=entry end
        end
      end
      unresolved=left
      if attempts>=30 then
        for _,entry in ipairs(left) do warn('attachment-resource-unavailable',id,entry.value.tid) end
        return false
      end
      return #left>0
    end)
  end
  local function install()
    local worker=MailWorker
    if not worker or type(worker.MailInfoShow)~='function' or worker.nextMailAttachmentsV1 then return end
    local old=worker.MailInfoShow
    A.replace(worker,'MailInfoShow',function(self,id)
      if not enabled() then return old(self,id) end
      if not self.mailinfos or not self.mailinfos[id] then return old(self,id) end
      -- Native rendering can return before hiding unused pooled controls.
      for _,name in ipairs({'get/BtnGet','get/BtnPartGet','BtnDelete'}) do
        self:Find('MailPanel/MailInfo/'..name):SetActive(false)
      end
      local ok=pcall(old,self,id)
      if not ok then warn('native-detail-render',id) end
      attachments(self,id)
    end)
    worker.nextMailAttachmentsV1=true
    if enabled() and not g_IsNull(worker.go) and worker.mailinfos and worker.mailinfos[worker.curmailid] then
      worker:MailInfoShow(worker.curmailid)
    end
  end
  local previous=A.install_market
  A.install_market=function(...)
    if previous then previous(...) end
    install()
  end
  A.mailAttachmentsVersion=1
end

-- Keep remote interpolation continuous without changing local control, physics,
-- teleport semantics, collision samples or the original upload cadence.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local function enabled() return g_LocalAdapter==A and A.is_compat_server() end
  local function bindSmooth(smooth)
    if not smooth or smooth.__nextNpcRetargetV2 then return end
    local original=smooth.LoadCurPos
    if type(original)~='function' then return end
    smooth.LoadCurPos=function(self,trans,...)
      if enabled() and self.__nextNpcRetargetActive and not g_IsNull(trans) then
        -- Native SetServerPos calls LoadCurPos before OnSynch. Clearing the
        -- pending target/pool there loses motion whenever OnSynch ignores a
        -- packet less than50ms after the previous one. Keep that valid target
        -- and interpolation time, starting from the real rendered position.
        self._curPos=trans.position
        return
      end
      return original(self,trans,...)
    end
    smooth.__nextNpcRetargetV2=true
  end
  local function install()
    if not enabled() or not g_NPC or type(g_NPC.SetServerPos)~='function' or A.observerNpcRetargetV2 then return end
    local original=g_NPC.SetServerPos
    A.replace(g_NPC,'SetServerPos',function(self,pos,force,...)
      local pid=tonumber(self.pid) or 0
      if not enabled() or force or not pos or pid<1200000000 or pid>=1400000000
        or g_IsNull(self.transform) or self:IsMyControl() then return original(self,pos,force,...) end
      local smooth=self.smoothMove
      if smooth then bindSmooth(smooth);smooth.__nextNpcRetargetActive=true end
      local ok,result=pcall(original,self,pos,force,...)
      if smooth then smooth.__nextNpcRetargetActive=nil end
      if not ok then error(result,0) end
      smooth=self.smoothMove
      if smooth then
        bindSmooth(smooth)
        -- The full NPC already establishes its initial transform. Its first
        -- later position update can interpolate instead of snapping once.
        smooth._isNew=nil
      end
      return result
    end)
    A.observerNpcRetargetV2=true
  end
  local previous=A.install_market
  A.install_market=function(...)
    if previous then previous(...) end
    install()
  end
  install()
  A.observerMotionVersion=2
end

-- Keep remote avatars on the shipped per-frame interpolator between uploads.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local function enabled()return g_LocalAdapter==A and A.is_compat_server()end
  local function nativeSmooth(smooth)
    if not smooth then return end
    smooth._nextBuffered=false
    smooth._smoothTime=0.5
    if not smooth._nextObserverNativeV4 then
      smooth._nextSamples=nil
      smooth._nextObserverNativeV4=true
    end
  end
  local function configure(role,loading)
    if not enabled() or not g_MainRole or role.pid==g_MainRole.PID then return end
    local world,localSpace=role.SmoothMove_World,role.SmoothMove_Local
    nativeSmooth(world)
    nativeSmooth(localSpace)
    if loading then
      -- The legacy adapter clamps this native accumulator to 100ms.
      if world then world._nextSamples=nil;world._smoothPool=world._smoothTime or 0.5 end
      if localSpace then localSpace._nextSamples=nil;localSpace._smoothPool=localSpace._smoothTime or 0.5 end
    end
  end
  local function install()
    if not g_OtherRole or A.observerNativeMotionVersion==4 then return end
    if type(g_OtherRole.LoadInfo)~='function' or type(g_OtherRole.InitServerPos)~='function' then return end
    local load=g_OtherRole.LoadInfo
    A.replace(g_OtherRole,'LoadInfo',function(self,...)
      local result=load(self,...)
      configure(self,true)
      return result
    end)
    local position=g_OtherRole.InitServerPos
    A.replace(g_OtherRole,'InitServerPos',function(self,...)
      configure(self)
      local result=position(self,...)
      configure(self)
      return result
    end)
    A.observerNativeMotionVersion=4
  end
  local oldInstall=A.install_market
  A.install_market=function(...)
    if oldInstall then oldInstall(...)end
    if enabled()then install()end
  end
  if enabled()then install()end
end

-- BEGIN NEXT WORLD EDITOR FEEDBACK V1
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local function enabled()return A.is_compat_server() and g_MainRole and g_MainRole.isRoleLogin and not g_MainRole.IsLoading end
  local function safe(status)return status and (tonumber(status.area)==1027 or tonumber(status.area)==1028 or tonumber(status.area)==1026)end
  local function split(s,separator)local out={};for v in (s..separator):gmatch('(.-)'..separator)do out[#out+1]=v end;return out end
  local function parseShape(s)
    local kind,radius,points=s:match('^([^,]+),([^,]+),(.*)$');local result={kind=kind,radius=tonumber(radius)or 0,points={}}
    for x,z in (points or ''):gmatch('(-?%d+),(-?%d+)')do result.points[#result.points+1]={tonumber(x),tonumber(z)}end;return result
  end
  local function contains(s,x,z)
    if not s or #s.points==0 then return false end
    if s.kind=='Circle'or s.kind=='Point'then local p=s.points[1];return(x-p[1])^2+(z-p[2])^2<=s.radius^2 end
    if s.kind=='Brush'then
      for i=1,#s.points do local a,b=s.points[math.max(1,i-1)],s.points[i];local dx,dz=b[1]-a[1],b[2]-a[2];local n=dx*dx+dz*dz;local t=n>0 and math.max(0,math.min(1,((x-a[1])*dx+(z-a[2])*dz)/n))or 0
        if(x-a[1]-t*dx)^2+(z-a[2]-t*dz)^2<=s.radius^2 then return true end
      end;return false
    end
    local inside,j=false,#s.points
    for i=1,#s.points do local a,b=s.points[i],s.points[j];if(a[2]>z)~=(b[2]>z)and x<(b[1]-a[1])*(z-a[2])/(b[2]-a[2])+a[1]then inside=not inside end;j=i end;return inside
  end
  A.worldEditorTradingContains=function()
    if not enabled()then return nil end
    local trade=A.worldEditorTradingPolicy
    if not trade or not trade.enabled then return nil end
    if tonumber(g_MainRole.LandID)~=1 or g_IsNull(g_MainRole.MainRoleTrans)then return false end
    local p=g_ServerShiftPosV3(g_MainRole.MainRoleTrans.position)
    for _,z in ipairs(trade.zones)do
      if(z.line==0 or z.line==tonumber(g_MainRole.LineID or g_MainRole.Line))and p.y*10>=z.low and p.y*10<=z.high and contains(z.shape,p.x*10,p.z*10)then
        local excluded=false;for _,cut in ipairs(z.cuts)do if contains(cut,p.x*10,p.z*10)then excluded=true;break end end;if not excluded then return true end
      end
    end;return false
  end
  local function fetchPolicy()
    if A.worldEditorHttpPending or not enabled()or not IronU or type(IronU.HttpDownLoad)~='function'then return end
    A.worldEditorHttpPending=true
    local epoch=(A.worldEditorHttpEpoch117 or 0)+1;A.worldEditorHttpEpoch117=epoch
    local url='http://'..tostring(A.serverIP)..':'..tostring(A.realmHttpPort or 25100)..'/api/world-editor-policy'
    local function complete(_,success,value)
      if A.worldEditorHttpEpoch117~=epoch then return end
      A.worldEditorHttpPending=false
      if not success or value==nil then return end
      local text=tostring(value);local header=text:match('^WORLD1|(%d)');if not header then return end
      local zones={}
      for row in text:gmatch('[^\r\n]+')do local p=split(row,'|');if p[1]=='T'then
        local zone={line=tonumber(p[2]),low=tonumber(p[3]),high=tonumber(p[4]),shape=parseShape(p[5]),cuts={}}
        if zone.line and zone.low and zone.high and #zone.shape.points>0 then
          for cut in(p[6]or''):gmatch('[^/]+')do zone.cuts[#zone.cuts+1]=parseShape(cut)end
          zones[#zones+1]=zone
        end
      end end
      A.worldEditorTradingPolicy={enabled=header=='1',zones=zones}
    end
    -- HttpDownLoad is an actual exported native method. Slua.GetClass returns
    -- a reflected Type, not a callable WWW constructor in these clients.
    local ok,started=pcall(function()local returnType=String or Slua.GetClass('System.String');return IronU.HttpDownLoad(url,returnType,10,A,complete,nil)end)
    if not ok or started==false then A.worldEditorHttpPending=false;return end
    LuaTimer.Add(11000,function()if A.worldEditorHttpEpoch117==epoch then A.worldEditorHttpPending=false end;return false end)
  end
  local function white(role)
    if not role or not safe(role.status) then return end
    role:SetLayer(g_Layer.Friend);role.nameColor=Color.white;role.nameLabelPVPIcon=nil
    if role.UpdateNameColor then role:UpdateNameColor() end
  end
  local function install()
    if not enabled() then return end
    if g_data and type(g_data.find_buff)=='function' and not A.worldEditorBuffTemplate then
      local find=g_data.find_buff
      A.replace(g_data,'find_buff',function(id,...)
        if tonumber(id)==1900000001 and enabled()then
          local source=find(1);if not source then return end;local t={};for k,v in pairs(source)do t[k]=v end
          t.id=1900000001;t.time=-1;t.is_show_icon=true;t.is_debuff=0;return t
        end
        return find(id,...)
      end);A.worldEditorBuffTemplate=true
    end
    if MainForm and type(MainForm.ShowBuffTip)=='function' and not MainForm._nextProtectionTip then
      local show=MainForm.ShowBuffTip
      A.replace(MainForm,'ShowBuffTip',function(self,id,...)
        local result=show(self,id,...)
        if enabled()and tonumber(id)==1900000001 then
          self:Find('BottomBanner/BuffTip/name',UILabel).text='安全区保护'
          self:Find('BottomBanner/BuffTip/desc',UILabel).text='位于保护区域，免受玩家和普通野外生物攻击。离开范围后解除。'
        end;return result
      end);MainForm._nextProtectionTip=true
    end
    if not A.worldEditorPolicyTimer then A.worldEditorPolicyTimer=LuaTimer.Add(500,15000,function()pcall(fetchPolicy);return true end)end
    local trade=A.worldEditorTradingPolicy
    if trade and trade.enabled and not(tonumber(g_MainRole.familyTradeNpcPid)and tonumber(g_MainRole.familyTradeNpcPid)>0)and not g_IsNull(g_MainRole.MainRoleTrans)then
      local p=g_ServerShiftPosV3(g_MainRole.MainRoleTrans.position);local inside=false
      if tonumber(g_MainRole.LandID)==1 then for _,z in ipairs(trade.zones)do
        if(z.line==0 or z.line==tonumber(g_MainRole.LineID or g_MainRole.Line))and p.y*10>=z.low and p.y*10<=z.high and contains(z.shape,p.x*10,p.z*10)then
          local excluded=false;for _,cut in ipairs(z.cuts)do if contains(cut,p.x*10,p.z*10)then excluded=true;break end end;if not excluded then inside=true;break end
        end
      end end
      g_MainRole.IsInTradingArea=inside
    end
    if g_OtherRole and not A.worldEditorRoleHooks then
      local combat=g_OtherRole.UpdateCombatMode
      if type(combat)=='function' then A.replace(g_OtherRole,'UpdateCombatMode',function(self,...)
        local result=combat(self,...);if enabled()then white(self)end;return result
      end)end
      local status=g_OtherRole.OnStatus
      if type(status)=='function' then A.replace(g_OtherRole,'OnStatus',function(self,...)
        local old=safe(self.status);local result=status(self,...)
        if enabled()then if safe(self.status)then white(self)elseif old and self.UpdateCombatMode then self:UpdateCombatMode()end end
        return result
      end)end
      A.worldEditorRoleHooks=true
    end
    if g_Object and type(g_Object.OnHit)=='function' and not A.worldEditorHitHook then
      local hit=g_Object.OnHit
      A.replace(g_Object,'OnHit',function(self,...)
        if enabled() and self.pid and (self.pid==g_MainRole.PID or type(self.UpdateCombatMode)=='function') and
          (safe(self.status) or self.pid==g_MainRole.PID and safe(g_MainRole.Status))then return end
        return hit(self,...)
      end)
      A.worldEditorHitHook=true
    end
    if type(g_MainRole.OnHit)=='function' and not A.worldEditorMainHitHook then
      local hit=g_MainRole.OnHit
      A.replace(g_MainRole,'OnHit',function(...)if enabled()and safe(g_MainRole.Status)then return end;return hit(...)end)
      A.worldEditorMainHitHook=true
    end
    -- The native UI already owns buff templates and slots. Insert only a
    -- presentation entry; damage immunity remains authoritative on the host.
    if g_MainRole.Buff and g_MainRole.Buff[1900000001]then
      g_MainRole.Buff[1900000001]=nil
      g_PushEvent(g_msg.MSG_SYNCH_BUFF,{update=true,pid=g_MainRole.PID,buff={},addbuffs={},dels={1900000001}})
    end
    if g_StatusMgr and g_StatusType then
      local config=g_StatusMgr:GetConfig(g_StatusType.RideFlyNormal)
      if config and type(config.checkLimitHeight)=='function' and not config._nextWorldEditorHeight then
        local original=config.checkLimitHeight
        config.checkLimitHeight=function(c)
          if not enabled()or not A.worldEditorApproachCeiling then return original(c)end
          local p=g_ServerShiftPosV3(g_MainRole.MainRoleTrans.position)
          if p.y<A.worldEditorApproachCeiling then return false end
          return original(c)
        end
        config._nextWorldEditorHeight=true
      end
      -- Sample the top surface in a small approach corridor. A nearby raised
      -- island/mountain, including its rim, raises the usable flight ceiling;
      -- far-away land never grants an unlimited altitude exemption.
      if config and not g_IsNull(g_MainRole.MainRoleTrans) and LuaPhysics and (not A.worldEditorHeightAt or Time.realtimeSinceStartup-A.worldEditorHeightAt>=0.75) then
        A.worldEditorHeightAt=Time.realtimeSinceStartup
        local raw=g_MainRole.MainRoleTrans.position
        local shifted=g_ServerShiftPosV3(raw)
        local highest=nil
        for _,o in ipairs({{0,0},{120,0},{-120,0},{0,120},{0,-120},{85,85},{-85,85},{85,-85},{-85,-85}})do
          local origin=Vector3(raw.x+o[1],raw.y+300,raw.z+o[2])
          local ok,hit=pcall(function()return LuaPhysics.Raycast_Detail(origin,g_Vector3_down,700,g_LayerMask.TotalTerrain)end)
          if ok and hit and hit.point and (not hit.normal or hit.normal.y>=0.5)then
            local h=hit.point.y+(shifted.y-raw.y)
            if h>shifted.y-100 and h<shifted.y+280 and (not highest or h>highest)then highest=h end
          end
        end
        A.worldEditorApproachCeiling=highest and math.min(tonumber(config.limitHeight)or 800,highest+(tonumber(config.ralativeLimitHeight)or 85))or nil
      end
    end
  end
  local previous=A.install_market
  A.install_market=function(...)if previous then previous(...)end;local ok,err=pcall(install);if not ok then A.worldEditorLastError=tostring(err)end end
  A.worldEditorFeedbackVersion=1
end
-- END NEXT WORLD EDITOR FEEDBACK V1
-- BEGIN NEXT COMBAT SYNC V2
-- Compatibility presentation only. Damage, ownership and durations remain
-- authoritative server decisions; none of these hooks sends a combat action.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local function enabled() return g_LocalAdapter==A and A.is_compat_server() end
  local function copy(t) local v={};for k,x in pairs(t or {}) do v[k]=x end;return v end
  local function real(v) return v and not g_IsNull(v) end

  -- The scene origin moves as the viewer crosses map blocks. Native smoothing
  -- keeps local world-space endpoints after that shift. Keep immutable samples
  -- in server metres instead, and resolve the current origin on every frame.
  local function absolute(s,p)
    if s._isLocal then return Vector3.Clone(p) end
    return g_ServerShiftPosV3(p)
  end
  -- NEXT REMOTE RENDER SCRATCH V1: scratch belongs to this smoother only.
  -- Never mutate received samples or share a mutable vector across avatars.
  local function scratch(s,key,x,y,z)
    local value=s[key]
    if not value then value=Vector3(x,y,z);s[key]=value
    else value.x=x;value.y=y;value.z=z end
    return value
  end
  local function relative(s,p)
    local value=scratch(s,'_nextRenderLocal',p.x,p.y,p.z)
    if s._isLocal then return value end
    return g_ClientShiftPosV3(value)
  end
  local function delta2(a,b)
    local x,y,z=a.x-b.x,a.y-b.y,a.z-b.z
    return x*x+y*y+z*z
  end
  local function reset(s)
    s._nextCombatSamples=nil;s._nextCombatPresented=nil;s._nextCombatArrival=nil
  end
  local function configure(role,loading)
    if not enabled() or role.pid==g_MainRole.PID then return end
    for _,s in ipairs({role.SmoothMove_World,role.SmoothMove_Local}) do
      if s then
        s._nextCombatMotion=true
        if loading then reset(s) end
      end
    end
    local s=role.SmoothMove_World
    if s and not s._nextCombatPresented and real(role.transform) then
      s._nextCombatPresented=absolute(s,role.transform.position)
    end
  end
  local function installMotion()
    if A.combatMotionVersion==2 or not g_SmoothPosSynch or not g_OtherRole then return end
    local init=g_SmoothPosSynch.InitTransform
    A.replace(g_SmoothPosSynch,'InitTransform',function(self,...)
      reset(self)
      return init(self,...)
    end)
    local load=g_SmoothPosSynch.LoadCurPos
    A.replace(g_SmoothPosSynch,'LoadCurPos',function(self,trans,...)
      if enabled() and self._nextCombatMotion and real(trans) then
        reset(self)
        local p=self._isLocal and trans.localPosition or trans.position
        self._nextCombatPresented=absolute(self,p)
      end
      return load(self,trans,...)
    end)
    local synch=g_SmoothPosSynch.OnSynch
    A.replace(g_SmoothPosSynch,'OnSynch',function(self,pos,angle)
      if not enabled() or not self._nextCombatMotion then return synch(self,pos,angle) end
      if not pos then return end
      local now=Time.realtimeSinceStartup
      local point=absolute(self,pos)
      local q=self._nextCombatSamples
      if not q then
        q={};self._nextCombatSamples=q
        local p=self._nextCombatPresented
        if p then q[1]={t=now-0.4,p=Vector3.Clone(p),r=self._curAngle or angle or 0} end
      end
      local last=q[#q]
      -- A real discontinuity must not interpolate across a teleport. No
      -- extrapolation or integrated velocity is used, even after lost packets.
      if last and delta2(last.p,point)>64*64 then
        q={};self._nextCombatSamples=q;last=nil
      end
      local prior=self._nextCombatArrival
      if prior and now>prior+0.05 and now-prior<0.8 then
        local interval=math.max(0.10,math.min(0.40,now-prior))
        self._nextCombatDelay=math.max(0.10,math.min(0.42,
          (self._nextCombatDelay or interval)*0.75+interval*0.25+0.005))
      end
      self._nextCombatArrival=now
      if last and now<=last.t then
        last.p=point;last.r=angle or last.r
      else
        q[#q+1]={t=now,p=point,r=angle or (last and last.r) or 0}
      end
      while #q>8 do table.remove(q,1) end
    end)
    local smooth=g_SmoothPosSynch.SmoothMove
    A.replace(g_SmoothPosSynch,'SmoothMove',function(self,trans,frameTime)
      if not enabled() or not self._nextCombatMotion then return smooth(self,trans,frameTime) end
      if not real(trans) then return false end
      local q=self._nextCombatSamples
      if not q or #q==0 then return false end
      local now=Time.realtimeSinceStartup
      local at=now-(self._nextCombatDelay or 0.4)
      while #q>2 and q[2].t<=at do table.remove(q,1) end
      local a,b=q[1],q[2] or q[1]
      if now-q[#q].t>0.8 then a,b=q[#q],q[#q] end
      local f=b.t>a.t and math.max(0,math.min(1,(at-a.t)/(b.t-a.t))) or 1
      local x,y,z=a.p.x+(b.p.x-a.p.x)*f,a.p.y+(b.p.y-a.p.y)*f,a.p.z+(b.p.z-a.p.z)*f
      local p=scratch(self,'_nextRenderAbsolute',x,y,z)
      local r=a.r+((b.r-a.r+180)%360-180)*f
      local old=self._nextCombatPresented
      local moved=old and delta2(p,old)>0.000001 or false
      self._nextCombatPresented=scratch(self,'_nextRenderPresented',x,y,z)
      -- Origin shifting still runs on EVERY rendered frame. Only an exact
      -- already-matching transform position skips its redundant native setter.
      -- Rotation, animation and physics keep their original native lifecycle.
      local localPos=relative(self,p)
      local current=self._isLocal and trans.localPosition or trans.position
      local same=current.x==localPos.x and current.y==localPos.y and current.z==localPos.z
      if self._isLocal then
        if not same then trans.localPosition=localPos end
        trans.localEulerAngles=g_SharedAngle(r)
      else
        if not same then trans.position=localPos end
        trans.eulerAngles=g_SharedAngle(r)
      end
      self._curPos=scratch(self,'_nextRenderCurrent',localPos.x,localPos.y,localPos.z);self._curAngle=r
      return moved
    end)
    local info=g_OtherRole.LoadInfo
    A.replace(g_OtherRole,'LoadInfo',function(self,...)
      local result=info(self,...)
      configure(self,true)
      return result
    end)
    local position=g_OtherRole.InitServerPos
    A.replace(g_OtherRole,'InitServerPos',function(self,...)
      configure(self,false)
      return position(self,...)
    end)
    A.combatMotionVersion=2
  end

  local function idMap(entries,wire)
    local out={}
    for _,b in pairs(entries or {}) do
      local index=tonumber(wire and b.buffindex or b.id)
      local id=tonumber(wire and b.buffid or b.value)
      if index and id then out[index]=id end
    end
    return out
  end
  local function repairControls(target,entries,wire)
    local flags={}
    for _,b in pairs(entries or {}) do
      local id=tonumber(wire and b.buffid or b.value)
      local data=id and g_data.find_buff(id)
      for _,effect in ipairs(data and data.last_effect_attr or {}) do
        if effect[1]~=g_share.Effect_ClientView and effect[1]~=g_share.Effect_UIPfx then flags[effect[1]]=true end
      end
    end
    local before=target.buffEffectStatus or {}
    local oldNoMove=before[g_share.Effect_PlayerNoMove]
    for key in pairs(before) do before[key]=flags[key] or false end
    for key in pairs(flags) do before[key]=true end
    target.buffEffectStatus=before
    if target==g_MainRole and oldNoMove~=before[g_share.Effect_PlayerNoMove]
      and type(g_MainRole.CalculateFinalSpeed)=='function' then g_MainRole.CalculateFinalSpeed() end
  end
  local function remoteBuffs(role,message,skipAdds)
    local before=idMap(role.buffids,false)
    local after=message.isupdate==1 and copy(before) or {}
    for _,index in ipairs(message.buffdel or {}) do after[tonumber(index) or index]=nil end
    for index,id in pairs(idMap(message.buffadd,true)) do after[index]=id end
    for index,id in pairs(before) do
      if after[index]~=id then role:OnBuff(index,id,false) end
    end
    -- ClearBuff in the native runtime destroys objects but leaves buffStatus
    -- true. Late resource callbacks can then recreate a removed stun icon.
    for index,list in pairs(role.buffEffects or {}) do
      if not after[index] then
        for _,go in pairs(list) do if real(go) then GameObject.Destroy(go) end end
        role.buffEffects[index]=nil
        if role.buffStatus then role.buffStatus[index]=nil end
        for _,path in ipairs((role.buffEffectPaths or {})[index] or {}) do g_UnloadResource(path) end
        if role.buffEffectPaths then role.buffEffectPaths[index]=nil end
      end
    end
    for index in pairs(role.buffStatus or {}) do
      if not after[index] then role.buffStatus[index]=nil end
    end
    role.buffids={}
    for index,id in pairs(after) do role.buffids[#role.buffids+1]={id=index,value=id} end
    table.sort(role.buffids,function(a,b)return a.id<b.id end)
    if not skipAdds then
      for index,id in pairs(after) do
        if before[index]~=id or not (role.buffStatus or {})[index] then role:OnBuff(index,id,true) end
      end
    end
    repairControls(role,role.buffids,false)
  end
  local function installBuffs()
    if A.combatBuffVersion==2 or not g_MainRole or type(g_MainRole.SynchBuff)~='function' then return end
    local native=g_MainRole.SynchBuff
    local function receive(message,...)
      if not enabled() or not message then return native(message,...) end
      if message.pid~=g_MainRole.PID then
        local role=g_Object.GetObj(message.pid)
        if role and role.type==g_share.OBJ_PLAYER then remoteBuffs(role,message) end
        return
      end
      local old=copy(g_MainRole.Buff)
      local incoming=idMap(message.buffadd,true)
      local normalized=copy(message)
      normalized.isupdate=1;normalized.buffdel={};normalized.buffadd=message.buffadd or {}
      if message.isupdate~=1 then
        normalized.buffadd={}
        for _,entry in ipairs(message.buffadd or {}) do normalized.buffadd[#normalized.buffadd+1]=entry end
        for _,extra in ipairs({{g_MainRole.ExtExpRate,g_MainRole.ExtExpBuffID},{g_MainRole.ActiveExp,g_MainRole.ActiveExpBuffID}}) do
          if (tonumber(extra[1]) or 0)>0 and tonumber(extra[2]) then
            local index=extra[2]*10000
            if not incoming[index] then
              local entry=old[index] or g_msgfmt:mf_buffinfo()
              entry.buffindex=index;entry.buffid=extra[2]
              normalized.buffadd[#normalized.buffadd+1]=entry;incoming[index]=extra[2]
            end
          end
        end
      end
      local removed={}
      for _,index in ipairs(message.buffdel or {}) do removed[index]=true end
      if message.isupdate~=1 then
        for index in pairs(old) do if not incoming[index] then removed[index]=true end end
      end
      for index in pairs(removed) do normalized.buffdel[#normalized.buffdel+1]=index end
      table.sort(normalized.buffdel)
      -- Normalize full snapshots to native deltas while the old index->id
      -- mapping is still present. This also supplies the missing visual remove
      -- event to MainPlayerWorker.OnSynchBuff, including an empty full reset.
      local result=native(normalized,...)
      local visual=MainPlayerWorker and MainPlayerWorker.thirdRole or g_MainRole.Role
      -- The worker consumes result.buff to start asynchronous model effects.
      -- Keep timer/stack data in addbuffs, but do not launch another copy of a
      -- visual which is already active (or awaiting its resource callback).
      if result and result.buff and visual then
        for index,change in pairs(result.buff) do
          if change.exist and old[index] and old[index].buffid==change.id and not removed[index]
            and (visual.buffStatus or {})[index] then result.buff[index]=nil end
        end
      end
      local active={}
      for _,b in pairs(g_MainRole.Buff or {}) do active[b.buffid]=true end
      local oldIds={}
      for _,b in pairs(old) do oldIds[b.buffid]=true end
      for id in pairs(oldIds) do
        if not active[id] then g_MainRole.CheckBuffEffects(id,false) end
      end
      if message.isupdate~=1 then
        -- A full reset can arrive after the old collection was cleared on
        -- death. Clear asynchronous visual eligibility for orphaned indexes.
        local role=visual
        if role then
          local entries={};for index,b in pairs(g_MainRole.Buff or {}) do entries[#entries+1]={buffindex=index,buffid=b.buffid} end
          -- The ordinary worker event owns additions. Only reconcile/removal
          -- here, so one full snapshot cannot load the same effect twice.
          remoteBuffs(role,{isupdate=0,buffadd=entries,buffdel={}},true)
        end
      end
      repairControls(g_MainRole,g_MainRole.Buff,true)
      A.combatBuffControlsDirty=true
      return result
    end
    A.replace(g_MainRole,'SynchBuff',receive)
    if g_MsgHandle[g_msg.MSG_SYNCH_BUFF]==native then A.replace(g_MsgHandle,g_msg.MSG_SYNCH_BUFF,receive) end
    local check=g_MainRole.CheckBuffEffectsAdd
    A.replace(g_MainRole,'CheckBuffEffectsAdd',function(...)
      local dirty=enabled() and (A.combatBuffControlsDirty or next(g_MainRole.buffEffects or {})~=nil)
      local result=check(...)
      if dirty then repairControls(g_MainRole,g_MainRole.Buff,true);A.combatBuffControlsDirty=nil end
      return result
    end)
    local clear=g_Object.ClearBuff
    A.replace(g_Object,'ClearBuff',function(self,...)
      if enabled() and self.type==g_share.OBJ_PLAYER then self.buffStatus={} end
      return clear(self,...)
    end)
    A.combatBuffVersion=2
  end

  local function installRunes()
    if A.combatRuneVersion==2 or not g_MainRole or type(g_MainRole.FindSkill)~='function' then return end
    local find=g_MainRole.FindSkill
    A.replace(g_MainRole,'FindSkill',function(id,...)
      local skill=find(id,...)
      if not enabled() or not skill or skill.type~=g_share.Skill_Type_ElementMagic then return skill end
      -- Clone only the player's skill view. NPC/pet tables and native cooldown
      -- durations stay intact; rune slots ignore the shared public UI marker.
      local independent=copy(skill)
      independent.public_cd_group=-1;independent.public_cd_time=0
      return independent
    end)
    A.combatRuneVersion=2
  end

  local foundations=setmetatable({},{__mode='k'})
  local function installFoundations()
    if A.combatFoundationVersion==2 or not g_Laputa or type(g_Laputa.LoadFoundation)~='function' then return end
    local native=g_Laputa.LoadFoundation
    A.replace(g_Laputa,'LoadFoundation',function(self,id,...)
      if not enabled() then return native(self,id,...) end
      if self.isDelete or not real(self.transform) or (g_MainRole and g_MainRole.isPlayMap) then return end
      local buildPool=id~=nil
      local selected=id or self.foundation
      local size=self.template and self.template.initsize
      if not size then return native(self,id,...) end
      local item=g_data.find_item(selected)
      local model=item and item.build_model and item.build_model[1] and item.build_model[1][2]
      local directory=model or (self.IsFamily and 'Default_ground') or (self.IsTribe and 'Default_tribeground')
      if not directory then return native(self,id,...) end
      local path='Assets/_RESOURCES/MODEL/LAPUTA/'..directory..'/ground_f'..size..'.prefab'
      local root=self.transform:Find('ground')
      if not real(root) then return end
      local state=foundations[self] or {attempts=0}
      foundations[self]=state
      local key=tostring(selected)..'/'..tostring(size)..'/'..path
      if state.key~=key then state.key=key;state.pending=nil;state.attempts=0;state.applied=nil end
      self.foundation=selected
      if state.pending or (state.applied==key and real(self.foundationObj)) then return end
      state.attempts=state.attempts+1;state.at=Time.realtimeSinceStartup
      local ticket={};state.pending=ticket
      -- Keep the current collider until its replacement has loaded. Every
      -- callback is tied to this object's current request, root and identity.
      IronU.LuaLoadResource(path,self,function(owner,go)
        if state.pending~=ticket or state.key~=key or not owner or owner.isDelete
          or not real(owner.transform) or owner.transform:Find('ground')~=root
          or (g_MainRole and g_MainRole.isPlayMap) then
          if real(go) then GameObject.Destroy(go) end
          return
        end
        state.pending=nil
        if not real(go) then
          print('[private-foundation] resource unavailable home='..tostring(owner.laputaID)..' attempt='..state.attempts)
          return
        end
        local previous=owner.foundationObj
        g_SetTransformParent(go.transform,root)
        owner.foundationObj=go;state.applied=key;state.attempts=0
        if real(previous) and previous~=go then
          g_Laputa.checkObjectList[previous]=nil
          local oldColliders=previous:GetComponentsInChildren(Collider)
          if oldColliders then for i=1,oldColliders.Length do g_Laputa.checkObjectList[oldColliders[i].gameObject]=nil end end
          GameObject.Destroy(previous)
        end
        if real(owner.brushedGroundGo) then GameObject.Destroy(owner.brushedGroundGo);owner.brushedGroundGo=nil end
        if owner.laputaID==g_MainRole.InLaputaID and not owner.isshowbase then owner:DropGround() end
        owner:LoadWaterPlane()
        g_Laputa.checkObjectList[go]=owner.laputaID
        local colliders=go:GetComponentsInChildren(Collider)
        if colliders then for i=1,colliders.Length do g_Laputa.checkObjectList[colliders[i].gameObject]=owner.laputaID end end
        if buildPool then owner:BrushPools() end
        if not owner.isshowbase then
          LuaTimer.Add(500,function()
            if not owner.isDelete and owner.foundationObj==go and real(go) and real(owner.LaputaScript) then
              owner.LaputaScript:SetLaputaBounds(go)
            end
          end)
        end
      end,false)
    end)
    A.combatFoundationVersion=2
  end
  local function retryFoundations()
    local now=Time.realtimeSinceStartup
    if A.combatFoundationCheckAt and now-A.combatFoundationCheckAt<2 then return end
    A.combatFoundationCheckAt=now
    for home,state in pairs(foundations) do
      if home.isDelete or not real(home.transform) then foundations[home]=nil
      else
        if state.pending and now-(state.at or now)>15 then state.pending=nil end
        if not real(home.foundationObj) and state.attempts<3 and not state.pending
          and now-(state.at or now)>=2 and g_Laputa.GetObj(home.laputaID)==home then home:LoadFoundation() end
      end
    end
  end

  local function install()
    if not enabled() then return end
    installMotion();installBuffs();installRunes();installFoundations();retryFoundations()
  end
  local prior=A.install_market
  A.install_market=function(...) if prior then prior(...) end;install() end
  install()
end
-- END NEXT COMBAT SYNC V2
-- BEGIN NEXT ACQUISITION FEEDBACK V1
-- Presentation only: no inventory writes, requests, rewards or count inference.
-- ModProp has already consumed the authoritative inventory before this queue.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local installed=setmetatable({},{__mode='k'})
  local function enabled() return g_LocalAdapter==A and A.is_compat_server() end
  local function now() return Time.realtimeSinceStartup end
  local function install(worker)
    if not worker or installed[worker] or worker.name~='WarningWorker' or not worker.ItemQueue
      or type(worker.ItemShowLogic)~='function' then return end
    local queue=worker.ItemQueue
    if type(queue.Push)~='function' or type(queue.Pop)~='function' then return end
    installed[worker]=true
    local pending={};local role=nil;local merged=0;local popped=0;local maxWait=0;local lastLog=0
    local function reset()
      pending={};role=g_MainRole and g_MainRole.PID;merged=0;popped=0;maxWait=0
      queue:Clear()
    end
    local function identity(change)
      local item=g_data.find_item(tonumber(change.id) or -1)
      if not item or (tonumber(item.personalized_id) or 0)>0
        or item.type==g_share.ItemType_WeatherEvolve_Tetris then return nil end
      -- Pet cages/custom entities need their own instance metadata and original
      -- +1/-1 rendering path. Never fold them into a template-level summary.
      if item.icon_type and item.icon_type[1] and (tonumber(item.icon_type[1][1]) or 0)>0 then return nil end
      if change.del_attribs or change.wId or change.quality then return nil end
      return tostring(change.id)..(change.value>0 and ':gain' or ':loss')
    end
    local push=queue.Push
    A.replace(queue,'Push',function(self,change,...)
      if not enabled() or not change or type(change)~='table' then return push(self,change,...) end
      if role~=(g_MainRole and g_MainRole.PID) then reset() end
      local count=tonumber(change.value)
      if not count or count==0 then return end
      local key=identity(change);local previous=key and pending[key]
      if previous then
        -- Fold only rows which have NOT yet been shown; positives and losses
        -- stay separate. The displayed number is an exact sum, not dedup by
        -- appearance and not a new grant. Never merge into an active label.
        previous.value=previous.value+count;merged=merged+1
        return
      end
      local copy={};for k,v in pairs(change) do copy[k]=v end
      copy.value=count;copy.__acquiredAt=now();copy.__acquiredKey=key
      if key then pending[key]=copy end
      return push(self,copy,...)
    end)
    local pop=queue.Pop
    A.replace(queue,'Pop',function(self,...)
      local change=pop(self,...)
      if not enabled() or not change then return change end
      local key=change.__acquiredKey;if key and pending[key]==change then pending[key]=nil end
      local age=math.max(0,(now()-(change.__acquiredAt or now()))*1000)
      maxWait=math.max(maxWait,age);popped=popped+1
      local count=self:Count()
      if (age>=500 or count>=16) and now()-lastLog>=10 then
        lastLog=now()
        print('[private-feedback] role='..tostring(role)..' pending='..tostring(count)
          ..' waitMs='..math.floor(age)..' maxWaitMs='..math.floor(maxWait)
          ..' merged='..tostring(merged)..' shown='..tostring(popped))
      end
      return change
    end)
    local show=worker.ItemShowLogic
    A.replace(worker,'ItemShowLogic',function(self,go,frameTime,...)
      if not enabled() then return show(self,go,frameTime,...) end
      if role~=(g_MainRole and g_MainRole.PID) then reset() end
      local count=queue:Count()
      -- Native consumes one row per 300ms regardless of backlog. A 40-row
      -- bundle can therefore block unrelated later rewards for 12 seconds.
      -- Keep the original icon/tween/pool renderer, with short adaptive pacing
      -- and at most one render per Lua frame; no unbounded catch-up loop.
      local interval=count>=16 and 0.04 or (count>=4 and 0.075 or 0.12)
      local checker=self.ItemShowChecker
      if checker and type(checker.Reset)=='function' and self.__acquiredInterval~=interval then
        checker:Reset(interval);self.__acquiredInterval=interval
      end
      return show(self,go,frameTime,...)
    end)
    local clear=A.reset
    A.reset=function(...)reset();if clear then return clear(...) end end
    A.acquisitionFeedbackVersion=1
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    install(self)
    return listen(self,...)
  end)
  local prior=A.install_market
  A.install_market=function(...)if prior then prior(...) end;install(WarningWorker) end
  install(WarningWorker)
end
-- END NEXT ACQUISITION FEEDBACK V1
-- BEGIN NEXT FRAME RATE TIERS V1
-- Native settings remain authoritative: HeighFPS1=low,2=medium,3=high.
-- Presentation only. No simulation timers, upload cadence, damage or server changes.
do
  local A=g_LocalAdapter
  if A then
    local state=A.frameRateSettings or {}
    A.frameRateSettings=state
    state.targets={30,90,120}
    local loadBudgets={50,35,25} -- Keep the native loading-budget choice for each tier.
    local function validTier(value)
      local number=tonumber(value)
      if number==1 or number==2 or number==3 then return number end
    end
    local function apply()
      if type(state.nativePreference)~='function' then return end
      -- Ask the original getter so its saved choice/device default is preserved.
      local ok,value=pcall(state.nativePreference)
      local tier=ok and validTier(value) or nil
      if not tier then return end
      local target=state.targets[tier]
      if Application.targetFrameRate~=target then Application.targetFrameRate=target end
      -- Desktop vSync can override targetFrameRate. This cache is initialized once,
      -- rather than resolving the managed class for every rendered frame.
      pcall(function()
        if not state.quality then state.quality=Slua.GetClass('UnityEngine.QualitySettings') end
        if state.quality and state.quality.vSyncCount~=0 then state.quality.vSyncCount=0 end
      end)
      g_LoadBuildFrameCount=loadBudgets[tier]
      A.frameRateTier=tier
      A.frameRateTarget=target
    end
    state.refresh=apply
    function A.refresh_frame_rate_policy()
      local native=g_HeighFPS
      if type(native)~='function' then return end
      if native~=state.preferenceWrapper then
        -- Also handles an ordinary settings-script reload without accumulating wrappers.
        state.nativePreference=native
        state.preferenceWrapper=function(value)
          local result=native(value)
          if value~=nil then
            apply()
            local tier=validTier(value)
            if tier and state.savedTier~=tier then
              local saved=pcall(function() PlayerPrefs.Save() end)
              if saved then state.savedTier=tier end
            end
          end
          return result
        end
        g_HeighFPS=state.preferenceWrapper
      end
      -- Both native settings panels call this immediately when selecting a tier.
      -- Do not call the original30/45/60 writer after applying30/90/120.
      if g_RefreshFrameRate~=state.refresh then g_RefreshFrameRate=state.refresh end
      apply()
    end
    A.frameRatePolicyVersion=1
    A.refresh_frame_rate_policy()
  end
end
-- END NEXT FRAME RATE TIERS V1


-- BEGIN NEXT BUFF CHARGE GUARD V1
-- Presentation-only compatibility: no casts, cooldowns, damage or ACKs are made.
-- Native MainRole.CheckBuffEffects sends EndCharge on BOTH add and removal of
-- element silence, even while using an ordinary weapon. Limit that one call.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local state={}
  local function install()
    if not A.is_compat_server() or not g_MainRole or type(g_MainRole.CheckBuffEffects)~='function' then return end
    local role=g_MainRole
    if role.CheckBuffEffects==state.wrapper then return end
    local native=role.CheckBuffEffects
    local wrapper=function(id,adding,...)
      if g_MainRole~=role or not A.is_compat_server() then return native(id,adding,...) end
      local silence=g_share and g_share.Effect_Slience_ElementMagic
      local data=g_data.find_buff(id)
      local hasSilence=false
      for _,effect in pairs(data and data.last_effect_attr or {}) do
        if silence and effect[1]==silence then hasSilence=true;break end
      end
      if not hasSilence then return native(id,adding,...) end
      local skill=role.FindSkill and role.FindSkill(role.SkillID)
      -- CombatSync's repairControls may already have set buffEffectStatus
      -- before this native callback. That cache CANNOT prove a repeated add.
      -- Always retain real element-silence additions; unknown skill fails safe.
      if adding and (not skill or skill.type==g_share.Skill_Type_ElementMagic) then
        return native(id,adding,...)
      end
      local push=g_PushEvent
      local endCharge=g_EventID and g_EventID.Event_EndCharge
      if type(push)~='function' or not endCharge then return native(id,adding,...) end
      -- Synchronous dynamic scope only. Restore even on native Lua failure.
      -- Other BUFF events, and all EndCharge outside this invocation, are native.
      g_PushEvent=function(event,...)
        if event~=endCharge then return push(event,...) end
      end
      local ok,result=pcall(native,id,adding,...)
      g_PushEvent=push
      if not ok then error(result,0) end
      return result
    end
    state.wrapper=wrapper
    A.replace(role,'CheckBuffEffects',wrapper)
  end
  local prior=A.install_market
  A.install_market=function(...) if prior then prior(...) end;install() end
  install()
end
-- END NEXT BUFF CHARGE GUARD V1

-- BEGIN NEXT FACILITY OWNER PRESENTATION V1
-- Native define.lua uses the global CurTitle for PERSONAL objects, even when
-- their addressed NPC masterid already proves ownership. A pending/late panel
-- power response may reset that global. Never turn that into a false grey UI.
-- This supplies only the canonical owner's title to the NATIVE predicate;
-- all commands still pass server permission, distance, state and lease checks.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local state={}
  local function install()
    if not A.is_compat_server() or not g_MainRole or type(g_NpcOptCheckCanUse)~='function' then return end
    if g_NpcOptCheckCanUse==state.wrapper then return end
    local native=g_NpcOptCheckCanUse
    local wrapper=function(need,template,obj,family,tribe,hp,title,...)
      local id=obj and tonumber(obj.pid)
      if A.is_compat_server() and id and id>1000000000 and id<1100000000
        and template and template.interaction_owned_type==g_share.Interaction_Owned_Personal
        and tonumber(obj.masterid)==tonumber(g_MainRole.PID) then
        title=g_share.Power_Title_Master
      end
      return native(need,template,obj,family,tribe,hp,title,...)
    end
    state.wrapper=wrapper
    A.replace(_G,'g_NpcOptCheckCanUse',wrapper)
    A.facilityOwnerPresentationVersion=1
  end
  local prior=A.install_market
  A.install_market=function(...)if prior then prior(...)end;install()end
  install()
end
-- END NEXT FACILITY OWNER PRESENTATION V1

-- BEGIN NEXT CAST MOTION LIFECYCLE V1
-- Presentation callbacks are not new user input. Keep native ownership,
-- cooldown messages, real damage/control interrupts and movement validation.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local S={workers=setmetatable({},{__mode='k'}),reports={}}
  local function enabled()
    return A.is_compat_server and A.is_compat_server() and g_MainRole and g_share
  end
  local function num(v) return tonumber(v) or -1 end
  local function real(v) return v~=nil and not g_IsNull(v) end
  local function report(kind,a,b,c,d,e)
    if not enabled() or not g_MainRole.PID or g_MainRole.PID<=0 or S.reports[kind] then return end
    S.reports[kind]=true
    -- Existing untrusted numeric diagnostic route; never a gameplay action,
    -- ACK, position change or permission. One sample per category/session.
    pcall(function()
      local m=g_msgfmt:mf_upload_usecript_info()
      m:set_synchtype(kind);m:set_tarpid(g_MainRole.PID)
      m:set_param1(math.floor(num(a)));m:set_param2(math.floor(num(b)))
      m:set_param3(math.floor(num(c)));m:set_param4(math.floor(num(d)));m:set_param5(math.floor(num(e)))
      g_SendMsg(424,m)
    end)
  end
  local function mounted()
    return num(g_MainRole.RideID)>0 or num(g_MainRole.MasterRidePid)>0
      or (type(g_MainRole.IsOnGuestRide)=='function' and g_MainRole.IsOnGuestRide())
  end
  local function mountStatus(status)
    return status==900 or status==901 or status==902 or status==903 or status==904
      or status==928 or status==929 or status==933 or status==934
  end
  local function rideKey()
    return table.concat({num(g_MainRole.RideID),num(g_MainRole.RideTID),num(g_MainRole.MasterRidePid),
      num(g_MainRole.GuestRidePid),num(g_MainRole.GuestRidePid_2),num(g_MainRole.GuestRidePid_3)},'/')
  end
  local function bindingKey()
    return table.concat({num(g_MainRole.WeaponID),num(g_MainRole.WeaponTID),num(g_MainRole.SkillID)},'/')
  end
  local function modelMatchesRide()
    local role=g_MainRole.Role
    if not role then return false end
    if num(g_MainRole.RideTID)<=0 then return not real(role.ride) or not real(role.ride.go) end
    -- g_Ride:AddRide stores the PET template, not the model NPC id.
    return num(g_MainRole.RideTID)>0 and role.ride and real(role.ride.go) and num(role.ride.tid)==num(g_MainRole.RideTID)
  end
  local function finishUnmountedMotion(worker)
    if not enabled() or not worker or mounted() or not g_StatusMgr or not g_StatusType
      or num(g_MainRole.DriveNPCID)>0 or (g_MainRole.IsAlive and not g_MainRole.IsAlive()) then return end
    local status=num(g_MainRole.ClientStatus)
    local kind=g_StatusMgr.statusType
    local land=kind==g_StatusType.RideLandSprint
    local fly=kind==g_StatusType.RideFlySprint
    if not mountStatus(status) and not land and not fly
      and kind~=g_StatusType.RideFlyNormal and kind~=g_StatusType.RideFlyHover
      and kind~=g_StatusType.RideFlyToxophily then return end
    -- A same-status native checkFunc may skip endFunc after local status has
    -- already become None. Explicitly finish ONLY the old mounted dash then.
    if status==g_share.Client_Status_None then
      if land and type(worker.OnRideLandSprintEnd)=='function' then worker:OnRideLandSprintEnd() end
      if fly and type(worker.OnRideFlySprintEnd)=='function' then worker:OnRideFlySprintEnd() end
    end
    g_StatusMgr:UpdateStatusType(g_share.Client_Status_None,g_share.Status_Type_Client)
    report(47,status,num(g_StatusMgr.statusType),num(worker.IsLockMove and 1 or 0),num(g_MainRole.RideID),0)
  end
  local function installPlayer(worker)
    if not worker or worker.name~='MainPlayerWorker' then return end
    local state=S.workers[worker] or {};S.workers[worker]=state
    for _,name in ipairs({'OnRideLandSprintStart','OnRideFlySprintStart','OnRideWaterSprintStart','OnRideFlyLandfallStart'}) do
      local native=worker[name]
      if type(native)=='function' and native~=state[name] then
        local method=name
        local wrapper=function(self,skill,...)
          if enabled() and not mounted() then
            -- Late accepted animation is not current mount authority. Native
            -- 351 still updates the real cooldown; do not start a new dash,
            -- send another155 or lock the on-foot movement controller.
            finishUnmountedMotion(self)
            report(48,num(skill),num(g_MainRole.ClientStatus),0,0,0)
            return
          end
          return native(self,skill,...)
        end
        state[method]=wrapper;A.replace(worker,method,wrapper)
      end
    end
    local native=worker.OnSynchRide
    if type(native)=='function' and native~=state.ride then
      state.ride=function(self,...)
        local result=native(self,...)
        finishUnmountedMotion(self)
        return result
      end
      A.replace(worker,'OnSynchRide',state.ride)
    end
    local frame=worker.OnFrame
    if type(frame)=='function' and frame~=state.frame then
      state.frame=function(self,...)
        if enabled() then finishUnmountedMotion(self) end
        return frame(self,...)
      end
      A.replace(worker,'OnFrame',state.frame)
    end
    local checker=worker.AttackChargeChecker
    if checker and type(checker.EndCharge)=='function' and checker.EndCharge~=state.chargeEnd then
      local finish=checker.EndCharge
      state.chargeEnd=function(self,value,...)
        local charging=enabled() and self:IsCharging()
        local result=finish(self,value,...)
        if charging and not self:IsCharging() then
          report(51,num(value),num(g_MainRole.ClientStatus),num(g_MainRole.SkillID),
            num(worker.IsLockMove and 1 or 0),0)
        end
        return result
      end
      A.replace(checker,'EndCharge',state.chargeEnd)
    end
  end
  local function installAttributes()
    local receive=g_MsgHandle and g_MsgHandle[g_msg.MSG_PLAYER_SYNCH]
    if type(receive)~='function' or A.hook_contains105(receive,S.attributes) then return end
    S.attributes=function(message,...)
      if not enabled() then return receive(message,...) end
      local beforeRide,beforeBinding=rideKey(),bindingKey()
      local result=receive(message,...)
      if message and message.isupdate==1 and type(result)=='table' then
        if beforeBinding==bindingKey() then
          -- Native OnAttribSynch calls OnSkillChange (which EndCharge's)
          -- whenever11 is PRESENT, even if its value never changed.
          if result[g_share.ClientAttrib_SkillID] then
            result[g_share.ClientAttrib_SkillID]=nil
            report(46,num(g_MainRole.SkillID),num(g_MainRole.ClientStatus),0,0,0)
          end
        end
        if beforeRide==rideKey() and modelMatchesRide() then
          -- The original parser still consumes every field. Only its derived
          -- changed-key event is corrected; no true transition is discarded.
          if result[g_share.ClientAttrib_RidingTID] then
            result[g_share.ClientAttrib_RidingTID]=nil
            report(45,num(g_MainRole.RideTID),num(g_MainRole.ClientStatus),0,0,0)
          end
        end
      end
      if beforeRide~=rideKey() then finishUnmountedMotion(MainPlayerWorker) end
      return result
    end
    A.replace(g_MainRole,'OnPlayerAttrib',S.attributes,receive)
    A.replace(g_MsgHandle,g_msg.MSG_PLAYER_SYNCH,S.attributes,receive)
  end
  local function installInterrupts()
    local casting=g_ModProp and g_ModProp.propCastingInfo
    if not casting then return end
    local check=g_MainRole.CheckInterrupt
    if type(check)=='function' and check~=S.check then
      S.check=function(kind,...)
        local active=enabled() and (casting.isPropCasting or g_MainRole.isTryingEscape)
        if active and kind==g_share.BuffRemove_Move and type(g_MainRole.Horizontal)=='function'
          and type(g_MainRole.Vertical)=='function' then
          local h,v=tonumber(g_MainRole.Horizontal()),tonumber(g_MainRole.Vertical())
          -- Native NPC cast checks physics velocity (including ground jitter),
          -- not intent. Ignore only neutral input; autowalk/forward lock stays
          -- a real movement interrupt. Real jump/attack/hit flags stay native.
          if h and v and math.abs(h)<=0.08 and math.abs(v)<=0.08
            and not g_MainRole.IsLockForward and not (MainPlayerWorker and MainPlayerWorker.Jumping)
            and (not MainPlayerWorker or num(MainPlayerWorker.MoveAngle)<0) then
            report(52,kind,0,0,num(g_MainRole.ClientStatus),0)
            return false
          end
        end
        local was=casting.isPropCasting
        local result=check(kind,...)
        if active and was and not casting.isPropCasting then
          report(49,kind,(Time.realtimeSinceStartup-(casting.startTime or 0))*1000,
            (casting.data and casting.data.cast_time or 0)*1000,num(g_MainRole.ClientStatus),num(casting.data and casting.data.id))
        end
        return result
      end
      A.replace(g_MainRole,'CheckInterrupt',S.check)
    end
    local force=casting.ForceInterrupt
    if type(force)=='function' and force~=S.force then
      S.force=function(self,...)
        local active=enabled() and self.isPropCasting
        local result=force(self,...)
        if active and not self.isPropCasting then
          report(50,num(g_MainRole.ClientStatus),(Time.realtimeSinceStartup-(self.startTime or 0))*1000,
            (self.data and self.data.cast_time or 0)*1000,num(self.data and self.data.id),0)
        end
        return result
      end
      A.replace(casting,'ForceInterrupt',S.force)
    end
  end
  local function install()
    if not enabled() then return end
    installAttributes();installInterrupts();installPlayer(MainPlayerWorker)
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  if type(listen)=='function' then
    A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
      if enabled() then installPlayer(self) end
      return listen(self,...)
    end)
  end
  local prior=A.install_market
  A.install_market=function(...)if prior then prior(...)end;install()end
  A.castMotionLifecycleVersion=1
  install()
end
-- END NEXT CAST MOTION LIFECYCLE V1

-- BEGIN NEXT MOBILE LAYOUT PERSISTENCE V2
-- Private-account, device-local preferences. Save at the real UI Save calls,
-- not only at setters used by login. No credentials or economic/game ACKs.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local Native=ServerInfo
  local fields={'CustumFreeUIInfo','CustumFreeUIInfoNew','CusTumFreeShortUIIndex','CurUseFreeUIIndex','CurUseFreeUIIndexNew'}
  local S={owner=nil,saved={},ready=false,nextPoll=0}
  local function index(v)
    local n=tonumber(v)
    return n and n>=0 and n<=2147483647 and n==math.floor(n) and n or nil
  end
  local function valid(slot,text)
    if type(text)~='string' or #text>131072 then return false end
    if slot>=4 then return index(text)~=nil end
    if text=='' then return true end
    if #text%4~=0 or text:find('[^A-Za-z0-9+/=]') then return false end
    local schema=slot==3 and 'mf_WebPB_CustumFreeStructure' or 'mf_web_CustumFreeUI_Opt'
    local ok,data=pcall(g_msgfmt.LoadFromString,schema,text)
    return ok and type(data)=='table'
  end
  local function key(owner,slot,version)
    return 'privateworld.mobile-layout.v'..(version or '2')..'.'..tostring(owner)..'.'..slot
  end
  local function apply(slot,text)
    Native[fields[slot]]=slot>=4 and index(text) or text
  end
  local function save(slot,value)
    local text=tostring(value or '')
    if not S.owner or not fields[slot] or not valid(slot,text) then return false end
    if S.saved[slot]==text then apply(slot,text);return true end
    S.saved[slot]=text
    PlayerPrefs.SetString(key(S.owner,slot),text)
    PlayerPrefs.Save()
    apply(slot,text)
    return true
  end
  function A.capture_mobile_layout(owner,slot,text)
    if not S.ready or not A.is_compat_server() or tostring(owner)~=tostring(S.owner) then return false end
    return save(slot,text)
  end
  local function restore(owner)
    if not index(owner) or tonumber(owner)<=0 then return end
    S.owner=owner;S.saved={}
    for slot in ipairs(fields) do
      local storedKey=key(owner,slot)
      if not PlayerPrefs.HasKey(storedKey) and slot<=3 then storedKey=key(owner,slot,'1') end
      if PlayerPrefs.HasKey(storedKey) then
        local text=PlayerPrefs.GetString(storedKey)
        if valid(slot,text) then S.saved[slot]=text end
      end
      -- Reset only private layout fields. Never import another account's static
      -- string as this account's settings; account/ticket/native methods delegate.
      apply(slot,S.saved[slot] or (slot>=4 and '1' or ''))
    end
    S.ready=true
  end
  local reset=A.reset
  A.replace(A,'reset',function(account,owner,...)
    S.ready=false
    local result=reset(account,owner,...)
    restore(owner)
    return result
  end)

  -- A Lua proxy overlays only these five layout reads. Native login callbacks
  -- can clear the backing static fields AFTER reset; the next MainForm read
  -- must still see the private saved layout, without waiting for a later poll.
  -- All other ServerInfo behavior delegates unchanged to the native class.
  local fieldSlots={};for slot,field in ipairs(fields) do fieldSlots[field]=slot end
  local wrapped={}
  for name,slot in pairs({SaveFreeUISetting=1,SaveFreeUISettingNew=2}) do
    local selectedSlot=slot
    local original=Native[name]
    if original then wrapped[name]=function(selected,text,...)
      if S.ready and A.is_compat_server() then
        if save(selectedSlot,text) and index(selected) then save(selectedSlot==1 and 4 or 5,tostring(selected)) end
      end
      return original(selected,text,...)
    end end
  end
  if Native.SaveTumFreeUIIndex then
    local original=Native.SaveTumFreeUIIndex
    wrapped.SaveTumFreeUIIndex=function(text,...)
      if S.ready and A.is_compat_server() then save(3,text) end
      return original(text,...)
    end
  end
  for name,slot in pairs({SetCurUseFreeUIIndex=4,SetCurUseFreeUIIndexNew=5}) do
    local selectedSlot=slot
    local original=Native[name]
    if original then wrapped[name]=function(selected,...)
      if S.ready and A.is_compat_server() and index(selected) then save(selectedSlot,tostring(selected)) end
      return original(selected,...)
    end end
  end
  local proxy=setmetatable({},{__index=function(_,field)
    if S.ready and A.is_compat_server() then
      local slot=fieldSlots[field]
      if slot and S.saved[slot]~=nil then return slot>=4 and index(S.saved[slot]) or S.saved[slot] end
      if wrapped[field] then return wrapped[field] end
    end
    return Native[field]
  end,__newindex=function(_,field,value)Native[field]=value end})
  A.replace(_G,'ServerInfo',proxy)
  function A.poll_mobile_layout()
    if not S.ready or not A.is_compat_server() or Time.realtimeSinceStartup<S.nextPoll then return end
    S.nextPoll=Time.realtimeSinceStartup+0.25
    -- Restore backing fields for native UI readers too. Empty login/default
    -- values never overwrite preferences. Only an explicit Save changes them.
    for slot,text in pairs(S.saved) do
      local value=Native[fields[slot]]
      if slot>=4 then if tonumber(value)~=index(text) then apply(slot,text) end
      elseif value~=text then apply(slot,text) end
    end
  end
  A.mobileLayoutPersistenceVersion=2
end
-- END NEXT MOBILE LAYOUT PERSISTENCE V2


-- BEGIN NEXT CHANNEL CONSISTENCY V28
-- Preserve real interruption/ownership. No fabricated completion, hit or ACK.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local S={workers=setmetatable({},{__mode='k'}),reports={},receiving=0}
  local function enabled()return A.is_compat_server() and g_MainRole and g_ModProp end
  local function n(v)return tonumber(v) or -1 end
  local function report(kind,a,b,c,d,e)
    local now=Time.realtimeSinceStartup;local previous=S.reports[kind] or -100
    if now-previous<3 then return end;S.reports[kind]=now
    pcall(function()local m=g_msgfmt:mf_upload_usecript_info();m.synchtype=kind;m.tarpid=g_MainRole.PID
      m.param1=n(a);m.param2=n(b);m.param3=n(c);m.param4=n(d);m.param5=n(e);g_SendMsg(g_msg.MSG_UPLOAD_USECRIPT_INFO or 424,m)end)
  end
  local function binding()return table.concat({n(g_MainRole.WeaponID),n(g_MainRole.WeaponTID),n(g_MainRole.SkillID)},'/')end
  local function invoke(fn,...)
    local result={pcall(fn,...)};if not result[1] then error(result[2],0)end;table.remove(result,1);return unpack(result)
  end
  local function panelLive(worker)return worker and worker.go and not g_IsNull(worker.go)end
  local function installCasting()
    local cast=g_ModProp.propCastingInfo;if not cast or S.casting==cast then return end;S.casting=cast
    -- A disposed interaction panel may remain as a Lua table while its async
    -- cleanup finishes. Native CastPercent tests table truthiness, not go life,
    -- and silently clears beacon/rescue casts. Only hide a DEAD panel from that
    -- synchronous native check; a real opened panel continues to interrupt.
    for _,key in ipairs({'StartPropCast','StartOtherCast','CastPercent'})do
      local native=cast[key];local method=key
      if type(native)=='function' then A.replace(cast,key,function(self,...)
        if not enabled() then return native(self,...)end
        local old=InterationOptWorker
        local stale=old and not panelLive(old)
        if stale then InterationOptWorker=nil end
        local was=self.isPropCasting;local elapsed=Time.realtimeSinceStartup-(self.startTime or 0)
        local ok,result,extra=pcall(native,self,...)
        if stale and InterationOptWorker==nil then InterationOptWorker=old end
        if not ok then error(result,0)end
        if method=='CastPercent' and was and not self.isPropCasting and elapsed<(self.data and self.data.cast_time or 0)then
          report(54,n(g_MainRole.Changeline and 1 or 0),n(panelLive(old) and 1 or 0),elapsed*1000,n(self.data and self.data.cast_time)*1000,S.receiving)
        end
        return result,extra
      end)end
    end
  end
  local function installWorker(worker)
    if not worker or worker.name~='MainPlayerWorker' or S.workers[worker]then return end
    local state={binding=binding()};S.workers[worker]=state
    -- Compare the resolved skill data, not only SkillID. Exact duplicate
    -- notifications do not need native EndCharge/Destroy/effect/UI rebuild.
    -- Bounded copies; unsupported/cyclic data falls back to native behavior.
    local function capture(value,depth,budget,seen)
      if type(value)~='table' then return value end
      if depth>4 or seen[value] then error('complex skill snapshot') end
      seen[value]=true;local result={}
      for key,item in pairs(value)do
        budget[1]=budget[1]-1;if budget[1]<0 then error('large skill snapshot')end
        result[key]=capture(item,depth+1,budget,seen)
      end
      seen[value]=nil;return result
    end
    local function equal(a,b)
      if a==b then return true end
      if type(a)~=type(b)then return false end
      if type(a)~='table'then return a==b end
      for k,v in pairs(a)do if not equal(v,b[k])then return false end end
      for k in pairs(b)do if a[k]==nil then return false end end
      return true
    end
    local function signature(self)
      local ok,value=pcall(function()
        return {skill=capture(g_MainRole.FindSkill(g_MainRole.SkillID),0,{512},{}),mecha=g_MainRole.Mecha_Skin,
          weaponType=self.weaponType,role=self.curRole}
      end)
      return ok and value or nil
    end
    local native=worker.OnSkillChange
    local refresh
    if type(native)=='function' then
      refresh=function(self,...)
        local key=binding();local checker=self.AttackChargeChecker
        local parameters=enabled() and signature(self) or nil
        if enabled() and state.initialized and key==state.binding and parameters and state.parameters and
          equal(parameters,state.parameters) and checker and checker._chargeStart==state.chargeStart and checker._chargeEnd==state.chargeEnd then
          state.pending=nil;return
        end
        if enabled() and key==state.binding and checker and checker:IsCharging()then
          -- Same equipped instance+selected skill: a parameter refresh is not
          -- a weapon swap. Native reinitialization would EndCharge(0). Keep the
          -- active charge; reconfigure after its native end. Real silence,
          -- stun, damage, death and a changed binding still run original paths.
          state.pending=true;report(55,n(g_MainRole.SkillID),S.receiving,0,0,0);return
        end
        state.binding=key;state.pending=nil
        local result=native(self,...)
        state.initialized=true;state.parameters=parameters
        if checker then state.chargeStart=checker._chargeStart;state.chargeEnd=checker._chargeEnd end
        return result
      end
      A.replace(worker,'OnSkillChange',refresh)
      local listeners=worker._LuaEventListeners
      if listeners and listeners[g_EventID.Event_OnSkillChange]==native then A.replace(listeners,g_EventID.Event_OnSkillChange,refresh)end
    end
    local frame=worker.OnFrame
    if type(frame)=='function'then A.replace(worker,'OnFrame',function(self,...)
      if enabled() and state.pending and self.AttackChargeChecker and not self.AttackChargeChecker:IsCharging()then
        state.pending=nil;refresh(self)
      end
      return frame(self,...)
    end)end
    local checker=worker.AttackChargeChecker
    if checker and type(checker.StartCharge)=='function'and refresh then
      local start=checker.StartCharge
      A.replace(checker,'StartCharge',function(self,...)
        if enabled()and not self:IsCharging()then
          local skill=g_MainRole.FindSkill(g_MainRole.SkillID)
          local staff=skill and skill.type==g_share.Skill_Type_Magic and skill.need_charge
          if state.pending or binding()~=state.binding or
            (staff and (self._chargeStart~=worker.StartSkillCharge or self._chargeEnd~=worker.EndSkillCharge))then
            -- Repair selection/callback ordering BEFORE native StartCharge,
            -- not after it has begun. Its normal CD/state/ammo checks stay on.
            state.initialized=false;refresh(worker)
          end
        end
        return start(self,...)
      end)
    end
  end
  local function install()
    if not enabled()then return end
    installCasting();installWorker(MainPlayerWorker)
    if not S.status and type(g_MainRole._SetClientStatus)=='function'then
      local native=g_MainRole._SetClientStatus;S.status=true
      A.replace(g_MainRole,'_SetClientStatus',function(value,...)
        if not enabled()then return native(value,...)end
        local before=g_MainRole.ClientStatus
        if value==before then return end -- no lifecycle transition to replay
        local cast=g_ModProp.propCastingInfo
        if cast.isPropCasting then report(53,n(before),n(value),S.receiving,n(g_MainRole.IsRescue and 1 or 0),n(cast.itemID))end
        return native(value,...)
      end)
    end
    if not S.receivers and g_MsgHandle then
      S.receivers=true
      for _,id in ipairs({7,8,24,31,125})do local native=g_MsgHandle[id]
        if type(native)=='function'then A.replace(g_MsgHandle,id,function(...)
          local previous=S.receiving;S.receiving=id
          local ok,result=pcall(native,...);S.receiving=previous
          if not ok then error(result,0)end;return result
        end,native)end
      end
    end
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    if enabled()then install();installWorker(self)end;return listen(self,...)
  end)
  local prior=A.install_market;A.install_market=function(...)if prior then prior(...)end;install()end
  install()
end
-- END NEXT CHANNEL CONSISTENCY V28

-- NEXT ANDROID LUA-OWNED RESOURCE BRIDGE V40
-- IronU may be a Lua facade whose __index synthesizes loader closures. That
-- function has no raw "owner" in its metatable. Give OUR hooks a slot we own;
-- never write a replacement through the facade/native property setter.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local original=assert(IronU,'resource API required')
  local loader=original.LuaLoadResource
  assert(type(loader)=='function','resource loader must be callable')
  local bridge={LuaLoadResource=loader}
  setmetatable(bridge,{
    __index=function(_,key)return original[key]end,
    __newindex=function(_,key,value)original[key]=value end,
    __call=function(_,...)return original(...)end,
    __tostring=function()return tostring(original)end
  })
  A.ironUResourceBridge40={original=original,bridge=bridge}
  -- Register the global lookup BEFORE the charge hook. A.restore unwinds the
  -- later charge slot first, then restores this original facade in reverse order.
  -- The BUFF resource wrapper likewise restores its own slot before that chain.
  A.replace(_G,'IronU',bridge)
end
-- END NEXT ANDROID LUA-OWNED RESOURCE BRIDGE V40



-- NEXT MOBILE MARKET EXCHANGE V35
-- Presentation/input only: real327 settlement, units, ownership and balances
-- remain authoritative. No web payment, fake balance or synthetic success.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  if Application.platform==RuntimePlatform.Android then
    local installed=setmetatable({},{__mode='k'})
    local calculator=nil
    local function enabled()return A.is_compat_server()end
    local function real(value)return value and not g_IsNull(value)end
    local function node(worker,path)
      if not worker or not real(worker.go)then return nil end
      local value=worker.go.transform:Find(path)
      return real(value)and value.gameObject or nil
    end
    local function label(worker,path,text)
      local go=node(worker,path)
      if go then local value=go:GetComponent(UILabel);if real(value)then value.text=text end end
    end
    local function bind(worker,path,callback)
      local go=node(worker,path)
      if not go then return end
      go:SetActive(true)
      local collider=go:GetComponent(BoxCollider)
      if real(collider)then collider.enabled=true end
      worker:SetOnClick(go,callback)
    end
    local function active(worker,kind)
      if not enabled()or AuctionCoinWorker~=worker or not real(worker.go)then return false end
      local panel=node(worker,kind==1 and'PanelAuction'or'PanelDianQuan')
      return panel and panel.activeSelf
    end
    local function available(kind)
      if kind==2 then return math.max(0,math.floor((tonumber(g_MainRole.TradeBankCoin)or 0)/10000))end
      return math.max(0,math.floor((tonumber(ServerInfo.GetMagicCoin())or 0)+(tonumber(ServerInfo.GetRoleCoin())or 0)))
    end
    local function openCalculator(worker,kind)
      if not active(worker,kind)or worker.nextCurrencyPending then return end
      local maximum=math.min(999999,available(kind))
      if maximum<1 then g_ShowError(kind==1 and 47533 or 47535);return end
      local count=tonumber(kind==1 and worker.changeRoleCoinCount or worker.changeCoinCount)or 1
      count=math.max(1,math.min(maximum,math.floor(count)))
      calculator={worker=worker,go=worker.go,kind=kind}
      IronU.StartWorker('NewCalculatorWorker3',{count=count,maxcount=maximum,type=kind})
    end
    local function submit(worker,go,value)
      local request=calculator
      if not request or request.worker~=worker or request.go~=worker.go or not active(worker,request.kind)then return end
      calculator=nil
      if worker.nextCurrencyPending then return end
      local count=tonumber(value)
      if not count or count~=math.floor(count)or count<1 or count>999999 then
        g_ShowError('请输入1至999999之间的整数兑换数量。');return
      end
      if count>available(request.kind)then g_ShowError(request.kind==1 and 47533 or 47535);return end
      if request.kind==1 then
        if real(worker.rolecoincountinput)then worker.rolecoincountinput.value=tostring(count)end
        worker.changeRoleCoinCount=count
        if real(worker.labGetRoleCoin)then worker.labGetRoleCoin.text=tostring(count)end
      else
        if real(worker.coincountinput)then worker.coincountinput.value=tostring(count)end
        worker.changeCoinCount=count
        if real(worker.labGetCoin)then worker.labGetCoin.text=tostring(count)end
      end
      local message=g_msgfmt:mf_client_exchange_webcoin()
      message:set_id(request.kind==1 and-count or count)
      -- Existing327 wrapper provides one in-flight request, timeout handling
      -- and authoritative balance refresh. Do not install a second sender.
      g_SendMsg(g_msg.MSG_EXCHANGE_WEBCOIN,message)
      return true
    end
    local function wirePanel(worker,kind)
      local prefix=kind==1 and'PanelAuction/'or'PanelDianQuan/'
      bind(worker,prefix..'BtnOK',function()openCalculator(worker,kind)end)
      bind(worker,prefix..'InputCount/Background',function()openCalculator(worker,kind)end)
      local text='1点券兑换1金币；1金币兑换1绑定点券。绑定点券可用于点券消费，仅兑换整金币。'
      label(worker,'PanelAuction/ImNotePanel/SprBg/GameObject3/Label',text)
      label(worker,'PanelAuction/ImNotePanel/SprBg/LabNote',text)
    end
    local function install(worker)
      if not worker or not real(worker.go)then return end
      if worker.name=='NewCalculatorWorker3'then
        local request=calculator
        if request and active(request.worker,request.kind)then
          request.calculator=worker
          local owner=worker.go
          bind(worker,'InputArea/BtnOk',function()
            if calculator~=request or request.calculator~=worker or worker.go~=owner then return end
            if submit(request.worker,nil,worker.curCount)then IronU.DisposeWorker(worker.name)end
          end)
        end
        return
      end
      if installed[worker]==worker.go then return end
      if worker.name=='AuctionWorker'then
        installed[worker]=worker.go
        local owner=worker.go
        local function open()
          if enabled()and AuctionWorker==worker and worker.go==owner then IronU.StartWorker('AuctionCoinWorker')end
        end
        -- Retained desktop-style and native mobile prefab hierarchies differ.
        bind(worker,'BtnAddCoin',open)
        bind(worker,'TopRightAnchor/TopRightPanel/BtnAddCoin',open)
      elseif worker.name=='AuctionCoinWorker'then
        installed[worker]=worker.go
        for name,kind in pairs({ShowAuctionPanel=1,ShowDianQuanPanel=2})do
          local old=worker[name]
          local selected=kind
          if type(old)=='function'then A.replace(worker,name,function(self,...)
            local result=old(self,...)
            if enabled()then wirePanel(self,selected)end
            return result
          end)end
        end
        local old=worker.NewCalculatorChange
        local callback=function(self,go,value,...)
          if not enabled()then if type(old)=='function'then return old(self,go,value,...)end;return end
          -- Currency submission is owned by the concrete calculator button,
          -- not the global number-picker event used by unrelated panels.
          return false
        end
        A.replace(worker,'NewCalculatorChange',callback)
        local event=g_EventID and g_EventID.Event_NewCalculatorChange
        if event and worker._LuaEventListeners then A.replace(worker._LuaEventListeners,event,callback)end
      end
    end
    local listen=g_WorkerBase.StartListenLuaEvents
    A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
      local result=listen(self,...)
      if enabled()then install(self)end
      return result
    end)
    install(AuctionWorker)
    install(AuctionCoinWorker)
    A.mobileExchangeVersion=35
  end
end
-- END NEXT MOBILE MARKET EXCHANGE V35

-- NEXT STORAGE VIEW AND BUFF RESOURCE LIFECYCLE V36
-- Only consume already-authoritative incoming state. No gameplay packet,
-- guessed expiry, local control shortening, count mutation or fake ACK.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local function enabled()return A.is_compat_server()end
  local function real(value)return value and not g_IsNull(value)end
  local function copy(value)
    if type(value)~='table'then return value end
    local out={};for key,item in pairs(value)do out[key]=copy(item)end;return out
  end
  local function same(a,b)
    if a==b then return true end
    if type(a)~='table'or type(b)~='table'then return false end
    for key,value in pairs(a)do if not same(value,b[key])then return false end end
    for key in pairs(b)do if a[key]==nil then return false end end
    return true
  end
  local function delta(message,before)
    local out={};for key,value in pairs(message)do out[key]=value end
    out.isupdate=1;out.grids={};out.dels={}
    local present={}
    for _,grid in ipairs(message.grids or{})do
      present[grid.itemid]=true
      if not same(before[grid.itemid],grid)then out.grids[#out.grids+1]=grid end
    end
    for id in pairs(before)do if not present[id]then out.dels[#out.dels+1]=id end end
    table.sort(out.dels)
    return out
  end
  local function storageWorker()
    for _,name in ipairs({'NewStorageBoxWorker','StorageBoxNewWorker','StorageBoxWorker'})do
      local worker=_G[name]
      if worker and real(worker.go)and worker.go.activeInHierarchy then return worker end
    end
  end
  -- Native ModProp must consume the FULL reset first: its Counts/shortcuts and
  -- acquisition events keep their original semantics. Only the UI event result
  -- is changed to a real before/after delta while the same box stays open.
  local receiveItems=g_MsgHandle[104]
  if type(receiveItems)=='function'then A.replace(g_MsgHandle,104,function(message,...)
    local worker=enabled()and storageWorker()
    local before=nil
    if worker and message and message.isupdate~=1 then
      before={}
      for id,item in pairs(g_ModProp.Grids or{})do before[id]=copy(item.info or{})end
    end
    local result=receiveItems(message,...)
    if before and result~=false and storageWorker()==worker then
      return delta(type(result)=='table'and result or message,before)
    end
    return result
  end)end
  local boxes=setmetatable({},{__mode='k'})
  local receiveBox=g_MsgHandle[185]
  A.replace(g_MsgHandle,185,function(message,...)
    local result=type(receiveBox)=='function'and receiveBox(message,...)or nil
    local worker=enabled()and storageWorker()
    if not worker or result==false or not message then return result end
    local pid=worker.CurOptNpcPid or worker.pid
    if message.pid~=pid then return result end
    local current=type(result)=='table'and result or message
    local prior=boxes[worker]
    local map=current.isupdate==1 and prior and prior.pid==pid and prior.go==worker.go and copy(prior.map)or{}
    for _,id in ipairs(current.dels or{})do map[id]=nil end
    for _,grid in ipairs(current.grids or{})do map[grid.itemid]=copy(grid)end
    local pages=copy(current.pageinfo or(prior and prior.pages)or{})
    boxes[worker]={pid=pid,go=worker.go,map=map,pages=pages}
    if current.isupdate~=1 and prior and prior.pid==pid and prior.go==worker.go and same(prior.pages,pages)then
      return delta(current,prior.map)
    end
    return result
  end)

  -- Every persistent effect and pending resource callback belongs to a buff
  -- incarnation, not merely its index's boolean. Reusing an index after remove
  -- cannot admit the old asynchronous fire/shield/stun prefab again.
  local resourceScope=nil
  local generations=setmetatable({},{__mode='k'})
  local function state(role)
    local row=generations[role]
    if not row then row={epochs={},ids={}};generations[role]=row end
    return row
  end
  local function remove(role,index,id)
    local row=state(role)
    row.epochs[index]=(row.epochs[index]or 0)+1;row.ids[index]=nil
    if role.buffStatus then role.buffStatus[index]=nil end
    for _,go in pairs((role.buffEffects or{})[index]or{})do if real(go)then GameObject.Destroy(go)end end
    if role.buffEffects then role.buffEffects[index]=nil end
    for _,path in ipairs((role.buffEffectPaths or{})[index]or{})do g_UnloadResource(path)end
    if role.buffEffectPaths then role.buffEffectPaths[index]=nil end
  end
  local onBuff=g_Object.OnBuff
  A.replace(g_Object,'OnBuff',function(self,index,id,add,...)
    if not enabled()then return onBuff(self,index,id,add,...)end
    local row=state(self)
    if not add then remove(self,index,id)
    elseif row.ids[index]~=id then
      row.epochs[index]=(row.epochs[index]or 0)+1;row.ids[index]=id
    end
    return onBuff(self,index,id,add,...)
  end)
  local create=g_Object.CreateBuffEffect
  A.replace(g_Object,'CreateBuffEffect',function(self,index,path,position,id,isLast,...)
    if not enabled()then return create(self,index,path,position,id,isLast,...)end
    local row=state(self);local outer=resourceScope
    resourceScope={role=self,index=index,id=id,path=path,epoch=row.epochs[index]or 0,go=self.go}
    local ok,result=pcall(create,self,index,path,position,id,isLast,...)
    resourceScope=outer
    if not ok then error(result,0)end
    return result
  end)
  local nativeLoad=IronU.LuaLoadResource
  local load=function(path,target,callback,...)
    local scope=resourceScope
    if not enabled()or not scope or scope.role~=target or scope.path~=path or type(callback)~='function'then
      return nativeLoad(path,target,callback,...)
    end
    return nativeLoad(path,target,function(owner,go)
      local row=state(owner)
      if not enabled()or owner.go~=scope.go or(row.epochs[scope.index]or 0)~=scope.epoch then
        if real(go)then GameObject.Destroy(go)end
        return false
      end
      return callback(owner,go)
    end,...)
  end
  -- SLua native methods are not writable properties. Keep the exact owning
  -- method slot and restore it without invoking native __newindex (fix34).
  local owner=IronU
  if type(owner)~='table'or rawget(owner,'LuaLoadResource')~=nativeLoad then
    owner=getmetatable(IronU);local visited={}
    while type(owner)=='table'and not visited[owner]and rawget(owner,'LuaLoadResource')~=nativeLoad do
      visited[owner]=true;owner=rawget(owner,'__parent')
    end
  end
  assert(type(owner)=='table'and rawget(owner,'LuaLoadResource')==nativeLoad,'native buff resource method owner required')
  rawset(owner,'LuaLoadResource',load)
  local restore=A.restore
  A.restore=function(...)
    if rawget(owner,'LuaLoadResource')==load then rawset(owner,'LuaLoadResource',nativeLoad)end
    return restore(...)
  end
  local clear=g_Object.ClearBuff
  A.replace(g_Object,'ClearBuff',function(self,...)
    if enabled()then
      local row=state(self)
      for index in pairs(row.epochs)do row.epochs[index]=row.epochs[index]+1 end
      row.ids={};self.buffStatus={}
    end
    return clear(self,...)
  end)
  local function reconcile(role,active,managed)
    if not role then return end
    local indices={}
    for index in pairs(role.buffStatus or{})do indices[index]=true end
    for index in pairs(role.buffEffects or{})do indices[index]=true end
    for index in pairs(role.buffEffectPaths or{})do indices[index]=true end
    for index in pairs(state(role).ids)do indices[index]=true end
    for index in pairs(indices)do
      -- Native ocean-current, transform or weapon visuals also call OnBuff
      -- with local indices such as11. Only an index actually owned by an
      -- authoritative24 may be reconciled against the network buff set.
      if managed[index]and not active[index]then remove(role,index)end
    end
  end
  local managedMain={}
  local function reconcileMain()
    local active={};for index,buff in pairs(g_MainRole.Buff or{})do active[index]=buff.buffid end
    local seen={}
    local function apply(role)if role and not seen[role]then seen[role]=true;reconcile(role,active,managedMain)end end
    apply(g_MainRole.Role)
    if MainPlayerWorker then
      apply(MainPlayerWorker.thirdRole);apply(MainPlayerWorker.firstRole);apply(MainPlayerWorker.curRole)
      for index,pending in pairs(MainPlayerWorker.buffs or{})do
        if managedMain[index]and not active[index]then MainPlayerWorker.buffs[index]={id=pending.id,exist=false}end
      end
    end
    for index in pairs(managedMain)do if not active[index]then managedMain[index]=nil end end
  end
  local buffs=g_MsgHandle[24]
  A.replace(g_MsgHandle,24,function(message,...)
    if enabled()and message and message.pid==g_MainRole.PID then
      for index in pairs(g_MainRole.Buff or{})do managedMain[index]=true end
      for _,buff in ipairs(message.buffadd or{})do managedMain[buff.buffindex]=true end
      for _,index in ipairs(message.buffdel or{})do managedMain[index]=true end
    end
    local result=buffs(message,...)
    if enabled()and message and message.pid==g_MainRole.PID then reconcileMain()end
    return result
  end)
  A.storageBuffLifecycleVersion=36
end
-- END NEXT STORAGE VIEW AND BUFF RESOURCE LIFECYCLE V36

-- NEXT MOBILE PLAN PORTABILITY AND FIREARM INPUT CLOCK V37
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local function enabled()return A.is_compat_server()end
  local function real(v)return v and not g_IsNull(v)end
  local installed=setmetatable({},{__mode='k'})
  local function installGun(worker)
    if not worker or worker.name~='MainPlayerWorker'or installed[worker]then return end
    local native=worker.DoGun
    if type(native)~='function'then return end
    installed[worker]=true
    local held,skillid,nextAt=nil,nil,0
    A.replace(worker,'DoGun',function(self,skill,...)
      if not enabled()then return native(self,skill,...)end
      skill=skill or g_MainRole.FindSkill(g_MainRole.SkillID)
      if not skill or skill.type~=g_share.Skill_Type_Gun then return native(self,skill,...)end
      local id=g_MainRole.WeaponID
      if held~=id or skillid~=skill.id then held=id;skillid=skill.id;nextAt=0 end
      local now=Time.realtimeSinceStartup
      -- Keep a weapon-specific absolute input clock even if an intervening
      -- inventory/skill callback refreshes the native UI cooldown table. This
      -- neither sends suppressed shots nor weakens any server cooldown.
      if now<nextAt then return true end
      local duration=math.max(0.1,tonumber(skill.cd)or 0)
      nextAt=now+duration
      local result=native(self,skill,...)
      self:SetSkillCD(math.max(0.1,nextAt-Time.realtimeSinceStartup))
      return result
    end)
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    local result=listen(self,...)
    if enabled()then installGun(self)end
    return result
  end)
  installGun(MainPlayerWorker)

  if Application.platform==RuntimePlatform.Android then
    local fields={'CustumFreeUIInfo','CustumFreeUIInfoNew','CusTumFreeShortUIIndex','CurUseFreeUIIndex','CurUseFreeUIIndexNew'}
    local function checksum(text)
      local a,b=1,0
      for i=1,#text do a=(a+text:byte(i))%65521;b=(b+a)%65521 end
      return string.format('%08x',b*65536+a)
    end
    local function values()
      local out={}
      for i,field in ipairs(fields)do out[i]=tostring(ServerInfo[field]or(i>=4 and 1 or''))end
      return out
    end
    local function valid(slot,text)
      if type(text)~='string'or #text>131072 then return false end
      if slot>=4 then local n=tonumber(text);return n and n==math.floor(n)and n>=0 and n<=3 end
      if text==''then return true end
      if #text%4~=0 or text:find('[^A-Za-z0-9+/=]')then return false end
      local schema=slot==3 and'mf_WebPB_CustumFreeStructure'or'mf_web_CustumFreeUI_Opt'
      local ok,data=pcall(g_msgfmt.LoadFromString,schema,text)
      if not ok or type(data)~='table'then return false end
      local count=0
      local function bounded(value,depth)
        if depth>12 then return false end
        if type(value)=='number'then return value==value and value~=math.huge and value~=-math.huge end
        -- The native protobuf decoder can retain a lazy child ByteArray as
        -- userdata. It is an internal decoded buffer, not executable input;
        -- rejecting it would reject legitimate saved schemes. The schema,
        -- base64/length/checksum and structural bounds still apply.
        if type(value)~='table'then return type(value)~='function'end
        for _,child in pairs(value)do count=count+1;if count>8192 or not bounded(child,depth+1)then return false end end
        return true
      end
      return bounded(data,0)
    end
    function A.export_mobile_plan37()
      local data=values()
      for i,text in ipairs(data)do if not valid(i,text)then return nil,'当前方案数据无效，请先在键位编辑界面保存。'end end
      local body='PWUI1|'..table.concat(data,'|')
      return body..'|'..checksum(body)
    end
    local function decode(text)
      if type(text)~='string'or #text>400000 then return nil,'方案码长度无效。'end
      -- Messaging/notes wrap long PWUI1 codes. Remove only transport whitespace;
      -- retain every field separator and verify the original checksum below.
      text=text:gsub('%s',''):gsub('\194\160',''):gsub('\226\128\139',''):gsub('\239\187\191','')
      local first,second,short,left,right,sum=text:match('^PWUI1|([A-Za-z0-9+/=]*)|([A-Za-z0-9+/=]*)|([A-Za-z0-9+/=]*)|(%d+)|(%d+)|([0-9a-fA-F]+)$')
      if not first then return nil,'请输入本服PWUI1方案码；原服短分享码不能离线读取。'end
      local body=text:match('^(.*)|[^|]+$')
      if checksum(body)~=sum:lower()then return nil,'方案码不完整或有误，未更改当前键位。'end
      local data={first,second,short,left,right}
      for i,v in ipairs(data)do if not valid(i,v)then return nil,'方案数据或版本不匹配，未更改当前键位。'end end
      return data
    end
    function A.import_mobile_plan37(text)
      if not enabled()or type(A.capture_mobile_layout)~='function'then return false,'请进入本服游戏后导入。'end
      local data,decodeError=decode(text)
      if not data then return false,decodeError end
      local previous=values()
      local ok,reason=pcall(function()
        for i,v in ipairs(data)do if not A.capture_mobile_layout(A.uid,i,v)then error('本地保存未完成')end end
      end)
      if not ok then
        for i,v in ipairs(previous)do pcall(A.capture_mobile_layout,A.uid,i,v)end
        return false,'本地保存失败，已尝试保留原方案。'
      end
      return true,'方案已导入并保存；重新进入游戏后加载导入键位。无需卸载或清数据。'
    end
    local boundRoot=nil
    local nextScan=0
    local function buttons(root)
      local rows={}
      if not real(root)then return rows end
      local labels=root:GetComponentsInChildren(UILabel,true)
      for i=1,labels.Length do
        local value=labels[i];local text=tostring(value.text or''):gsub('%s','')
        if text=='方案导出'or text=='方案导入'then
          local trans=value.transform;local button=nil
          for _=1,5 do
            if not real(trans)then break end
            if real(trans.gameObject:GetComponent(UIInput))then break end
            if real(trans.gameObject:GetComponent(UIButton))or real(trans.gameObject:GetComponent(BoxCollider))then button=trans.gameObject;break end
            trans=trans.parent
          end
          if button then rows[text]=button end
        end
      end
      return rows
    end
    local function openImport(worker)
      local panel=worker.go.transform:Find('ImportBox')
      if not real(panel)then g_ShowError('当前界面未提供方案导入输入框，请重新打开键位设置。');return end
      panel.gameObject:SetActive(true)
      local inputs=panel.gameObject:GetComponentsInChildren(UIInput,true)
      if inputs.Length<1 then g_ShowError('未找到方案输入框，未更改任何键位。');return end
      local input=inputs[1]
      -- Configure BEFORE assigning text: native short-code validation/limits
      -- otherwise truncate or filter a code emitted by our own exporter.
      input.characterLimit=400000
      pcall(function()input.validation=0 end)
      pcall(function()input.onValidate=nil end)
      pcall(function()if input.onSubmit then input.onSubmit:Clear()end end)
      if IronU.GetsystemBuffer then local ok,text=pcall(IronU.GetsystemBuffer);if ok and type(text)=='string'and text:gsub('^%s+',''):sub(1,6)=='PWUI1|'then input.value=text end end
      local labels=panel.gameObject:GetComponentsInChildren(UILabel,true)
      for i=1,labels.Length do
        local value=labels[i];local text=tostring(value.text or''):gsub('%s','')
        if text=='导入'or text=='确认'or text=='确定'or text=='应用'then
          local trans=value.transform
          for _=1,5 do
            if not real(trans)then break end
            if real(trans.gameObject:GetComponent(UIInput))then break end
            if real(trans.gameObject:GetComponent(UIButton))or real(trans.gameObject:GetComponent(BoxCollider))then
              worker:SetOnClick(trans.gameObject,function()
                local code=tostring(input.value or'');local data,err=decode(code)
                if not data then g_ShowError(err);return end
                g_PushEvent(g_EventID.Event_ShowMsgBox,{str='导入会覆盖本账号当前设备的三套键位方案，是否继续？',funct=function()
                  local ok,message=A.import_mobile_plan37(code)
                  g_ShowError(message)
                  if ok and real(panel)then panel.gameObject:SetActive(false)end
                end})
              end)
              break
            end
            trans=trans.parent
          end
        end
      end
    end
    local function bindPlans()
      if not enabled()or not MainForm or not real(MainForm.go)or boundRoot==MainForm.go or Time.realtimeSinceStartup<nextScan then return end
      nextScan=Time.realtimeSinceStartup+2
      local worker=MainForm;local rows=buttons(worker.go)
      if not rows['方案导出']or not rows['方案导入']then return end
      worker:SetOnClick(rows['方案导出'],function()
        local code,error=A.export_mobile_plan37()
        if not code then g_ShowError(error);return end
        IronU.CopyToClipboard(code)
        g_ShowError('本服方案码已复制，包含三套已保存键位；请粘贴到备忘录备份。')
      end)
      worker:SetOnClick(rows['方案导入'],function()openImport(worker)end)
      boundRoot=worker.go
    end
    local poll=A.poll_mobile_layout
    A.poll_mobile_layout=function(...)local result=poll and poll(...);bindPlans();return result end
    A.mobilePlanPortabilityVersion=51
  end
end
-- END NEXT MOBILE PLAN PORTABILITY AND FIREARM INPUT CLOCK V37

-- NEXT POTENTIAL PRESENTATION AND VEHICLE WATER LIFECYCLE V42
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local function enabled()return A.is_compat_server()end
  local function real(o)return o~=nil and not Slua.IsNull(o)end
  local casts={}
  local function segments(id)
    local seen={}
    local count=0
    while id and id>0 and not seen[id] and count<32 do
      seen[id]=true;count=count+1
      local skill=g_data.find_skill(id)
      local combo=skill and skill.combo_skill
      id=combo and tonumber(combo[1])or nil
    end
    return math.max(1,count)
  end
  local effect=g_MsgHandle[617]
  if type(effect)=='function'then A.replace(g_MsgHandle,617,function(message,...)
    local pid=message and tonumber(message.npcpid)
    if enabled()and pid and pid>=8000000000000 and pid<9099511627776 then
      casts[pid]={remaining=segments(tonumber(message.skillid)),object=nil}
    end
    return effect(message,...)
  end)end
  local over=g_NPC.OnAttackOver
  if type(over)=='function'then A.replace(g_NPC,'OnAttackOver',function(self,reset,...)
    local entry=enabled()and casts[self.pid]
    local casting=self.isCastingSkill
    local result=over(self,reset,...)
    if entry and reset and casting and not self.isDelete and g_Object.GetObj(self.pid)==self then
      if entry.object and entry.object~=self then return result end
      entry.object=self;entry.remaining=entry.remaining-1
      if entry.remaining<=0 then
        casts[self.pid]=nil
        -- This is the original cooperative-pet dissolve path (one second),
        -- after the final native animation; no damage/buff timing is changed.
        self:Delete()
      end
    end
    return result
  end)end
  local cache=g_NPC.OnCacheModelLoad
  if type(cache)=='function'then A.replace(g_NPC,'OnCacheModelLoad',function(self,...)
    if enabled()and(self.isDelete or g_Object.GetObj(self.pid)~=self)then return false end
    return cache(self,...)
  end)end
  local delete=g_Object.Delete
  if type(delete)=='function'then A.replace(g_Object,'Delete',function(self,...)
    if enabled()then casts[self.pid]=nil end
    return delete(self,...)
  end)end

  -- UpdateWaterEffects mistakes a vehicle passenger for an unmounted swimmer.
  -- Suppress ONLY its automatic water-tip/filling branch, never manual drink9,
  -- actual swimming, water environment reports or other error messages.
  local waterScope=0
  local water=MainPlayerWorker and MainPlayerWorker.UpdateWaterEffects
  if type(water)=='function'then A.replace(MainPlayerWorker,'UpdateWaterEffects',function(self,...)
    local riding=enabled()and(tonumber(g_MainRole.DriveNPCID or -1)or -1)>0
    if not riding then return water(self,...)end
    waterScope=waterScope+1
    local result={pcall(water,self,...)}
    waterScope=waterScope-1
    if not result[1]then error(result[2],0)end
    return unpack(result,2)
  end)end
  local tip=g_ShowError
  if type(tip)=='function'then A.replace(_G,'g_ShowError',function(id,...)
    if enabled()and waterScope>0 and id==g_ClientTextID.WaterTip then return end
    return tip(id,...)
  end)end
  local fill=g_ModProp.WaterBagReplenishing
  if type(fill)=='function'then A.replace(g_ModProp,'WaterBagReplenishing',function(...)
    if enabled()and(tonumber(g_MainRole.DriveNPCID or -1)or -1)>0 then return end
    return fill(...)
  end)end
  A.potentialWaterLifecycleVersion=42
end
-- END NEXT POTENTIAL PRESENTATION AND VEHICLE WATER LIFECYCLE V42

-- NATIVE TRIBE UI COMPLETION V51. No asset/currency/permission authority here.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local function enabled()return A.is_compat_server()end
  local refinery={[17206]=2029,[17207]=2031,[17208]=2030}
  local function install()
    if type(g_msgfmt)=='table' and g_msgfmt.mf_tribe_opt_opt_req_tribenote and
        g_msgfmt.mf_tribe_opt_req_tribenote~=g_msgfmt.mf_tribe_opt_opt_req_tribenote then
      -- The preserved TribeNoteWorker used the spelling without the second opt.
      -- This alias restores the exact native 261/32 request, not a fake log.
      A.replace(g_msgfmt,'mf_tribe_opt_req_tribenote',g_msgfmt.mf_tribe_opt_opt_req_tribenote)
    end
    if type(g_ModEngram)=='table' and type(g_ModEngram.GetEngramsByInteraction)=='function' and
        g_ModEngram.GetEngramsByInteraction~=A.tribeRecipeBridge51 then
      local native=g_ModEngram.GetEngramsByInteraction
      local wrapper=function(tid,...)
        local recipe=refinery[tid]
        if not enabled()or not recipe then return native(tid,...)end
        local data=g_data.find_engrams(recipe)
        local target=data and data.target_itemsArray and data.target_itemsArray[1]
        if data and target and target.tid==recipe and data.material and #data.material>0 then
          return {[recipe]=recipe},tid
        end
        return native(tid,...)
      end
      A.replace(g_ModEngram,'GetEngramsByInteraction',wrapper);A.tribeRecipeBridge51=wrapper
    end
    -- The rubber-refiner template omitted the shared worker's hidden cancel,
    -- result and refresh options. Supply only the same native capability entries.
    if type(g_data)=='table' and type(g_data.find_npc)=='function' and g_data.find_npc~=A.tribeNpcBridge51 then
      local native=g_data.find_npc
      local wrapper=function(tid,...)
        local value=native(tid,...)
        if not enabled()or tid~=17208 or not value then return value end
        local prototype=native(17206)
        if not prototype or type(value.interactions)~='table' or type(prototype.interactions)~='table'then return value end
        local found={};for _,op in ipairs(value.interactions)do found[op.opt]=true end
        local result={};for k,v in pairs(value)do result[k]=v end
        result.interactions={};for _,op in ipairs(value.interactions)do result.interactions[#result.interactions+1]=op end
        for _,op in ipairs(prototype.interactions)do
          if not found[op.opt] and(op.opt==9 or op.opt==11 or op.opt==30 or op.opt==35)then
            result.interactions[#result.interactions+1]=op
          end
        end
        return result
      end
      A.replace(g_data,'find_npc',wrapper);A.tribeNpcBridge51=wrapper
    end
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    local result=listen(self,...)
    if enabled()and(self.name=='TribeNoteWorker'or self.name=='TribeWorker'or self.name=='RefineWorker')then install()end
    return result
  end)
  if enabled()then install()end
  A.tribeLifecycleVersion=51
end
-- END NATIVE TRIBE UI COMPLETION V51

-- BEGIN NATIVE MOUNT COMBO AND OBSERVER PET POSE V59
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local clocks={}
  local function enabled() return g_LocalAdapter==A and A.is_compat_server() end
  local function serverTime() return g_MainRole.GetServerTime(true) end
  local function stopTimer(c)
    if c and c.timer then LuaTimer.Delete(c.timer);c.timer=nil end
  end
  local function readClock(message)
    if not message or message.pid~=g_MainRole.PID or message.type~=0 then return end
    local family,tier,step=g_ModTalent.GetActionTypeAndSkillIndex(message.skillid)
    if family~=g_share.RideTalent_GroundDash and family~=g_share.RideTalent_WaterDoubleSwim then return end
    local skill=g_data.find_skill(message.skillid)
    local talent=g_data.find_talent_skill(family)
    local group=talent and talent.skillGroup and talent.skillGroup[tier]
    -- The native group includes its tier key at index1. The zero-tier swim
    -- fallback is a single step; no new talent or extra air dash is granted.
    local last=group and g_data.find_skill(group[#group]) or skill
    local maxStep=group and #group-1 or 1
    local nextAt=(tonumber(message.skill_nexttime) or 0)/1000
    if not skill or not last or not step or step<1 or nextAt<=0 then return end
    local publicCD=math.max(0,tonumber(skill.public_cd_time) or 0)
    local startedAt=nextAt-publicCD
    local rest=skill.rest_skill and math.max(0,(tonumber(skill.rest_skill[2]) or 0)/1000) or 0
    local resetAt=step<maxStep and rest>0 and startedAt+math.max(0,tonumber(skill.cd) or 0)+rest or 0
    return {pid=message.pid,family=family,skill=message.skillid,step=step,maxStep=maxStep,
      startedAt=startedAt,nextAt=nextAt,resetAt=resetAt,publicCD=publicCD,
      finalCD=math.max(0,tonumber(last.public_cd_time) or 0)}
  end
  local function activeStatus(c)
    return c.family==g_share.RideTalent_GroundDash and g_share.Client_Status_RideLandSprint
      or g_share.Client_Status_RideSwimSprint
  end
  local function project(worker,c,show)
    if not worker or not c or c.pid~=g_MainRole.PID then return end
    local now=serverTime()
    local expired=c.resetAt>0 and now>=c.resetAt
    local nextAt=expired and math.max(c.nextAt,c.resetAt+c.finalCD) or c.nextAt
    local left=math.max(0,nextAt-now)
    local step=expired and 0 or c.step
    local window=c.resetAt>now and now>=c.nextAt and c.resetAt-now or 0
    local stamp=Time.realtimeSinceStartup
    local land=c.family==g_share.RideTalent_GroundDash
    if land then
      worker.preLandSprintCD=left;worker.rideLandSprintTime_start=stamp;worker.priLandSprintSkillIndex=step
    else
      worker.preWaterSprintCD=left;worker.rideWaterSprintTime_start=stamp;worker.priWaterSprintSkillIndex=step
    end
    -- These native timers only close a combo window. They are not the dash
    -- simulation timer. Once outside the active dash use the absolute server
    -- deadline, not a new five-second timer on every status/snapshot arrival.
    if g_MainRole.ClientStatus~=activeStatus(c) then
      local field=land and 'timerid_landSprint' or 'timerid_WaterSprint'
      if worker[field] and worker[field]~=-1 then LuaTimer.Delete(worker[field]);worker[field]=-1 end
    end
    if not show or (tonumber(g_MainRole.RideID) or -1)<1 then return end
    local full=expired and c.finalCD or c.publicCD
    local kind=land and g_CustomBtnCDType.Btn_LandSprint or g_CustomBtnCDType.Btn_SwimSprint
    local record=g_MainRole.SprintCDRecord[kind]
    if not record then record={};g_MainRole.SprintCDRecord[kind]=record end
    record.endCD1=stamp+left;record.durTime1=math.max(full,left,0.001)
    record.endCD2=stamp+window;record.durTime2=window>0 and math.max(0.001,c.resetAt-c.nextAt) or 0
    if land then
      g_PushEvent(g_EventID.Event_ShowRideLandSprintCD,{time=left,duration=math.max(full,left,0.001),CDIndex=1})
      g_PushEvent(g_EventID.Event_ShowRideLandSprintCD,{time=window,duration=record.durTime2,CDIndex=2})
    else
      g_PushEvent(g_EventID.Event_ShowHideJumpCD,left>0 and {time=math.max(0,full-left),duration=math.max(full,left,0.001),CDIndex=1} or nil)
      g_PushEvent(g_EventID.Event_ShowHideJumpCD,{time=0,duration=window,CDIndex=2})
    end
  end
  local arm
  arm=function(c)
    stopTimer(c)
    local now=serverTime()
    local deadline=c.nextAt>now and c.nextAt or c.resetAt>now and c.resetAt
      or c.resetAt>0 and c.resetAt+c.finalCD>now and c.resetAt+c.finalCD or nil
    if not deadline then return end
    c.timer=LuaTimer.Add(math.max(1,math.ceil((deadline-now)*1000)),function()
      c.timer=nil
      if not enabled() or clocks[c.family]~=c or c.pid~=g_MainRole.PID then return end
      project(MainPlayerWorker,c,true)
      arm(c)
    end)
  end
  local original351=g_MsgHandle[351]
  A.replace(g_MsgHandle,351,function(message,...)
    local c=enabled() and readClock(message) or nil
    if not c then return original351(message,...) end
    local previous=clocks[c.family]
    -- Old state publications cannot undo a newer accepted combo step. Equal
    -- clocks are projections, not another activation or another timer window.
    if previous and previous.pid==c.pid and c.startedAt<previous.startedAt-0.001 then return end
    if previous and previous.pid==c.pid and previous.skill==c.skill and previous.nextAt==c.nextAt then c=previous
    else stopTimer(previous);clocks[c.family]=c end
    -- The previous adapter compared deadlines alone. A later step can have a
    -- shorter deadline after a cooldown reduction; ordering is the action
    -- start above, never a blanket "larger deadline wins" rule.
    if A.mountCooldownDeadlines then A.mountCooldownDeadlines[tostring(c.family)]=nil end
    local result=original351(message,...)
    project(MainPlayerWorker,c,true);arm(c)
    return result
  end)
  local installed=setmetatable({},{__mode='k'})
  local function installWorker(worker)
    if not worker or installed[worker] then return end
    installed[worker]=true
    for _,spec in ipairs({
      {'UseSkill_LandSprint','OnRideLandSprintEnd',g_share.RideTalent_GroundDash},
      {'UseSkill_WaterSprint','OnRideWaterSprintEnd',g_share.RideTalent_WaterDoubleSwim}
    }) do
      local useName,endName,family=spec[1],spec[2],spec[3]
      local use=worker[useName]
      if type(use)=='function' then
        A.replace(worker,useName,function(self,...)
          if enabled() then project(self,clocks[family],false) end
          return use(self,...)
        end)
      end
      local finish=worker[endName]
      if type(finish)=='function' then
        A.replace(worker,endName,function(self,...)
          local result=finish(self,...)
          if enabled() then
            local c=clocks[family];project(self,c,true);if c then arm(c) end
          end
          return result
        end)
      end
    end
  end
  local function installPet()
    if not enabled() or A.observerPetPose59 or not g_NPC or not g_NPC.GetAI then return end
    local pet=g_NPC.GetAI('pet')
    if not pet or type(pet.SetServerPos)~='function' or type(g_NPC.SetServerPos)~='function' then return end
    local original=pet.SetServerPos
    A.replace(pet,'SetServerPos',function(self,pos,force,...)
      if not enabled() or not pos or self:IsMyControl() or self.masterid==g_MainRole.PID then
        return original(self,pos,force,...)
      end
      if force or not self.active then
        local result=original(self,pos,force,...)
        -- A recovery must not be followed by the old pending render target.
        self.tarPos=nil;self.tarAngle=nil;self.smoothMove=nil
        if not g_IsNull(self.transform) then self.transform.eulerAngles=self.serverPosInfo:GetAngles() end
        return result
      end
      -- Remote petAI cached a new angle immediately while MoveTo continued
      -- chasing a position independently. Use the native NPC pose smoother:
      -- position and yaw travel through one target/clock. The owner, forced
      -- recovery/teleport, casts, lifecycle and authoritative hit geometry keep
      -- their existing paths. No prediction, extra upload or new render buffer.
      self.tarAngle=nil
      return g_NPC.SetServerPos(self,pos,false,...)
    end)
    A.observerPetPose59=true
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    local result=listen(self,...)
    if enabled() then
      if self.name=='MainPlayerWorker' then installWorker(self) end
      installPet()
    end
    return result
  end)
  local previous=A.install_market
  A.install_market=function(...)
    if previous then previous(...) end
    if enabled() then installWorker(MainPlayerWorker);installPet() end
  end
  if enabled() then installWorker(MainPlayerWorker);installPet() end
  A.mountPetPresentationVersion=59
end
-- END NATIVE MOUNT COMBO AND OBSERVER PET POSE V59

-- BEGIN NATIVE REMOTE MOTION AND RIDING WATER GUARD V63
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local function enabled()return g_LocalAdapter==A and A.is_compat_server()end
  local owners=setmetatable({},{__mode='k'})
  local function installOwner(worker)
    if not enabled()or not worker or owners[worker]or type(worker.CheckSynchPosInterval)~='function'then return end
    owners[worker]=true
    local prior=worker.CheckSynchPosInterval
    A.replace(worker,'CheckSynchPosInterval',function(self,...)
      if not enabled()then return prior(self,...)end
      -- One final cadence: an older later-loaded adapter overwrote0.1 with0.4.
      -- Existing upload checker still emits only native eligible motion. This
      -- is not another timer, synthetic movement, or a reliable-combat throttle.
      self.moveUploadChecker:Reset(0.1)
    end)
    if worker.moveUploadChecker then worker.moveUploadChecker:Reset(0.1)end
  end
  local function configure(role,loading)
    if not enabled()or not role or role.pid==g_MainRole.PID then return end
    for _,smooth in ipairs({role.SmoothMove_World,role.SmoothMove_Local})do
      smooth._nextBuffered=false
      smooth._nextSamples=nil
      -- Keep original per-frame interpolation, but not an intentional500ms
      -- tail after every100ms upload. No extrapolation, no predicted hit pose.
      smooth._smoothTime=0.12
      if loading then smooth._smoothPool=0.12
      elseif smooth._smoothPool then smooth._smoothPool=math.min(smooth._smoothPool,0.12)end
    end
  end
  local function installRemote()
    if not enabled()or A.remoteMotionFinal63 or not g_OtherRole or type(g_OtherRole.InitServerPos)~='function'or type(g_OtherRole.LoadInfo)~='function'then return end
    local load=g_OtherRole.LoadInfo
    A.replace(g_OtherRole,'LoadInfo',function(self,...)
      local result=load(self,...);configure(self,true);return result
    end)
    local pos=g_OtherRole.InitServerPos
    A.replace(g_OtherRole,'InitServerPos',function(self,...)
      configure(self,false)
      local result=pos(self,...);configure(self,false);return result
    end)
    A.remoteMotionFinal63=true
  end
  local function riding()
    return g_MainRole and ((tonumber(g_MainRole.RideID)or -1)>0 or (tonumber(g_MainRole.DriveNPCID)or -1)>0)
  end
  local function installWater()
    if not enabled()or A.ridingAutomaticWater63 or not g_ModProp or type(g_ModProp.WaterBagReplenishing)~='function'then return end
    local fill=g_ModProp.WaterBagReplenishing
    A.replace(g_ModProp,'WaterBagReplenishing',function(...)
      -- Called automatically by UpdateWaterEffects as its floating surfaceY
      -- changes during mounted aim. A rider's elevated contact is not the
      -- player's manual fill/drink request; never emit those invalid106/8s.
      if enabled()and riding()then return end
      return fill(...)
    end)
    A.ridingAutomaticWater63=true
  end
  local actionWorkers=setmetatable({},{__mode='k'})
  local menuWorkers=setmetatable({},{__mode='k'})
  local tribeOfficeMenu=0
  local language=g_LanguageText
  if type(language)=='function'then A.replace(_G,'g_LanguageText',function(id,...)
    if enabled()and tribeOfficeMenu>0 then
      if id==2000103 then return '部落外观设置'end
      if id==2000104 then return '提交部落图纸'end
      if id==2000043 then return '升级办公桌'end
    end
    return language(id,...)
  end)end
  local function installMenu(worker)
    if not enabled()or not worker or menuWorkers[worker]or type(worker.ShowInteractionOpt)~='function'then return end
    menuWorkers[worker]=true
    local show=worker.ShowInteractionOpt
    A.replace(worker,'ShowInteractionOpt',function(self,...)
      local object=g_Object.GetObj(self.pid)
      -- Original table uses the SAME language2000103 as the family panel.
      -- Rename only the confirmed tribe office's synchronous menu rendering;
      -- command IDs, worker names and every permission/request stay native.
      if not enabled()or not object or object.tid~=17204 then return show(self,...)end
      tribeOfficeMenu=tribeOfficeMenu+1
      local result={pcall(show,self,...)}
      tribeOfficeMenu=tribeOfficeMenu-1
      if not result[1]then error(result[2],0)end
      return unpack(result,2)
    end)
  end
  local function installActions(worker)
    if not enabled()or not worker or actionWorkers[worker]or type(worker.IsCondition)~='function'then return end
    actionWorkers[worker]=true
    local prior=worker.IsCondition
    A.replace(worker,'IsCondition',function(self,data,condition,...)
      -- An explicit self-initial remains an independent authored entry even
      -- when a different entry's nextaction points at it (e.g.567). Do not
      -- undo the server62 list's real continuation-only filtering.
      if enabled()and data and (tonumber(data.initialaction)or 0)==tonumber(data.id)and data.condition<0 and condition<0 then
        return (g_isHaiWaiSDK()or(data.id~=6 and data.id~=7))and(data.emoji_display<=0 or g_ModEmotion.unlocks[data.id]~=nil)
      end
      return prior(self,data,condition,...)
    end)
  end
  local function install()
    if not enabled()then return end
    installOwner(MainPlayerWorker);installRemote();installWater();installActions(NewActionWorker);installMenu(InterationOptWorker)
  end
  local priorMarket=A.install_market
  A.install_market=function(...)
    if priorMarket then priorMarket(...)end
    install()
  end
  local priorCadence=A.install_movement_timing
  A.install_movement_timing=function(...)
    if priorCadence then priorCadence(...)end
    installOwner(MainPlayerWorker)
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    local result=listen(self,...)
    if enabled()then
      if self.name=='MainPlayerWorker'then installOwner(self)end
      if self.name=='NewActionWorker'then installActions(self)end
      if self.name=='InterationOptWorker'then installMenu(self)end
      installRemote();installWater()
    end
    return result
  end)
  install()
  A.motionAndWaterVersion=63
end
-- END NATIVE REMOTE MOTION AND RIDING WATER GUARD V63

-- BEGIN NEXT BUFF UI AND FRAME OBSERVATIONS V85
do
  local enabled=function()return A.is_compat_server()end
  local now=function()return Time.realtimeSinceStartup end
  local installed=setmetatable({},{__mode='k'})
  local stats={start=now(),frames=0,gaps33=0,gaps100=0,maxGapMs=0,frameLuaMs=0,maxFrameLuaMs=0,
    buffUiBuilds=0,buffUiSkipped=0,buffUiMs=0,maxBuffUiMs=0,buffEffects=0,buffEffectMs=0,inbound={},outbound={}}
  A.performanceObservations72=stats
  local function real(x)return x~=nil and not g_IsNull(x)end
  local function signature()
    local list={}
    for index,buff in pairs(g_MainRole.Buff or{})do
      local data=g_data.find_buff(buff.buffid)
      if data and data.is_show_icon then
        list[#list+1]=tostring(index)..'/'..tostring(buff.buffid)..'/'..tostring(buff.buffcnt)
      end
    end
    table.sort(list);return table.concat(list,';')
  end
  local function patchListener(worker,old,current,event)
    if worker._LuaEventListeners and worker._LuaEventListeners[event]==old then
      A.replace(worker._LuaEventListeners,event,current)
    end
  end
  local function install(worker)
    if not worker or installed[worker]then return end
    if worker.name=='MainForm'and type(worker.ShowBuffs)=='function'and type(worker.SynchBuffs)=='function'and type(worker.ShowBuffTime)=='function'then
      installed[worker]=true
      local state={signature=nil,go=nil,deadlines={}}
      local function invalidate(self)
        -- Native SynchBuffs clears both holders itself when the authoritative
        -- list is empty, without calling ShowBuffs. Its old membership key and
        -- component references must not survive that independent UI lifecycle.
        state.signature=nil;state.go=nil;state.deadlines={}
        self.buffslider={};self.effecttween={};self.newBuffs={}
      end
      local show=worker.ShowBuffs
      A.replace(worker,'ShowBuffs',function(self,...)
        if not enabled()then return show(self,...)end
        local key=signature()
        if state.go==self.go and state.signature==key then
          -- Hidden combat timers and renewals are not new UI membership.
          -- Keep native slots and timer/stack data; never recreate all icons.
          stats.buffUiSkipped=stats.buffUiSkipped+1;self.newBuffs={}
          return self:ShowBuffTime()
        end
        local at=now();self.buffslider={}
        local result=show(self,...)
        local elapsed=math.max(0,(now()-at)*1000)
        stats.buffUiBuilds=stats.buffUiBuilds+1;stats.buffUiMs=stats.buffUiMs+elapsed
        stats.maxBuffUiMs=math.max(stats.maxBuffUiMs,elapsed)
        state.go=self.go;state.signature=key
        return result
      end)
      local timer=worker.ShowBuffTime
      A.replace(worker,'ShowBuffTime',function(self,...)
        local result=timer(self,...)
        if not enabled()then return result end
        local wall=now()
        for index,slider in pairs(self.buffslider or{})do
          local buff=(g_MainRole.Buff or{})[index]
          local deadline=state.deadlines[index]
          -- Original UI used second-resolution createtime while the wire
          -- resttime/livetime are milliseconds. A genuine renewal must not
          -- show an empty bar. Expiry/removal still belongs to server24.
          if buff and deadline and real(slider)and(tonumber(buff.livetime)or 0)>0 then
            slider.value=math.max(0,math.min(1,(deadline-wall)*1000/buff.livetime))
          end
        end
        return result
      end)
      local synchronize=worker.SynchBuffs
      A.replace(worker,'SynchBuffs',function(self,go,event,...)
        -- Lua 5.1 reserves an implicit local `arg` in vararg functions. Naming
        -- an explicit message parameter `arg` can erase it before forwarding.
        if not enabled()or not event or event.pid~=g_MainRole.PID then return synchronize(self,go,event,...)end
        local wall=now()
        if event.update==false then state.deadlines={}end
        for _,index in ipairs(event.dels or{})do state.deadlines[index]=nil end
        for _,b in ipairs(event.addbuffs or{})do
          if(tonumber(b.livetime)or 0)>0 and(tonumber(b.resttime)or-1)>=0 then
            state.deadlines[b.buffindex]=wall+b.resttime/1000
          else state.deadlines[b.buffindex]=nil end
        end
        if next(g_MainRole.Buff or{})==nil then invalidate(self)end
        return synchronize(self,go,event,...)
      end)
      patchListener(worker,synchronize,worker.SynchBuffs,g_msg.MSG_SYNCH_BUFF)
    elseif worker.name=='MainPlayerWorker'and type(worker.OnFrame)=='function'then
      installed[worker]=true
      local frame=worker.OnFrame
      A.replace(worker,'OnFrame',function(self,...)
        if not enabled()then return frame(self,...)end
        local at=now()
        if stats.lastFrame then
          local gap=math.max(0,(at-stats.lastFrame)*1000)
          stats.maxGapMs=math.max(stats.maxGapMs,gap)
          if gap>33.4 then stats.gaps33=stats.gaps33+1 end
          if gap>100 then stats.gaps100=stats.gaps100+1 end
          if gap>50 and A.observeFrameGap111 then A.observeFrameGap111(at,gap)end
        end
        stats.lastFrame=at;stats.frames=stats.frames+1
        local result=frame(self,...)
        local elapsed=math.max(0,(now()-at)*1000)
        stats.frameLuaMs=stats.frameLuaMs+elapsed;stats.maxFrameLuaMs=math.max(stats.maxFrameLuaMs,elapsed)
        return result
      end)
      patchListener(worker,frame,worker.OnFrame,g_EventID.Event_MainPlayerFrame)
    end
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    install(self)
    return listen(self,...)
  end)
  install(MainForm);install(MainPlayerWorker)
  for _,id in ipairs({8,9,24,31,104,114,128,203,206})do
    local handler=g_MsgHandle[id]
    if type(handler)=='function'then
      local mid=id
      A.replace(g_MsgHandle,mid,function(message,...)
        if not enabled()then return handler(message,...)end
        local at=now();local result=handler(message,...)
        local row=stats.inbound[mid]or{count=0,ms=0,max=0};stats.inbound[mid]=row
        local elapsed=math.max(0,(now()-at)*1000)
        row.count=row.count+1;row.ms=row.ms+elapsed;row.max=math.max(row.max,elapsed)
        return result
      end,handler)
    end
  end
  local effect=g_Object.CreateBuffEffect
  if type(effect)=='function'then A.replace(g_Object,'CreateBuffEffect',function(self,...)
    if not enabled()then return effect(self,...)end
    local at=now();local result=effect(self,...)
    stats.buffEffects=stats.buffEffects+1;stats.buffEffectMs=stats.buffEffectMs+math.max(0,(now()-at)*1000)
    return result
  end)end
  local send=g_SendMsg
  A.replace(_G,'g_SendMsg',function(id,message,...)
    if enabled()and(id==100 or id==101 or id==125 or id==128 or id==408 or id==203 or id==155)then
      stats.outbound[id]=(stats.outbound[id]or 0)+1
      if id==125 or id==408 then stats.lastSkill=tonumber(message and message.skillid)or 0 end
    end
    return send(id,message,...)
  end)
  local function flush()
    if not enabled()then return true end
    local elapsed,incoming,outgoing=math.max(.001,now()-stats.start),{},{}
    for id,row in pairs(stats.inbound)do incoming[#incoming+1]=string.format('%d:%d/%.1f/%.1f',id,row.count,row.ms,row.max)end
    for id,count in pairs(stats.outbound)do outgoing[#outgoing+1]=tostring(id)..':'..count end
    table.sort(incoming);table.sort(outgoing)
    local line=string.format('v=72 kind=frame-window utc=%s seconds=%.2f frames=%d frameGapMaxMs=%.1f gapsOver33=%d gapsOver100=%d playerFrameLuaTotalMs=%.1f playerFrameLuaMaxMs=%.1f buffUiBuilds=%d buffUiSkipped=%d buffUiTotalMs=%.1f buffUiMaxMs=%.1f buffEffectCalls=%d buffEffectMs=%.1f luaHeapKiB=%.1f lastSkill=%d in_count_totalMs_maxMs=%s out_counts=%s gpuMeasured=false\n',
      os.date('!%Y-%m-%dT%H:%M:%SZ'),elapsed,stats.frames,stats.maxGapMs,stats.gaps33,stats.gaps100,
      stats.frameLuaMs,stats.maxFrameLuaMs,stats.buffUiBuilds,stats.buffUiSkipped,stats.buffUiMs,stats.maxBuffUiMs,
      stats.buffEffects,stats.buffEffectMs,collectgarbage('count'),stats.lastSkill or 0,table.concat(incoming,','),table.concat(outgoing,','))
    if A.drainPathObservation86 then line=line..A.drainPathObservation86()end
    A.lastPerformanceObservation72=line
    local diagnosticAt86=now()
    pcall(function()
      local destination=g_IsUsingPCOperate and'reverse_work/performance_events.log'or(tostring(Application.persistentDataPath)..'/performance_events.log')
      A.writePerformanceLog119(line)
    end)
    if A.recordDiagnosticWrite86 then A.recordDiagnosticWrite86('frame',math.max(0,(now()-diagnosticAt86)*1000),diagnosticAt86)end
    stats.start=now();stats.frames=0;stats.gaps33=0;stats.gaps100=0;stats.maxGapMs=0;stats.frameLuaMs=0;stats.maxFrameLuaMs=0
    stats.buffUiBuilds=0;stats.buffUiSkipped=0;stats.buffUiMs=0;stats.maxBuffUiMs=0;stats.buffEffects=0;stats.buffEffectMs=0
    stats.inbound={};stats.outbound={}
    install(MainForm);install(MainPlayerWorker)
    return true
  end
  local timer=LuaTimer.Add(10000,10000,flush)
  local restore=A.restore
  A.restore=function(...)
    if timer and LuaTimer.Delete then LuaTimer.Delete(timer);timer=nil end
    return restore(...)
  end
  A.buffUiFrameVersion=72
  A.buffUiLifecycleVersion=85
end
-- END NEXT BUFF UI AND FRAME OBSERVATIONS V85

-- Current-client hot paths only. Native casts, controls, timers, packets and
-- real visual transitions are preserved. No client/runtime action is generated.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local R={roles=setmetatable({},{__mode='k'}),workers=setmetatable({},{__mode='k'}),scope=nil,
    calls=0,suppressed=0,loadMs=0,loadMax=0,callbackMs=0,callbackMax=0,waitMax=0,
    chargeMs=0,chargeMax=0,chargeStarts=0,received={},slow={}}
  A.resourceHotpath83=R
  local function enabled()return A.is_compat_server and A.is_compat_server()end
  local function now()return tonumber(Time.realtimeSinceStartup)or 0 end
  R.started=now()
  local function real(o)return o~=nil and not g_IsNull(o)end
  local function state(role)
    local row=R.roles[role]
    if not row or row.go~=role.go then row={go=role.go,ids={},pending={},epoch=0};R.roles[role]=row end
    return row
  end
  local function note(kind,ms,key)
    if ms<25 then return end
    R.slow[#R.slow+1]={kind=kind,ms=ms,key=tostring(key or'')}
    if #R.slow>6 then table.remove(R.slow,1)end
  end
  local onBuff=g_Object.OnBuff
  A.replace(g_Object,'OnBuff',function(self,index,id,add,...)
    if enabled()then
      local row=state(self)
      if not add or row.ids[index]~=id then row.pending[index]=nil;row.ids[index]=add and id or nil end
    end
    return onBuff(self,index,id,add,...)
  end)
  local clear=g_Object.ClearBuff
  A.replace(g_Object,'ClearBuff',function(self,...)
    if enabled()then local row=state(self);row.epoch=row.epoch+1;row.pending={};row.ids={}end
    return clear(self,...)
  end)
  local create=g_Object.CreateBuffEffect
  A.replace(g_Object,'CreateBuffEffect',function(self,index,path,position,id,isLast,...)
    if not enabled()or not isLast or not path or path==''or not real(self.go)then
      return create(self,index,path,position,id,isLast,...)
    end
    local row=state(self);local key=tostring(path)..'/'..tostring(position)..'/'..tostring(id)
    local pending=row.pending[index]
    -- Native OnBuff can run again before the first asynchronous persistent
    -- prefab reaches buffEffects[index]. Keep that ONE pending same-resource
    -- request instead of instantiating several copies. Start/end/one-shot
    -- effects and every real new buff incarnation remain untouched.
    if pending and pending[key]then R.suppressed=R.suppressed+1;return end
    local outer=R.scope
    R.scope={owner=self,row=row,index=index,key=key,path=path,epoch=row.epoch,started=now()}
    local ok,result=pcall(create,self,index,path,position,id,isLast,...)
    R.scope=outer
    if not ok then error(result,0)end
    return result
  end)
  local load=IronU.LuaLoadResource
  A.replace(IronU,'LuaLoadResource',function(path,target,callback,...)
    if not enabled()then return load(path,target,callback,...)end
    local at=now();R.calls=R.calls+1
    local scope=R.scope
    if scope and scope.owner==target and scope.path==path and type(callback)=='function'then
      local pending=scope.row.pending[scope.index]or{};scope.row.pending[scope.index]=pending
      pending[scope.key]=scope
      local function loaded(owner,go,...)
        if pending[scope.key]==scope then pending[scope.key]=nil end
        local begin=now();R.waitMax=math.max(R.waitMax,(begin-at)*1000)
        local ok,result=pcall(callback,owner,go,...)
        local elapsed=math.max(0,(now()-begin)*1000)
        R.callbackMs=R.callbackMs+elapsed;R.callbackMax=math.max(R.callbackMax,elapsed);note('resource-callback',elapsed,path)
        if not ok then error(result,0)end
        return result
      end
      local ok,result=pcall(load,path,target,loaded,...)
      local elapsed=math.max(0,(now()-at)*1000)
      R.loadMs=R.loadMs+elapsed;R.loadMax=math.max(R.loadMax,elapsed);note('resource-load',elapsed,path)
      if not ok then if pending[scope.key]==scope then pending[scope.key]=nil end;error(result,0)end
      return result
    end
    -- Record synchronous native work for ordinary skill/potential/charge
    -- resources too, without changing callbacks or holding/pooling their GOs.
    local caller86=A.framePaths86 and A.framePaths86.scope
    local observed86=callback
    if type(callback)=='function'then observed86=function(owner,go,...)
      local function packed86(...)return {n=select('#',...),...}end
      local begin86=now();local values86=packed86(pcall(callback,owner,go,...));local count86=values86.n
      local elapsed86=math.max(0,(now()-begin86)*1000)
      R.callbackMs=R.callbackMs+elapsed86;R.callbackMax=math.max(R.callbackMax,elapsed86);note('resource-callback',elapsed86,path)
      if A.recordModelCallback86 then A.recordModelCallback86(path,elapsed86,caller86,begin86)end
      if not values86[1]then error(values86[2],0)end
      return unpack(values86,2,count86)
    end end
    local result=load(path,target,observed86,...)
    local elapsed=math.max(0,(now()-at)*1000)
    R.loadMs=R.loadMs+elapsed;R.loadMax=math.max(R.loadMax,elapsed);note('resource-load',elapsed,path)
    return result
  end)
  for _,id in ipairs({16,24,351,617})do
    local receive=g_MsgHandle[id];local messageId=id
    if type(receive)=='function'then A.replace(g_MsgHandle,id,function(message,...)
      if not enabled()then return receive(message,...)end
      local at=now();local result=receive(message,...);local elapsed=math.max(0,(now()-at)*1000)
      local row=R.received[messageId]or{count=0,total=0,max=0};R.received[messageId]=row
      row.count=row.count+1;row.total=row.total+elapsed;row.max=math.max(row.max,elapsed)
      note('receive-'..messageId,elapsed,message and(message.skillid or message.npcpid or message.pid))
      return result
    end)end
  end
  local function install(worker)
    if not worker or worker.name~='MainPlayerWorker'then return end
    local checker=worker.AttackChargeChecker
    if not checker or R.workers[checker]then return end;R.workers[checker]=true
    local start=checker.StartCharge
    if type(start)=='function'then A.replace(checker,'StartCharge',function(self,...)
      if not enabled()then return start(self,...)end
      local at=now();local result=start(self,...);local elapsed=math.max(0,(now()-at)*1000)
      R.chargeStarts=R.chargeStarts+1;R.chargeMs=R.chargeMs+elapsed;R.chargeMax=math.max(R.chargeMax,elapsed)
      note('charge-start',elapsed,g_MainRole and g_MainRole.SkillID)
      return result
    end)end
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    local result=listen(self,...);install(self);return result
  end)
  install(MainPlayerWorker)
  LuaTimer.Add(10000,10000,function()
    if not enabled()then return true end
    install(MainPlayerWorker)
    local incoming,slow={},{}
    for id,row in pairs(R.received)do incoming[#incoming+1]=string.format('%d:%d/%.2f/%.2f',id,row.count,row.total,row.max)end
    for _,row in ipairs(R.slow)do slow[#slow+1]=string.format('%s:%.1f:%s',row.kind,row.ms,row.key:gsub('[\r\n|]','_'))end
    table.sort(incoming)
    local line=string.format('v=83 kind=resource-window utc=%s seconds=%.2f loads=%d duplicatePersistentLoadsSkipped=%d syncLoadMs=%.2f syncLoadMaxMs=%.2f callbackMs=%.2f callbackMaxMs=%.2f pendingWaitMaxMs=%.2f chargeStarts=%d chargeMs=%.2f chargeMaxMs=%.2f handlers_count_totalMs_maxMs=%s slow=%s gpuMeasured=false\n',
      os.date('!%Y-%m-%dT%H:%M:%SZ'),math.max(.001,now()-R.started),R.calls,R.suppressed,R.loadMs,R.loadMax,R.callbackMs,R.callbackMax,R.waitMax,R.chargeStarts,R.chargeMs,R.chargeMax,table.concat(incoming,','),table.concat(slow,'|'))
    A.lastResourceObservation83=line
    pcall(function()
      local destination=g_IsUsingPCOperate and'reverse_work/performance_events.log'or(tostring(Application.persistentDataPath)..'/performance_events.log')
      A.writePerformanceLog119(line)
    end)
    R.started=now();R.calls=0;R.suppressed=0;R.loadMs=0;R.loadMax=0;R.callbackMs=0;R.callbackMax=0;R.waitMax=0;R.chargeStarts=0;R.chargeMs=0;R.chargeMax=0;R.received={};R.slow={}
    return true
  end)
  A.resourceHotpathVersion=83
end

-- BEGIN NATIVE MODEL AND CALLBACK OBSERVATIONS V86
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local P={start=Time.realtimeSinceStartup,rows={},slow={},scope=nil,ioMs=0,ioMax=0,ioCalls=0,
    potentialBorn=0,potentialDeleted=0,potentials=setmetatable({},{__mode='k'})}
  A.framePaths86=P
  local function enabled()return A.is_compat_server()end
  local function now()return Time.realtimeSinceStartup end
  local function pack(...)return {n=select('#',...),...}end
  local function add(kind,elapsed,detail,at)
    local row=P.rows[kind]
    if not row then row={count=0,total=0,max=0};P.rows[kind]=row end
    row.count=row.count+1;row.total=row.total+elapsed;row.max=math.max(row.max,elapsed)
    if elapsed>=8 and #P.slow<12 then
      P.slow[#P.slow+1]=string.format('%.3f:%.1f:%s:%s',at or now(),elapsed,kind,tostring(detail or''):gsub('[\r\n| ]','_'):sub(1,150))
    end
  end
  local function invoke(kind,native,...)
    if not enabled()then return native(...)end
    local outer=P.scope;P.scope=kind
    local at=now();local result=pack(pcall(native,...));local elapsed=math.max(0,(now()-at)*1000)
    P.scope=outer;add(kind,elapsed,nil,at)
    if not result[1]then error(result[2],0)end
    return unpack(result,2,result.n)
  end
  A.recordModelCallback86=function(path,elapsed,scope,at)
    if enabled()then add('callback-'..tostring(scope or'background'),elapsed,path,at)end
  end
  A.recordDiagnosticWrite86=function(kind,elapsed,at)
    if not enabled()then return end
    P.ioCalls=P.ioCalls+1;P.ioMs=P.ioMs+elapsed;P.ioMax=math.max(P.ioMax,elapsed)
    if elapsed>=8 then add('diagnostic-write',elapsed,kind,at)end
  end
  local installed=setmetatable({},{__mode='k'})
  local function method(owner,name,kind)
    if not owner or type(owner[name])~='function'then return end
    local row=installed[owner]
    if not row then row={};installed[owner]=row end
    if row[name]then return end
    row[name]=true
    local native=owner[name]
    local wrapper=function(...)return invoke(kind,native,...)end
    A.replace(owner,name,wrapper)
    -- Some callbacks were already registered before this observer loaded.
    for event,listener in pairs(owner._LuaEventListeners or{})do
      if listener==native then A.replace(owner._LuaEventListeners,event,wrapper)end
    end
  end
  local function installWorker(worker)
    if not worker or worker.name~='MainPlayerWorker'then return end
    for name,kind in pairs({OnChangeWeapon='weapon-change',OnSynchRide='ride-refresh',OnSkillChange='skill-refresh',
      ShowThirdEquips='outfit-refresh',OnEquipSynch='equipment-notice',OnAttribSynch='attribute-notice'})do method(worker,name,kind)end
  end
  local potentialClass=nil
  local function installPotential()
    if potentialClass or not g_NPC or type(g_NPC.GetAI)~='function'then return end
    local cls=g_NPC.GetAI('CooperatePet')
    if not cls then return end
    potentialClass=cls
    local load=cls.OnModelLoad
    if type(load)=='function'then A.replace(cls,'OnModelLoad',function(self,...)
      if enabled()and not P.potentials[self]then P.potentials[self]=now();P.potentialBorn=P.potentialBorn+1 end
      return invoke('potential-model-load',load,self,...)
    end)end
    local delete=cls.Delete
    if type(delete)=='function'then A.replace(cls,'Delete',function(self,...)
      if enabled()and P.potentials[self]then P.potentials[self]=nil;P.potentialDeleted=P.potentialDeleted+1 end
      return invoke('potential-delete',delete,self,...)
    end)end
  end
  if g_OtherRole then
    method(g_OtherRole,'InitRide','ride-initialize')
    method(g_OtherRole,'SetEquipTID','model-equipment')
  end
  if g_Object then method(g_Object,'CreateBuffEffect','buff-effect-create')end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    local result=pack(listen(self,...))
    if enabled()then installWorker(self);installPotential()end
    return unpack(result,1,result.n)
  end)
  local prior=A.install_market
  A.install_market=function(...)
    local result=prior and pack(prior(...))or{n=0}
    if enabled()then installWorker(MainPlayerWorker);installPotential()end
    return unpack(result,1,result.n)
  end
  installWorker(MainPlayerWorker);installPotential()
  -- Piggyback on the existing ten-second frame record. No new file/timer,
  -- no per-frame probes and no gameplay/network request are introduced.
  A.drainPathObservation86=function()
    if not enabled()then return ''end
    local wall=now();local rows={}
    for kind,row in pairs(P.rows)do rows[#rows+1]=string.format('%s:%d/%.2f/%.2f',kind,row.count,row.total,row.max)end
    table.sort(rows)
    local alive,oldest=0,0
    for object,at in pairs(P.potentials)do
      if object.isDelete then P.potentials[object]=nil
      else alive=alive+1;oldest=math.max(oldest,wall-at)end
    end
    local line=string.format('v=86 kind=model-path-window utc=%s seconds=%.2f methods_count_totalMs_maxMs=%s diagnosticWrites=%d diagnosticWriteMs=%.2f diagnosticWriteMaxMs=%.2f potentialModelsBorn=%d potentialModelsDeleted=%d potentialModelsObservedAlive=%d oldestObservedPotentialSec=%.2f savedHookRecords=%d slow=%s gpuMeasured=false\n',
      os.date('!%Y-%m-%dT%H:%M:%SZ'),math.max(0,wall-P.start),table.concat(rows,','),P.ioCalls,P.ioMs,P.ioMax,
      P.potentialBorn,P.potentialDeleted,alive,oldest,#(A.saved or{}),table.concat(P.slow,'|'))
    P.start=wall;P.rows={};P.slow={};P.ioCalls=0;P.ioMs=0;P.ioMax=0;P.potentialBorn=0;P.potentialDeleted=0
    A.lastPathObservation86=line
    return line
  end
end
-- END NATIVE MODEL AND CALLBACK OBSERVATIONS V86

-- BEGIN SAME-NOTICE OUTFIT REBUILD GUARD V86
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local workers=setmetatable({},{__mode='k'})
  A.outfitBatch86={coalesced=0}
  local function pack(...)return {n=select('#',...),...}end
  local function enabled()return A.is_compat_server()end
  local function snapshot(worker)
    local role=worker.thirdRole
    return{role,role and role.avatar,role and role.go,g_MainRole.ShowFashion,g_MainRole.ShowCap,
      g_MainRole.ClothStyle,g_MainRole.WeaponID,g_MainRole.WeaponTID,g_ModProp and g_ModProp.Grids}
  end
  local function same(a,b)
    for index=1,9 do if a[index]~=b[index]then return false end end
    return true
  end
  local function bind(worker,name,wrapper)
    local native=worker[name];A.replace(worker,name,wrapper)
    for event,listener in pairs(worker._LuaEventListeners or{})do
      if listener==native then A.replace(worker._LuaEventListeners,event,wrapper)end
    end
  end
  local function install(worker)
    if not worker or worker.name~='MainPlayerWorker'or workers[worker]or
      type(worker.OnAttribSynch)~='function'or type(worker.ShowThirdEquips)~='function'then return end
    local state={context=nil};workers[worker]=state
    local show=worker.ShowThirdEquips
    bind(worker,'ShowThirdEquips',function(self,...)
      local c=enabled()and state.context
      if not c or not c.two or c.inShow then return show(self,...)end
      local before=snapshot(self)
      if c.first and not c.invalid and same(c.first,before)then
        -- Native OnAttribSynch's adjacent20 and44 branches both reapply the
        -- already-final outfit. Only the second identical call is redundant.
        -- Do NOT suppress later calls, another event, a new avatar, equipment
        -- reentry, true fashion changes or an explicit standalone refresh.
        c.two=false;A.outfitBatch86.coalesced=A.outfitBatch86.coalesced+1
        return
      end
      if c.first then c.two=false end
      c.inShow=true
      local result=pack(pcall(show,self,...));c.inShow=false
      if not same(before,snapshot(self))then c.invalid=true end
      c.first=before
      if not result[1]then error(result[2],0)end
      return unpack(result,2,result.n)
    end)
    local attributes=worker.OnAttribSynch
    bind(worker,'OnAttribSynch',function(self,go,event,...)
      if not enabled()then return attributes(self,go,event,...)end
      local parent=state.context
      if parent then parent.invalid=true end
      local c={two=event and event[g_share.ClientAttrib_IsShowFashion]and event[g_share.ClientAttrib_ClothStyle]
        and type(self.IsFPS)=='function'and not self:IsFPS()and(tonumber(g_MainRole.BarberChair_HairID)or 0)<=0}
      state.context=c
      local result=pack(pcall(attributes,self,go,event,...));state.context=parent
      if not result[1]then error(result[2],0)end
      return unpack(result,2,result.n)
    end)
    local equipment=worker.OnEquipSynch
    if type(equipment)=='function'then bind(worker,'OnEquipSynch',function(self,...)
      if state.context then state.context.invalid=true end
      return equipment(self,...)
    end)end
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
    local result=pack(listen(self,...));if enabled()then install(self)end
    return unpack(result,1,result.n)
  end)
  local prior=A.install_market
  A.install_market=function(...)
    local result=prior and pack(prior(...))or{n=0}
    if enabled()then install(MainPlayerWorker)end
    return unpack(result,1,result.n)
  end
  if enabled()then install(MainPlayerWorker)end
end
-- END SAME-NOTICE OUTFIT REBUILD GUARD V86

-- BEGIN NEXT COHERENT CHARGE RESOURCE OWNER V90
-- One bounded owner replaces V32+V88, not another cache layered on them.
do
  local A=assert(g_LocalAdapter,'adapter required')
  local workers=setmetatable({},{__mode='k'})
  local scope,incoming,eventScope=nil,nil,nil
  local stats={starts=0,ends=0,loads=0,reused=0,coalesced=0,stale=0,changes={}}
  local function enabled()return A.is_compat_server()end
  local function pack(...)return{n=select('#',...),...}end
  local function n(v)return tonumber(v)or-1 end
  local function real(v)return v~=nil and not g_IsNull(v)end
  local function destroy(v)if real(v)then GameObject.Destroy(v)end end
  local function binding(w)
    return table.concat({n(g_MainRole.WeaponID),n(g_MainRole.WeaponTID),n(g_MainRole.SkillID),n(g_MainRole.RideID),n(g_MainRole.RideTID)},'/')
  end
  local function charging(w)return w and w.AttackChargeChecker and w.AttackChargeChecker:IsCharging()end
  local function record(kind,w,value)
    local src=incoming or{}
    if #stats.changes>=12 then table.remove(stats.changes,5)end
    stats.changes[#stats.changes+1]=table.concat({kind,n(g_MainRole.SkillID),n(w and w.weaponType),n(value),n(g_MainRole.ClientStatus),
      n(src.id),n(src.pid),n(src.objtype),n(eventScope)},':')
  end
  local function release(state)
    local item=state.slot;state.slot=nil
    if item then
      item.callback=nil
      if item.worker and item.worker.chargingEffectGo==item.go then item.worker.chargingEffectGo=nil end
      destroy(item.go);item.go=nil
    end
  end
  local function boneOf(callback)
    if not debug or type(debug.getupvalue)~='function'then return nil end
    for i=1,16 do
      local name,value=debug.getupvalue(callback,i)
      if not name then break end
      if name=='chargeEffectTrans'then return real(value)and value or nil end
    end
  end
  local function publish(state,item,owner,go,...)
    if state.slot~=item or not enabled()or not real(go)or owner~=item.worker or owner.go~=item.root or
      owner.curRole~=item.role or not real(owner.go)then destroy(go);stats.stale=stats.stale+1;return false end
    item.pending=false;item.go=go
    if item.binding~=binding(owner)or(item.bone and not real(item.bone))then release(state);stats.stale=stats.stale+1;return false end
    if item.epoch~=state.epoch or not charging(owner)or type(item.callback)~='function'then
      if item.cacheable then go:SetActive(false)else destroy(go);state.slot=nil end
      return false
    end
    go:SetActive(true)
    local result=pack(pcall(item.callback,owner,go,...))
    if not result[1]then release(state);error(result[2],0)end
    return unpack(result,2,result.n)
  end
  local nativeLoad=IronU.LuaLoadResource
  A.replace(IronU,'LuaLoadResource',function(path,target,callback,...)
    local context=scope
    if not enabled()or not context or context.worker~=target or type(callback)~='function'or type(path)~='string'or path==''
      or select('#',...)~=1 or select(1,...)~=false then return nativeLoad(path,target,callback,...)end
    local state=context.state;local bone=boneOf(callback);local key=binding(target)
    local item=state.slot
    if item and(not bone or not item.cacheable or item.binding~=key or item.path~=path or item.method~=context.method or
      item.bone~=bone or item.role~=target.curRole or item.root~=target.go)then release(state);item=nil end
    if not item then
      item={worker=target,root=target.go,role=target.curRole,binding=key,path=path,method=context.method,bone=bone,cacheable=bone~=nil}
      state.slot=item
    end
    item.epoch=context.epoch;item.callback=callback
    if item.cacheable and real(item.go)then
      stats.reused=stats.reused+1
      return publish(state,item,target,item.go)
    end
    if item.cacheable and item.pending then stats.coalesced=stats.coalesced+1;return end
    item.pending=true;stats.loads=stats.loads+1
    return nativeLoad(path,target,function(owner,go,...)
      return publish(state,item,owner,go,...)
    end,...)
  end)
  local function install(w)
    if not w or w.name~='MainPlayerWorker'or not w.AttackChargeChecker then return end
    local checker=w.AttackChargeChecker
    local before=workers[w]
    if before and before.checker==checker then return end
    if before then release(before)end
    local state={checker=checker,epoch=0,original={},wrappers={}};workers[w]=state
    for _,name in ipairs({'StartSkillCharge','StartEleMagicCharge','OnSnipeBowChargePhaseTwo'})do
      local previousMethod=w[name]
      local native=before and previousMethod==before.wrappers[name]and before.original[name]or previousMethod
      local method=name
      if type(native)=='function'then
        local wrapper=function(self,...)
          if not enabled()then return native(self,...)end
          state.epoch=state.epoch+1
          local old=scope;scope={worker=self,state=state,epoch=state.epoch,method=method}
          local result=pack(pcall(native,self,...));scope=old
          if not result[1]then error(result[2],0)end
          return unpack(result,2,result.n)
        end
        state.original[name]=native;state.wrappers[name]=wrapper
        A.replace(w,name,wrapper)
        -- The native checker stores a function VALUE, not a dynamic member
        -- lookup. Updating only w.StartSkillCharge left V88 unreachable and
        -- made V32's equality guard disable its own pool. Rebind only this
        -- exact previously stored callback; never replace a different skill.
        if checker._tarTable==w and(checker._chargeStart==previousMethod or checker._chargeStart==native)then A.replace(checker,'_chargeStart',wrapper)end
      end
    end
    local start=checker.StartCharge
    if type(start)=='function'then A.replace(checker,'StartCharge',function(self,...)
      if not enabled()then return start(self,...)end
      if self:IsCharging()then return end
      stats.starts=stats.starts+1;record('start',w,0)
      return start(self,...)
    end)end
    local ending=checker.EndCharge
    if type(ending)=='function'then A.replace(checker,'EndCharge',function(self,value,...)
      if not enabled()then return ending(self,value,...)end
      local was=self:IsCharging();local item=state.slot
      if item and item.cacheable and item.role==w.curRole and real(item.go)and w.chargingEffectGo==item.go then
        w.chargingEffectGo=nil;item.go:SetActive(false)
      end
      if was then stats.ends=stats.ends+1;record('end',w,value)end
      local result=pack(pcall(ending,self,value,...))
      if was and not self:IsCharging()then state.epoch=state.epoch+1;if state.slot then state.slot.callback=nil end end
      if not result[1]then release(state);error(result[2],0)end
      return unpack(result,2,result.n)
    end)end
    local delete=before and w.OnDestroy==before.wrappers.OnDestroy and before.original.OnDestroy or w.OnDestroy
    if type(delete)=='function'then
      local wrapper=function(self,...)
        release(state);state.epoch=state.epoch+1;return delete(self,...)
      end
      state.original.OnDestroy=delete;state.wrappers.OnDestroy=wrapper
      A.replace(w,'OnDestroy',wrapper)
    end
  end
  local listen=g_WorkerBase.StartListenLuaEvents
  A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)install(self);return listen(self,...)end)
  local priorEnable=A.enable_movement
  if type(priorEnable)=='function'then A.replace(A,'enable_movement',function(...)
    local values=pack(priorEnable(...));install(MainPlayerWorker);return unpack(values,1,values.n)
  end)end
  local priorInstall=A.install_market
  if type(priorInstall)=='function'then A.replace(A,'install_market',function(...)
    local values=pack(priorInstall(...));install(MainPlayerWorker);return unpack(values,1,values.n)
  end)end
  local function clear()for _,state in pairs(workers)do release(state);state.epoch=state.epoch+1 end;scope=nil end
  for _,name in ipairs({'reset','restore'})do
    local old=A[name]
    if type(old)=='function'then A.replace(A,name,function(...)clear();return old(...)end)end
  end
  for _,id in ipairs({7,8,9,24,31,104,114,128,183,191,203,206,419,617,424})do
    local native=g_MsgHandle[id];local mid=id
    if type(native)=='function'then A.replace(g_MsgHandle,id,function(message,...)
      if not enabled()or not charging(MainPlayerWorker)then return native(message,...)end
      local old=incoming;incoming={id=mid,pid=n(message and(message.pid or message.id)),objtype=n(message and(message.objtype or message.type))}
      local result=pack(pcall(native,message,...));incoming=old
      if not result[1]then error(result[2],0)end
      return unpack(result,2,result.n)
    end)end
  end
  local push=g_PushEvent
  A.replace(_G,'g_PushEvent',function(id,...)
    local ids=g_EventID
    if not enabled()or not charging(MainPlayerWorker)or not ids or(id~=ids.Event_EndCharge and id~=ids.Event_OnSkillChange)then return push(id,...)end
    local old=eventScope;eventScope=id
    local result=pack(pcall(push,id,...));eventScope=old
    if not result[1]then error(result[2],0)end
    return unpack(result,2,result.n)
  end)
  local drain=A.drainPathObservation86
  A.drainPathObservation86=function(...)
    local prefix=drain and drain(...)or''
    local text=string.format('v=90 kind=charge-resource-window utc=%s starts=%d ends=%d nativeLoads=%d cachedReuses=%d pendingCoalesced=%d staleDiscarded=%d transitions=%s fpsMeasured=false\n',
      os.date('!%Y-%m-%dT%H:%M:%SZ'),stats.starts,stats.ends,stats.loads,stats.reused,stats.coalesced,stats.stale,table.concat(stats.changes,'|'))
    stats.starts=0;stats.ends=0;stats.loads=0;stats.reused=0;stats.coalesced=0;stats.stale=0;stats.changes={}
    return prefix..text
  end
  A.chargeResources90=stats
  -- A replacement checker can be configured after the worker's listen/start
  -- callbacks. Observe that exact low-frequency native initialization edge,
  -- rather than recreating V32's recurring200ms install poll.
  if g_ChargeChecker and type(g_ChargeChecker.SetChargeFuncs)=='function'then
    local configure=g_ChargeChecker.SetChargeFuncs
    A.replace(g_ChargeChecker,'SetChargeFuncs',function(self,...)
      local result=pack(configure(self,...))
      if enabled()and self._tarTable and self._tarTable.name=='MainPlayerWorker'then install(self._tarTable)end
      return unpack(result,1,result.n)
    end)
  end
  install(MainPlayerWorker)
end
-- END NEXT COHERENT CHARGE RESOURCE OWNER V90


-- NEXT NATIVE TREASURE GUIDE V103
do
  local A=g_LocalAdapter
  local pointPath='assets/_resources/model/interaction/library/npc_xiaoji003.prefab'
  local digPath='assets/_resources/model/interaction/library/npc_xiaoji003_03.prefab'
  local active,epoch=nil,0
  local stats={shown=0,point=0,dig=0,finished=0,stale=0,failed=0,destroyed=0}
  local function pack(...)return{n=select('#',...),...}end
  local function null(value)return value==nil or(g_IsNull and g_IsNull(value))end
  local function enabled()
    return g_LocalAdapter==A and type(A.is_compat_server)=='function'and A.is_compat_server()
      and g_MainRole and g_MainRole.isRoleLogin and not g_MainRole.isSynchingPlayer
  end
  local function destroy(go)
    if not null(go)then GameObject.Destroy(go);stats.destroyed=stats.destroyed+1 end
  end
  local function release(state)
    if not state then return end
    for _,id in ipairs(state.timers)do if LuaTimer.Delete then LuaTimer.Delete(id)end end
    state.timers={};destroy(state.go);destroy(state.effect);state.go=nil;state.effect=nil
  end
  local function clear()
    epoch=epoch+1;local old=active;active=nil;release(old)
  end
  local function valid(state)
    return active==state and state.epoch==epoch and enabled()
      and tonumber(g_MainRole.PID)==state.pid and g_MainRole.Role==state.role
      and g_MainRole.MainRoleTrans==state.mainTrans
      and g_MainRole.LandID==state.land and g_MainRole.ThreadID==state.line
  end
  local fail
  local function later(state,ms,fn)
    local id=LuaTimer.Add(ms,function()
      if valid(state)then
        local ok,why=pcall(fn);if not ok then fail(state,tostring(why))end
      else stats.stale=stats.stale+1;if active==state then clear()end end
    end)
    state.timers[#state.timers+1]=id
  end
  local function send(kind,state)
    if not valid(state)or not g_msgfmt or type(g_msgfmt.mf_req_wanted_info)~='function'then return end
    local msg=g_msgfmt:mf_req_wanted_info()
    msg:set_playerpid(state.pid);msg:set_reqtype(kind)
    g_SendMsg(553,msg)
  end
  fail=function(state,why)
    stats.failed=stats.failed+1
    if active==state then clear()end
    if A.errors and #A.errors<64 then A.errors[#A.errors+1]='treasure-guide103: '..tostring(why)end
    if type(g_ShowError)=='function'then g_ShowError('咕大白动画未能播放：'..why..'。已消耗的对讲叽不会再扣，已确认宝藏会保留并自动恢复。')end
  end
  local function show(message)
    clear()
    local action=tonumber(message.action_param)
    local state={epoch=epoch,pid=tonumber(g_MainRole.PID),role=g_MainRole.Role,mainTrans=g_MainRole.MainRoleTrans,
      land=g_MainRole.LandID,line=g_MainRole.ThreadID,timers={},action=action,
      map=tonumber(g_TresureData_from_sever and g_TresureData_from_sever.treasure_map_id)}
    active=state;stats.shown=stats.shown+1
    later(state,20000,function()fail(state,'加载或动作等待超时')end)
    send(1030,state) -- current exact connection supports the restored callback
    local position=g_MainRole.MainRoleTrans.position
    position=g_ServerShiftPos(position.x,position.y,position.z)+g_MainRole.MainRoleTrans.forward*1.5
    IronU.LuaLoadResource('Assets/_RESOURCES/EFFECT/owlman_Effect.prefab',state,function(owner,go)
      -- LuaLoadResource gives an owned instance; discard a late one. The
      -- model loader below gives a shared prefab and must NOT destroy it.
      if not valid(state)then destroy(go);stats.stale=stats.stale+1;return end
      if null(go)then return end
      state.effect=go
      local at=g_ClientShiftPos(position.x,position.y,position.z)
      local hit=LuaPhysics.Raycast_Detail(at+Vector3.up*10,Vector3.down,100,g_LayerMask.BaseBlockMask)
      if hit then at.y=hit.point.y end
      go.transform.position=at
      later(state,3000,function()destroy(state.effect);state.effect=nil end)
    end,false)
    later(state,2000,function()
      IronU.LuaLoadObject(message.model,state,function(owner,prefab)
        if not valid(state)then stats.stale=stats.stale+1;return end
        if null(prefab)then fail(state,'向导模型缺失');return end
        local go=GameObject.Instantiate(prefab);state.go=go
        local at=g_ClientShiftPos(tonumber(message.pos_x)/10,tonumber(message.pos_y)/10,tonumber(message.pos_z)/10)
        local hit=LuaPhysics.Raycast_Detail(at+Vector3.up*10,Vector3.down,100,g_LayerMask.BaseBlockMask)
        if hit then at.y=hit.point.y end
        go.transform.position=at
        go.transform.eulerAngles=Vector3(tonumber(message.orientation_x)/10,tonumber(message.orientation_y)/10,tonumber(message.orientation_z)/10)
        go.transform.localScale=Vector3(tonumber(message.scale_x),tonumber(message.scale_y),tonumber(message.scale_z))
        go.name='咕大白'
        local animator=go:GetComponent(Animator)
        if null(animator)or null(animator.runtimeAnimatorController)then fail(state,'原版动作控制器缺失');return end
        -- V108: the shipped override maps EVERY state (even default Idle)
        -- to the same point/dig clip. Letting Idle start, then triggering
        -- SimpleAction again, visibly restarts it; returning to Idle repeats
        -- it a third time. Enter the verified original full state before its
        -- first update and retire the owned model after ONE complete clip.
        -- This is an Animator state path, not a guessed clip name.
        animator:Play(action==4 and 'Base Layer.SimpleAction.Action4' or 'Base Layer.SimpleAction.Action2',0,0)
          if action==4 then
            stats.dig=stats.dig+1
            later(state,3501,function()destroy(state.go);state.go=nil end)
            -- Keep the already shipped server's6551ms publication fence:
            -- 2000ms entrance +4551ms from this model's creation. Finishing
            -- the visual does NOT publish a treasure early or grant loot.
            later(state,4551,function()
              stats.finished=stats.finished+1
              send(1031,state)
              later(state,250,function()send(1031,state)end)
              later(state,750,function()send(1031,state)end)
              later(state,1200,function()if active==state then clear()end end)
            end)
          else
            stats.point=stats.point+1
            -- Original zhiyin8.033333778s, then remove BEFORE the override
            -- controller returns to its identically overridden Idle clip.
            later(state,8034,function()stats.finished=stats.finished+1;if active==state then clear()end end)
          end
      end,false)
    end)
  end
  local function install()
    if A.treasureGuideReceiver103 or not g_MsgHandle or type(g_MsgHandle[438])~='function'then return end
    local native=g_MsgHandle[438]
    A.replace(g_MsgHandle,438,function(message,...)
      local model=message and string.lower(tostring(message.model or''))or''
      local action=message and tonumber(message.action_param)
      local tagged=message and message.action_type=='SimpleAction'and message.action_text=='ActionParam'
        and((action==2 and model==pointPath)or(action==4 and model==digPath))
      if not tagged or not enabled()or tonumber(message.pid)~=tonumber(g_MainRole.PID)then return native(message,...)end
      show(message)
    end)
    local map=g_MsgHandle[427]
    if type(map)=='function'then A.replace(g_MsgHandle,427,function(message,...)
      if active and active.map and tonumber(message and message.treasure_map_id)~=active.map then clear()end
      return map(message,...)
    end)end
    local entry=g_MsgHandle[7]
    if type(entry)=='function'then A.replace(g_MsgHandle,7,function(message,...)
      if tonumber(message and message.isupdate)==0 then clear()end
      return entry(message,...)
    end,entry)end
    A.treasureGuideReceiver103=true
  end
  for _,name in ipairs({'reset','restore'})do
    local old=A[name]
    if type(old)=='function'then A.replace(A,name,function(...)clear();return old(...)end)end
  end
  for _,name in ipairs({'install_market','enable_movement'})do
    local old=A[name]
    if type(old)=='function'then A.replace(A,name,function(...)
      local values=pack(old(...));install();return unpack(values,1,values.n)
    end)end
  end
  local drain=A.drainPathObservation86
  A.drainPathObservation86=function(...)
    local prefix=drain and drain(...)or''
    local text=string.format('v=108 kind=treasure-guide shown=%d point=%d dig=%d finished=%d stale=%d failed=%d destroyed=%d active=%s singleOriginalClip=true realAnimationAssetsVerified=true fpsMeasured=false\n',
      stats.shown,stats.point,stats.dig,stats.finished,stats.stale,stats.failed,stats.destroyed,tostring(active~=nil))
    return prefix..text
  end
  A.treasureGuide103={clear=clear,stats=stats}
  install()
end
-- END NEXT NATIVE TREASURE GUIDE V103


-- BEGIN BOUNDED HOOK DIAGNOSTICS V105
do
  local A=g_LocalAdapter
  local drain=A.drainPathObservation86
  A.drainPathObservation86=function(...)
    local text=drain and drain(...)or''
    local graph={}
    if g_MsgHandle then for _,id in ipairs({7,9,24,31,106})do
      graph[#graph+1]=tostring(id)..':'..A.hook_depth105(g_MsgHandle[id])
    end end
    local s=A.hookComposition105
    return text..string.format('v=105 kind=hook-composition linked=%d retainedRestoreRecords=%d knownDepths=%s registrationOnly=true fpsMeasured=false\n',
      s.linked,#A.saved,table.concat(graph,','))
  end
end
-- END BOUNDED HOOK DIAGNOSTICS V105

-- BEGIN MOUNTED CHARGE AND LOAD OWNER V107
do
  local A=assert(g_LocalAdapter,'adapter required')
  local unpack=unpack
  local function pack(...)return{n=select('#',...),...}end
  local function real(o)return o~=nil and not g_IsNull(o)end
  local function now()return tonumber(Time.realtimeSinceStartup)or 0 end
  local function localRole(owner)
    return A.is_compat_server()and g_MainRole and g_MainRole.isRoleLogin and not g_MainRole.isSynchingPlayer
      and owner and tonumber(owner.pid)==tonumber(g_MainRole.PID)
  end
  local rows=setmetatable({},{__mode='k'})
  local stats={transitions=0,restoreScansSaved=0,shaderFindsSaved=0,init=0,modelLoads=0,coalesced=0,stale=0,deferred=0,
    callbackMax=0,transparencyMax=0,initMax=0,fallbacks=0,forcedDisposals=0,slow={}}
-- BEGIN SLUA STATIC METHOD BINDING V107
local function bindUnityStatic107(object,key,wrapper,expected)
  if type(expected)~='function'or type(wrapper)~='function'then return false,'unsupported-method'end
  local kind=type(object)
  if kind=='table'and rawget(object,key)==expected then
    -- Ordinary Lua/static table: no SLua property setter is involved.
    A.link_hook105(wrapper,expected)
    A.saved[#A.saved+1]={t=object,k=key,v=rawget(object,key)}
    rawset(object,key,wrapper);return true,'table-method'
  end
  if kind~='userdata'and kind~='table'then return false,'unsupported-static-type'end
  local ok,mt=pcall(getmetatable,object)
  if not ok or type(mt)~='table'then return false,'protected-static-metatable'end
  local current=mt
  for depth=1,32 do
    local registered=rawget(current,key)
    if registered~=nil then
      -- SLua __newindex assumes h={getter,setter}; a method h is actually a
      -- function. Never assign object[key]=wrapper (h[2] throws at temp12).
      -- Shadow only the EXACT registered method on this class's own table,
      -- not its shared UnityEngine.Object parent or a property descriptor.
      if type(registered)~='function'or registered~=expected then return false,'method-descriptor-mismatch'end
      local got,visible=pcall(function()return object[key]end)
      if not got or visible~=expected then return false,'method-lookup-mismatch'end
      A.link_hook105(wrapper,expected)
      A.saved[#A.saved+1]={t=mt,k=key,v=rawget(mt,key)}
      rawset(mt,key,wrapper)
      return true,'slua-class-method'
    end
    current=rawget(current,'__parent')
    if type(current)~='table'then return false,'method-registration-absent'end
  end
  return false,'static-parent-budget'
end
-- END SLUA STATIC METHOD BINDING V107

  local shaderCache=nil
  local function observe(kind,at,owner)
    local elapsed=math.max(0,(now()-at)*1000)
    local key=kind..'Max';stats[key]=math.max(stats[key]or 0,elapsed)
    if elapsed>=8 and #stats.slow<8 then stats.slow[#stats.slow+1]=string.format('%s:%.2f:%s',kind,elapsed,tostring(owner and owner.rideID or-1))end
  end
  local function state(owner)
    local row=rows[owner]
    if not row then row={};rows[owner]=row end
    return row
  end
  local function shader106()
    if real(shaderCache)then stats.shaderFindsSaved=stats.shaderFindsSaved+1;return shaderCache end
    local value=Shader.Find('sm/character_alphablend')
    if real(value)then shaderCache=value end
    return value
  end
  local function renderers106(owner,transparent)
    local row=state(owner)
    if not transparent and row.materialModel==owner.rideModel and row.materialGo==owner.go
      and row.renderers and type(owner.cachedRideMaterials)=='table'and type(owner.normalRideShaders)=='table'then
      -- Restore only the START's own materials, in original renderer order.
      -- Do not rescan all mount bones on every cancel; ignore a renderer which
      -- has since been destroyed/reparented to another owner/model.
      local valid={Length=0};local ok=true
      for i=1,row.renderers.Length do
        local renderer=row.renderers[i]
        if real(renderer)then
          local succeeded,belongs=pcall(function()
            local tr,root=renderer.transform,owner.rideModel.transform
            return tr==root or tr:IsChildOf(root)
          end)
          if not succeeded then stats.fallbacks=stats.fallbacks+1;ok=false;break end
          if belongs then valid.Length=valid.Length+1;valid[valid.Length]=renderer end
        end
      end
      if ok then stats.restoreScansSaved=stats.restoreScansSaved+1;return valid end
    end
    local list=owner.rideModel:GetComponentsInChildren(SkinnedMeshRenderer)
    if transparent then row.materialModel=owner.rideModel;row.materialGo=owner.go;row.renderers=list end
    return list
  end
  local l_IsNull=g_IsNull
  -- Exact native TransparentRide body from the actual105 PC/APK assets,
  -- except its renderer-query and Shader.Find sites route to the bounded
  -- helpers above. All flags, side-effects, materials and shader writes stay.
local function transparency106(self,bTrans)
	self:FadeBeiShi(bTrans) -- 可以在这里同时处理背饰。
	self:OnCharge_optRideEffect(bTrans) --处理春节坐骑特效
	if l_IsNull(self.rideModel) or bTrans == (self.isTransparentRide or false) then
		return
	end
	self.isTransparentRide = bTrans

	self:FadeExtra(bTrans)

	local renders = renderers106(self,bTrans)
	if not renders then
		return
	end
	if (bTrans) then
		local transShader = shader106()
		self.normalRideShaders = {}
		self.cachedRideMaterials = {} -- materials 只实例化一次，后续读写走缓存
		local alpha = g_RideBowChargeAlpha[self.rideID] or 0.4
		for i = 1, renders.Length do
			local render = renders[i]
			if render then
				local mats = render.materials
				self.cachedRideMaterials[render] = mats
				self.normalRideShaders[render] = {}
				for j = 1, mats.Length do
					local mat = mats[j]
					self.normalRideShaders[render][j] = mat.shader
					mat.shader = transShader
					mat:SetFloat("_Alpha", alpha)
				end
			end
		end
	else
		if not self.normalRideShaders or not self.cachedRideMaterials then
			self.normalRideShaders = nil
			self.cachedRideMaterials = nil
			return
		end
		for i = 1, renders.Length do
			local render = renders[i]
			local mats = self.cachedRideMaterials[render]
			local normalRideShaders = self.normalRideShaders[render]
			if render and mats and normalRideShaders then
				for j = 1, mats.Length do
					mats[j].shader = normalRideShaders[j]
				end
			end
		end
		self.normalRideShaders = nil
		self.cachedRideMaterials = nil
	end
end

-- 针对帝皇战龙的拉弓特定处理。

  local initScope=nil
  local destroyScope=nil
  local originalDestroy=GameObject.Destroy
  local originalImmediate=GameObject.DestroyImmediate
  local function disposeOwned(go,owner)
    if not real(go)then return end
    -- The native callback's returned GO is an owned instance, never a prefab.
    -- Disable colliders/visuals now; let Unity dispose it at end-of-frame.
    local ok=pcall(function()go:SetActive(false)end)
    if not ok then stats.fallbacks=stats.fallbacks+1;return originalImmediate(go)end
    stats.deferred=stats.deferred+1
    if owner then state(owner).deferredModel=go end
    return originalDestroy(go)
  end
  local function flushDeferred(row)
    local go=row.deferredModel;row.deferredModel=nil
    if real(go)then
      -- A same-frame remount must finish old OnDestroy callbacks BEFORE a new
      -- ride is installed. No old-model callback may tear down a new owner.
      stats.forcedDisposals=stats.forcedDisposals+1;return originalImmediate(go)
    end
  end
  local function invalidate(owner)
    local row=rows[owner]
    if row then flushDeferred(row);row.pending=nil;row.renderers=nil;row.materialModel=nil;row.materialGo=nil end
  end
  local function clear()
    for _,row in pairs(rows)do flushDeferred(row);row.pending=nil;row.renderers=nil;row.materialModel=nil;row.materialGo=nil end
    shaderCache=nil
  end
  local function ticketValid(ticket,owner)
    return localRole(owner)and rows[owner]and rows[owner].pending==ticket and owner.pid==ticket.pid
      and owner.transform==ticket.root and owner.go==ticket.go and g_MainRole.Role==ticket.roleRef[1]
      and g_MainRole.LandID==ticket.land and g_MainRole.ThreadID==ticket.line and g_MainRole.MainRoleTrans==ticket.mainTrans
      and tonumber(owner.rideID)==ticket.template and owner.useSimpleMode==ticket.simple
  end
  local function argumentsEqual(a,b)
    if a.n~=b.n then return false end
    for i=1,a.n do if a[i]~=b[i]then return false end end
    return true
  end
  local loader=IronU.LuaLoadResource
  A.replace(IronU,'LuaLoadResource',function(path,owner,callback,...)
    local scope=initScope
    if not scope or scope.owner~=owner or type(callback)~='function'or not localRole(owner)
      or type(path)~='string'or tonumber(owner.rideID)~=scope.template then return loader(path,owner,callback,...)end
    -- A native InitRide may synchronously dispose the previous model/effects.
    -- Only its exact authored primary model path is eligible for coalescing.
    local ok,expected=pcall(function()
      local npc=g_MainRole.GetNpcTidByPetTid(scope.template)
      local data=g_data.find_npc(npc)
      return data and data:modelPath(g_share.Move_Status_None)
    end)
    if not ok or expected~=path then stats.fallbacks=stats.fallbacks+1;return loader(path,owner,callback,...)end
    local row=state(owner);local tail=pack(...);local pending=row.pending
    if pending and ticketValid(pending,owner)and pending.path==path and pending.ignore==scope.ignore
      and now()-pending.created<=15 and argumentsEqual(pending.tail,tail)then
      pending.callback=callback -- latest authored closure, not the first stale one
      stats.coalesced=stats.coalesced+1
      local values=pending.returns or{n=0};return unpack(values,1,values.n)
    end
    local ticket={pid=owner.pid,root=owner.transform,go=owner.go,roleRef=setmetatable({g_MainRole.Role},{__mode='v'}),created=now(),template=scope.template,
      land=g_MainRole.LandID,line=g_MainRole.ThreadID,mainTrans=g_MainRole.MainRoleTrans,
      path=path,ignore=scope.ignore,simple=owner.useSimpleMode,tail=tail,callback=callback}
    row.pending=ticket;stats.modelLoads=stats.modelLoads+1
    local function loaded(target,go,...)
      if target~=owner or not ticketValid(ticket,owner)then
        if row.pending==ticket then row.pending=nil end
        stats.stale=stats.stale+1;disposeOwned(go);return
      end
      ticket.delivering=true
      flushDeferred(row)
      row.renderers=nil;row.materialModel=nil;row.materialGo=nil
      local outer=destroyScope;destroyScope={owner=owner,old=owner.rideModel,allowDeferred=false}
      local at=now();local values=pack(pcall(ticket.callback,target,go,...))
      ticket.delivering=false;if row.pending==ticket then row.pending=nil end
      destroyScope=outer;observe('callback',at,owner)
      if not values[1]then error(values[2],0)end
      return unpack(values,2,values.n)
    end
    local values=pack(pcall(loader,path,owner,loaded,...))
    if not values[1]then if row.pending==ticket then row.pending=nil end;error(values[2],0)end
    ticket.returns={n=values.n-1};for i=2,values.n do ticket.returns[i-1]=values[i]end
    return unpack(values,2,values.n)
  end,loader)
  local immediate=GameObject.DestroyImmediate
  local bound107,bindingKind107=bindUnityStatic107(GameObject,'DestroyImmediate',function(go,...)
    local scope=destroyScope
    local count=select('#',...);local allowAssets=select(1,...)
    if scope and scope.allowDeferred and localRole(scope.owner)and real(go)and go==scope.old and go~=scope.owner.go
      and(count==0 or count==1 and allowAssets==false)then return disposeOwned(go,scope.owner)end
    return immediate(go,...)
  end,immediate)
  stats.staticBinding107=bindingKind107
  A.unityStaticBinding107={bound=bound107,kind=bindingKind107}
  if not bound107 then
    -- Unknown/protected SLua types retain native synchronous destruction;
    -- never break login or guess a setter/property registration.
    stats.fallbacks=stats.fallbacks+1
    if A.errors and #A.errors<64 then A.errors[#A.errors+1]='unity-static107: '..bindingKind107 end
  end
  local installed=setmetatable({},{__mode='k'})
  local function install()
    local cls=g_OtherRole
    if not cls or installed[cls]or type(cls.InitRide)~='function'or type(cls.TransparentRide)~='function'then return end
    installed[cls]=true
    local transparency=cls.TransparentRide
    A.replace(cls,'TransparentRide',function(self,value,...)
      if not localRole(self)or type(value)~='boolean'then return transparency(self,value,...)end
      local at=now();local values=pack(pcall(transparency106,self,value))
      observe('transparency',at,self);stats.transitions=stats.transitions+1
      if not value then local row=rows[self];if row then row.renderers=nil;row.materialModel=nil;row.materialGo=nil end end
      if not values[1]then error(values[2],0)end
      return unpack(values,2,values.n)
    end,transparency)
    local init=cls.InitRide
    A.replace(cls,'InitRide',function(self,template,ignore,...)
      if not localRole(self)then return init(self,template,ignore,...)end
      local id=tonumber(template);local row=state(self);local pending=row.pending
      flushDeferred(row)
      if pending and(id~=pending.template or self.transform~=pending.root or self.go~=pending.go
        or g_MainRole.Role~=pending.roleRef[1] or self.useSimpleMode~=pending.simple)then row.pending=nil end
      row.renderers=nil;row.materialModel=nil;row.materialGo=nil
      local priorInit,priorDestroy=initScope,destroyScope
      initScope=id and id>0 and{owner=self,template=id,ignore=not not ignore}or nil
      destroyScope={owner=self,old=self.rideModel,allowDeferred=id~=nil and id<=0}
      local at=now();stats.init=stats.init+1
      local values=pack(pcall(init,self,template,ignore,...))
      initScope=priorInit;destroyScope=priorDestroy;observe('init',at,self)
      if not values[1]then error(values[2],0)end
      return unpack(values,2,values.n)
    end,init)
    local delete=cls.Delete
    if type(delete)=='function'then A.replace(cls,'Delete',function(self,...)
      invalidate(self);return delete(self,...)
    end,delete)end
  end
  for _,name in ipairs({'reset','restore'})do
    local native=A[name]
    if type(native)=='function'then A.replace(A,name,function(...)clear();return native(...)end,native)end
  end
  local poll=A.install_market
  A.replace(A,'install_market',function(...)
    local values=poll and pack(poll(...))or{n=0};install();return unpack(values,1,values.n)
  end,poll)
  local drain=A.drainPathObservation86
  A.drainPathObservation86=function(...)
    local text=drain and drain(...)or''
    local line=string.format('v=107 kind=mounted-charge transparencyCallsTotal=%d restoreScansSavedTotal=%d shaderFindsSavedTotal=%d rideInitTotal=%d nativeRideLoadsTotal=%d pendingCoalescedTotal=%d staleDiscardedTotal=%d deferredOwnedDestroysTotal=%d transparencyMaxMs=%.2f rideInitMaxMs=%.2f rideCallbackMaxMs=%.2f fallbacksTotal=%d forcedSameFrameDisposalsTotal=%d staticBinding=%s slow=%s gpuMeasured=false\n',
      stats.transitions,stats.restoreScansSaved,stats.shaderFindsSaved,stats.init,stats.modelLoads,stats.coalesced,stats.stale,stats.deferred,
      stats.transparencyMax,stats.initMax,stats.callbackMax,stats.fallbacks,stats.forcedDisposals,tostring(stats.staticBinding107),table.concat(stats.slow,'|'))
    stats.transparencyMax=0;stats.initMax=0;stats.callbackMax=0;stats.slow={}
    return text..line
  end
  A.mountedCharge106={stats=stats,clear=clear}
  install()
end
-- END MOUNTED CHARGE AND LOAD OWNER V107


-- BEGIN CANONICAL BAG COUNTS AND MATERIAL EVENTS V114
-- Same authoritative slot accounting as109. Reuse snapshots and coalesce only
-- dependent UI redraws; native bag mutation and ItemCount remain synchronous.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local S={slots={},totals={},grids=nil,depth=0,fullScans=0,touched=0,queries=0,corrections=0,refreshes=0,errors=0,
    pending={},timer=-1,queued=0,coalesced=0,slotAllocations=0}
  local function enabled()
    return A.is_compat_server()and(not g_ModSurvive or(tonumber(g_ModSurvive.survivetid)or 0)<=0)
      and g_ModProp and type(g_ModProp.Grids)=='table'and type(g_ModProp.Counts)=='table'
  end
  local function special(tid)return g_ClientAttribItem and g_ClientAttribItem[tid]end
  local function value(item)
    if not item then return end
    local tid,count=tonumber(item.tid),tonumber(item.count)
    if tid and tid>0 and count and count>=0 then return tid,count end
  end
  local function normalize(tid,changed)
    if not tid or special(tid)then return end
    local count=S.totals[tid]or 0
    if g_ModProp.Counts[tid]~=count then
      g_ModProp.Counts[tid]=count;S.corrections=S.corrections+1
      if changed then changed[tid]=true end
    end
  end
  local function rebuild(changed)
    local previous=S.totals
    S.grids=g_ModProp.Grids;S.slots={};S.totals={};S.fullScans=S.fullScans+1
    for id,item in pairs(S.grids)do
      local tid,count=value(item)
      if tid then S.slots[id]={tid=tid,count=count};S.slotAllocations=S.slotAllocations+1;S.totals[tid]=(S.totals[tid]or 0)+count end
    end
    if changed then
      for tid,count in pairs(previous)do if count~=(S.totals[tid]or 0)then changed[tid]=true end end
      for tid,count in pairs(S.totals)do if count~=(previous[tid]or 0)then changed[tid]=true end end
    end
    for tid in pairs(g_ModProp.Counts)do normalize(tid,changed)end
    for tid in pairs(S.totals)do normalize(tid,changed)end
  end
  local function ensure()if S.grids~=g_ModProp.Grids then rebuild()end end
  local function sync(id,changed)
    local old=S.slots[id];local tid,count=value(g_ModProp.Grids[id]);S.touched=S.touched+1
    if old and old.tid==tid and old.count==count then return end
    if old then S.totals[old.tid]=(S.totals[old.tid]or 0)-old.count;changed[old.tid]=true end
    if tid then
      if not old then old={};S.slotAllocations=S.slotAllocations+1 end
      old.tid=tid;old.count=count;S.slots[id]=old
      S.totals[tid]=(S.totals[tid]or 0)+count;changed[tid]=true
    else S.slots[id]=nil end
  end
  local nativeCount=g_ModProp.ItemCount
  A.replace(g_ModProp,'ItemCount',function(tid,...)
    if not enabled()or S.depth>0 or special(tid)then return nativeCount(tid,...)end
    ensure();S.queries=S.queries+1;normalize(tid);return S.totals[tid]or 0
  end,nativeCount)
  local eachCount=g_ModProp.ForeachItemCount
  if type(eachCount)=='function'then A.replace(g_ModProp,'ForeachItemCount',function(callback,...)
    if enabled()and S.depth==0 then ensure();for tid in pairs(g_ModProp.Counts)do normalize(tid)end end
    return eachCount(callback,...)
  end,eachCount)end
  local function active(worker)
    local go=worker and worker.go
    return go and(not g_IsNull or not g_IsNull(go))and go.activeInHierarchy~=false
  end
  local function refresh(changed)
    if next(changed)==nil then return end
    for _,name in ipairs({'EngramTypeWorker','EngramTypeWorker2'})do
      local worker=_G[name]
      if active(worker)and type(worker.UpdateMaterialCount)=='function'then
        for tid in pairs(worker.materialInfos or{})do if changed[tid]then
          local ok=pcall(worker.UpdateMaterialCount,worker)
          if ok then S.refreshes=S.refreshes+1 else S.errors=S.errors+1 end;break
        end end
      end
    end
    local worker=RepairWorker
    if active(worker)and type(worker.ShowItemInfo)=='function'and type(g_ModProp.GetItem)=='function'then
      local item=g_ModProp.GetItem(worker.itemid,true);local data=item and g_data.find_item(item.tid)
      for _,cost in ipairs(data and data.repair_cost or{})do if changed[cost[1]]then
        local ok=pcall(worker.ShowItemInfo,worker,worker.itemid)
        if ok then S.refreshes=S.refreshes+1 else S.errors=S.errors+1 end;break
      end end
    end
  end
  local function flush()
    S.timer=-1
    local pending=S.pending;S.pending={}
    if enabled()then refresh(pending)end
  end
  local function queue(changed)
    if next(changed)==nil then return end
    for tid in pairs(changed)do S.pending[tid]=true end
    if S.timer~=-1 then S.coalesced=S.coalesced+1;return end
    S.queued=S.queued+1;S.timer=LuaTimer.Add(1,flush)
  end
  local receive=g_MsgHandle[104]
  if type(receive)=='function'then A.replace(g_MsgHandle,104,function(message,...)
    if not enabled()then S.grids=nil;return receive(message,...)end
    S.depth=S.depth+1;local ok,result=pcall(receive,message,...);S.depth=S.depth-1
    if not ok then S.grids=nil;error(result,0)end
    if result~=false then
      local changed={}
      if not message or message.isupdate~=1 or S.grids~=g_ModProp.Grids then rebuild(changed)
      else
        for _,grid in ipairs(message.grids or{})do sync(grid.itemid,changed)end
        for _,id in ipairs(message.dels or{})do sync(id,changed)end
        for tid in pairs(changed)do normalize(tid,changed)end
        for _,entry in ipairs(message.changes or{})do normalize(entry.id,changed)end
        for _,entry in ipairs(message.equipchanges or{})do normalize(entry.id,changed)end
      end
      queue(changed)
    end
    return result
  end,receive)end
  local drain=A.drainPathObservation86
  A.drainPathObservation86=function(...)
    return(drain and drain(...)or'')..string.format('v=114 kind=inventory-count fullScansTotal=%d touchedSlotsTotal=%d queriesTotal=%d correctionsTotal=%d materialRefreshesTotal=%d refreshErrorsTotal=%d uiQueuedTotal=%d uiCoalescedTotal=%d slotAllocationsTotal=%d framePolling=false\n',
      S.fullScans,S.touched,S.queries,S.corrections,S.refreshes,S.errors,S.queued,S.coalesced,S.slotAllocations)
  end
  A.inventoryCounts109=S;A.inventoryCounts114=S
end
-- END CANONICAL BAG COUNTS AND MATERIAL EVENTS V114

-- BEGIN NATIVE COOKING OUTPUT RECEIVER V119
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local S={received=0,paints=0,empty=0,claims=0,ignored=0,unchanged=0,bindings=0,hiddenMode=0,claimWhileProducing=0}
  local state=setmetatable({},{__mode='k'})
  local function enabled()return A.is_compat_server()end
  local function real(go)return go and(not g_IsNull or not g_IsNull(go))end
  local function active(worker)return worker and real(worker.go)and worker.go.activeInHierarchy~=false end
  local function outputMode(worker)
    if not active(worker)or worker.name~='CookingWorker'then return false end
    -- Quick production owns this output pocket. AutoCooking has its own355
    -- queue and recipe description; it must never inherit a quick output icon
    -- or its click handler merely because it points at a same-named child.
    if active(AutoCookingWorker)then return false end
    local box=worker:Find('BoxItemsBg')
    return real(box)and box.activeInHierarchy~=false
  end
  local function cancelPress(worker,view)
    worker.ispress=false
    if view.timer and view.timer~=-1 then LuaTimer.Delete(view.timer);view.timer=-1;worker.timeid=-1 end
  end
  local function viewFor(worker,row)
    local cell=worker.makecell;if not real(cell)then return end
    local view=row.view
    if view and view.go==worker.go and view.pid==worker.pid and view.cell==cell then return view end
    if view then cancelPress(worker,view)end
    view={go=worker.go,pid=worker.pid,cell=cell,sprite=cell:GetComponent(UISprite),
      icon=cell.transform:Find('iconSprite').gameObject:GetComponent(UISprite),
      count=cell.transform:Find('countLabel').gameObject:GetComponent(UILabel),timer=-1}
    row.view=view;S.bindings=S.bindings+1
    local function current()
      return enabled()and outputMode(worker)and worker.go==view.go and worker.pid==view.pid and worker.makecell==view.cell and state[worker]==row
    end
    worker:SetOnClick(cell,function()
      if not current()then return end
      local item=worker.makeitem
      if not item or not row.items[item.itemid]then return end
      -- Only185-confirmed stored output is claimable. These two native flags
      -- describe local timers/queued follow-up cooking, not the server pocket.
      -- In particular a stale batch flag must not make real finished food
      -- unclaimable until the worker is destroyed/reopened. Server op9 still
      -- checks current item, ownership, count, range and the original transaction.
      if worker.isProducing or worker.isPorducAll then S.claimWhileProducing=S.claimWhileProducing+1 end
      local opt=g_share.NpcCommand_Outitem;local optid=g_CheckOptIDByOpt(worker.tid,opt)
      S.claims=S.claims+1;g_SendNpcOptMsg(view.pid,opt,optid,item.itemid)
    end)
    if type(worker.SetOnUIEvent)=='function'then worker:SetOnUIEvent(cell,'onPress',function(_,pressed)
      cancelPress(worker,view)
      if not pressed or not current()or not worker.makeitem or not worker.makeitem.tid then return end
      worker.ispress=true
      view.timer=LuaTimer.Add(1000,function()
        view.timer=-1;worker.timeid=-1
        if current()and worker.ispress and worker.makeitem and row.items[worker.makeitem.itemid]then
          IronU.StartWorker('ItemTipsWorker',g_Item.new(worker.makeitem))
        end
      end)
      worker.timeid=view.timer
    end)end
    return view
  end
  local function paint(worker,row)
    if not outputMode(worker)then S.hiddenMode=S.hiddenMode+1;return end
    local view=viewFor(worker,row);if not view then return end
    local chosen=nil
    for _,grid in pairs(row.items)do
      if tonumber(grid.tid)and tonumber(grid.tid)>0 and tonumber(grid.count)and tonumber(grid.count)>0 and
        (not chosen or tonumber(grid.itemid)<tonumber(chosen.itemid))then chosen=grid end
    end
    worker.makeitem=chosen or row.empty;worker.maketid=chosen and chosen.tid or-1;worker.makecount=chosen and chosen.count or 0
    local id,tid,count=chosen and chosen.itemid,chosen and chosen.tid,chosen and chosen.count
    if view.painted and view.id==id and view.tid==tid and view.quantity==count and view.cell.activeSelf==(chosen~=nil)then S.unchanged=S.unchanged+1;return end
    S.paints=S.paints+1;view.painted=true;view.id=id;view.tid=tid;view.quantity=count
    if not chosen then cancelPress(worker,view);view.cell:SetActive(false);S.empty=S.empty+1;return end
    local data=g_data.find_item(tid);if not data then view.cell:SetActive(false);view.painted=false;return end
    view.cell:SetActive(true)
    view.sprite.spriteName=g_GetQualityFrame(data.quality);view.icon.spriteName=data.icon;view.count.text=tostring(count)
  end
  local function receive(worker,message)
    if not active(worker)or worker.name~='CookingWorker'or tonumber(worker.pid)~=tonumber(message.pid)then return end
    if type(worker.SynchNpcItems)=='function'or tonumber(message.type or 0)~=0 then return end
    if message.errorid and message.errorid~=g_share.Error_OK then return end
    local row=state[worker]
    if not row or row.go~=worker.go or row.pid~=worker.pid then
      if row and row.view then cancelPress(worker,row.view)end
      row={go=worker.go,pid=worker.pid,items={},empty={}};state[worker]=row
    elseif message.isupdate~=1 then row.items={}end
    for _,id in ipairs(message.dels or{})do row.items[id]=nil end
    for _,grid in ipairs(message.grids or{})do if tonumber(grid.itemid)and tonumber(grid.itemid)>0 then row.items[grid.itemid]=grid end end
    S.received=S.received+1;paint(worker,row)
  end
  local binding=nil
  local function install()
    if not g_MsgHandle then return end
    local current=g_MsgHandle[185]
    if binding and(type(A.hook_contains105)=='function'and A.hook_contains105(current,binding)or current==binding)then return end
    local previous=current
    local wrapper=function(message,...)
      local result=type(previous)=='function'and previous(message,...)or nil
      if result==false then return false end
      if enabled()and type(message)=='table'then local value=type(result)=='table'and result or message;receive(CookingWorker,value)end
      return result
    end
    binding=wrapper;A.replace(g_MsgHandle,185,wrapper,previous)
  end
  local old=A.install_market
  A.replace(A,'install_market',function(...)
    install();if old then return old(...)end
  end,old)
  local drain=A.drainPathObservation86
  A.drainPathObservation86=function(...)
    return(drain and drain(...)or'')..string.format('v=119 kind=cooking-output receivedTotal=%d paintsTotal=%d clearedTotal=%d claimRequestsTotal=%d unchangedPaintsSkippedTotal=%d uiBindingsTotal=%d hiddenModesNotPaintedTotal=%d confirmedOutputClaimsDuringNativeBatchTotal=%d nativeAuthority=true backgroundQueueOwnsItsOwnView=true\n',S.received,S.paints,S.empty,S.claims,S.unchanged,S.bindings,S.hiddenMode,S.claimWhileProducing)
  end
  A.cookingOutput110={stats=S,install=install};A.cookingOutput114=A.cookingOutput110
  install()
end
-- END NATIVE COOKING OUTPUT RECEIVER V119

-- BEGIN COMPLETE PACKET AND FRAME GAP ATTRIBUTION V111
-- Completes measurement around109/110 without changing their gameplay/UI work.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local bindings={}
  local S={rows={},gaps={},failures=0}
  local function now()return tonumber(Time.realtimeSinceStartup)or 0 end
  local function enabled()return A.is_compat_server()end
  local function safe(fn)
    local ok,value=pcall(fn)
    if ok and(type(value)=='number'or type(value)=='boolean'or type(value)=='string')then return value end
    return 'unavailable'
  end
  local function pack(...)return{n=select('#',...),...}end
  local function add(id,at,elapsed)
    local row=S.rows[id]
    if not row then row={count=0,ms=0,max=0};S.rows[id]=row end
    row.count=row.count+1;row.ms=row.ms+elapsed;row.max=math.max(row.max,elapsed)
    S.lastPacket=id;S.lastPacketAt=at;S.lastPacketMs=elapsed
  end
  local function observe(id,previous,...)
    if not enabled()then return previous(...)end
    --104 and185 are the owned113 receivers: both intentionally return one result.
    --Use scalar protected returns instead of allocating a pack for each packet.
    local at=now();local ok,result=pcall(previous,...);local elapsed=math.max(0,(now()-at)*1000)
    add(id,at,elapsed)
    if not ok then S.failures=S.failures+1;error(result,0)end
    return result
  end
  local function install()
    if not g_MsgHandle then return end
    for _,id in ipairs({104,185})do
      local previous=g_MsgHandle[id];local known=bindings[id]
      if type(previous)=='function'and not(known and(previous==known.wrapper or
        type(A.hook_contains105)=='function'and A.hook_contains105(previous,known.wrapper)))then
        local mid=id
        local wrapper=function(...)return observe(mid,previous,...)end
        bindings[id]={previous=previous,wrapper=wrapper}
        A.replace(g_MsgHandle,id,wrapper,previous)
      end
    end
  end
  A.observeFrameGap111=function(at,gap)
    if not enabled()or #S.gaps>=12 then return end
    local app=_G.Application
    local frame=safe(function()return Time.frameCount end)
    local delta=safe(function()return Time.unscaledDeltaTime*1000 end)
    local focus=safe(function()return app.isFocused end)
    local target=safe(function()return app.targetFrameRate end)
    local loading=g_MainRole and(g_MainRole.IsLoading or g_MainRole.isSynchingPlayer)and true or false
    local gc0=safe(function()return System.GC.CollectionCount(0)end)
    local gc1=safe(function()return System.GC.CollectionCount(1)end)
    local gc2=safe(function()return System.GC.CollectionCount(2)end)
    S.gaps[#S.gaps+1]=string.format('at:%.3f/gap:%.1f/engineFrame:%s/engineDeltaMs:%s/focus:%s/target:%s/loading:%s/gc:%s,%s,%s/lastPacket:%s/packetAgeMs:%.1f/packetMs:%.2f',
      at,gap,tostring(frame),tostring(delta),tostring(focus),tostring(target),tostring(loading),tostring(gc0),tostring(gc1),tostring(gc2),
      tostring(S.lastPacket or-1),S.lastPacketAt and math.max(0,(at-S.lastPacketAt)*1000)or-1,S.lastPacketMs or 0)
  end
  local prior=A.install_market
  A.replace(A,'install_market',function(...)
    local result=prior and pack(prior(...))or{n=0};install();return unpack(result,1,result.n)
  end,prior)
  local drain=A.drainPathObservation86
  A.drainPathObservation86=function(...)
    local original=drain and drain(...)or'';local packets={}
    for id,row in pairs(S.rows)do packets[#packets+1]=string.format('%d:%d/%.2f/%.2f',id,row.count,row.ms,row.max)end
    table.sort(packets)
    local app=_G.Application
    local text=string.format('v=114 kind=frame-attribution packetOuter_count_totalMs_maxMs=%s gapDetails=%s focus=%s targetFrameRate=%s vSync=%s packetErrors=%d gpuMeasured=false\n',
      table.concat(packets,','),table.concat(S.gaps,'|'),tostring(safe(function()return app.isFocused end)),
      tostring(safe(function()return app.targetFrameRate end)),tostring(safe(function()return QualitySettings.vSyncCount end)),S.failures)
    S.rows={};S.gaps={};S.failures=0
    return original..text
  end
  A.frameAttribution111={stats=S,install=install}
  install()
end
-- END COMPLETE PACKET AND FRAME GAP ATTRIBUTION V111

-- BEGIN NATIVE PET REPAIR RATE DISPLAY V112
-- UI-only table projection; success and item consumption remain authoritative.
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local rates={[6122]=50,[6123]=750,[6125]=50,[6126]=750,[6137]=50,[6138]=750,[6152]=50,[6153]=750,[6160]=50,[6161]=50,[6162]=50,[6167]=750,[6216]=50,[6217]=750,[6218]=50,[6219]=750,[6246]=50,[6247]=750,[6248]=50,[6249]=750,[6258]=50,[6259]=750,[6260]=50,[6261]=750,[6265]=50,[6266]=750,[6267]=50,[6268]=750,[6278]=50,[6279]=750,[6280]=50,[6281]=750,[6294]=50,[6295]=750,[6296]=50,[6297]=750,[6437]=50,[6438]=750,[6439]=50,[6440]=750,[6454]=50,[6455]=750,[6456]=50,[6457]=750,[6464]=50,[6465]=750,[6466]=50,[6467]=750}
  local bound=nil
  local cached=setmetatable({},{__mode='k'})
  local stats={lookups=0,hits=0,builds=0}
  local function copy(row)
    local value={};for k,v in pairs(row)do value[k]=v end
    return setmetatable(value,getmetatable(row))
  end
  local function install()
    if not A.is_compat_server()or not g_data or type(g_data.find_pet)~='function'then return end
    local current=g_data.find_pet
    if bound and(current==bound or type(A.hook_contains105)=='function'and A.hook_contains105(current,bound))then return end
    local previous=current
    local wrapper=function(...)
      local row=previous(...)
      if not A.is_compat_server()or type(row)~='table'or type(row.rejuvenation)~='table'then return row end
      stats.lookups=stats.lookups+1
      local entry=cached[row]
      if entry and entry.source==row.rejuvenation and entry.count==#row.rejuvenation then stats.hits=stats.hits+1;return entry.value end
      local replacement=nil
      for index,recipe in ipairs(row.rejuvenation)do
        local rate=rates[tonumber(recipe.itemtid)]
        if rate and recipe.successrate~=rate then
          if not replacement then replacement=copy(row);replacement.rejuvenation=copy(row.rejuvenation)end
          local nextRecipe=copy(recipe);nextRecipe.successrate=rate;replacement.rejuvenation[index]=nextRecipe
        end
      end
      local value=replacement or row
      if replacement then stats.builds=stats.builds+1;cached[row]={source=row.rejuvenation,count=#row.rejuvenation,value=value}end
      return value
    end
    bound=wrapper;A.replace(g_data,'find_pet',wrapper,previous)
  end
  local prior=A.install_market
  A.replace(A,'install_market',function(...)
    install();if prior then return prior(...)end
  end,prior)
  A.petRepairRates112={install=install,highPermille=750,lowPermille=50}
  A.petRepairCache114=stats
  local drain=A.drainPathObservation86
  A.drainPathObservation86=function(...)
    return(drain and drain(...)or'')..string.format('v=114 kind=pet-rule-cache lookupsTotal=%d hitsTotal=%d projectionsBuiltTotal=%d weakSourceKeys=true\n',stats.lookups,stats.hits,stats.builds)
  end
  install()
end
-- END NATIVE PET REPAIR RATE DISPLAY V112

-- BEGIN NATIVE COMPLETE COSTUME SCALE TRANSITION V112
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local applied=setmetatable({},{__mode='k'})
  local bound=nil
  local function install()
    local cls=_G.g_OtherRole
    if not A.is_compat_server()or type(cls)~='table'or type(cls.JumpsuitChildrenDay)~='function'then return end
    local current=cls.JumpsuitChildrenDay
    if bound and(current==bound or type(A.hook_contains105)=='function'and A.hook_contains105(current,bound))then return end
    local previous=current
    local wrapper=function(self,id,force,...)
      if not A.is_compat_server()then return previous(self,id,force,...)end
      local target=tonumber(id)or tonumber(self.JumpsuitID)or -1
      local bone=self.FinishHandEffectTrans1 or self.FinishHandEffectTrans_1
      local old=applied[self]
      if target>0 and(not old or old.id~=target or old.bone~=bone)then force=true end
      -- Original routine scales only the visual hand/model bone. Preserve all
      -- native model swaps, equipment visibility and explicit reset calls.
      local result=previous(self,id,force,...)
      local record=old or{}
      record.id=target;record.bone=self.FinishHandEffectTrans1 or self.FinishHandEffectTrans_1;applied[self]=record
      return result
    end
    bound=wrapper;A.replace(cls,'JumpsuitChildrenDay',wrapper,previous)
  end
  local prior=A.install_market
  A.replace(A,'install_market',function(...)
    install();if prior then return prior(...)end
  end,prior)
  A.costumeScale112={install=install,states=applied,VisualBoneOnly=true}
  install()
end
-- END NATIVE COMPLETE COSTUME SCALE TRANSITION V112

-- BEGIN WORLD COMBAT AND HOME PORTAL COMPATIBILITY V113
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local bound=setmetatable({},{__mode='k'})
  local function enabled()return A.is_compat_server()end
  local function hook(object,key,make)
    if not object or type(object[key])~='function'then return end
    local row=bound[object];if not row then row={};bound[object]=row end
    local current,known=object[key],row[key]
    if known and(current==known or type(A.hook_contains105)=='function'and A.hook_contains105(current,known))then return end
    local wrapper=make(current);row[key]=wrapper;A.replace(object,key,wrapper,current)
  end
  local heart='Assets/_RESOURCES/EFFECT/SKILL/fps_trajectory_heart.prefab'
  local function installGun()
    hook(g_SkillAttr,'InitBySkill',function(previous)return function(self,...)
      self.__heartCore113=nil;return previous(self,...)
    end end)
    hook(g_SkillAttr,'InitByAffixe',function(previous)return function(self,id,...)
      local result=previous(self,id,...)
      if enabled()and tonumber(id)==2190 then self.__heartCore113=true;self.trajectory_effect=heart end
      return result
    end end)
    hook(g_SkillTrace,'GetSkinTrajectoryEffect',function(previous)return function(self,...)
      if enabled()and self.skill and(self.skill.__heartCore113 or self.skill.trajectory_effect==heart)then return heart end
      return previous(self,...)
    end end)
  end
  A.portalTaxQuotes113=A.portalTaxQuotes113 or{}
  local quotes=A.portalTaxQuotes113
  local pending={}
  local function request(home,fee)
    if not enabled()or not home or home<=0 then return end
    local message=g_msgfmt:mf_familylaputa_opt();message:set_laputaid(home);message:set_opt(fee~=nil and 12 or 13)
    if fee~=nil then message:set_iparam(fee)end
    pending[home]=Time.realtimeSinceStartup;g_SendMsg(g_msg.MSG_REQ_FAMILYLAPUTA_OPT or 153,message)
  end
  local function query(home)
    if home and home>0 and(not pending[home]or Time.realtimeSinceStartup-pending[home]>3)then request(home)end
  end
  local function textLabel(go)return go and go:GetComponentInChildren(UILabel)end
  local function portalControls(worker)
    if not worker or worker.name~='FloatingFoundationWorker'or worker.__portalTax113 or not worker.geting or not worker.go then return end
    local parent=worker:Find('FloatingFoundationTransfer/TransferJur')
    if not parent or g_IsNull(parent)then return end
    local home=tonumber(g_Laputa.MyLaputaID)or 0;if home<=0 then return end
    local inputGo=GameObject.Instantiate(worker.geting);inputGo.name='PortalTaxInput113';inputGo.transform:SetParent(parent.transform)
    inputGo.transform.localScale=Vector3.one;inputGo.transform.localPosition=Vector3(-130,-220,0)
    local input=inputGo:AddComponent(UIInput);input.label=textLabel(inputGo);input.characterLimit=7
    input.value=tostring(quotes[home]or 25)
    local save=GameObject.Instantiate(worker.geting);save.name='PortalTaxSave113';save.transform:SetParent(parent.transform)
    save.transform.localScale=Vector3.one;save.transform.localPosition=Vector3(120,-220,0)
    local label=textLabel(save);if label then label.text='设置传送税' end
    worker:SetOnClick(save,function()
      local fee=tonumber(input.value)
      if not fee or fee~=math.floor(fee)or fee<0 or fee>1000000 then g_ShowError('请输入0至1000000的整数魔晶税额');return end
      request(home,fee)
    end)
    inputGo:SetActive(true);save:SetActive(true);worker.__portalTax113={home=home,input=input};query(home)
  end
  local function installPortal()
    if g_MsgHandle then hook(g_MsgHandle,153,function(previous)return function(message,...)
      local op=message and tonumber(message.opt)
      if enabled()and(op==12 or op==13)then
        local home=tonumber(message.laputaid)or 0
        if tonumber(message.errorid)==1 then
          if not quotes[home]and #A.portalTaxQuoteOrder113>=256 then quotes[table.remove(A.portalTaxQuoteOrder113,1)]=nil end
          if not quotes[home]then A.portalTaxQuoteOrder113[#A.portalTaxQuoteOrder113+1]=home end
          quotes[home]=tonumber(message.iparam)or 0
          local worker=FloatingFoundationWorker;local ui=worker and worker.__portalTax113
          if ui and ui.home==home then ui.input.value=tostring(quotes[home])end
          if op==12 then g_ShowError('已设置每次传送税额：'..quotes[home]..'魔晶；请同时开放对应访客权限')end
        else g_ShowError(tonumber(message.errorid)or 87)end
        return message
      end
      return previous(message,...)
    end end)end
    hook(MapWorker,'OnStart',function(previous)return function(self,...)
      local result=previous(self,...);if enabled()and self.isLocalNpc then query(tonumber(self.laputaID))end;return result
    end end)
    hook(MapWorker,'GetCost',function(previous)return function(self,...)
      if enabled()and self.isLocalNpc then
        local home=tonumber(self.laputaID)
        if home==tonumber(g_Laputa.MyLaputaID)then return previous(self,...) end
        if quotes[home]~=nil then return quotes[home]end
      end
      return previous(self,...)
    end end)
    hook(MapWorker,'ConfirmTransmission',function(previous)return function(self,...)
      if enabled()and self.isLocalNpc and not self.__confirmedTax113 then
        local home=tonumber(self.laputaID)
        if home~=tonumber(g_Laputa.MyLaputaID)then
          if quotes[home]==nil then query(home);g_ShowError('正在读取该家园的传送税额，请稍后再点确认');return end
          local fee=quotes[home]
          if fee>0 then
            local arguments={n=select('#',...),...}
            g_PushEvent(g_EventID.Event_ShowMsgBox,{str='本次家园传送将支付 '..fee..' 魔晶给家园。确认传送？',funct=function()
              self.__confirmedTax113=true
              local ok,result=pcall(previous,self,unpack(arguments,1,arguments.n));self.__confirmedTax113=nil
              if not ok then error(result,0)end;return result
            end})
            return
          end
        end
      end
      return previous(self,...)
    end end)
    portalControls(FloatingFoundationWorker)
  end
  A.portalTaxQuoteOrder113=A.portalTaxQuoteOrder113 or{}
  local function homeMarket()
    if not g_MainRole or not g_Laputa then return false end
    local home=tonumber(g_MainRole.InLaputaID)or 0
    if home<=0 or home~=tonumber(g_Laputa.MyLaputaID)then return false end
    local object=g_Laputa.GetObj(home)
    return object and tonumber(object.skinid)==8109 and object.isshowbase~=false and true or false
  end
  local function marketState()
    if not enabled()or not g_MainRole or not g_MainRole.isRoleLogin or g_MainRole.IsLoading then return end
    if homeMarket()then g_MainRole.IsInTradingArea=true;return end
    if A.worldEditorTradingContains then local inside=A.worldEditorTradingContains();if inside~=nil then
      g_MainRole.familyTradeNpcPid=-1;g_MainRole.IsInTradingArea=inside;return
    end end
  end
  local function installMarket()
    if g_NPC and g_NPC.GetAI then
      for _,name in ipairs({'tradeNpc','tradeNpc_60','familytradeNpc'})do
        local ai=g_NPC.GetAI(name)
        hook(ai,'AuraCheck',function(previous)return function(self,...)
          local result=previous(self,...);marketState();return result
        end end)
      end
    end
  end
  local prior=A.install_market
  A.replace(A,'install_market',function(...)
    local result=prior and prior(...)or nil
    if enabled()then installGun();installPortal();installMarket();marketState()end
    return result
  end,prior)
  installGun();installPortal();installMarket()
end
-- END WORLD COMBAT AND HOME PORTAL COMPATIBILITY V113

-- BEGIN MOUNT EVOLUTION AND ORE REACTION UI V119
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local workers=setmetatable({},{__mode='k'})
  local stats={evolutionRefreshes=0,hiddenRebuildsSkipped=0,tips=0,criticalTips=0,oreCaptures=0,oreBreaks=0,visualErrors=0,rosterSyncs=0,rosterRestores=0,rosterCount=0,callbackErrors=0,modelCount=0,wireMounts=0,missingTemplates=0,typeDifferences=0,viewRepairs=0,initialModels=0,evolutionEntries=0,feedClicks=0,feedConfirmations=0,lifecycleAcks=0,releases=0,evolutions=0,animations=0,duplicateAcks=0,staleModels=0}
  local function enabled()return A.is_compat_server()end
  local function real(go)return go and not g_IsNull(go)end
  local function node(worker,path)
    if not worker or not real(worker.go)then return end
    -- The original worker may route a separately-parented modal panel through
    -- Find. A raw go.transform search bypasses that route.
    if type(worker.Find)=='function'then local go=worker:Find(path);if real(go)then return go end end
    local t=worker.go.transform:Find(path);return real(t)and t.gameObject or nil
  end
  local function visible(worker,path)local go=node(worker,path);return real(go)and go.activeSelf end
  local function overlay(worker)return visible(worker,'PanelEvolve')or visible(worker,'PanelEvolveSuccess')end
  local basePaths={'ShowPanel','TopAnchor/TopPanel','TopLeftAnchor/TopLeftPanel','ScrollViewTrans/ScrollView','BgList','BtnReplace'}
  local function hideBase(worker)
    if not overlay(worker)then return end
    for _,path in ipairs(basePaths)do local go=node(worker,path);if real(go)and go.activeSelf then go:SetActive(false)end end
  end
  local function label(go)return real(go)and go:GetComponent(UILabel)or nil end
  local function text(component,value)if real(component)and component.text~=value then component.text=value end end
  local function disposeModel(worker,field)
    local model=worker[field];worker[field]=nil
    if model then model:Dispose()end
  end
  local function baseView(worker)
    for _,path in ipairs(basePaths)do local go=node(worker,path);if real(go)then go:SetActive(true)end end
  end
  local function repaintSelection(worker,s,pid)
    local texture=node(worker,'ShowPanel/ModScrollView/ModelTexture')
    if real(texture)then texture:GetComponent(UITexture).mainTexture=nil end
    disposeModel(worker,'models');worker.isLoadingModel=false
    worker.curShowPetPID=pid or -1;worker.curShowPid=pid or -1
    worker.needUpdataModle=true;s.initialAttempts=0
    -- Native ShowPetList owns auto-select, name, attributes, button closures and
    -- the one selected preview. Never leave a retired model under a new name.
    worker:ShowPetList(true)
    s.dirty=false;stats.rosterRestores=stats.rosterRestores+1
  end
  local function successPanel(worker,s,info)
    local root=node(worker,'PanelEvolveSuccess');if not real(root)then error('mount evolution success panel missing')end
    disposeModel(worker,'Evolvemodel')
    if s.successModel then s.successModel:Dispose();s.successModel=nil end
    s.successToken=(s.successToken or 0)+1;local token=s.successToken
    local feed=node(worker,'PanelEvolve');if real(feed)then feed:SetActive(false)end
    root:SetActive(true);hideBase(worker);s.tid=info.tid
    local npctid=g_MainRole.GetNpcTidByPetTid(info.tid);local npc=g_data.find_npc(npctid)
    if not npc then error('evolved mount NPC template missing: '..tostring(npctid))end
    text(label(node(worker,'PanelEvolveSuccess/LabNextStageName')),g_LanguageText(npc.name_id))
    for _,entry in ipairs({{'SpeedShow',g_share.Pet_Attrib_Speed,1},{'WeightShow',g_share.Pet_Attrib_Weight,1000},
      {'SkyShow',g_share.Pet_Attrib_FlySpeed,1},{'WaterShow',g_share.Pet_Attrib_SwimSpeed,1},{'SprintSpeedShow',g_share.Pet_Attrib_SprintSpeed,1}})do
      local value=info:GetBaseAttrib(entry[2]);local path='PanelEvolveSuccess/NextStageShow/'..entry[1]
      local go=node(worker,path);if real(go)then go:SetActive(value>0);text(label(node(worker,path..'/LabAttCount')),tostring(value/entry[3]))end
    end
    local tableGo=node(worker,'PanelEvolveSuccess/NextStageShow');if real(tableGo)then tableGo:GetComponent(UITable):Reposition()end
    local texture=node(worker,'PanelEvolveSuccess/ModelTexture');if not real(texture)then error('mount success model texture missing')end
    local model=g_UIModelDefaultRender.New({RenderTextureW=1800,RenderTextureH=1800});s.successModel=model
    model:SetTexture(texture:GetComponent(UITexture))
    local path=npc:modelPath(g_share.Move_Status_None);if not path then error('evolved mount model path missing')end
    local goRoot=worker.go;local pid,tid=info.pid,info.tid
    IronU.LuaLoadResource(path,worker,function(self,go)
      if not real(go)then stats.visualErrors=stats.visualErrors+1;return end
      local current=g_ModPet and g_ModPet.Pets[pid]
      if not enabled()or self.go~=goRoot or not real(goRoot)or not visible(self,'PanelEvolveSuccess')or
        s.successToken~=token or s.successModel~=model or not current or current.tid~=tid then
        help:Destroy(go);stats.staleModels=stats.staleModels+1;return
      end
      if not model:SetModel(go,true)then help:Destroy(go);stats.visualErrors=stats.visualErrors+1;return end
      -- Same original success model, native arder trigger and display pose.
      local renderers=go:GetComponentsInChildren(Renderer)
      if renderers then for i=1,renderers.Length do local c=renderers[i];if c and c:GetType().Name=='TrailRenderer'then c.enabled=false end end end
      local transforms=go:GetComponentsInChildren(Transform)
      if transforms then for i=1,transforms.Length do local tr=transforms[i];if tr and(string.find(string.lower(tr.name),'trail')or string.find(string.lower(tr.name),'tuowei'))then tr.gameObject:SetActive(false)end end end
      model:SetTextureDrag(node(self,'PanelEvolveSuccess/back'))
      go.transform.localScale=Vector3.one*0.3;go.transform.localEulerAngles=Vector3(0,30,0);go.transform.localPosition=Vector3(0,0.25,0)
      if model.animatorListener then model.animatorListener:arder_trigger();stats.animations=stats.animations+1 end
    end,false)
    worker:SetOnClick(node(worker,'PanelEvolveSuccess/back'),function()
      s.successToken=s.successToken+1;if s.successModel then s.successModel:Dispose();s.successModel=nil end
      root:SetActive(false);local evo=node(worker,'PanelEvolve');if real(evo)then evo:SetActive(false)end
      baseView(worker);s.tid=nil;s.view=nil;s.confirmedFeed=nil
      repaintSelection(worker,s,g_ModPet.Pets[pid]and pid or nil)
    end)
    stats.evolutions=stats.evolutions+1
  end
  local function complete(worker,s,arg)
    if not enabled()or not arg or not real(worker.go)then return false end
    local op,pid=tonumber(arg.opttype),tonumber(arg.petid)
    if(op~=3 and op~=12)or tonumber(arg.errorid)~=1 then return false end
    if op==3 and s.requestedRelease~=pid then return false end
    local info=g_ModPet and g_ModPet.Pets[pid]
    if op==12 and(not info or tonumber(info.type)~=2)then return false end
    if op==3 and info then return false end
    stats.lifecycleAcks=stats.lifecycleAcks+1
    local key=tostring(op)..':'..tostring(pid)..':'..tostring(op==12 and info.tid or 0)
    if s.lastCompletion==key then stats.duplicateAcks=stats.duplicateAcks+1;return true end
    s.lastCompletion=key;s.view=nil;s.feed=nil;s.confirmedFeed=nil;s.tid=nil
    -- Successful server ACK, never a timer or local predicted deletion, owns
    -- the end of the spinner and the one success result.
    g_PushEvent(g_EventID.Event_NetTip,false)
    if op==3 then
      if worker.cdobj then worker.cdobj[pid]=nil end
      g_ShowError(19704);stats.releases=stats.releases+1
      repaintSelection(worker,s,nil)
    else
      local ok,err=pcall(repaintSelection,worker,s,pid)
      successPanel(worker,s,info)
      if not ok then stats.callbackErrors=stats.callbackErrors+1;error(err,0)end
    end
    return true
  end
  local function refresh(worker,s)
    if not visible(worker,'PanelEvolve')then return end
    local pid=tonumber(worker.curShowPetPID)or tonumber(worker.curShowPid)
    local info=pid and g_ModPet and g_ModPet.Pets[pid]
    if not info then return end
    local pet=g_data.find_pet(info.tid);local rule=pet and g_data.find_evolve(pet.evolution)
    if not rule then return end
    s.tid=info.tid
    if not s.view or s.view.go~=worker.go then
      local progress=node(worker,'PanelEvolve/NextStageShow/Table/FeedProgress')
      s.view={go=worker.go,progress=progress and progress:GetComponent(UISlider),
        exp=label(node(worker,'PanelEvolve/NextStageShow/Table/FeedProgress/Label')),
        count=label(node(worker,'PanelEvolve/NextStageShow/Table/Feed/ItemCell/LabelCount'))}
    end
    local current=tonumber(info.evolveexp)or 0;local maximum=tonumber(rule.evoexp)or 0
    text(s.view.exp,tostring(current)..'/'..tostring(maximum))
    if real(s.view.progress)then local ratio=maximum>0 and math.min(1,current/maximum)or 0;if s.view.progress.value~=ratio then s.view.progress.value=ratio end end
    local itemtid=-1
    for _,cost in ipairs(rule.item_consume or{})do itemtid=tonumber(cost.itemtid or cost[1])or itemtid end
    if itemtid>0 then local count=g_ModProp.ItemCount(itemtid);text(s.view.count,(count<=0 and'[FF0000]'or'')..tostring(count))end
    local feed=node(worker,'PanelEvolve/NextStageShow/Table/Feed');local evolve=node(worker,'PanelEvolve/BtnEvolve')
    if real(feed)and feed.activeSelf~=(current<maximum)then feed:SetActive(current<maximum)end
    if real(evolve)and evolve.activeSelf~=(maximum>0 and current>=maximum)then evolve:SetActive(maximum>0 and current>=maximum)end
    stats.evolutionRefreshes=stats.evolutionRefreshes+1;hideBase(worker)
  end
  local function showTip(worker,s,actual)
    if not s.view or not real(s.view.exp)then return end
    if not s.tip or not real(s.tip.go)then
      local go=GameObject.Instantiate(s.view.exp.gameObject);go.name='EvolutionFeedTip115'
      go.transform:SetParent(node(worker,'PanelEvolve').transform);go.transform.localScale=Vector3.one;go.transform.localPosition=Vector3(0,-150,0)
      local txt=go:GetComponent(UILabel);txt.width=560;txt.fontSize=24
      s.tip={go=go,label=txt,tween=go:GetComponent(TweenAlpha)or go:AddComponent(TweenAlpha)}
    end
    local meta=s.feed;s.feed=nil
    local critical=meta and meta.critical or false;local amount=meta and meta.amount or actual
    local value=(critical and'暴击！'or'')..'进化经验 +'..tostring(amount)
    if amount~=actual then value=value..'（本阶段实得 '..tostring(actual)..'）'end
    s.tip.label.text=value;s.tip.label.color=critical and Color.yellow or Color.white
    s.tip.go:SetActive(true);s.tip.tween.from=1;s.tip.tween.to=0;s.tip.tween.duration=1;s.tip.tween.delay=0
    s.tip.tween:ResetToBeginning();s.tip.tween:PlayForward();stats.tips=stats.tips+1
    if critical then stats.criticalTips=stats.criticalTips+1 end
  end
  local function bind(worker,name,wrapper)
    local old=worker[name];A.replace(worker,name,wrapper,old)
    for event,fn in pairs(worker._LuaEventListeners or{})do if fn==old then
      A.replace(worker._LuaEventListeners,event,wrapper)
      -- StartListenLuaEvents copies function values into a separate registry.
      -- Updating just the method/local table after that leaves a live old
      -- callback. Use the original public rebinding API for this worker only.
      local registered=l_GlobalEventListeners and l_GlobalEventListeners[event]
      local entries=registered and((registered.getSnapshot and registered:getSnapshot())or registered._list)
      if entries and entries[worker]==old and type(g_ForceListenEvent)=='function'then g_ForceListenEvent(event,worker,wrapper)end
    end end
  end
  local function firstView(worker,s)
    if not real(worker.go)or s.startedGo==worker.go then return end
    s.startedGo=worker.go;s.dirty=false;s.tid=nil;s.feed=nil;s.view=nil;s.controls=nil;s.initialAttempts=0;s.confirmedFeed=nil
    -- A prefab's default/stale child activeSelf is not proof the user opened
    -- evolution. A fresh mount menu must start with its authoritative list.
    for _,path in ipairs({'PanelEvolve','PanelEvolveSuccess'})do local go=node(worker,path);if real(go)then go:SetActive(false)end end
  end
  local function repairRosterView(worker,s,arg,deferDetail)
    local rides,battle,rows={},{},{}
    local modelCount,missing,differences=0,0,0
    for _,pet in pairs(g_ModPet and g_ModPet.Pets or{})do
      if pet and tonumber(pet.tid)and tonumber(pet.tid)>0 then
        modelCount=modelCount+1
        local row=g_data.find_pet(pet.tid);local kind=tonumber(pet.type)
        if not row then missing=missing+1
        else
          -- mf_pet_info.type is the authoritative1=pet,2=mount category.
          -- Asset row type is locomotion; pet_type is only its UI mirror.
          if kind~=1 and kind~=2 then kind=tonumber(row.pet_type)end
          if kind~=tonumber(row.pet_type)then differences=differences+1 end
          rows[pet]=row
          if kind==2 then rides[#rides+1]=pet elseif kind==1 then battle[#battle+1]=pet end
        end
      end
    end
    local function less(a,b)
      local at=tonumber(rows[a].type)or 0;local bt=tonumber(rows[b].type)or 0
      if at~=bt then return at<bt end
      local al=tonumber(a.lv)or 0;local bl=tonumber(b.lv)or 0
      if al~=bl then return al>bl end
      if a.tid~=b.tid then return a.tid>b.tid end
      return tostring(a.pid)<tostring(b.pid)
    end
    table.sort(rides,less);table.sort(battle,less)
    stats.modelCount=modelCount;stats.wireMounts=#rides;stats.missingTemplates=missing;stats.typeDifferences=differences
    local native=worker.ridepets or{};local different=#native~=#rides
    if not different then for i,p in ipairs(rides)do if native[i]~=p then different=true;break end end end
    if not different then worker.showlist=worker.ridepets;return end
    worker.ridepets=rides;worker.battlepets=battle;worker.showlist=rides
    stats.viewRepairs=stats.viewRepairs+1
    if deferDetail then s.dirty=true;return end
    if not real(worker.go)or not worker.PetListHolder then return end
    if not worker.isLoadingModel and(not worker.models or not real(worker.models.modelTrans))then worker.needUpdataModle=true end
    if worker.curShowPetPID and worker.curShowPetPID>0 then
      local valid=false;for _,pet in ipairs(rides)do if pet.pid==worker.curShowPetPID then valid=true;break end end
      if not valid then worker.curShowPetPID=-1 end
    end
    worker:ShowPetList(true)
    worker.PetListHolder:UpdateAllShowCell(function(index,go)worker:OnGeneratePetSlot(index,go)end)
  end
  local function install(worker,starting)
    if not enabled()or not worker or worker.name~='RidePetWorker'or not real(worker.go)then return end
    if workers[worker]then if starting then firstView(worker,workers[worker])end;return end
    local firstRecord=#A.saved+1
    local s={dirty=false,initialAttempts=0};workers[worker]=s
    if starting then firstView(worker,s)end
    local generate=worker.OnGeneratePetSlot
    if type(generate)=='function'then bind(worker,'OnGeneratePetSlot',function(self,index,...)
      if enabled()and index==1 and not overlay(self)and not self.isLoadingModel and s.initialAttempts<2 then
        local first=self.ridepets and self.ridepets[1]
        if first and(not self.models or not real(self.models.modelTrans))and
          ((tonumber(self.curShowPetPID)or -1)<=0 or self.curShowPetPID==first.pid)then
          -- Native auto-select does not set needUpdataModle,unlike a click.
          self.curShowPetPID=-1;self.needUpdataModle=true;s.initialAttempts=s.initialAttempts+1
          stats.initialModels=stats.initialModels+1
        end
      end
      return generate(self,index,...)
    end)end
    local click=worker.SetOnClick
    if type(click)=='function'then bind(worker,'SetOnClick',function(self,button,callback,...)
      if enabled()and real(button)and type(callback)=='function'then
        if not s.controls or s.controls.root~=self.go then
          s.controls={root=self.go,open=node(self,'ShowPanel/BtnPanel/BtnEvo'),feed=node(self,'PanelEvolve/NextStageShow/Table/Feed/BtnFeed'),close=node(self,'PanelEvolve/BtnClose')}
        end
        if button==s.controls.open then
          local original=callback
          callback=function(...)
            s.controls=nil;s.view=nil
            local result=original(...) -- Retain original second-password check.
            if visible(self,'PanelEvolve')then
              stats.evolutionEntries=stats.evolutionEntries+1;s.confirmedFeed=nil
              hideBase(self);refresh(self,s)
            end
            return result
          end
        elseif button==s.controls.feed then
          callback=function()
            if not visible(self,'PanelEvolve')then return end
            local pid=self.curShowPetPID;local info=g_ModPet and g_ModPet.Pets[pid]
            if not info then return end
            local pet=g_data.find_pet(info.tid);local rule=pet and g_data.find_evolve(pet.evolution)
            if not rule then return end
            local itemtid=-1;for _,cost in ipairs(rule.item_consume or{})do itemtid=tonumber(cost.itemtid or cost[1])or itemtid end
            if itemtid<=0 or g_ModProp.ItemCount(itemtid)<=0 then g_ShowError(460057);return end
            local key=tostring(pid)..':'..tostring(info.tid);stats.feedClicks=stats.feedClicks+1
            local function feed()
              local current=g_ModPet and g_ModPet.Pets[pid]
              if not real(self.go)or not visible(self,'PanelEvolve')or self.curShowPetPID~=pid or not current or current.tid~=info.tid then return end
              s.confirmedFeed=key;g_SendPetOptMsg(pid,g_msgfmt.mf_pet_opt_opt_add_petexp,nil,nil,nil)
            end
            -- The original closure captures an old g_Pet object.206 replaces
            -- that object while the preview is intentionally reused;read the
            -- latest committed evolveexp instead of asking on every fruit.
            if(tonumber(info.evolveexp)or 0)<=0 and s.confirmedFeed~=key then
              stats.feedConfirmations=stats.feedConfirmations+1
              g_PushEvent(g_EventID.Event_ShowMsgBox,{str=g_LanguageText(19720),funct=feed})
            else feed()end
          end
        elseif button==s.controls.close then
          local original=callback;callback=function(...)
            local result=original(...);s.confirmedFeed=nil;s.view=nil;return result
          end
        end
      end
      return click(self,button,callback,...)
    end)end
    local start=worker.OnStart
    if type(start)=='function'then bind(worker,'OnStart',function(self,...)
      if enabled()then firstView(self,s)end
      local result=start(self,...)
      -- Native OnStart already requests a reliable full206. Its response owns
      -- the first repaint;an extra synthetic full repaint here starts then
      -- disposes the first async preview before that real response arrives.
      return result
    end)end
    local synch=worker.OnSynch
    if type(synch)=='function'then bind(worker,'OnSynch',function(self,go,arg,...)
      if not enabled()then return synch(self,go,arg,...)end
      local selected=self.curShowPetPID;local info=g_ModPet and g_ModPet.Pets[selected]
      local deferDetail=overlay(self)and arg and info and(not s.tid or s.tid==info.tid)
      -- Native OnSynch owns sorting, both lists, additions and deletions.
      -- Suppress only its final hidden detail repaint, NOT the entire handler.
      if deferDetail then self.curShowPetPID=-1 end
      -- ModPet already consumed the authoritative full/delta packet.Only the
      -- worker's repaint argument becomes delta while this modal owns the view.
      local uiArg=deferDetail and{isupdate=1,dels=arg.dels or{}}or arg
      local ok,result=pcall(synch,self,go,uiArg,...)
      if deferDetail then self.curShowPetPID=selected;s.dirty=true;self.showlist=self.ridepets;stats.hiddenRebuildsSkipped=stats.hiddenRebuildsSkipped+1 end
      if not ok then stats.callbackErrors=stats.callbackErrors+1;error(result,0)end
      repairRosterView(self,s,arg,deferDetail)
      stats.rosterSyncs=stats.rosterSyncs+1;stats.rosterCount=#(self.ridepets or{})
      if deferDetail then refresh(self,s)end
      if info or(self.curShowPetPID and self.curShowPetPID>0)then hideBase(self)end
      return result
    end)end
    local prop=worker.SynchProp
    if type(prop)=='function'then bind(worker,'SynchProp',function(self,...)
      if enabled()and visible(self,'PanelEvolve')then refresh(self,s);return end
      return prop(self,...)
    end)end
    local exp=worker.SynchPetEvolEXP
    if type(exp)=='function'then bind(worker,'SynchPetEvolEXP',function(self,go,arg,...)
      if not enabled()then return exp(self,go,arg,...)end
      local info=arg and g_ModPet.Pets[arg.petpid];if not info then return end
      info.evolveexp=arg.curexp
      if tonumber(self.curShowPetPID)==tonumber(arg.petpid)and visible(self,'PanelEvolve')then refresh(self,s);showTip(self,s,tonumber(arg.exp)or 0)end
    end)end
    local opt=worker.OnOptReturn
    if type(opt)=='function'then bind(worker,'OnOptReturn',function(self,go,arg,...)
      if complete(self,s,arg)then return end
      if enabled()and arg and tonumber(arg.opttype)==13 and tonumber(arg.errorid)==1 and tonumber(arg.petid)==tonumber(self.curShowPetPID)then
        s.feed={critical=tonumber(arg.iparam)==1,amount=tonumber(arg.sparam)or 25}
      end
      local result=opt(self,go,arg,...);if enabled()then hideBase(self)end;return result
    end)end
    local second=worker.OneSecond
    if type(second)=='function'then bind(worker,'OneSecond',function(self,...)
      local result=second(self,...)
      if enabled()then
        if overlay(self)then refresh(self,s);hideBase(self)
        elseif s.dirty then s.dirty=false;s.tid=nil;if synch then synch(self,nil,{isupdate=0,dels={}});stats.rosterRestores=stats.rosterRestores+1 end end
      end
      return result
    end)end
    local dispose=worker.OnDispose
    if type(dispose)=='function'then bind(worker,'OnDispose',function(self,...)
      s.successToken=(s.successToken or 0)+1;if s.successModel then s.successModel:Dispose();s.successModel=nil end
      local ok,result=pcall(dispose,self,...)
      s.view=nil;s.feed=nil;s.tip=nil;s.startedGo=nil;workers[self]=nil
      -- Restore journals for dead UI instances otherwise strongly retain the
      -- whole worker/model tree. Do not remove global hooks or other owners.
      for index=#A.saved,1,-1 do if s.records and s.records[A.saved[index]]then table.remove(A.saved,index)end end
      s.records=nil
      if not ok then stats.callbackErrors=stats.callbackErrors+1;error(result,0)end;return result
    end)end
    s.records={}
    for index=firstRecord,#A.saved do local record=A.saved[index]
      if record.t==worker or record.t==worker._LuaEventListeners then s.records[record]=true end
    end
  end
  if g_WorkerBase and type(g_WorkerBase.StartListenLuaEvents)=='function'then
    local previous=g_WorkerBase.StartListenLuaEvents
    A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)
      -- Native applies per-worker platform overwrite callbacks here. Bind only
      -- after that, updating the live Lua registry as well as its local table.
      local result=previous(self,...);install(self,true);return result
    end,previous)
  end
  local completionBinding=nil
  local sendPet=g_SendPetOptMsg
  if type(sendPet)=='function'then A.replace(_G,'g_SendPetOptMsg',function(pid,opt,...)
    if enabled()and tonumber(opt)==3 and RidePetWorker and real(RidePetWorker.go)then
      install(RidePetWorker)
      local info=g_ModPet and g_ModPet.Pets[pid]
      if info and tonumber(info.type)==2 and workers[RidePetWorker]then workers[RidePetWorker].requestedRelease=tonumber(pid)end
    end
    return sendPet(pid,opt,...)
  end,sendPet)end
  local function installCompletionPacket()
    if not g_MsgHandle then return end
    local prior=g_MsgHandle[203]
    if completionBinding and(prior==completionBinding or type(A.hook_contains105)=='function'and A.hook_contains105(prior,completionBinding))then return end
    local wrapper=function(message,...)
      local result=type(prior)=='function'and prior(message,...)or nil
      if result==false then return false end
      local value=type(result)=='table'and result or message
      if enabled()and type(value)=='table'and RidePetWorker and real(RidePetWorker.go)then
        install(RidePetWorker)
        local state=workers[RidePetWorker]
        -- Same completion as the worker event; a native cached event-listener
        -- entry cannot hide it. The subsequent event is harmlessly deduplicated.
        if state then
          local ok,err=pcall(complete,RidePetWorker,state,value)
          if not ok then stats.callbackErrors=stats.callbackErrors+1;state.lastError=string.sub(tostring(err),1,160);error(err,0)end
        end
      end
      return result
    end
    completionBinding=wrapper;A.replace(g_MsgHandle,203,wrapper,prior)
  end
  -- Reuse the original ore meshes as short-lived, Dead-layer physics shards.
  -- This creates no NPC, HP state, target, loot, pickup prompt or server call.
  local snapshots={};local count=0;local packetBinding=nil
  local function now()return tonumber(Time.realtimeSinceStartup)or 0 end
  local function prune()
    local at=now();for id,s in pairs(snapshots)do if at-s.at>2 then snapshots[id]=nil;count=count-1 end end
  end
  local function capture(id)
    if snapshots[id]then return end
    if count>=8 then return end
    local npc=g_Object and g_Object.GetObj(id);local tid=npc and(tonumber(npc.tid)or npc.template and tonumber(npc.template.id))
    if tid~=2300 and tid~=2400 or not npc or not real(npc.go)then return end
    local bone=npc.go.transform:Find('brokebase');if not real(bone)then return end
    local list=npc.go:GetComponentsInChildren(MeshRenderer);local parts={}
    for i=1,math.min(tonumber(list.Length)or 0,16)do
      local renderer=list[i];local filter=renderer and renderer.gameObject:GetComponent(MeshFilter)
      if real(filter)and real(filter.sharedMesh)and renderer.gameObject.name~='brokebase'then
        local t=renderer.transform;parts[#parts+1]={mesh=filter.sharedMesh,materials=renderer.sharedMaterials,
          position=Vector3(t.position.x,t.position.y,t.position.z),rotation=t.rotation,scale=t.lossyScale}
      end
    end
    if #parts==0 then return end
    snapshots[id]={at=now(),parts=parts,parent=npc.go.transform.parent};count=count+1;stats.oreCaptures=stats.oreCaptures+1
  end
  local function breakVisual(id)
    local s=snapshots[id];if not s then return end;snapshots[id]=nil;count=count-1
    if now()-s.at>2 then return end
    local root=GameObject('StaffOreBreak115');GameObject.Destroy(root,3)
    if real(s.parent)then root.transform:SetParent(s.parent)end
    for _,part in ipairs(s.parts)do if real(part.mesh)then
      local go=GameObject('ore-piece');go.transform:SetParent(root.transform);go.layer=g_Layer.Dead
      go.transform.position=part.position;go.transform.rotation=part.rotation;go.transform.localScale=part.scale
      go:AddComponent(MeshFilter).sharedMesh=part.mesh;go:AddComponent(MeshRenderer).sharedMaterials=part.materials
      go:AddComponent(BoxCollider);local body=go:AddComponent(Rigidbody);body.mass=5
      if g_MainRole and real(g_MainRole.MainRoleTrans)then body:AddForce((go.transform.position-g_MainRole.MainRoleTrans.position).normalized*0.1,ForceMode.VelocityChange)end
    end end
    stats.oreBreaks=stats.oreBreaks+1
  end
  local function installPacket()
    if not g_MsgHandle or type(g_MsgHandle[24])~='function'then return end
    local current=g_MsgHandle[24]
    if packetBinding and(current==packetBinding or A.hook_contains105(current,packetBinding))then return end
    local previous=current
    local wrapper=function(message,...)
      if enabled()and type(message)=='table'then
        prune()
        for index,id in ipairs(message.npc_del or{})do if index>16 then break end;local ok=pcall(capture,id);if not ok then stats.visualErrors=stats.visualErrors+1 end end
        for index,info in ipairs(message.adds or{})do if index>128 then break end;if info.tid==2650 or info.tid==2651 then
          local ok=pcall(function()capture(info.pid);breakVisual(info.pid)end);if not ok then stats.visualErrors=stats.visualErrors+1 end
        end end
      end
      return previous(message,...)
    end
    packetBinding=wrapper;A.replace(g_MsgHandle,24,wrapper,previous)
  end
  local prior=A.install_market
  A.replace(A,'install_market',function(...)
    local result=prior and prior(...)or nil;if enabled()then install(RidePetWorker);installPacket();installCompletionPacket();prune()end;return result
  end,prior)
  local drain=A.drainPathObservation86
  A.drainPathObservation86=function(...)
    return(drain and drain(...)or'')..string.format('v=119 kind=evolution-ore-ui evolutionRefreshesTotal=%d hiddenModelRebuildsSkippedTotal=%d feedTipsTotal=%d criticalTipsTotal=%d oreCapturesTotal=%d oreBreaksTotal=%d visualErrorsTotal=%d rosterSyncsTotal=%d rosterRestoresTotal=%d currentRideCount=%d callbackErrorsTotal=%d modelCount=%d wireClassifiedMounts=%d missingTemplates=%d typeDifferences=%d viewRepairsTotal=%d initialModelStartsTotal=%d evolutionPageEntriesTotal=%d feedClicksTotal=%d initialFeedConfirmationsTotal=%d lifecycleAcksTotal=%d releasesCompletedTotal=%d evolutionsCompletedTotal=%d nativeAnimationsTotal=%d duplicateCompletionsSkippedTotal=%d staleSuccessModelsDiscardedTotal=%d perFrameScan=false\n',
      stats.evolutionRefreshes,stats.hiddenRebuildsSkipped,stats.tips,stats.criticalTips,stats.oreCaptures,stats.oreBreaks,stats.visualErrors,stats.rosterSyncs,stats.rosterRestores,stats.rosterCount,stats.callbackErrors,stats.modelCount,stats.wireMounts,stats.missingTemplates,stats.typeDifferences,stats.viewRepairs,stats.initialModels,stats.evolutionEntries,stats.feedClicks,stats.feedConfirmations,stats.lifecycleAcks,stats.releases,stats.evolutions,stats.animations,stats.duplicateAcks,stats.staleModels)
  end
  A.evolutionOre115={stats=stats};install(RidePetWorker);installPacket();installCompletionPacket()
end
-- END MOUNT EVOLUTION AND ORE REACTION UI V119

-- BEGIN SCOPED MAP CATALOG AND REPAINT LIFETIME V116
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local owners=setmetatable({},{__mode='k'});local fogViews=setmetatable({},{__mode='k'})
  local stats={requests=0,catalogPackets=0,catalogPoints=0,repaints=0,foreignSkipped=0,metadataSkipped=0,
    coalesced=0,cancelledBatches=0,maxPendingBatches=0,fogCalls=0,fogSkipped=0,refreshMaxMs=0,packetMaxMs=0,errors=0}
  local selectedRequestLine=nil;local baseHooked=nil;local packetBinding=nil
  local function enabled()return A.is_compat_server()end
  local function real(go)return go and not g_IsNull(go)end
  local function now()return tonumber(Time.realtimeSinceStartup)or 0 end
  local function dropRender(base)
    if not base then return end
    local queue=base.asyncRenderQueue;local pending=queue and math.max(0,#queue-(base.asyncRenderIndex or 1)+1)or 0
    if pending>stats.maxPendingBatches then stats.maxPendingBatches=pending end
    if base.asyncRenderTimerId then LuaTimer.Delete(base.asyncRenderTimerId);base.asyncRenderTimerId=nil end
    if pending>0 then stats.cancelledBatches=stats.cancelledBatches+pending end
    -- These are superseded MAP ICON work items, not received gameplay messages.
    base.asyncRenderQueue=nil;base.asyncRenderIndex=nil
  end
  local function bind(worker,name,wrapper)
    local old=worker[name];A.replace(worker,name,wrapper,old)
    for event,fn in pairs(worker._LuaEventListeners or{})do if fn==old then A.replace(worker._LuaEventListeners,event,wrapper)end end
  end
  local function currentLine(worker)
    if worker.mode==worker.MODE_MINIMAP or worker.mode==worker.MODE_MINIMAP_MechaOpt then return tonumber(g_MainRole and g_MainRole.ThreadID)end
    return tonumber(worker.threadID)
  end
  local function installWorker(worker)
    if not enabled()or not worker or worker.name~='MapWorker'or owners[worker]then return end
    local firstRecord=#A.saved+1
    local s={};owners[worker]=s
    local request=worker.ReqThreadLineData
    if type(request)=='function'then bind(worker,'ReqThreadLineData',function(self,line,...)
      if not enabled()or self.isNewRole or not g_MainRole.isRoleLogin or g_MainRole.isSynchingPlayer then return request(self,line,...)end
      local previous=selectedRequestLine;local n=tonumber(line)
      selectedRequestLine=n and n>=1 and n<=10 and n or nil
      local ok,result=pcall(request,self,line,...);selectedRequestLine=previous
      if not ok then stats.errors=stats.errors+1;error(result,0)end;return result
    end)end
    local refresh=worker.RefreshMapDisplay
    if type(refresh)=='function'then bind(worker,'RefreshMapDisplay',function(self,...)
      if not enabled()then return refresh(self,...)end
      if self.MapBaseScript and not(self.selectedPoint and not self.isNewRole)then
        -- A line/mode refresh is a complete replacement of desired markers.
        -- Do not let the previous line's partial-render closure keep consuming.
        dropRender(self.MapBaseScript)
      end
      local at=now();local ok,result=pcall(refresh,self,...)
      local elapsed=(now()-at)*1000;if elapsed>stats.refreshMaxMs then stats.refreshMaxMs=elapsed end
      stats.repaints=stats.repaints+1
      if not ok then stats.errors=stats.errors+1;error(result,0)end;return result
    end)end
    local reborn=worker.OnRebornPacket
    if type(reborn)=='function'then bind(worker,'OnRebornPacket',function(self,go,arg,...)
      if not enabled()or self.isNewRole then return reborn(self,go,arg,...)end
      -- ModMap/MainRole already committed the packet to their local models.
      -- Availability summaries for other islands are not a reason to rebuild
      -- the visible island. Never suppress their data consumer or permissions.
      local line=arg and tonumber(arg.ThreadId);local view=currentLine(self)
      if line and line~=0 and view and line~=view then stats.foreignSkipped=stats.foreignSkipped+1;return end
      if arg and #(arg.adds or{})==0 and #(arg.dels or{})==0 then stats.metadataSkipped=stats.metadataSkipped+1;return end
      s.latest={go=go,arg=arg,root=self.go,line=view}
      if s.repaintTimer then stats.coalesced=stats.coalesced+1;return end
      s.repaintTimer=LuaTimer.Add(1,function()
        s.repaintTimer=nil;local item=s.latest;s.latest=nil
        if not item or not real(self.go)or self.go~=item.root or currentLine(self)~=item.line then return false end
        reborn(self,item.go,item.arg);return false
      end)
    end)end
    local dispose=worker.OnDispose
    if type(dispose)=='function'then bind(worker,'OnDispose',function(self,...)
      if s.repaintTimer then LuaTimer.Delete(s.repaintTimer);s.repaintTimer=nil end
      s.latest=nil;dropRender(self.MapBaseScript);owners[self]=nil
      local ok,result=pcall(dispose,self,...)
      for index=#A.saved,1,-1 do if s.records and s.records[A.saved[index]]then table.remove(A.saved,index)end end
      s.records=nil
      if not ok then stats.errors=stats.errors+1;error(result,0)end;return result
    end)end
    s.records={}
    for index=firstRecord,#A.saved do local record=A.saved[index]
      if record.t==worker or record.t==worker._LuaEventListeners then s.records[record]=true end
    end
  end
  local function installBase()
    local base=g_MapBase;if not base or baseHooked==base or type(base.UpdateFog)~='function'then return end
    baseHooked=base;local update=base.UpdateFog
    A.replace(base,'UpdateFog',function(self,...)
      if not enabled()then return update(self,...)end
      stats.fogCalls=stats.fogCalls+1
      local fields={};for id,value in pairs(g_MainRole.FogOpen or{})do if value then fields[#fields+1]=tostring(id)end end;table.sort(fields)
      local eyes={};local filters=self.iconEyeTypes or(MapWorker and MapWorker.iconEyeTypes)or{}
      for id,value in pairs(filters)do eyes[#eyes+1]=tostring(id)..':'..tostring(value)end;table.sort(eyes)
      local signature=table.concat(fields,',')..'/'..table.concat(eyes,',')..'/'..tostring(g_MainRole.PID)..'/'..tostring(g_MainRole.Level)..'/'..tostring(self.curMapScale)..'/'..tostring(self.IconScale)..'/'..tostring(self.curMapLayer)..'/'..tostring(self.isShowIcons)
      local frame=Time.frameCount;local previous=fogViews[self]
      if previous and previous.frame==frame and previous.root==self.mapRoot and previous.blocks==self.FogBlocks and previous.signature==signature then
        stats.fogSkipped=stats.fogSkipped+1;return
      end
      local result=update(self,...);fogViews[self]={frame=frame,root=self.mapRoot,blocks=self.FogBlocks,signature=signature};return result
    end,update)
    local dispose=base.DisposeCustomTag
    if type(dispose)=='function'then A.replace(base,'DisposeCustomTag',function(self,...)
      dropRender(self);fogViews[self]=nil;return dispose(self,...)
    end,dispose)end
  end
  local send=g_SendMsg
  A.replace(_G,'g_SendMsg',function(id,message,...)
    if enabled()and g_MainRole.isRoleLogin and not g_MainRole.isSynchingPlayer and tonumber(id)==21 and selectedRequestLine then
      -- Signed1..10 is an explicit141 selector; the server takes ownership
      -- only from the authenticated ready session, never from this selector.
      local scoped=g_msgfmt:mf_singleint64();scoped:set_id(-selectedRequestLine)
      stats.requests=stats.requests+1;return send(id,scoped,...)
    end
    return send(id,message,...)
  end,send)
  local function installPacket()
    if not g_MsgHandle or type(g_MsgHandle[29])~='function'then return end
    local old=g_MsgHandle[29]
    if packetBinding and(old==packetBinding or A.hook_contains105(old,packetBinding))then return end
    local wrapper=function(message,...)
      if not enabled()then return old(message,...)end
      stats.catalogPackets=stats.catalogPackets+1;stats.catalogPoints=stats.catalogPoints+#(message and message.adds or{})
      local at=now();local ok,result=pcall(old,message,...);local elapsed=(now()-at)*1000
      if elapsed>stats.packetMaxMs then stats.packetMaxMs=elapsed end
      if not ok then stats.errors=stats.errors+1;error(result,0)end;return result
    end
    packetBinding=wrapper;A.replace(g_MsgHandle,29,wrapper,old)
  end
  if g_WorkerBase and type(g_WorkerBase.StartListenLuaEvents)=='function'then
    local old=g_WorkerBase.StartListenLuaEvents
    A.replace(g_WorkerBase,'StartListenLuaEvents',function(self,...)installWorker(self);installBase();return old(self,...)end,old)
  end
  local prior=A.install_market
  A.replace(A,'install_market',function(...)
    local result=prior and prior(...)or nil;if enabled()then installWorker(MapWorker);installBase();installPacket()end;return result
  end,prior)
  local drain=A.drainPathObservation86
  A.drainPathObservation86=function(...)
    return(drain and drain(...)or'')..string.format('v=116 kind=map-ui scopedRequestsTotal=%d catalogPacketsTotal=%d catalogPointsTotal=%d refreshesTotal=%d foreignUiRefreshesSkippedTotal=%d summaryUiRefreshesSkippedTotal=%d uiRefreshesCoalescedTotal=%d supersededIconBatchesCancelledTotal=%d maxPendingIconBatches=%d fogCallsTotal=%d sameFrameFogCallsSkippedTotal=%d refreshMaxMs=%.2f catalogPacketMaxMs=%.2f callbackErrorsTotal=%d gameplayPacketsDropped=false\n',
      stats.requests,stats.catalogPackets,stats.catalogPoints,stats.repaints,stats.foreignSkipped,stats.metadataSkipped,stats.coalesced,stats.cancelledBatches,stats.maxPendingBatches,stats.fogCalls,stats.fogSkipped,stats.refreshMaxMs,stats.packetMaxMs,stats.errors)
  end
  A.mapUi116={stats=stats};installWorker(MapWorker);installBase();installPacket()
end
-- END SCOPED MAP CATALOG AND REPAINT LIFETIME V116

-- BEGIN AUTHORITATIVE MARKET AND MINERAL DEATH PRESENTATION V117
do
  local A=assert(g_LocalAdapter,'local adapter required')
  local stats={deathPlayed=0,deathSkipped=0,marketTransitions=0,petRecallRequests=0,mountRecallRequests=0,syntheticRemoved=0,policySuccess=0,policyFailure=0,rosterPackets=0,rosterWireCount=0,rosterWireMounts=0,rosterRepairs=0}
  local deaths=setmetatable({},{__mode='k'});local boundNpc=nil;local boundRoster=nil
  local function enabled()return A.is_compat_server()end
  local function real(go)return go and not g_IsNull(go)end
  local function time()return tonumber(Time.realtimeSinceStartup)or 0 end
  local function contains(shape,x,z)
    if not shape or not shape.points or #shape.points==0 then return false end
    if shape.kind=='Circle'or shape.kind=='Point'then local p=shape.points[1];return(x-p[1])^2+(z-p[2])^2<=(shape.radius or 0)^2 end
    if shape.kind=='Brush'then
      for i,p in ipairs(shape.points)do local a=shape.points[math.max(1,i-1)];local dx,dz=p[1]-a[1],p[2]-a[2];local n=dx*dx+dz*dz;local q=n>0 and math.max(0,math.min(1,((x-a[1])*dx+(z-a[2])*dz)/n))or 0
        if(x-a[1]-q*dx)^2+(z-a[2]-q*dz)^2<=(shape.radius or 0)^2 then return true end
      end;return false
    end
    local inside,j=false,#shape.points
    for i,p in ipairs(shape.points)do local q=shape.points[j]
      if(p[2]>z)~=(q[2]>z)and x<(q[1]-p[1])*(z-p[2])/(q[2]-p[2])+p[1]then inside=not inside end;j=i
    end
    return inside
  end
  A.worldEditorTradingContains=function()
    if not enabled()or not g_MainRole or not g_MainRole.isRoleLogin or g_MainRole.IsLoading then return nil end
    if tonumber(g_MainRole.LandID)~=1 or not real(g_MainRole.MainRoleTrans)then return false end
    local policy=A.worldEditorTradingPolicy
    if not policy or not policy.enabled then return nil end
    local p=g_ServerShiftPosV3(g_MainRole.MainRoleTrans.position)
    local line=tonumber(g_MainRole.ThreadID)or 1
    for _,zone in ipairs(policy.zones or{})do
      if(zone.line==0 or zone.line==line)and p.y*10>=zone.low and p.y*10<=zone.high and contains(zone.shape,p.x*10,p.z*10)then
        local excluded=false;for _,cut in ipairs(zone.cuts or{})do if contains(cut,p.x*10,p.z*10)then excluded=true;break end end
        if not excluded then return true end
      end
    end
    return false
  end
  local function installNpc()
    if not g_NPC or type(g_NPC.OnDead)~='function'or boundNpc==g_NPC.OnDead then return end
    local old=g_NPC.OnDead;local wrapper
    wrapper=function(self,...)
      if not enabled()then return old(self,...)end
      local material=self.template and tonumber(self.template.material_type)
      if material~=2 and material~=3 and material~=4 then return old(self,...)end
      local record=deaths[self]
      if record and record.tid==self.tid then
        stats.deathSkipped=stats.deathSkipped+1;return
      end
      local ok,result=pcall(old,self,...)
      if not ok then error(result,0)end
      -- Loading/rebinding a corpse's visual is not a new alive-to-dead edge.
      -- Do not mark a pre-load callback as played before a real model exists.
      if real(self.go)and real(self.transform)then deaths[self]={tid=self.tid};stats.deathPlayed=stats.deathPlayed+1 end
      return result
    end
    boundNpc=wrapper;A.replace(g_NPC,'OnDead',wrapper,old)
    local status=g_NPC.OnStatus
    if type(status)=='function'then A.replace(g_NPC,'OnStatus',function(self,...)
      local result=status(self,...)
      if self.status and tonumber(self.status.dead)~=tonumber(g_share.Dead_Status_Dead)then deaths[self]=nil end
      return result
    end,status)end
  end
  local function installRoster()
    if not g_MsgHandle or type(g_MsgHandle[206])~='function'then return end
    local current=g_MsgHandle[206]
    if boundRoster and(current==boundRoster or A.hook_contains105(current,boundRoster))then return end
    local old=current;local wrapper=function(message,...)
      if not enabled()or not message then return old(message,...)end
      stats.rosterPackets=stats.rosterPackets+1;stats.rosterWireCount=#(message.infos or{});stats.rosterWireMounts=0
      for _,info in ipairs(message.infos or{})do if tonumber(info.type)==2 then stats.rosterWireMounts=stats.rosterWireMounts+1 end end
      local result=old(message,...)
      local mismatch=false;local model=g_ModPet and g_ModPet.Pets
      if model then
        for _,info in ipairs(message.infos or{})do local pet=model[info.pid]
          if tonumber(info.tid)>0 and(not pet or pet.tid~=info.tid or tonumber(pet.type)~=tonumber(info.type))then mismatch=true;break end
        end
        if not mismatch then for _,pid in ipairs(message.dels or{})do if model[pid]then mismatch=true;break end end end
      end
      -- Only retry the original data consumer if the exact accepted206 adds/
      -- deletes were not installed. Never invent a pet from server-only tables.
      if mismatch and g_ModPet and type(g_ModPet.OnSynch)=='function'then
        g_ModPet.OnSynch(message);stats.rosterRepairs=stats.rosterRepairs+1
      end
      return result
    end
    boundRoster=wrapper;A.replace(g_MsgHandle,206,wrapper,old)
  end
  local lastInside=nil;local sentPet=nil;local sentMount=nil;local lastPetAt=0;local lastMountAt=0
  local function marketState()
    if not enabled()or not g_MainRole or not g_MainRole.isRoleLogin or g_MainRole.IsLoading then return end
    local inside=A.worldEditorTradingContains()
    -- Floating-home market remains an independent original feature.
    local home=tonumber(g_MainRole.InLaputaID)or 0
    if home>0 then return end
    if inside==nil then return end
    g_MainRole.familyTradeNpcPid=-1;g_MainRole.IsInTradingArea=inside
    if inside~=lastInside then stats.marketTransitions=stats.marketTransitions+1 end;lastInside=inside
    if not inside then sentPet=nil;sentMount=nil;return end
    local now=time();local pet=tonumber(g_MainRole.PetPID)or -1;local mount=tonumber(g_MainRole.RideID)or -1
    if pet>0 and(pet~=sentPet or now-lastPetAt>2)then
      sentPet=pet;lastPetAt=now;g_SendPetOptMsg(pet,g_msgfmt.mf_pet_opt_opt_summon_back);stats.petRecallRequests=stats.petRecallRequests+1
    end
    if mount>0 and(mount~=sentMount or now-lastMountAt>2)then
      sentMount=mount;lastMountAt=now;g_SendPetOptMsg(mount,g_msgfmt.mf_pet_opt_opt_summon_back);stats.mountRecallRequests=stats.mountRecallRequests+1
    end
  end
  local function removeSynthetic()
    if g_MainRole and g_MainRole.Buff and g_MainRole.Buff[1900000001]then
      g_MainRole.Buff[1900000001]=nil;stats.syntheticRemoved=stats.syntheticRemoved+1
      g_PushEvent(g_msg.MSG_SYNCH_BUFF,{update=true,pid=g_MainRole.PID,buff={},addbuffs={},dels={1900000001}})
    end
  end
  local prior=A.install_market
  A.replace(A,'install_market',function(...)
    local result=prior and prior(...)or nil
    if enabled()then installNpc();installRoster();removeSynthetic();marketState()end;return result
  end,prior)
  local drain=A.drainPathObservation86
  A.drainPathObservation86=function(...)
    return(drain and drain(...)or'')..string.format('v=117 kind=world-ui mineralDeathsTotal=%d repeatedMineralDeathsSkippedTotal=%d marketTransitionsTotal=%d petRecallRequestsTotal=%d mountRecallRequestsTotal=%d syntheticSafetyIconsRemovedTotal=%d rosterPacketsTotal=%d lastWireInfos=%d lastWireMounts=%d rosterDataRepairsTotal=%d nativeAuthority=true\n',
      stats.deathPlayed,stats.deathSkipped,stats.marketTransitions,stats.petRecallRequests,stats.mountRecallRequests,stats.syntheticRemoved,stats.rosterPackets,stats.rosterWireCount,stats.rosterWireMounts,stats.rosterRepairs)
  end
  A.worldUi117={stats=stats};installNpc();installRoster();removeSynthetic()
end
-- END AUTHORITATIVE MARKET AND MINERAL DEATH PRESENTATION V117

return 'lua-adapter-prepared'


