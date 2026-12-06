-- WXDi-P16-092 コードメイズ　トルネンブラ
-- 【チーム】＜アンシエント・サプライズ＞（あなたの場に＜アンシエント・サプライズ＞のルリグ３体がいるなら【チーム自】が有効になる）
-- 【チーム自】：このシグニがアタックしたとき、以下の３つから１つを選ぶ。①対戦相手のパワー2000以下のシグニ１体を対象とし、それをバニッシュする。②カードを１枚引く。③【エナチャージ１】
-- 【常】：あなたの場に＜アンシエント・サプライズ＞のルリグが３体いないかぎり、このカードはすべての領域で色を失う。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,"アンシエント・サプライズ") end)
  e1:SetOperation(function(e,tp)
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    if m==1 then Duel.Draw(tp,1) return end
    if m==2 then Duel.EnaCharge(tp,1) return end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=aux.BanishPowerLimit(e,2000) end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 모든 영역에서(덱·패·트래시·에나에서도)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EFFECT_CHANGE_COLOR)
  e2:SetRange(LOCATION_SZONE+aux.LOCATION_NONFIELD)
  e2:SetCondition(function(e) return not Duel.IsTeam(e:GetHandlerPlayer(),"アンシエント・サプライズ") end)
  e2:SetValue(0)
  c:RegisterEffect(e2)
end
