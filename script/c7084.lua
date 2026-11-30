-- WXK11-013 因果の均衡　ウルトゥムＶＳリワト
-- 【常】：あなたのセンタールリグは以下の能力を得る。
-- 【起】《アタックフェイズアイコン》エクシード２：あなたのすべてのシグニを場からトラッシュに置く。その後、あなたのトラッシュからこの方法でトラッシュに置いたシグニと同じ枚数までシグニを対象とし、それらを場に出す。
-- 【常】：センタールリグのリミットは１減る。（お互いのセンタールリグに影響する）
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_IGNITION)
  g:SetDescription(aux.Ability(id,1))
  g:SetRange(LOCATION_LRIG)
  g:SetTiming(TIMING_ATTACK)
  g:SetExceedCost(2)
  g:SetOperation(function(e,tp)
    -- 레조나는 루리그 덱으로 가므로 세지 않는다(FAQ 3). 방금 놓은 시그니도 대상(FAQ 2)
    local field=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil)
    Duel.SendToTrash(field,REASON_EFFECT)
    local n=field:Filter(function(x) return x:IsLocation(LOCATION_TRASH) end,nil):GetCount()
    if n==0 then return end
    for tc in Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,0,n,nil):Iter() do Duel.PutOnField(tc,tp) end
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
  -- [の間] 【常】 양쪽 센터 루리그. 넘치면 룰 처리로 시그니를 트래시에(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EFFECT_UPDATE_LIMIT)
  e2:SetRange(LOCATION_KEY)
  e2:SetTargetRange(LOCATION_LRIG,LOCATION_LRIG)
  e2:SetValue(-1)
  c:RegisterEffect(e2)
end
