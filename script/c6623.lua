-- WXK06-005 コード・ピルルク　ＡＰＥＸ　ＫＥＹ
-- 【常】：あなたのセンタールリグは以下の能力を得る。
-- 【起】《ターン１回》《アタックフェイズアイコン》エクシード２：あなたのトラッシュにあるスペル１枚を対象とし、それをコストを２倍支払って使用する。このターン、それがチェックゾーンから別の領域に移動される場合、代わりにゲームから除外される。
-- 【自】《ターン１回》：あなたがスペルを使用したとき、対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  do
    local g=Effect.CreateEffect(c)
    g:SetType(EFFECT_TYPE_IGNITION)
    g:SetDescription(aux.Ability(id,1))
    g:SetRange(LOCATION_LRIG)
    g:SetExceedCost(2)
    g:SetTiming(TIMING_ATTACK)
    g:SetCountLimit(1)
    g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_SPELL) end,tp,LOCATION_TRASH,0,1,1,nil)
    end)
    g:SetOperation(function(e,tp)
      -- 왼쪽 위 코스트를 2배로 내고 쓴다(그 카드 자신의 감소는 2배 코스트에서 뺀다, FAQ 1. 늘어난 코스트는 2배가 아니다, FAQ 2)
      local tc=Duel.GetFirstTarget()
      if not (tc and tc:IsRelateToEffect(e)) then return end
      -- [の間] 「このターン、それがチェックゾーンから別の領域に移動される場合、代わりにゲームから除外される」
      local ex=Effect.CreateEffect(e:GetHandler())
      ex:SetType(EFFECT_TYPE_FIELD)
      ex:SetCode(EFFECT_MOVE_REDIRECT)
      ex:SetTargetRange(1,1)
      ex:SetValue(function(e2,y,from) if y==tc and from==LOCATION_CHECK then return LOCATION_EXCLUDE end end)
      ex:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(ex,tp)
      Duel.UseFree(tc,tp,true,2)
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
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_USE_CARD)
  e2:SetRange(LOCATION_KEY)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep) return ep==tp and eg:GetFirst():IsType(TYPE_SPELL) end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp,eg)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if not (Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp)) then return end
    Duel.SendToTrash(Duel.SelectEnaCost(tp,"{C}"),REASON_COST)
    Duel.Banish(tc)
  end)
  c:RegisterEffect(e2)
end
