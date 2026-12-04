-- WXDi-P07-049 透天姫　リワト//メモリア
-- 【自】：あなたのアタックフェイズ開始時、以下の３つから１つを選ぶ。
-- ①カードを１枚引くか【エナチャージ１】をする。
-- ②対戦相手のレベル１のシグニ１体を対象とし、それをバニッシュする。
-- ③対戦相手のシグニ１体を対象とし、《無》《無》《無》を支払ってもよい。そうした場合、それを手札に戻す。
-- 【出】：あなたの公開領域に＜天使＞ではない、色を持つ表向きのシグニであるカードがある場合、このシグニを場からトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=e:GetLabel()
    if m==1 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==1 end,tp,0,LOCATION_SZONE,1,1,nil)
    elseif m==2 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m==0 then
      if Duel.SelectOption(tp,aux.Stringid(id,3),aux.Stringid(id,4))==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end
      return
    end
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if m==1 then Duel.Banish(tc)
    elseif Duel.CanPayEna(tp,"{C}{C}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}{C}{C}") and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  -- 공개 영역 = 장·에나·트래시·체크 존. 발동할 때만 본다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local bad=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsFaceup() and x:GetColor()&0x1F~=0 and not x:IsClass(0,RACE_TENSHI) end,tp,LOCATION_SZONE+LOCATION_ENA+LOCATION_TRASH+LOCATION_CHECK,0,nil)
    if bad:GetCount()>0 and h:IsLocation(LOCATION_SZONE) then Duel.SendToTrash(h,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
