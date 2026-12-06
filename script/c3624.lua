-- WX24-P4-042 ハナレ//ポイズンスラッシュ
-- 【出】：このターン、対戦相手のシグニがバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。（この能力の発動後に場に出たシグニにもこの効果の影響を与える）
-- 【出】：ターン終了時まで、対戦相手のすべてのシグニのパワーを－5000する。（この能力の発動後に場に出たシグニはこの効果の影響を受けない）
local s,id=GetID()
function s.initial_effect(c)
  -- 바니시는 한 것이라 「バニッシュされたとき」는 발동한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    -- [の間] 「このターン」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_MOVE_REDIRECT)
    e1:SetTargetRange(0,LOCATION_SIGNI)
    e1:SetValue(aux.REDIRECT.BANISH_TO_TRASH)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do aux.AddPower(e,x,-5000) end
  end)
  c:RegisterEffect(e2)
end
