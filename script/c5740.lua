-- WXDi-P13-049 大罠　あや//ディソナ
-- 【自】：あなたのメインフェイズ以外でこのシグニが場を離れたとき、《青》を支払いあなたのデッキの一番下のカードをトラッシュに置いてもよい。その後、この方法でデッキからトラッシュに置かれたカードがレベル１の場合、カードを３枚引く。レベル２の場合、対戦相手は手札を３枚捨てる。レベル３以上の場合、対戦相手のシグニ１体を対象とし、それをバニッシュする。スペルの場合、対戦相手の手札を見て１枚選び、捨てさせる。
-- 【出】：あなたのデッキの一番下のカードを見る。
local s,id=GetID()
function s.initial_effect(c)
  -- 에나 페이즈에 장에서 에나로 둔 때도. 그 자신으로 《青》를 낼 수 있다(FAQ 1).
  -- 《ムーン・バイツ》는 레벨 1 시그니나 스펠 중 하나로 다룬다. 둘 다로는 다루지 않는다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetCondition(function(e,tp) return not (Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN) end)
  e1:SetOperation(function(e,tp)
    if Duel.GetDeckbottomGroup(tp,1):GetCount()==0 or not Duel.CanPayEna(tp,"{U}") or not Duel.SelectYesNo(tp) then return end
    if not Duel.PayEna(tp,"{U}") then return end
    local x=Duel.GetDeckbottomGroup(tp,1):GetFirst()
    if not x or Duel.SendToTrash(x,REASON_EFFECT)==0 then return end
    local signi=x:IsSigni()
    if not signi and aux.IsLevelSigni(x,1) and Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then signi=true end
    local lv=signi and (x:IsSigni() and x:GetLevel() or 1) or -1
    if signi and lv==1 then
      Duel.Draw(tp,3)
    elseif signi and lv==2 then
      aux.Discard(1-tp,3)
    elseif signi and lv>=3 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.Banish(tc) end
    elseif not signi and x:IsType(TYPE_SPELL) then
      local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
      if h:GetCount()>0 then
        Duel.ConfirmCards(tp,h)
        Duel.SendToTrash(Duel.SelectCards(tp,h,1,1),REASON_EFFECT+REASON_DISCARD)
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDeckbottomGroup(tp,1)
    if g:GetCount()>0 then Duel.ConfirmCards(tp,g) end
  end)
  c:RegisterEffect(e2)
end
