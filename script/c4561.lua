-- WXDi-CP02-010 空崎ヒナ[終幕イシュ・ボシェテ]
-- 【自】《ターン１回》：あなたのターンの間、コストか効果１つによっていずれかのプレイヤーのデッキからカードが合計３枚以上トラッシュに置かれたとき、ターン終了時まで、対戦相手のすべてのシグニのパワーを－3000する。
-- 【起】《ゲーム１回》《黒×0》：あなたのトラッシュからそれぞれレベルの異なるシグニ２枚を対象とし、それらを場に出す。
-- 【絆起】《ターン１回》《無》《無》：あなたのトラッシュからシグニ１枚を対象とし、それを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_DECK_TO_TRASH)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return Duel.GetTurnPlayer()==tp and (r&(REASON_COST+REASON_EFFECT))~=0 and eg:GetCount()>=3
  end)
  e1:SetOperation(function(e,tp)
    -- [まで] ターン終了時まで(발동 시 장에 있던 시그니만, FAQ 2)
    for tc in Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,nil):Iter() do
      aux.AddPower(e,tc,-3000)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    -- 반드시 2장 대상(FAQ 3)
    Duel.SetSelectCheck(function(sg)
      return sg:GetCount()==2 and aux.DistinctLevels(sg)
    end)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_TRASH,0,2,2,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tg=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if tg:GetCount()>0 then Duel.PutOnField(tg,tp) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1)
  e3:SetEnaCost("{C}{C}")
  e3:SetCondition(aux.BondCon())
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e3)
end
