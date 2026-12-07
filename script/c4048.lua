-- WX25-P2-086 コードアート　Nッククーラー
-- 【自】：このシグニがアタックしたとき、以下の２つから１つを選ぶ。
-- ①あなたの場に黒の＜電機＞のシグニがある場合、カードを１枚引く。
-- ②このターンにあなたがスペルを使用していた場合、対戦相手は手札を１枚捨てる。
-- ライフバースト：対戦相手のルリグ１体を対象とし、それをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      if Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_DENKI) and x:IsColor(COLOR_BLACK) end,tp,LOCATION_SIGNI,0,nil):GetCount()>0 then Duel.Draw(tp,1) end
    elseif Duel.GetSpellsUsedCount(tp)>0 then
      aux.Discard(1-tp,1)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Down(tc) end
  end)
  c:RegisterEffect(e2)
end
