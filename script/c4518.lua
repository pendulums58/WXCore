-- WXDi-CP01-039 コード２４３４　東堂コハク
-- 【出】《白》：あなたの場に他の＜バーチャル＞のシグニがある場合、対戦相手のレベル１のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)
local function other_v(e) local h=e:GetHandler() return Duel.GetMatchingGroup(function(x) return x~=h and virtual(x) end,e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):GetCount()>0 end

function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{W}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if other_v(e) then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==1 end,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end
