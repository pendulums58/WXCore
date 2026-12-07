-- WX25-P3-080 幻竜　タラスク
-- 【自】：このシグニがアタックしたとき、以下の２つから１つを選ぶ。
-- ①対戦相手のエナゾーンから対戦相手のセンタールリグと共通する色を持たないカード１枚を対象とし、それをトラッシュに置く。
-- ②あなたの場に緑の＜龍獣＞のシグニがあり対戦相手のエナゾーンにカードが２枚以上ある場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- ライフバースト：手札を１枚捨て、カードを３枚引く。（手札を捨てられなくてもカードを引ける）
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
local function nocommon(x,lc)
  if not lc then return true end
  for _,k in ipairs(COLORS) do if x:IsColor(k) and lc:IsColor(k) then return false end end
  return true
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then
      local lc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
      Duel.SelectTarget(tp,function(x) return nocommon(x,lc) end,tp,0,LOCATION_ENA,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
      return
    end
    local ena=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    if ena:GetCount()>=2 and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_RYUJU) and x:IsColor(COLOR_GREEN) end,tp,LOCATION_SIGNI,0,nil):GetCount()>0 then
      Duel.SendToTrash(Duel.SelectCards(1-tp,ena,1,1),REASON_EFFECT)
    end
  end)
  c:RegisterEffect(e1)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp) aux.Discard(tp,1) Duel.Draw(tp,3) end)
  c:RegisterEffect(e9)
end
