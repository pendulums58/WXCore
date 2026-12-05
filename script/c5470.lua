-- WXDi-P09-010 絶歌の駄姫　グズ子
-- 【出】：あなたのデッキの上からカードを５枚見る。その中からカード１枚をトラッシュに置き、残りを好きな順番でデッキの一番下に置く。
-- 【起】《ターン１回》《黒》《無》：あなたのトラッシュからシグニ１枚を対象とし、それを場に出す。
-- 【起】《ゲーム１回》《黒×0》：このターン、あなたのシグニ１体が効果によって場に出たとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 1장은 반드시 트래시에(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    if x then Duel.SendToTrash(x,REASON_EFFECT) end
    local r=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if r:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,r),false) end
  end)
  c:RegisterEffect(e1)
  -- 에나 코스트로 트래시에 간 시그니도(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{B}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    -- [の間] このターン
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,2))
    e1:SetCode(EVENT_ON_PLAY)
    e1:SetCondition(function(e2,tp2,eg,ep,ev,re,r)
      local x=eg:GetFirst()
      return x and x:IsSigni() and x:GetControler()==tp and (r&REASON_EFFECT)~=0
    end)
    e1:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    end)
    -- 플레이어에 건 효과라 핸들러가 없다: 파워 효과는 이 루리그의 것으로 만든다
    e1:SetOperation(function(e2)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e2) then aux.AddPower(e,tc,-8000) end  -- [まで] ターン終了時まで
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
