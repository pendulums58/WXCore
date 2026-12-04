-- WXDi-P08-081 インサイド・デビルズ (スペル)
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のシグニ１体を対象とし、あなたの＜悪魔＞のシグニ１体を場からトラッシュに置く。そうした場合、ターン終了時まで、それのパワーを－10000する。
-- ②あなたのトラッシュから＜悪魔＞のシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local akuma=aux.ClassFilter(0,RACE_AKUMA)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    else Duel.SelectTarget(tp,akuma,tp,LOCATION_TRASH,0,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if e:GetLabel()==1 then
      if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
      return
    end
    local g=Duel.GetMatchingGroup(akuma,tp,LOCATION_SZONE,0,nil)
    if g:GetCount()==0 then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT)>0 and tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-10000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
