-- WXDi-P02-046 コードアンシエンツ　ファラリス
-- 【ハーモニー】ルリグ２体（このシグニが場に出たとき、あなたのアップ状態のルリグ２体をダウンしないかぎり、これをダウンする）
-- 【自】：このシグニがバトルによって対戦相手のシグニをバニッシュしたとき、対戦相手のデッキの上からカードを１０枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddHarmony(c,aux.Ability(id,0),2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() and eg:GetFirst():GetOwner()~=tp
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(1-tp,10)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
