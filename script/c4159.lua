-- WX25-P3-093 コードメイズ　テント
-- 【常】：あなたの左のシグニゾーンにある＜迷宮＞のシグニのパワーを＋3000する。
-- 【常】：あなたの右のシグニゾーンにある＜迷宮＞のシグニのパワーを＋3000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니의 좌우가 아니라 내 왼쪽·오른쪽 시그니 존(FAQ 1)
  for i,zone in ipairs{"signi_left","signi_right"} do
    -- [の間] 【常】
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetRange(LOCATION_SIGNI)
    e1:SetTargetRange(LOCATION_SIGNI,0)
    e1:SetTarget(function(e,x) return x:IsSigni() and x:IsClass(0,RACE_MEIKYU) and x:IsInZone(zone) end)
    e1:SetValue(3000)
    c:RegisterEffect(e1)
  end
end
