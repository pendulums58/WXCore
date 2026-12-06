-- WX24-P3-TK1A 転生したらレベル１のママ勇者だったけど無双してみた (クラフト)
-- 【常】：このシグニのパワーはこのシグニのレベル１につき＋5000される。
-- 【自】：このシグニが対戦相手のシグニ１体をバニッシュしたとき、このシグニがレベル２以下の場合、このゲームの間、このシグニのレベルを＋１する。
-- 【自】：対戦相手のターン終了時、このシグニがレベル３以上の場合、対戦相手のシグニ１体を対象とし、それとこのシグニをゲームから除外する。
-- 【起】《ターン２回》《赤》：このシグニのパワー以下の対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 처음엔 레벨 1이라 10000(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetValue(function(e) return 5000*e:GetHandler():GetLevel() end)
  c:RegisterEffect(e1)
  -- 레벨이 루리그·리밋을 넘으면 룰 처리로 트래시(크래프트라 제외, FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return Duel.GetBanisher()==e:GetHandler() and x and x:GetPreviousControler()~=tp
  end)
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) or h:GetLevel()>2 then return end
    -- [まで] このゲームの間
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_LEVEL)
    e1:SetValue(1)
    h:RegisterEffect(e1)
  end)
  c:RegisterEffect(e2)
  -- 상대 시그니가 없으면 이 시그니만 제외(FAQ 4)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_TURN_END)
  e3:SetRange(LOCATION_SIGNI)
  e3:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp and e:GetHandler():GetLevel()>=3 end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e)
    local g=Group.CreateGroup()
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if tc and tc:IsRelateToEffect(e) then g:AddCard(tc) end
    if h:IsLocation(LOCATION_SIGNI) then g:AddCard(h) end
    if g:GetCount()>0 then Duel.Exclude(g) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_IGNITION)
  e4:SetDescription(aux.Ability(id,3))
  e4:SetRange(LOCATION_SIGNI)
  e4:SetCountLimit(2)
  e4:SetEnaCost("{R}")
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local p=e:GetHandler():GetPower()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=p end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e4:SetOperation(aux.BanishOp)
  c:RegisterEffect(e4)
end
