-- WXEX2-23 天界の花嫁　アルフォウ
-- 【常】：このルリグは対戦相手のセンタールリグのルリグタイプを追加で得る。
-- 【自】：アタックフェイズの間、対戦相手のシグニ１体がバニッシュされたとき、対戦相手のトラッシュからそのシグニ以下のレベルを持つシグニ１枚を対象とし、それを傀儡状態であなたの場に出してもよい。
-- 【起】《ターン１回》《メインフェイズアイコン》《アタックフェイズアイコン》《黒×0》：同じ名前のシグニ２体を対象とし、それらをバニッシュする。
-- 【起】《メインフェイズアイコン》《アタックフェイズアイコン》エクシード１：対戦相手のトラッシュからシグニ１枚を対象とし、それを傀儡状態であなたの場に出す。それの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 상대 센터 루리그의 루리그 타입(첫째)을 더 얻는다. 원래 ＜アルフォウ＞는 그대로(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_ADD_LRIG_TYPE)
  e1:SetRange(LOCATION_LRIG)
  e1:SetValue(function(e)
    local oc=Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),0,LOCATION_LRIG,nil):GetFirst()
    local t=oc and oc:GetLrigTypes() or {}
    for _,v in ipairs(t) do if v~=LRIG_ALFOU then return v end end
    return 0
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_LRIG)
  -- 내 장에 꺼낸 상대 카드(傀儡)는 내 시그니다(FAQ 4·5)
  e2:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return Duel.GetPhase()==PHASE_ATTACK and x and x:GetPreviousControler()~=tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=ev end,tp,0,LOCATION_TRASH,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
  -- 내 시그니와 상대 시그니여도 같은 이름이면(FAQ 6)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_MAIN+TIMING_ATTACK)
  e3:SetCountLimit(1)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local all=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,LOCATION_SZONE,nil)
    local pair=false
    for x in all:Iter() do
      if all:Filter(function(y) return y~=x and y:IsSameName(x) end,nil):GetCount()>0 then pair=true break end
    end
    if not pair then return end
    Duel.SetSelectCheck(function(g)
      if g:GetCount()~=2 then return false end
      local a,b
      for x in g:Iter() do if a then b=x else a=x end end
      return a:IsSameName(b)
    end)
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,LOCATION_SZONE,2,2,nil)
  end)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.Banish(g) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_IGNITION)
  e4:SetDescription(aux.Ability(id,3))
  e4:SetRange(LOCATION_LRIG)
  e4:SetTiming(TIMING_MAIN+TIMING_ATTACK)
  e4:SetExceedCost(1)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_TRASH,1,1,nil)
  end)
  e4:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp,true) end
  end)
  c:RegisterEffect(e4)
end
