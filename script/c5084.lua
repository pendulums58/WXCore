-- WXDi-P03-044 幻獣神　サーベルタイガー
-- 【ハーモニー】赤のルリグ１体（このシグニが場に出たとき、あなたのアップ状態の赤のルリグ１体をダウンしないかぎり、これをダウンする）
-- 【常】：あなたの他のシグニのパワーを＋3000する。
-- 【自】：このシグニがアタックしたとき、【エナチャージ１】をする。その後、このターンにあなたのデッキからカードが３枚以上エナゾーンに移動していた場合、《緑》《赤》《無》を支払ってもよい。そうした場合、対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddHarmony(c,aux.Ability(id,0),1,function(x) return x:IsColor(COLOR_RED) end)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x:IsSigni() and x~=e:GetHandler() end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  -- 이 【エナチャージ１】도 센다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local n=Duel.GetEnaPlacedThisTurn(tp):Filter(function(x) return x:IsPreviousLocation(LOCATION_MDECK) end,nil):GetCount()
    if n<3 or not Duel.CanPayEna(tp,"{G}{R}{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{G}{R}{C}") then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
