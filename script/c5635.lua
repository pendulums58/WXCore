-- WXDi-P12-008 みこみこ☆さんさんまぜまぜ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《ディソナアイコン》のシグニが２体以上ある場合、以下の２つから１つを選ぶ。①対戦相手は手札を１枚捨てる。②対戦相手は《無》を支払ってもよい。そうしなかった場合、対戦相手は次の自分のドローフェイズの間にカードを合計１枚までしか引けない。
-- 【出】：対戦相手が手札を２枚捨てないかぎり、カードを２枚引く。
-- 【起】エクシード４：対戦相手のシグニ１体を対象とし、対戦相手が《無》《無》《無》《無》を支払わないかぎり、それをデッキの一番下に置く。
local s,id=GetID()
-- 상대가 cost를 내기로 하고 냈는가
function s.opp_pays(tp,cost)
  return Duel.CanPayEna(1-tp,cost) and Duel.SelectYesNo(1-tp) and Duel.PayEna(1-tp,cost)
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) end,tp,LOCATION_SIGNI,0,nil):GetCount()>=2
  end)
  -- ②의 《無》는 발동할 때 낸다(FAQ 1)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      aux.Discard(1-tp,1)
      return
    end
    if s.opp_pays(tp,"{C}") then return end
    -- [の間] 次の対戦相手のドローフェイズの間
    local now=Duel.GetTurnCount()
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_DRAW_LIMIT)
    e1:SetTargetRange(0,1)
    e1:SetCondition(function() return Duel.GetTurnCount()>now and Duel.GetPhase()==PHASE_DRAW end)
    e1:SetValue(1)
    e1:SetReset(RESET_PHASE+PHASE_DRAW)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  -- 상대 패가 1장이면 버릴 수 없어 2장 뽑는다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()>=2 and Duel.SelectYesNo(1-tp) and aux.Discard(1-tp,2)==2 then return end
    Duel.Draw(tp,2)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetExceedCost(4)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or s.opp_pays(tp,"{C}{C}{C}{C}") then return end
    Duel.SendToDeckBottom(tc,false)
  end)
  c:RegisterEffect(e3)
end
