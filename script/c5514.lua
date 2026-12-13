-- WXDi-P09-TK03A コードイート　オンタマ (クラフト)
-- （このクラフトは効果以外によっては場に出せない）
-- 『【常】：これにアクセされているシグニが場を離れる場合、代わりにこれをゲームから除外してもよい。そうした場合、そのシグニをダウンする。』
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 「場を離れる場合、代わりに」: 원인을 가리지 않는다(효과·코스트·배틀·룰). 다운 상태여도 된다(FAQ 2). 다른 대체가 만든 이동도(FAQ 3)
  aux.AddLeaveReplace(c,aux.Ability(id,0),function(e,x)
    Duel.Exclude(e:GetHandler())
    if x and x:IsUp() then Duel.Down(x) end
  end,nil,{range=LOCATION_ACCE,target=function(e,x) return x==e:GetHandler():GetAcceHost() end})
end
