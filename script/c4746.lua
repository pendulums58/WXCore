-- WXDi-D04-010 VJ.WOLF-SYNC
-- 【出】：あなたのライフクロスの一番上を見る。その後、以下の２つから１つを選ぶ。
-- ①あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。
-- ②あなたのライフクロスの一番上のカードをデッキに加えてシャッフルする。そうした場合、あなたのデッキの上からカードを２枚ライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  -- 라이프가 없어도 발동한다. ②는 「そうした場合」 이후를 못 한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local life=Duel.GetLifetopGroup(tp,1)
    if life:GetCount()>0 then Duel.ConfirmCards(tp,life) end
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      aux.ShuffleDeck(tp)
      local top=Duel.GetDecktopGroup(tp,1)
      if top:GetCount()>0 then Duel.SendToLife(top,REASON_EFFECT) end
      return
    end
    if life:GetCount()==0 then return end
    Duel.SendToDeckShuffle(life,tp)
    if not life:GetFirst():IsLocation(LOCATION_MDECK) then return end
    local top=Duel.GetDecktopGroup(tp,2)
    if top:GetCount()>0 then Duel.SendToLife(top,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
