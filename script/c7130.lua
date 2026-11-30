-- WXK11-059 コードＶＬ　魔使マオ
-- 【自】：このシグニがアタックしたとき、あなたの場にある他のシグニが持つ色が合計２種類以上ある場合、対戦相手は手札を１枚捨てる。
-- 【出】《青×0》：手札を１枚捨て、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return aux.OtherColorCount(e:GetHandler(),tp)>=2 end)
  e1:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e1)
  -- 《青×0》: 코스트가 있는 【出】이라 발동할지 고른다. 패가 없어도 에나 차지는 한다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    aux.Discard(tp,1)
    Duel.EnaCharge(tp,1)
  end)
  c:RegisterEffect(e2)
end
