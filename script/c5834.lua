-- WXDi-P14-062 アイン＝サンガ//フェゾーネ
-- 【常】：あなたの場にレベル３の覚醒状態のシグニがあるかぎり、このシグニは「【自】：このシグニがパワー10000以上のシグニとバトルしたとき、そのシグニをトラッシュに置く。」を得る。（バトルによるバニッシュよりも先に発動する）
-- ライフバースト：【エナチャージ１】をする。このターン、次にあなたがシグニによってダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
function s.lv3(tp)
  return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetLevel()==3 and x:IsAwakened() end,tp,LOCATION_SZONE,0,nil):GetCount()>0
end
function s.initial_effect(c)
  -- [の間] 【常】 「【自】：このシグニがパワー10000以上のシグニとバトルしたとき、そのシグニをトラッシュに置く。」(바니시보다 먼저).
  -- 트래시에 둬도 정면과의 배틀이라 데미지는 없다(FAQ 3)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Ability(id,0))
  g:SetCode(EVENT_BATTLE)
  g:SetCondition(function()
    local x=Duel.GetBattleOpponent()
    return x and x:IsSigni() and x:GetPower()>=10000
  end)
  g:SetOperation(function()
    local x=Duel.GetBattleOpponent()
    if x and x:IsLocation(LOCATION_SZONE) then Duel.SendToTrash(x,REASON_EFFECT) end
  end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return s.lv3(e:GetHandlerPlayer()) end)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
  -- 【ダブルクラッシュ】도 데미지 1번이라 막는다. 【ランサー】의 크러시는 못 막는다(FAQ 1·2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    -- [まで] このターン、次に
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetProperty(EFFECT_FLAG_NEXT_USE)
    e1:SetTargetRange(1,0)
    e1:SetValue(aux.DAMAGE.SIGNI)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
