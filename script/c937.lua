-- SPDi43-14 VOGUE3-EXTREME　ムジカ
-- 【常】：あなたのアタックフェイズの間、対戦相手の中央のシグニゾーンにあるシグニのパワーを－5000する。
-- 【起】《ゲーム１回》ブレイキング《黒×0》：あなたのルリグトラッシュから《リコレクトアイコン》を持たないコストの合計が３以下の黒のアーツ１枚を対象とし、それをルリグデッキに加える。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() and Duel.GetPhase()==PHASE_ATTACK end)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:IsInZone("signi_center") end)
  e1:SetValue(-5000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x)
      return x:IsType(TYPE_ARTS) and x:IsColor(COLOR_BLACK) and x:GetCostTotal()<=3 and not aux.RECOLLECT[x:GetOriginalCode()]
    end,tp,LOCATION_LTRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToLrigDeck(tc) end
  end)
  c:RegisterEffect(e2)
end
