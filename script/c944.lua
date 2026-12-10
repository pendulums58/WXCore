-- SPDi43-21 コードアンシエンツ　Mドリルアーム
-- 【自】：あなたのアタックフェイズ開始時、カードを１枚引いてもよい。そうした場合、対戦相手はカードを１枚引く。
-- 【自】：このシグニがアタックしたとき、あなたの場に《VOGUE3-EXTREME マドカ》がいる場合、以下の２つから１つを選ぶ。
-- ①対戦相手は手札を２枚捨てる。
-- ②対戦相手の手札が０枚の場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
local MADOKA=938
function s.initial_effect(c)
  -- 내가 뽑으면 상대도 반드시(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectYesNo(tp) and Duel.Draw(tp,1)>0 then Duel.Draw(1-tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(MADOKA) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end)
  e2:SetOperation(function(e,tp)
    local o=1-tp
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then aux.Discard(o,2) return end
    if Duel.GetMatchingGroup(nil,o,LOCATION_HAND,0,nil):GetCount()>0 then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then aux.AddPower(e,tc,-5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
