-- WX24-P2-026 参式　一衣
-- 【常】：あなたが【ガード】する際、《ガードアイコン》を持つカードを１枚捨てる代わりにあなたのエナゾーンから＜植物＞のシグニ１枚をトラッシュに置いてもよい。
-- 【起】《ゲーム１回》本当の気持ち《緑×0》：各プレイヤーは手札をすべてエナゾーンに置く。その後、あなたは自分のエナゾーンからシグニを１枚まで対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 가드 후보에 에나의 ＜植物＞ 시그니(코어 GUARD_COST_ENA_ALT). 가드 추가 《無》는 따로 낸다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GUARD_COST)
  e1:SetLabel(GUARD_COST_ENA_ALT)
  e1:SetValue(1)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(1,0)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:IsClass(0,RACE_SHOKUBUTSU) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    for _,p in ipairs{tp,1-tp} do
      local h=Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil)
      if h:GetCount()>0 then Duel.SendToEna(h) end
    end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
