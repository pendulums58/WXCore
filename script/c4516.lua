-- WXDi-CP01-037 コード２４３４　鈴鹿詩子
-- 【常】：あなたの場にレベル１の＜バーチャル＞のシグニがあるかぎり、このシグニのパワーは＋5000される。
-- 【出】《無》：あなたのデッキの上からカードを５枚見る。その中からレベル１の＜バーチャル＞のシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- ライフバースト：ターン終了時まで、対戦相手のすべてのシグニは能力を失う。カードを１枚引く。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(function(x) return virtual(x) and x:GetLevel()==1 end,e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):GetCount()>0 end)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}")
  e2:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,5,function(x) return virtual(x) and x:GetLevel()==1 end,0,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    -- [まで] ターン終了時まで. 그때 장에 있는 상대 시그니
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do
      local l=Effect.CreateEffect(e:GetHandler())
      l:SetType(EFFECT_TYPE_SINGLE)
      l:SetCode(EFFECT_LOSE_ABILITY)
      l:SetReset(RESET_PHASE+PHASE_END)
      x:RegisterEffect(l)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(lb)
end
