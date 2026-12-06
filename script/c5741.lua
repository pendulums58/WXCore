-- WXDi-P13-050 コードハート　セイヴ//ディソナ
-- 【自】：あなたのアタックフェイズ開始時、このターンにあなたがスペルを使用していた場合、以下の２つから１つを選ぶ。
-- ①カードを１枚引く。②【エナチャージ１】
-- 【出】：あなたの場に《コード・ピルルク・極》がいる場合、あなたのデッキの上からカードを５枚見る。その中からスペル１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- ライフバースト：カードを２枚引く。対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니가 나오기 전에 쓴 스펠도 센다. 조건은 발동할 때 본다(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    if Duel.GetSpellsUsedCount(tp)==0 then return end
    if Duel.SelectOption(tp,aux.STR.DRAW1,aux.STR.ENA_CHARGE1)==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(5703) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end)
  e2:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,5,function(x) return x:IsType(TYPE_SPELL) end,1,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(e3)
end
