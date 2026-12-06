-- WXDi-P16-094 未来への道標
-- あなたの場にいるルリグ３体が同じチームの場合、以下の２つから１つを選ぶ。
-- ①あなたのトラッシュから【チーム】を持つシグニ１枚を対象とし、それを場に出す。次の対戦相手のターン終了時まで、それのパワーを＋3000する。
-- ②あなたのデッキの上からカードを５枚見る。その中からカードを２枚までエナゾーンに置き、残りを好きな順番でデッキの一番下に置く。
-- ライフバースト：あなたのトラッシュからシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetOperation(function(e,tp)
    if not Duel.SameTeam(tp) then return end
    if e:GetLabel()==0 then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsTeam() end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
      if not (tc and Duel.PutOnField(tc,tp) and tc:IsLocation(LOCATION_SZONE)) then return end
      -- [まで] 다음 상대 턴 종료 시까지
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_UPDATE_POWER)
      e1:SetValue(3000)
      e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
      tc:GrantEffect(e1)
    else
      local g=Duel.GetDecktopGroup(tp,5)
      if g:GetCount()==0 then return end
      Duel.ConfirmCards(tp,g)
      local en=Duel.SelectCards(tp,g,0,2)
      if en:GetCount()>0 then Duel.SendToEna(en,REASON_EFFECT) end
      local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
