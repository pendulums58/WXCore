-- WXDi-P10-032 ウリス・アフリクト
-- 【出】：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをあなたのトラッシュにあるカード１枚につき－1000する。
-- 【出】《無》：各プレイヤーは自分のデッキの上からカードを４枚トラッシュに置く。
-- （複数の【出】能力は好きな順番で発動できる）
local s,id=GetID()
function s.initial_effect(c)
  -- 아래 능력을 먼저 발동해도 된다(FAQ 1). 처리할 때 센다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local n=Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil):GetCount()
    if tc and tc:IsRelateToEffect(e) and n>0 then aux.AddPower(e,tc,-1000*n) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}")
  e2:SetOperation(function(e,tp)
    for _,p in ipairs{tp,1-tp} do
      local g=Duel.GetDecktopGroup(p,4)
      if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e2)
end
