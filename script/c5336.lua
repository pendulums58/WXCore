-- WXDi-P07-004 Can’t stop Pretty! (ピース)
-- このゲームの間、あなたのセンタールリグは以下の能力を得る。（グロウしても新しいセンタールリグは能力を得たままである）
-- 『【起】《メインフェイズアイコン》《アタックフェイズアイコン》エクシード４（あなたのルリグの下からカードを合計４枚ルリグトラッシュに置く）：対戦相手のシグニ１体を対象とし、対戦相手が手札を３枚捨てないかぎり、それをダウンする。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_IGNITION)
    g:SetDescription(aux.Stringid(id,0))
    g:SetRange(LOCATION_LRIG)
    g:SetTiming(TIMING_MAIN+TIMING_ATTACK)
    g:SetExceedCost(4)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SZONE,1,1,nil)
    end)
    g:SetOperation(function(e2,tp2)
      local tc=Duel.GetFirstTarget()
      if not (tc and tc:IsRelateToEffect(e2)) then return end
      local p=1-tp2
      if Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(p) and aux.Discard(p,3)==3 then return end
      Duel.Down(tc)
    end)
    s.GameCenterGrant(e,tp,g)
  end)
  c:RegisterEffect(e1)
end
-- 「このゲームの間、あなたのセンタールリグは以下の能力を得る」([の間] 그로우해도 새 센터 루리그가 얻는다)
function s.GameCenterGrant(e,tp,g)
  local e1=Effect.CreateEffect(e:GetHandler())
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_GRANT)
  e1:SetTargetRange(LOCATION_LRIG,0)
  e1:SetTarget(function(e2,x) return true end)
  e1:SetLabelObject(g)
  Duel.RegisterEffect(e1,tp)
end
