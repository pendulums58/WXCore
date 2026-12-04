-- WXDi-P08-050 小装　プロトエナジェ
-- 【出】：あなたのデッキの上からカードを３枚見る。その中から《大装　タマ//メモリア》を１枚まで公開し手札に加え、カード１枚をデッキの一番上に戻し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local t=g:Filter(function(x) return x:IsCardName(5432) end,nil)
    local x=t:GetCount()>0 and Duel.SelectCards(tp,t,0,1):GetFirst()
    if x then
      Duel.RevealCards(Group.CreateGroup(x))
      Duel.SendToHand(x)
    end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()<=1 then return end
    local top=Duel.SelectCards(tp,rest,1,1):GetFirst()
    local bottom=rest:Filter(function(y) return y~=top end,nil)
    Duel.SendToDeckBottom(Duel.SelectOrder(tp,bottom),false)
  end)
  c:RegisterEffect(e1)
end
