-- WXDi-P00-036 紅魔姫　シュブニグラ
-- 【チーム】＜アンシエント・サプライズ＞
-- 【チーム自】：このシグニがアタックしたとき、あなたの場にあるすべてのシグニが赤の場合、対戦相手のパワー１２０００以下のシグニ１体を対象とし、《赤》《赤》を支払ってもよい。そうした場合、それをバニッシュする。
-- 【出】《赤》《赤》《赤》：ターン終了時まで、このシグニは【ダブルクラッシュ】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ATTACK)
  -- 赤青 시그니도 赤이다(FAQ 2)
  e1:SetCondition(function(e,tp)
    return Duel.IsTeam(tp,"アンシエント・サプライズ")
      and Duel.GetMatchingGroup(function(x) return x:IsSigni() and not x:IsColor(COLOR_RED) end,tp,LOCATION_SZONE,0,nil):GetCount()==0
  end)
  e1:SetTarget(aux.BanishPowerTarget(12000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{R}{R}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{R}{R}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{R}{R}{R}")
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,h,EFFECT_DOUBLE_CRUSH) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
