-- WXDi-P11-TK06 黒大幻蟲　オウグソク【ＦＡ】
-- 【出現条件】《メインフェイズアイコン》手札とエナゾーンからシグニを合計３枚トラッシュに置く
-- 【自】：このシグニが場を離れたとき、あなたのトラッシュから黒のシグニ１枚を対象とし、それを手札に加える。
-- 【出】：ターン終了時まで、【チャーム】が付いている対戦相手のすべてのシグニのパワーを－10000する。
-- （レゾナでありクラフトであるシグニはリムーブできず場を離れるとゲームから除外される）
local s,id=GetID()
function s.initial_effect(c)
  -- 루리그 덱에서 메인 페이즈에 낸다(FAQ 1)
  aux.AddResonaProc(c,3,Card.IsSigni,LOCATION_HAND+LOCATION_ENA,TIMING_MAIN)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:GetCharm()~=nil end,tp,0,LOCATION_SZONE,nil):Iter() do
      aux.AddPower(e,x,-10000)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e2)
end
