-- WXDi-P16-093 アイン＝M・ボール
-- 【チーム】＜DIAGRAM＞
-- 【チーム自】：あなたのアタックフェイズ開始時、対戦相手はカードを１枚引き、あなたは対戦相手の手札を１枚見ないで選び、捨てさせる。この効果で捨てられたシグニのレベル１につき対戦相手のデッキの上からカードを１枚トラッシュに置く。この効果でスペルが捨てられた場合、【エナチャージ１】をする。
-- 【常】：あなたの場に＜DIAGRAM＞のルリグが３体いないかぎり、このカードはすべての領域で色を失う。
local s,id=GetID()
function s.initial_effect(c)
  -- 양면 카드는 앞면(스펠)으로 본다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.IsTeam(tp,"DIAGRAM") end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(1-tp,1)
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()==0 then return end
    local x=Duel.SelectCards(tp,h,1,1):GetFirst()
    local signi,lv,spell=x:IsSigni(),x:GetLevel(),x:IsType(TYPE_SPELL)
    if Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD)==0 then return end
    if signi and lv>0 then
      local g=Duel.GetDecktopGroup(1-tp,lv)
      if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    end
    if spell then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 모든 영역에서(덱·패·트래시·에나에서도)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EFFECT_CHANGE_COLOR)
  e2:SetRange(LOCATION_SZONE+aux.LOCATION_NONFIELD)
  e2:SetCondition(function(e) return not Duel.IsTeam(e:GetHandlerPlayer(),"DIAGRAM") end)
  e2:SetValue(0)
  c:RegisterEffect(e2)
end
