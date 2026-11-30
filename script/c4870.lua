-- WXDi-P00-041 コード２４３４　鈴原るる
-- 【チーム】＜さんばか＞
-- 【チーム常】：あなたのライフクロスはリフレッシュによってトラッシュに移動しない。
-- 【起】《ターン１回》《黒》《無》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－１００００する。あなたのデッキの上からカードを１０枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【チーム常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_NO_REFRESH_LIFE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(1,0)
  e1:SetCondition(function(e) return Duel.IsTeam(e:GetHandlerPlayer(),"さんばか") end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{B}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  -- 덱이 9장 이하면 전부 트래시에 두고 리프레시(FAQ 2)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-10000) end  -- [まで] ターン終了時まで
    Duel.SendToTrash(Duel.GetDecktopGroup(tp,10),REASON_EFFECT)
  end)
  c:RegisterEffect(e2)
end
