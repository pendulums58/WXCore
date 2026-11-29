-- WXK04-005 カーニバル　－Ｋ－
-- 【常】：あなたのセンタールリグは以下の能力を得る。
-- 【起】《ターン１回》《アタックフェイズアイコン》エクシード１：ターン終了時まで、対象のあなたのシグニ１体はあなたのトラッシュにある対象のシグニ１枚と同じカードになる。
-- 【出】：あなたのデッキからレベル４のシグニを２枚まで探して公開し手札に加え、デッキをシャッフルする。
-- 【起】《アタックフェイズアイコン》このキーを場からルリグトラッシュに置く：ターン終了時まで、対戦相手のすべてのシグニを《サーバント ＺＥＲＯ》にする。
local s,id=GetID()
function s.initial_effect(c)
  do
    local g=Effect.CreateEffect(c)
    g:SetType(EFFECT_TYPE_IGNITION)
    g:SetDescription(aux.Ability(id,1))
    g:SetRange(LOCATION_LRIG)
    g:SetExceedCost(1)
    g:SetTiming(TIMING_ATTACK)
    g:SetCountLimit(1)
    g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
      Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
    end)
    g:SetOperation(function(e,tp)
      local mine,src=nil,nil
      for x in Duel.GetTargets():Iter() do if x:IsLocation(LOCATION_SZONE) then mine=x else src=x end end
      if not (mine and src and mine:IsRelateToEffect(e) and src:IsRelateToEffect(e)) then return end
      -- [まで] ターン終了時まで 「同じカードになる」: 트래시 카드에 인쇄된 원래 정보로(FAQ 4). 걸려 있던 효과는 이어받지 않는다(FAQ 7)
      Duel.BecomeCopy(mine,src:GetOriginalCode(),RESET_PHASE+PHASE_END)
    end)
    local e91=Effect.CreateEffect(c)
    e91:SetType(EFFECT_TYPE_FIELD)
    -- [の間] 【常】 센터 루리그가 얻는다
    e91:SetDescription(aux.Ability(id,0))
    e91:SetCode(EFFECT_GRANT)
    e91:SetRange(LOCATION_KEY)
    e91:SetTargetRange(LOCATION_LRIG,0)
    e91:SetLabelObject(g)
    c:RegisterEffect(e91)
  end
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp,eg)
    -- 「レベル４として扱ってもよい」(EFFECT_ANY_LEVEL) 시그니도 찾을 수 있다
    aux.SearchToHand(tp,function(x) return x:IsSigni() and (x:GetLevel()==4 or x:HasKeyword(EFFECT_ANY_LEVEL)) end,2)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetRange(LOCATION_KEY)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return e:GetHandler():IsLocation(LOCATION_KEY) end
    Duel.SendToLrigTrash(e:GetHandler(),REASON_COST)
  end)
  e3:SetOperation(function(e,tp,eg)
    -- [まで] ターン終了時まで 《サーバント　ＺＥＲＯ》가 된다. 받던 효과는 이어받지 않는다(FAQ 12). 나중에 나온 시그니는 아니다(FAQ 14)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do
      Duel.BecomeCopy(x,aux.SERVANT_ZERO,RESET_PHASE+PHASE_END)
    end
  end)
  c:RegisterEffect(e3)
end
