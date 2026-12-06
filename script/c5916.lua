-- WXDi-P15-054 惨之遊姫　コイントス//THE DOOR
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《貪欲の駄姫　闘争者グズ子》がいる場合、以下の２つから１つを選ぶ。①対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。②このターンにあなたが《コインアイコン》を合計１枚以上支払っていた場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
-- 【起】《ターン１回》《黒》《コインアイコン》《コインアイコン》《コインアイコン》：あなたのトラッシュからシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
s.tou=aux.ClassFilter(SYS_TOUSOUHA,0)  -- ＜闘争派＞のシグニ
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(5874) end,tp,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SZONE,0,nil):GetCount()>0 end)
  e1:SetOperation(function(e,tp)
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    if m==1 and not (Duel.GetCoinsPaid(tp)>=1) then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then aux.AddPower(e,tc,m==0 and -5000 or -8000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  -- 《黒》로 낸 카드도 고를 수 있다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{B}")
  e2:SetCoinCost(3)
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
