-- WXDi-P16-055 極門天姫　ヨグニグラ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にカード名に《扉の俯瞰者》を含むルリグがいる場合、以下の２つから１つを選ぶ。
-- ①あなたのトラッシュから《ガードアイコン》を持つシグニ１枚を対象とし、《白》を支払ってもよい。そうした場合、それを手札に加える。
-- ②対戦相手のシグニ１体を対象とし、《黒》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－10000する。
-- 【起】《ターン１回》《黒×0》：あなたのデッキの上からカードを３枚トラッシュに置く。
local s,id=GetID()
-- 카드명에 《扉の俯瞰者》를 포함하는 루리그(WXDi-P16-001B·008·013)
function s.door(tp)
  return Duel.GetMatchingGroup(function(x) return x:IsCardName(5957) or x:IsCardName(5964) or x:IsCardName(5969) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
function s.initial_effect(c)
  -- ①은 《白》를 내기 전에 대상을 고른다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and s.door(tp) end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
      if tc and Duel.CanPayEna(tp,"{W}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}") and tc:IsLocation(LOCATION_TRASH) then Duel.SendToHand(tc) end
    else
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc and Duel.CanPayEna(tp,"{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}") then aux.AddPower(e,tc,-10000) end  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
