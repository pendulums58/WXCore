-- WXDi-P03-004 LIFE　LOOP　RESPECTS (ピース)
-- あなたのライフクロスの一番上を見て、以下の２つから１つを選ぶ。
-- ①カードを１枚引く。
-- ②《無》《無》《無》《無》《無》を支払い、あなたのライフクロスの一番上のカードを手札に加える。そうした場合、あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.ConfirmCards(tp,Duel.GetLifetopGroup(tp,1))
    -- ①이면 그대로 둔다(FAQ 1). ②는 라이프가 없으면 아무 일도 없다(FAQ 2)
    local m=Duel.CanPayEna(tp,"{C}{C}{C}{C}{C}") and Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1)) or 0
    if m==0 then Duel.Draw(tp,1) return end
    if not Duel.PayEna(tp,"{C}{C}{C}{C}{C}") then return end
    local top=Duel.GetLifetopGroup(tp,1)
    if top:GetCount()==0 or Duel.SendToHand(top)==0 then return end
    aux.ShuffleDeck(tp)
    local d=Duel.GetDecktopGroup(tp,1)
    if d:GetCount()>0 then Duel.SendToLife(d) end
  end)
  c:RegisterEffect(e1)
end
