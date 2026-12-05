-- WXDi-P09-044 コードオーダー　メル//メモリア
-- 【出】：あなたのデッキの上からカードを２枚このシグニの下に置く。（表向きで置く）
-- 【起】《緑》：あなたのデッキの上からカードを２枚見る。その中から１枚をこのシグニの下に置き、残りを好きな順番でデッキの一番下に置く。
-- 【起】このシグニの下から同名のカード２枚をトラッシュに置く：ターン終了時まで、このシグニは【ランサー】を得る。
-- 【起】《コインアイコン》：ターン終了時まで、このシグニのパワーを＋5000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 떠나면 아래 카드는 룰 처리로 트래시(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local h,g=e:GetHandler(),Duel.GetDecktopGroup(tp,2)
    if g:GetCount()>0 and h:IsLocation(LOCATION_SZONE) then Duel.PutUnder(h,g) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetEnaCost("{G}")
  e2:SetOperation(function(e,tp)
    local h,g=e:GetHandler(),Duel.GetDecktopGroup(tp,2)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    if x and h:IsLocation(LOCATION_SZONE) then Duel.PutUnder(h,x) end
    local r=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if r:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,r),false) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local u=e:GetHandler():GetUnderGroup()
    if chk==0 then
      for x in u:Iter() do
        if u:Filter(function(y) return y~=x and y:IsSameName(x) end,nil):GetCount()>0 then return true end
      end
      return false
    end
    Duel.SetSelectCheck(function(g) local a=g:GetFirst() return g:GetCount()<2 or g:Filter(function(y) return y~=a and y:IsSameName(a) end,nil):GetCount()>0 end)
    Duel.SendToTrash(Duel.SelectCards(tp,u,2,2),REASON_COST)
  end)
  e3:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,h,EFFECT_LANCER) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_IGNITION)
  e4:SetDescription(aux.Ability(id,3))
  e4:SetRange(LOCATION_SZONE)
  e4:SetCoinCost(1)
  e4:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then aux.AddPower(e,h,5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e4)
end
