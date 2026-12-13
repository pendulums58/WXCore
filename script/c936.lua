-- SPDi43-13 VJ.WOLF　3rdVerse-ULT
-- 【起】《ダウン》：あなたのシグニ１体を対象とし、ターン終了時まで、それは【Ｓランサー】を得る。
-- 【起】《ゲーム１回》バイブスMAX《緑×0》：ターン終了時まで、このルリグは「【自】《ターン２回》：あなたの効果１つによってあなたのエナゾーンにカードが合計１枚以上置かれたとき、このルリグをアップする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCost(aux.SelfDownCost)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_S_LANCER) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [まで] ターン終了時まで 얻은 【自】. 업 상태여도 횟수를 쓴다(FAQ 2).
    -- 「効果１つによって…合計」: 효과 하나가 끝날 때 한 번(EVENT_EFFECT_TO_ENA, 코스트로 놓인 것은 효과가 아니다)
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,1))
    g:SetCode(EVENT_EFFECT_TO_ENA)
    g:SetRange(LOCATION_LRIG)
    g:SetCountLimit(2)
    g:SetCondition(function(e2,tp2,eg,ep,ev,re,r,rp)
      return rp==tp2 and eg:Filter(function(x) return x:GetControler()==tp2 and x:IsLocation(LOCATION_ENA) end,nil):GetCount()>0
    end)
    g:SetOperation(function(e2) Duel.Up(e2:GetHandler()) end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e2)
end
