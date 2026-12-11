-- WX24-D5-07 サウザンドアイ・パニッシュ
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
-- 《リコレクトアイコン》［４枚以上］代わりにターン終了時まで、それのパワーを－20000する。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  -- 이 아츠 자신은 체크 존이라 세지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,recollect(tp,4) and -20000 or -8000) end  -- [まで]
  end)
  c:RegisterEffect(e1)
end
