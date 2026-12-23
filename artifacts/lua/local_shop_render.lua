-- Render generated products and packaged item icons in the local shop.
local A=g_LocalAdapter
if not A or A.shop_render_version==3 then return 'shop-render-already-installed' end
A.replace(A,'shop_render_installed',true)
A.replace(A,'shop_render_version',3)
local function local_session()
    return A.is_compat_server()
end
local function item_for(info)
    local tid=tonumber(info and info.thirdproductid)
    if not tid or tid<=0 then return nil end
    local item=g_data.find_item(tid)
    return item and item.id and item or nil
end
local function label(cell,path,text)
    local t=cell.transform:Find(path)
    local l=t and t:GetComponent(UILabel)
    if l then l.text=tostring(text or '') end
end
local function active(cell,path,value)
    local t=cell.transform:Find(path)
    if t then t.gameObject:SetActive(value) end
end
local local_sprites={}
local icon_requests={}
local function clear_local_icon(go)
    if g_IsNull(go) then return end
    icon_requests[go]=nil
    local sprite=go:GetComponent(UISprite)
    if sprite and local_sprites[sprite]~=nil then
        sprite.spriteName=''
        sprite.enabled=false
    end
    local texture=go:GetComponent(UITexture)
    if texture then texture.enabled=true end
end
local function show_local_icon(go,item)
    if g_IsNull(go) or not item or not item.icon or item.icon=='' then
        clear_local_icon(go)
        return false
    end
    local texture=go:GetComponent(UITexture)
    local sprite=go:GetComponent(UISprite)
    if not sprite then
        sprite=go:AddComponent(UISprite)
        local_sprites[sprite]=texture or false
    end
    if texture then
        sprite.width=texture.width
        sprite.height=texture.height
        sprite.depth=texture.depth+1
        sprite.pivot=texture.pivot
        sprite.color=Color.white
    end
    -- The shipped Lua UISprite binding resolves "sprite@atlas" names and
    -- loads the matching local atlas synchronously.
    sprite.spriteName=item.icon
    local request={icon=item.icon,attempts=0}
    icon_requests[go]=request
    if sprite.isValid then
        sprite.enabled=true
        if texture then
            texture.mainTexture=nil
            texture.enabled=false
        end
        return true
    end
    sprite.enabled=false
    if texture then texture.enabled=true end
    -- Atlas loading is asynchronous on a cold client. isValid becomes true
    -- after the asset callback; a one-shot check leaves valid goods blank.
    LuaTimer.Add(100,100,function()
        if not local_session() or g_IsNull(go) or g_IsNull(sprite) or icon_requests[go]~=request then return false end
        request.attempts=request.attempts+1
        sprite.spriteName=request.icon
        if sprite.isValid then
            sprite.enabled=true
            if texture and not g_IsNull(texture) then texture.mainTexture=nil;texture.enabled=false end
            return false
        end
        return request.attempts<30
    end)
    return false
end
local function cleanup_local_icons()
    for sprite,texture in pairs(local_sprites) do
        if not g_IsNull(sprite) then
            if texture and not g_IsNull(texture) then texture.enabled=true end
            GameObject.Destroy(sprite)
        end
    end
    local_sprites={}
    icon_requests={}
end
local function patch(w)
    if not local_session() or not w or w.local_cards_version==3 then return end
    A.replace(w,'local_cards_ready',true)
    A.replace(w,'local_cards_version',3)
    local generate=w.OnGenerateChatSlot
    local details=w.ShowGoodsInfoPanel
    if type(generate)~='function' or type(details)~='function' then return end
    A.replace(w,'OnGenerateChatSlot',function(self,id,cell)
        local info=self.goodlist[id]
        if not local_session() then
            local icon=cell.transform:Find('SprIcon')
            if icon then clear_local_icon(icon.gameObject) end
            return generate(self,id,cell)
        end
        local item=item_for(info)
        if item then
            generate(self,id,cell)
            local icon=cell.transform:Find('SprIcon')
            if icon then show_local_icon(icon.gameObject,item) end
            return
        end
        if not info then return end
        label(cell,'LabName',info.goodsname)
        label(cell,'LabPayCount',math.ceil(info.price*info.discount))
        active(cell,'LabCom',false)
        active(cell,'LabNew',false)
        active(cell,'SprRecover',false)
        active(cell,'TimeTable',false)
        local t=cell.transform:Find('SprIcon')
        local texture=t and t:GetComponent(UITexture)
        if texture then texture.mainTexture=nil end
        if t then clear_local_icon(t.gameObject) end
        self:SetOnClick(cell.gameObject,function()
            self:HideSearchSuggest()
            self.curSelectGoodid=info.goodsid
            self.curGoodsInfo=info
            self:ShowGoodsInfoPanel()
        end)
    end)
    A.replace(w,'ShowGoodsInfoPanel',function(self)
        if not local_session() then return details(self) end
        local item=item_for(self.curGoodsInfo)
        if item then
            details(self)
            local icon=self:Find('GoodsInfoPanel/ItemIcon')
            if icon then show_local_icon(icon,item) end
            return
        end
        -- The original panel sets its controls before returning for a missing
        -- item template. Fill the product text and price after that return.
        details(self)
        local info=self.curGoodsInfo
        local icon=self:Find('GoodsInfoPanel/ItemIcon')
        if icon then clear_local_icon(icon) end
        label(self.go,'GoodsInfoPanel/LabName',info.goodsname)
        label(self.go,'GoodsInfoPanel/list_Text/ScrollView/LabNote',info.goodsdepict)
        self:UpdataBuyPrice()
    end)
end
local restore=A.restore
A.replace(A,'restore',function()
    cleanup_local_icons()
    return restore()
end)
local create=g_WorkerBase.NewWorker
A.replace(g_WorkerBase,'NewWorker',function(name)
    local w=create(name)
    if name=='ShopWorker' then
        LuaTimer.Add(1,function()
            if local_session() and ShopWorker==w then patch(w) end
        end)
    end
    return w
end)
if ShopWorker then patch(ShopWorker) end
return 'local-shop-render-installed'
