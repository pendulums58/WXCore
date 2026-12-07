-- WX25-CP1-012 錠前サオリ[et omnia vanitas！]
-- 【自】：あなたのルリグかシグニがアタックによって対戦相手のライフクロスを１枚以上クラッシュしたとき、そのアタック終了時、対戦相手が《無》を支払わないかぎり、対戦相手にダメージを与える。
-- 【起】《ゲーム１回》《白×0》：対戦相手のレベル２以下のシグニ１体を対象とし、それを手札に戻す。
-- 【絆起】《ゲーム１回》《白×0》：あなたのデッキの上からカードを５枚見る。その中からシグニを２枚まで場に出し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 어택 자체의 크러시만(【ランサー】·효과의 크러시는 아니다, FAQ 2). 【ダブルクラッシュ】로 2장이어도 한 번(FAQ 1):
  -- 조건은 트리거를 모을 때 한 번 보므로 그 어택(턴·어택 번호)을 표시해 두고 두 번째 크러시는 넘긴다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_CRUSHED)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    local x=Duel.GetCrusher()
    if ep==tp or r&REASON_ATTACK==0 or not x or x:GetControler()~=tp then return false end
    local mark=Duel.GetTurnCount()*1000+Duel.GetAttackCount()
    if e:GetLabel()==mark then return false end
    e:SetLabel(mark)
    return true
  end)
  -- 「そのアタック終了時」: 크러시된 라이프 버스트가 모두 끝난 뒤(FAQ 3)
  e1:SetOperation(function(e,tp)
    local done=false
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_ATTACK_END)
    g:SetCondition(function() return not done end)
    g:SetOperation(function(e2,tp2)
      done=true
      if Duel.CanPayEna(1-tp,"{C}") and Duel.SelectYesNo(1-tp) and Duel.PayEna(1-tp,"{C}") then return end
      Duel.Damage(1-tp)
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetCondition(aux.BondCon())
  e3:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local cand=g:Filter(Card.IsSigni,nil)
    Duel.SetSelectCheck(function(sg) return Duel.CanPutAll(sg,tp) end)
    for x in Duel.SelectCards(tp,cand,0,2):Iter() do Duel.PutOnField(x,tp) end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e3)
end
