-- WXDi-P12-034 エルドラ！サーチャー！
-- 【出】：カードを１枚引く。
-- 【出】：あなたのライフクロスの一番上を見る。そのカードをデッキに加えてシャッフルしてもよい。そうした場合、あなたのデッキの一番上のカードをライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local top=Duel.GetLifetopGroup(tp,1)
    if top:GetCount()==0 then return end
    Duel.ConfirmCards(tp,top)
    if not Duel.SelectYesNo(tp) then return end
    Duel.SendToDeckShuffle(top,tp)
    local d=Duel.GetDecktopGroup(tp,1)
    if d:GetCount()>0 then Duel.SendToLife(d,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
