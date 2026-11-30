-- WXK11-006 対極の選択　タマＶＳウリス
-- 【常】：あなたのセンタールリグは以下の能力を得る。
-- 【起】《アタックフェイズアイコン》エクシード２：ターン終了時まで、対象の対戦相手のセンタールリグ１体とシグニ１体は「【常】：アタックできない。」を得る。対戦相手は自分のトラッシュから対象のシグニを１枚まで手札に加える。
-- 【起】《アタックフェイズアイコン》エクシード２：対戦相手のシグニを２体まで対象とし、それらを手札に戻す。対戦相手は自分のトラッシュからあなたの選んだカード１枚をライフクロスに加える。
-- 【自】《ターン１回》：センタールリグ１体がアタックしたとき、そのアタック終了時、そのアタックがすべて【ガード】されていた場合、そのルリグをアップする。
local s,id=GetID()
function s.initial_effect(c)
  local g1=Effect.CreateEffect(c)
  g1:SetType(EFFECT_TYPE_IGNITION)
  g1:SetDescription(aux.Ability(id,1))
  g1:SetRange(LOCATION_LRIG)
  g1:SetTiming(TIMING_ATTACK)
  g1:SetExceedCost(2)
  -- 상대 시그니가 없어도 쓸 수 있다(FAQ 1)
  g1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG,1,1,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  g1:SetOperation(function(e,tp)
    for tc in Duel.GetTargets():Iter() do
      if tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end  -- [まで] ターン終了時まで
    end
    -- 트래시의 시그니는 상대가 대상으로 고른다(FAQ 2)
    local x=Duel.SelectTarget(1-tp,Card.IsSigni,1-tp,LOCATION_TRASH,0,0,1,nil):GetFirst()
    if x then Duel.SendToHand(x) end
  end)
  local g2=Effect.CreateEffect(c)
  g2:SetType(EFFECT_TYPE_IGNITION)
  g2:SetDescription(aux.Ability(id,2))
  g2:SetRange(LOCATION_LRIG)
  g2:SetTiming(TIMING_ATTACK)
  g2:SetExceedCost(2)
  g2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  g2:SetOperation(function(e,tp)
    for tc in Duel.GetTargets():Iter() do
      if tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
    end
    local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_TRASH,nil)
    if g:GetCount()>0 then Duel.SendToLife(Duel.SelectCards(tp,g,1,1)) end
  end)
  -- [の間] 【常】 센터 루리그가 얻는다
  for _,g in ipairs{g1,g2} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EFFECT_GRANT)
    e1:SetRange(LOCATION_KEY)
    e1:SetTargetRange(LOCATION_LRIG,0)
    e1:SetLabelObject(g)
    c:RegisterEffect(e1)
  end
  -- 【自】 어느 플레이어의 센터 루리그든(FAQ 3). 그 어택의 대미지를 모두 【ガード】했을 때만(ダイレクト면 3번 모두, 무효는 아니다. FAQ 5·6)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,3))
  e2:SetCode(EVENT_ATTACK)
  e2:SetRange(LOCATION_KEY)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x:IsType(TYPE_LRIG) and x:IsLocation(LOCATION_LRIG) end)
  e2:SetOperation(function(e,tp,eg)
    local lc=eg:GetFirst()
    -- [の間] 「そのアタック終了時」 한 번. 업한 루리그는 다시 어택할 수 있다(FAQ 4)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_ATTACK_END)
    e1:SetCondition(function(e2,tp2,eg2) return eg2:GetFirst()==lc and Duel.IsAttackGuarded() end)
    e1:SetOperation(function() if lc:IsLocation(LOCATION_LRIG) then Duel.Up(lc) end end)
    e1:SetReset(RESET_ATTACK)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
