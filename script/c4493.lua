-- WXDi-CP01-014 【アシスト】アンジュ　レベル１【愛】
-- 【出】：あなたのデッキの上からカードを７枚見る。その中から白と黒のシグニをそれぞれ１枚まで公開し手札に加え、残りをシャッフルしてデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 흰색이면서 검은색인 시그니는 한쪽씩으로 2장 가능(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,7)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local w=Duel.SelectCards(tp,g:Filter(function(x) return x:IsSigni() and x:IsColor(COLOR_WHITE) end,nil),0,1)
    local b=Duel.SelectCards(tp,g:Filter(function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) and not w:IsContains(x) end,nil),0,1)
    local sg=Group.CreateGroup()
    sg:Merge(w) sg:Merge(b)
    if sg:GetCount()>0 then
      Duel.RevealCards(sg)
      Duel.SendToHand(sg)
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest,true) end
  end)
  c:RegisterEffect(e1)
end
