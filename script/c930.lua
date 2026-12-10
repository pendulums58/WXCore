-- SPDi43-07 羅原姫　Ｍランドセル
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《まほまほ☆さんさんちくちく》がいる場合、対戦相手が手札を２枚捨てないかぎり、あなたは以下の２つから１つを選ぶ。①対戦相手のデッキの上からカードを８枚トラッシュに置く。②対戦相手のライフクロスが０枚の場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
-- 【出】《黒》：対戦相手のシグニ１体を対象とし、対戦相手が手札を１枚捨てないかぎり、ターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
local MAHOMAHO=925
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(MAHOMAHO) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local o=1-tp
    if Duel.GetMatchingGroup(nil,o,LOCATION_HAND,0,nil):GetCount()>=2 and Duel.SelectYesNo(o) and aux.Discard(o,2)==2 then return end
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      Duel.SendToTrash(Duel.GetDecktopGroup(o,8),REASON_EFFECT)
    elseif Duel.GetMatchingGroup(nil,o,LOCATION_LIFE,0,nil):GetCount()==0 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if tc then aux.AddPower(e,tc,-8000) end  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{B}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local o=1-tp
    if Duel.GetMatchingGroup(nil,o,LOCATION_HAND,0,nil):GetCount()>0 and Duel.SelectYesNo(o) and aux.Discard(o,1)==1 then return end
    aux.AddPower(e,tc,-5000)  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
