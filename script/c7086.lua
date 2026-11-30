-- WXK11-015 反覆する思念　ピルルクＶＳリメンバ
-- 【常】：あなたのセンタールリグは以下の能力を得る。
-- 【起】《アタックフェイズアイコン》エクシード２：対戦相手のシグニを２体まで対象とし、それらをダウンする。手札を３枚捨てる。
-- 【自】：シグニ１体がダウン状態になったとき、そのシグニを凍結する。
-- （凍結されたシグニは次の自分のアップフェイズにアップしない）
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_IGNITION)
  g:SetDescription(aux.Ability(id,1))
  g:SetRange(LOCATION_LRIG)
  g:SetTiming(TIMING_ATTACK)
  g:SetExceedCost(2)
  g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  -- 패가 없어도 쓸 수 있고, 2장 이하면 있는 만큼 버린다(FAQ 1)
  g:SetOperation(function(e,tp)
    for tc in Duel.GetTargets():Iter() do
      if tc:IsRelateToEffect(e) then Duel.Down(tc) end
    end
    aux.Discard(tp,3)
  end)
  -- [の間] 【常】 센터 루리그가 얻는다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_KEY)
  e1:SetTargetRange(LOCATION_LRIG,0)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
  -- 【自】 어느 플레이어의 시그니든, 어택·효과·코스트로 다운했을 때(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_BECAME_DOWN)
  e2:SetRange(LOCATION_KEY)
  e2:SetCondition(function(e,tp,eg) return eg:GetFirst():IsSigni() end)
  e2:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    if x:IsLocation(LOCATION_SZONE) then Duel.Freeze(x) end
  end)
  c:RegisterEffect(e2)
end
