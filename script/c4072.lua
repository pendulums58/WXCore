-- WXDi-P11-TK01 白羅星姫　サタン
-- 【出現条件】《メインフェイズアイコン》手札とエナゾーンからシグニを合計２枚トラッシュに置く
-- 【常】：あなたのターンの間、対戦相手はシグニを２体までしか場に出すことができない。（すでに場に３体以上ある場合は２体になるようにシグニをトラッシュに置く）
-- （レゾナでありクラフトであるシグニはリムーブできず場を離れるとゲームから除外される）
local s,id=GetID()
function s.initial_effect(c)
  -- 루리그 덱에서 메인 페이즈에 낸다(FAQ 1)
  aux.AddResonaProc(c,2,Card.IsSigni,LOCATION_HAND+LOCATION_ENA,TIMING_MAIN)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_SIGNI_LIMIT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,1)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetValue(2)
  c:RegisterEffect(e1)
end
