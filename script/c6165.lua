-- WXEX2-52 フィア＝キョゲン
-- 【自】：あなたの効果によって対戦相手のシグニのパワーが減ったとき、ターン終了時まで、このシグニのパワーを減った値と同じだけ＋（プラス）する。
-- 【出】《黒》：このシグニをチアガールにする。
-- 【起】《ターン１回》《黒》：あなたのトラッシュからパワーの合計がこのシグニのパワー以下になるように＜毒牙＞のシグニを２枚まで対象とし、それらを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- 【自】 「あなたの効果によって対戦相手のシグニのパワーが減ったとき…」는 아직(파워가 줄었을 때의 이벤트가 없다)
  aux.AddCheer(c,aux.Ability(id,1),"{B}")
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetEnaCost("{B}")
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lim=e:GetHandler():GetPower()
    Duel.SetSelectCheck(function(g)
      local sum=0
      for x in g:Iter() do sum=sum+x:GetPower() end
      return sum<=lim
    end)
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_DOKUGA),tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e3:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end
    end
  end)
  c:RegisterEffect(e3)
end
