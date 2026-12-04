-- WXDi-P05-050 コードアンチ　ビッグフット
-- 【出】《白》：あなたのデッキの上からカードを３枚を見る。その中から白のシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- 【常】：このカードの上にあるシグニのパワーを＋1000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 3장 이하면 있는 만큼(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{W}")
  e1:SetOperation(function(e,tp)
    local f=function(x) return x:IsSigni() and x:IsColor(COLOR_WHITE) end
    local n=Duel.GetDecktopGroup(tp,3):Filter(f,nil):GetCount()>0 and 1 or 0
    local _,rest=aux.ExcavateToHand(tp,3,f,n,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 이 카드가 시그니의 아래에 있을 때
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_UNDER)
  e2:SetTargetRange(LOCATION_SZONE,LOCATION_SZONE)
  e2:SetTarget(function(e,x) return x==e:GetHandler():GetHost() and x:IsSigni() end)
  e2:SetValue(1000)
  c:RegisterEffect(e2)
end
