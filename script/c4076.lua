-- WX25-P2-TK05 蒼穹将姫　ニヴルヘイム
-- 【出現条件】《メインフェイズアイコン》手札とエナゾーンからシグニを合計２枚トラッシュに置く
-- 【常】：対戦相手はドローフェイズの間にカードを合計１枚までしか引けない。
-- 【自】：このシグニが場を離れたとき、カードを２枚引くか、対戦相手は手札を２枚捨てる。
-- （レゾナでありクラフトであるシグニはリムーブできず場を離れるとゲームから除外される）
local s,id=GetID()
function s.initial_effect(c)
  aux.AddResonaProc(c,2,Card.IsSigni,LOCATION_HAND+LOCATION_ENA,TIMING_MAIN)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_DRAW_LIMIT)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetTargetRange(0,1)
  e1:SetLabel(PHASE_DRAW)  -- 드로 페이즈 동안의 합계(효과로 뽑는 것도)
  e1:SetValue(1)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_LEAVE_FIELD)
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.Draw(tp,2) else aux.Discard(1-tp,2) end
  end)
  c:RegisterEffect(e2)
end
