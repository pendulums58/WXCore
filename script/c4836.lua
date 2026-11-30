-- WXDi-P00-003 アンシエント・エコー (ピース)
-- 【使用条件】あなたの場に赤と青と緑のルリグがいる
-- 対戦相手のパワー１００００以下のシグニ１体を対象とし、それをバニッシュする。カードを２枚引く。ターン終了時まで、あなたのすべてのシグニのパワーを＋３０００する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp)
    for _,col in ipairs({COLOR_RED,COLOR_BLUE,COLOR_GREEN}) do
      if Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()==0 then return false end
    end
    return true
  end)
  e1:SetTarget(aux.BanishPowerTarget(10000))
  -- 대상이 없어도 뽑는다(FAQ 2). ＋3000은 그때 장에 있는 시그니만(FAQ 3)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and tc:GetPower()<=aux.BanishPowerLimit(e,10000) then Duel.Banish(tc) end
    Duel.Draw(tp,2)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do
      aux.AddPower(e,x,3000)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
end
