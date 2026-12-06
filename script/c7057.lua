-- WXK10-083 コードアート　Ｔ・Ｍ・Ｂ
-- 【出】：このターンと次のターンの間、対戦相手の効果によって、あなたのエナゾーンにあるカードはトラッシュに移動しない。
-- 【出】：あなたの手札から無色ではないカードを１枚までエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp,eg)
    -- 상대 효과로 내 에나 존의 카드가 트래시로 가지 않는다
    -- [の間] 「このターンと次のターンの間」
    local now=Duel.GetTurnCount()
    local e0=Effect.CreateEffect(e:GetHandler())
    e0:SetType(EFFECT_TYPE_FIELD)
    e0:SetCode(EFFECT_NO_MOVE)
    e0:SetTargetRange(LOCATION_ENA,0)
    e0:SetCondition(function() return Duel.GetTurnCount()<=now+1 end)
    e0:SetValue(function(ef,x,to_loc,reason,rp) return reason&REASON_EFFECT~=0 and rp~=tp and to_loc&LOCATION_TRASH~=0 end)
    e0:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e0,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp,eg)
    local h=Duel.GetMatchingGroup(function(x) return x:GetColor()~=0 end,tp,LOCATION_HAND,0,nil)
    if h:GetCount()>0 then local g=Duel.SelectCards(tp,h,0,1) if g:GetCount()>0 then Duel.SendToEna(g) end end
  end)
  c:RegisterEffect(e2)
end
