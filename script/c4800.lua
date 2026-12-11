-- WXDi-D08-010 緑姫・増強
-- 【出】：このターン、次にあなたがダメージを受ける場合、代わりにダメージを受けない。
-- 【出】《無》《無》：ターン終了時まで、あなたのすべてのシグニのパワーを＋5000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    -- [の間] 「このターン、次に」
    local d=Effect.CreateEffect(e:GetHandler())
    d:SetType(EFFECT_TYPE_FIELD)
    d:SetCode(EFFECT_NO_DAMAGE)
    d:SetProperty(EFFECT_FLAG_NEXT_USE)
    d:SetTargetRange(1,0)
    d:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(d,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}{C}")
  e2:SetOperation(function(e,tp)
    -- [まで] 처리할 때 장에 있는 시그니
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do aux.AddPower(e,x,5000) end
  end)
  c:RegisterEffect(e2)
end
