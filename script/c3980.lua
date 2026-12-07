-- WX25-P2-005 ブリザード・ウィング
-- このゲームの間、あなたは以下の能力を得る。
-- 『【常】：あなたの手札の枚数の上限は２増える。（６枚から８枚になる）
-- 【自】：あなたのエナフェイズ開始時、カードを１枚引く。（手札か場からエナゾーンにカードを置く前にカードを引く）』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [の間] 「このゲームの間」 플레이어가 얻는 【常】
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_UPDATE_HAND_LIMIT)
    e1:SetTargetRange(1,0)
    e1:SetValue(2)
    Duel.RegisterEffect(e1,tp)
    -- [の間] 「このゲームの間」 플레이어가 얻는 【自】
    local e2=Effect.CreateEffect(h)
    e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e2:SetDescription(aux.Ability(id,1))
    e2:SetCode(EVENT_PHASE_START+PHASE_ENA)
    e2:SetCondition(function(e3,tp2) return Duel.GetTurnPlayer()==tp2 end)
    e2:SetOperation(function(e3,tp2) Duel.Draw(tp2,1) end)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
end
