-- WXDi-P01-037 羅輝石　ローズクォーツ
-- 【チーム】＜No Limit＞
-- 【チーム出】《赤》《赤》：対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【自】：このシグニがアタックしたとき、手札を２枚捨ててもよい。そうした場合、カードを２枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 낼 때 팀이어야 발동할 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{R}{R}")
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,"No Limit") end)
  e1:SetTarget(aux.BanishPowerTarget(12000))
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ATTACK)
  -- 1장 이하면 버릴 수 없다(FAQ 2)
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,2,2),REASON_EFFECT+REASON_DISCARD)==2 then Duel.Draw(tp,2) end
  end)
  c:RegisterEffect(e2)
end
