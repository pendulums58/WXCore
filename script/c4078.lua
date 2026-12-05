-- WXDi-P11-TK03 緑参ノ遊姫　メリゴラン
-- 【出現条件】《メインフェイズアイコン》手札とエナゾーンからシグニを合計２枚トラッシュに置く
-- 【自】：このシグニがアタックしたとき、あなたのエナゾーンからカードを１枚まで対象とし、それを手札に加える。
-- 【自】：このシグニが場を離れたとき、あなたのエナゾーンからカードを１枚まで対象とし、それを手札に加える。
-- 【出】：【エナチャージ２】
local s,id=GetID()
function s.initial_effect(c)
  -- 루리그 덱에서 메인 페이즈에 낸다(FAQ 1)
  aux.AddResonaProc(c,2,Card.IsSigni,LOCATION_HAND+LOCATION_ENA,TIMING_MAIN)
  for i,code in ipairs{EVENT_ATTACK,EVENT_LEAVE_FIELD} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i))
    e1:SetCode(code)
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,nil,tp,LOCATION_ENA,0,0,1,nil)
    end)
    e1:SetOperation(function(e)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
    end)
    c:RegisterEffect(e1)
  end
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(aux.EnaChargeOp(2))
  c:RegisterEffect(e3)
end
