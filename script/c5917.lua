-- WXDi-P15-055 大罠　あや//THE DOOR
-- 【自】《ターン１回》：あなたのターンの間、あなたが《コインアイコン》を１枚以上支払ったとき、あなたのトラッシュから＜闘争派＞のシグニを１枚まで対象とし、それを場に出す。
-- 【起】《コインアイコン》：あなたのデッキの上からカードを３枚トラッシュに置く。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：ターン終了時まで、このシグニは「【自】：このシグニがアタックしたとき、対戦相手のデッキの上からカードを６枚トラッシュに置く。」を得る。
-- ライフバースト：対戦相手のレベル２以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
s.tou=aux.ClassFilter(SYS_TOUSOUHA,0)  -- ＜闘争派＞のシグニ
function s.initial_effect(c)
  -- 이 시그니의 【起】로 낸 때도, ベット로 낸 때도 그 처리 뒤에 발동(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_COIN_PAID)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep) return Duel.GetTurnPlayer()==tp and ep==tp end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.SelectTarget(tp,s.tou,tp,LOCATION_TRASH,0,0,1,nil):GetFirst()
    if tc then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCoinCost(1)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCoinCost(2)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    -- [まで] ターン終了時まで 「【自】：このシグニがアタックしたとき、対戦相手のデッキの上からカードを６枚トラッシュに置く。」
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetOperation(function(e2,tp2)
      local d=Duel.GetDecktopGroup(1-tp2,6)
      if d:GetCount()>0 then Duel.SendToTrash(d,REASON_EFFECT) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e4:SetOperation(aux.BanishOp)
  c:RegisterEffect(e4)
end
