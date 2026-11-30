-- WXK11-051 コードＶＬ　ルイス・キャミ―
-- 【自】：このシグニがアタックしたとき、対戦相手のレベル２以下のシグニ１体を対象とし、あなたの場にある他のシグニが持つ色が合計２種類以上ある場合、それを手札に戻す。
-- 【出】《白》《無》：あなたのデッキから無色ではないレベル３以下のシグニ１枚を探して公開し手札に加え、デッキをシャッフルする。
local s,id=GetID()
-- 「あなたの場にある他のシグニが持つ色が合計Ｎ種類」: 무색은 세지 않는다. 두 색을 가진 시그니는 혼자서 2가지(FAQ 1·2)
function s.colors(h,tp)
  local bits=0
  for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,h):Iter() do bits=bits|x:GetColor() end
  local n=0
  for _,col in ipairs{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK} do if bits&col~=0 then n=n+1 end end
  return n
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and s.colors(e:GetHandler(),tp)>=2 then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{W}{C}")
  e2:SetOperation(function(e,tp)
    aux.SearchToHand(tp,function(x) return x:IsSigni() and x:GetColor()~=0 and x:IsLevelBetween(0,3) end,1)
  end)
  c:RegisterEffect(e2)
end
