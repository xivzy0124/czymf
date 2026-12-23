-- Reuse shipped NGUI prefabs, atlases and original character workers.
if g_AccountLogin then return 'already-installed' end
local U={mode='closed',inputs={},busy=false}
g_AccountLogin=U
local root=assert(GameObject.Find('UIRoot'))
local original=assert(GameObject.Find('UIRoot/NewLogin'))
local nativeSend=assert(g_SendMsg,'native message sender is not loaded')
local nativeCreate=g_MsgHandle[3]
local nativeController=original:GetComponent('NewLogin02')
local function privateFlow()
  if g_IsNull(root) or g_IsNull(original) then
    assert(U.rebind(),'登录场景尚未加载完成')
  end
  if nativeController then nativeController.enabled=false end
  for _,name in ipairs({'NotePane','PanelNote','NewRoleAskPanel'}) do
    local t=original.transform:Find(name);if t then t.gameObject:SetActive(false) end
  end
end
local function find(parent,path) return assert(parent.transform:Find(path),path).gameObject end
local function clone(source,parent,name)
  local o=GameObject.Instantiate(source)
  o.name=name;o.transform:SetParent(parent.transform,false)
  o.transform.localScale=Vector3.one;o:SetActive(false)
  return o
end
local function pos(o,x,y) o.transform.localPosition=Vector3(x,y,0) end
local function bind(o,fn)
  if not o or g_IsNull(o) then return end
  local b=o:GetComponent(UIButton)
  if b then b.onClick:Clear() end
  local listener=o:GetComponent(UIEventListener) or o:AddComponent(UIEventListener)
  listener.onClick=function() if not U.busy then fn() end end
end
local function text(o,value)
  local l=o:GetComponent(UILabel) or o:GetComponentInChildren(UILabel)
  if l then l.usingTextID=false;l.text=value end
end
local function buttonText(o,value)
  local l=o:GetComponent(UILabel) or o:GetComponentInChildren(UILabel)
  if not l then return end
  l.usingTextID=false;l.alignment=1;l.text=value
  local t=l.transform;local p=t.localPosition
  t.localPosition=Vector3(0,p.y,p.z)
end
local function clearPage()
  if U.panel and not g_IsNull(U.panel) then
    U.panel:SetActive(false)
    if U.ownsPanel then GameObject.Destroy(U.panel) end
    U.panel=nil
  end
  U.inputs={};U.status=nil;U.busy=false
end
function U.rebind()
  local nextRoot=GameObject.Find('UIRoot')
  local nextLogin=GameObject.Find('UIRoot/NewLogin')
  if g_IsNull(nextRoot) or g_IsNull(nextLogin) then return false end
  if root~=nextRoot or original~=nextLogin then
    clearPage()
    for _,cell in ipairs(U.realmCells or{})do if cell and not g_IsNull(cell)then GameObject.Destroy(cell)end end
    U.realmCells=nil;U.serverCell=nil;U.serverBack=nil;U.rolePanel=nil
    root=nextRoot;original=nextLogin
  end
  nativeController=original:GetComponent('NewLogin02')
  if nativeController then nativeController.enabled=false end
  return true
end
function U.bindLocalButton(button,callback) bind(button,callback) end
function U.close() clearPage();U.mode='closed' end
function U.message(value)
  U.busy=false
  if not U.status or g_IsNull(U.status) then
    if not U.rebind() then return false end
    U.auth(false)
  end
  U.status.text=value or ''
  return true
end
local function request(action,a,b,c)
  if U.busy then return end
  U.busy=true
  if U.status then U.status.text='正在连接…' end
  __compat_request(action,a or '',b or '',c or '')
end
local function panel(source,name)
  clearPage()
  U.panel=clone(source,root,name)
  U.ownsPanel=true
  pos(U.panel,0,0)
  local p=U.panel:GetComponent(UIPanel) or U.panel:AddComponent(UIPanel)
  p.depth=500
  return U.panel
end
function U.auth(register)
  privateFlow()
  original:SetActive(true)
  local p=panel(find(original,'PanelAcount'),'PrivateAccountLogin')
  U.mode=register and 'register' or 'login'
  find(p,'debuglogin'):SetActive(false)
  find(p,'SprBg/InputPassWord'):SetActive(false)
  text(find(p,'LabelTitle (4)'),register and '注册账号' or '账号登录')
  local template=find(p,'SprBg/InputAccount')
  local function input(key,placeholder,y,password)
    local o=key=='account' and template or clone(template,template.transform.parent.gameObject,key)
    pos(o,0,y);o:SetActive(true)
    local i=o:GetComponent(UIInput)
    i.onSubmit:Clear();i.onChange:Clear();i.savedAs=''
    i.inputType=password and 2 or 0;i.validation=password and 0 or 3
    i.characterLimit=password and 128 or 20;i.value=''
    i.label.usingTextID=false;i.defaultText=placeholder;i.label.text=placeholder
    U.inputs[key]=i
    return i
  end
  local account=input('account','账号：1～20位英文字母或数字',80,false)
  if U.account then account.value=U.account end
  input('password','请输入密码',20,true)
  if register then input('confirm','请再次输入密码',-40,true) end
  local status=clone(find(p,'LabelTitle (4)'),p,'AccountStatus')
  pos(status,0,-92);status:SetActive(true)
  U.status=status:GetComponent(UILabel);U.status.width=440;U.status.height=42;U.status.fontSize=16
  U.status.usingTextID=false;U.status.text='';U.status.overflowMethod=3
  U.status.color=Color(.38,.37,.44,1)
  local submit=find(p,'SprBg/Confirm');pos(submit,-115,-132)
   buttonText(submit,register and '注册并登录' or '登录')
  find(submit,'Sprite'):SetActive(false)
  local toggle=clone(submit,submit.transform.parent.gameObject,'SwitchAuth');pos(toggle,115,-132)
   buttonText(toggle,register and '返回登录' or '注册账号');toggle:SetActive(true)
  bind(toggle,function() U.auth(not register) end)
  bind(submit,function()
    local a,pw=U.inputs.account.value,U.inputs.password.value
    if #a<1 or #a>20 or not a:match('^[A-Za-z0-9]+$') then U.message('账号只能填写1～20位英文字母或数字');return end
    if #pw<1 then U.message('请输入密码');return end
    local confirm=register and U.inputs.confirm.value or ''
    if register and pw~=confirm then U.message('两次输入的密码不一致');return end
    U.account=a;request(register and 'register' or 'login',a,pw,confirm)
    U.inputs.password.value='';if U.inputs.confirm then U.inputs.confirm.value='' end
  end)
  p:SetActive(true)
end
function U.servers(account,servers)
  privateFlow()
  clearPage();U.account=account;U.mode='servers'
  find(original,'LoginObj'):SetActive(false)
  -- Use the existing full server selection panel and its server-cell prefab.
  U.panel=find(original,'ServerListPanel')
  U.ownsPanel=false
  local p=U.panel:GetComponent(UIPanel) or U.panel:AddComponent(UIPanel);p.depth=500
  local right=find(U.panel,'Right')
  local left=find(U.panel,'Left')
  for n=0,left.transform.childCount-1 do
    local t=left.transform:GetChild(n)
    t.gameObject:SetActive(t.name=='Peace')
    if t.name=='Peace' then text(t.gameObject,'服务器');bind(t.gameObject,function()end) end
  end
  for _,path in ipairs({'WarWorldScrollview','PeaceWorldScrollview','BtnPerson','SelectInputPanel'}) do
    local t=right.transform:Find(path);if t then t.gameObject:SetActive(false) end
  end
  U.serverList=servers or U.serverList or {}
  for _,cell in ipairs(U.realmCells or{})do if cell and not g_IsNull(cell)then GameObject.Destroy(cell)end end
  U.realmCells={}
  local template=find(right,'PeaceServerCell')
  for index,server in ipairs(U.serverList)do
    local cell=clone(template,right,'PrivateRealmCell'..tostring(server.id))
    U.realmCells[#U.realmCells+1]=cell
    -- Keep the native card size; lay out two cards per horizontal row.
    local column=(index-1)%2
    local row=math.floor((index-1)/2)
    pos(cell,-20+column*310,200-row*115)
    for _,name in ipairs({'BgGreen','Btnrole','DetailedPanel','SprNew','SprRe','SprRegression'})do find(cell,name):SetActive(false)end
    text(find(cell,'LabName'),server.name)
    text(find(cell,'LabSID'),'SID: '..tostring(server.id))
    find(cell,'SprStatusUnblocked'):SetActive(server.status=='online')
    find(cell,'SprStatusStop'):SetActive(server.status~='online')
    bind(find(cell,'Bg'),function()
      if server.status=='online'then U.selectedServer=server;request('connect',tostring(server.id))
      else U.message(server.notice or'区服维护中')end
    end)
    cell:SetActive(true)
  end
  U.serverCell=U.realmCells[1]
  -- Disable official category/search callbacks, retaining native return art.
  local function controls(t)
    for _,cell in ipairs(U.realmCells or{})do if t.gameObject==cell then return end end
    local b=t:GetComponent(UIButton)
    if b then
      local o=t.gameObject
      local l=o:GetComponentInChildren(UILabel)
      if l and (l.text=='和平服' or l.text=='和平模式') then
        text(o,'服务器');bind(o,function()end)
      elseif o.name:lower():find('return') or o.name:lower():find('close') then
        U.serverBack=o
        bind(o,function() request('logout') end)
      else o:SetActive(false) end
    end
    for n=0,t.childCount-1 do controls(t:GetChild(n)) end
  end
  controls(U.panel.transform)
  U.panel:SetActive(true)
end
function U.prepareTransport()
  privateFlow()
  -- The private server has no official landing campaign. Use the native
  -- "already shown" flag to skip its empty automatic overlay on world entry.
  -- The original manual activity button continues to work normally.
  g_MainRole.IsShowNewInfo=true
  if U.panel then U.panel:SetActive(false) end
  U.panel=nil;U.status=nil;U.busy=false;U.mode='roles'
  -- Permit the original role UI's create/login packets on its authenticated socket.
  if U.transportSend~=g_SendMsg then
   local guardedSend=g_SendMsg
   U.transportSend=function(id,o)
    local A=g_LocalAdapter
    if A and (A.phase=='role-selection' or A.phase=='creating-role' or A.phase=='login-requested') and id==25 then
      return nativeSend(id,o)
    end
    if A and (A.phase=='role-selection' or A.phase=='creating-role' or A.phase=='login-requested') and (id==2 or id==3) then
      A.phase=id==2 and 'login-requested' or 'creating-role'
      return nativeSend(id,o)
    end
    return guardedSend(id,o)
   end
   g_SendMsg=U.transportSend
  end
  g_MsgHandle[5]=function(o)
    g_LocalAdapter.phase='role-selection'
    g_MainRole.AllRoles=o.roles or {}
    -- Use the shipped ordinary role UI without the SDK new-account tutorial.
    local worker=ChooseRoleWorker
    if worker and not g_IsNull(worker.go) then
      worker.roleInfos={};worker.curSelectPid=-1;worker.SelectRole=nil;worker.IsSendLogin=false
      if #g_MainRole.AllRoles==0 and CreateRoleWorker2 and not g_IsNull(CreateRoleWorker2.go) then
        worker.go:SetActive(false)
        CreateRoleWorker2.go:SetActive(true)
        original:SetActive(false)
      else
        if CreateRoleWorker2 then IronU.DestroyWorker('CreateRoleWorker2') end
        worker.go:SetActive(true);worker:ShowRoles(true)
      end
    else IronU.StartWorker('ChooseRoleWorker') end
    return true
  end
  g_MsgHandle[3]=function(o)
    g_LocalAdapter.phase='role-selection'
    return nativeCreate(o)
  end
  -- Keep NewLogin for workers' existing parent lookups; uncover the 3D scene.
  for _,name in ipairs({'TextureBg1','LoginObj','BtnPlay','PanelAcount'}) do
    local t=original.transform:Find(name);if t then t.gameObject:SetActive(false) end
  end
end
function U.poll()
  if U.mode~='roles' then return end
  local adapter=g_LocalAdapter
  if adapter and not adapter.completedWorldLogin and not adapter.reconnectEnabled
    and (adapter.phase=='authenticating' or adapter.phase=='role-selection'
      or adapter.phase=='creating-role' or adapter.phase=='login-requested')
    and not IronU.IsNetConnected() then
    -- A failure before the first successful role login has no world reconnect
    -- callback. Restore the account page instead of leaving its background bare.
    adapter.phase='entry-disconnected'
    U.failure('角色列表连接已断开，请重新登录；若再次出现，请联系服主检查服务端日志。')
    return
  end
  local creator=CreateRoleWorker2
  if creator and creator.nameinput and not creator.privateAccountBack then
    creator.privateAccountBack=true
    -- Private registration is already committed by our server. The official
    -- SDK's role-upload state is unavailable after changing private sessions.
    creator.SendRegisterRole=function() end
    local back=creator.go.transform:Find('TopLeftAnchor/TopLeftPanel/Details_btn')
    if not back and U.serverBack then
      local o=clone(U.serverBack,creator.go,'BtnReturn')
      back=o.transform
    end
    if back then
      back.name='BtnReturn';back:SetParent(creator.go.transform,false)
      pos(back.gameObject,-510,250);back.gameObject:SetActive(true)
      bind(back.gameObject,function()
        if #g_MainRole.AllRoles==0 then request('servers') else creator:Quit() end
      end)
    end
  end
  local worker=ChooseRoleWorker
  if worker and not worker.privateAccountButtons then
    worker.privateAccountButtons=true
    -- The SDK sale-status cache is absent here. Every role in this list was
    -- supplied by the authenticated private server; retain the native buttons.
    worker.updateCurButton=function(self)
      if not self.Btngo then return end
      self.Btngo:SetActive(self.curSelectPid>0)
      self.RoleSaleContainer:SetActive(false)
      self.BtnCreat:SetActive(self.curSelectPid<=0 and #self.roleInfos<=0
        and #g_MainRole.AllRoles>0 and self.createRoleTimerId==nil)
    end
  end
  if worker and worker.Btngo and not g_IsNull(worker.Btngo) then worker:updateCurButton() end
  if worker and not g_IsNull(worker.go) and worker.RolePanel then
    local back=worker.go.transform:Find('BtnReturn') or worker.go.transform:Find('RolesPanel/BtnReturn')
    -- The shipped role prefab's return control is a close-style icon. Replace
    -- it with the actual last-server selector from the original login UI.
    if back then back.gameObject:SetActive(false) end
    local source=original.transform:Find('AccountInfoPanel/TopLeftAnchor/TopLeftPanel/LabLastServer')
    if source then
      local header=worker.privateServerHeader
      if not header or g_IsNull(header) then
        header=clone(source.gameObject,worker.go,'PrivateCurrentServer')
        pos(header,-420,255)
        worker.privateServerHeader=header
      end
      local server=U.selectedServer or(U.serverList and U.serverList[1])
      text(find(header,'Label'),server and server.name or '游戏服务器')
      header:SetActive(true)
      bind(find(header,'BtnLastServer'),function() request('servers') end)
    end
    local sale=worker.go.transform:Find('ButtomRightAnchor/RoleSaleContainer')
    if sale then sale.gameObject:SetActive(false) end
    -- Rebuild the native role list once the private response has populated it.
    -- ShowRoles reattaches its original start button callback after worker reuse.
    if #g_MainRole.AllRoles>0 and worker.curSelectPid>0 and
        not worker.isLoadingRole and not worker.isLoadingPet and
        worker.privateGoBound~=worker.Btngo then
      worker:ShowRoles(true)
      worker.privateGoBound=worker.Btngo
      worker:updateCurButton()
    end
  end
end
function U.leaveRoles()
  -- Keep the native login scene and its asynchronous resource owners alive
  -- while the server panel is open. Reuse them when the next role list arrives.
  if CreateRoleWorker2 and not g_IsNull(CreateRoleWorker2.go) then CreateRoleWorker2.go:SetActive(false) end
  if ChooseRoleWorker and not g_IsNull(ChooseRoleWorker.go) then
    ChooseRoleWorker:CancelCreateRoleTimer()
    ChooseRoleWorker:ClearRoleListModel()
    ChooseRoleWorker.go:SetActive(false)
  end
  U.rolePanel=nil
  original:SetActive(true)
end
function U.failure(value)
  U.message(value)
end
function U.title()
  privateFlow()
  local button=find(original,'BtnPlay')
  button:SetActive(true)
  bind(button,function() request('open-login') end)
end
-- The launcher deliberately replaces the SDK socket before account authentication.
-- Native WarningWorker retains old callbacks and can report that deliberate close.
-- Suppress only these network dialogs during this bounded transport switch.
local nativeConfirm=g_ConfirmBox
local function networkPrompt(id)
  return id==g_ClientTextID.ReconnectFail or id==g_ClientTextID.PleaseReLogin
end
function U.confirmResume(callback)
  -- Bypass the socket-dialog router for this one authoritative relog prompt.
  return nativeConfirm(g_ClientTextID.PleaseReLogin,'',callback)
end
function U.beginTransport()
  if g_LocalAdapter then g_LocalAdapter.reconnectEnabled=false end
  U.switchingUntil=Time.realtimeSinceStartup+20
  if WarningWorker and not g_IsNull(WarningWorker.ConfirmBox) then
    local label=WarningWorker.ConfirmBox.transform:Find('text'):GetComponent(UILabel)
    if networkPrompt(label.TextID) then
      WarningWorker.ConfirmBox:SetActive(false)
      WarningWorker.ConfirmBox_ConfirmFunc=nil
      WarningWorker:UpdateMouse(false)
    end
  end
end
g_ConfirmBox=function(id,...)
  if networkPrompt(id) and U.switchingUntil and Time.realtimeSinceStartup<U.switchingUntil then
    U.switchPrompts=(U.switchPrompts or 0)+1
    return
  end
  local A=g_LocalAdapter
  if networkPrompt(id) and A and A.require_login
    and (A.resumeFailed or A.reconnectEnabled and not g_MainRole.isRoleLogin) then
    -- Native socket code can retain the original OnReConnectFail closure.
    -- Its SDK scene-reset callback is unsuitable for the private launcher.
    return A.require_login()
  end
  return nativeConfirm(id,...)
end
local nativeClose=U.close
function U.close()
  U.switchingUntil=nil
  return nativeClose()
end

U.title()
return 'native-account-ui-ready'

