-- WXDi-P11-TK04 緑参ノ遊姫　アスレ【ＨＡＲＤ】
-- 【出現条件】《メインフェイズアイコン》手札とエナゾーンからシグニを合計３枚トラッシュに置く
-- 【自】《ターン１回》：あなたのシグニがバトルによって対戦相手のシグニ１体をバニッシュしたとき、【エナチャージ１】をする。
-- 【自】：このシグニがバトルによって対戦相手のシグニ１体をバニッシュしたとき、このシグニをアップする。
-- （レゾナでありクラフトであるシグニはリムーブできず場を離れるとゲームから除外される）
local s,id=GetID()
function s.initial_effect(c)
  -- 루리그 덱에서 메인 페이즈에 낸다(FAQ 1)
  aux.AddResonaProc(c,3,Card.IsSigni,LOCATION_HAND+LOCATION_ENA,TIMING_MAIN)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    local b,x=Duel.GetBanisher(),eg:GetFirst()
    return r&REASON_BATTLE~=0 and b and b:GetControler()==tp and x and x:GetPreviousControler()~=tp
  end)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r)
    local x=eg:GetFirst()
    return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() and x and x:GetPreviousControler()~=tp
  end)
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then Duel.Up(h) end
  end)
  c:RegisterEffect(e2)
end
