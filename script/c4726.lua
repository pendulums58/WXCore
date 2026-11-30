-- WXDi-D02-23 コード２４３４　御伽原江良
-- 【出】《無》《無》：あなたの場に《コード２４３４　森中花咲》がある場合、あなたのトラッシュから《ガードアイコン》を持つシグニ１枚を対象とし、それを手札に加える。
-- 【出】《白》《白》《無》：あなたの場に＜バーチャル＞のシグニが３体以上ある場合、対戦相手のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
local HANASAKI=4725  -- コード２４３４　森中花咲
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{C}{C}")
  -- 코스트로 낸 《ガードアイコン》 시그니도 대상으로 할 수 있다(FAQ 1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if s.hanasaki(tp) then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and s.hanasaki(tp) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{W}{W}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if s.virtual3(tp) then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and s.virtual3(tp) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
function s.hanasaki(tp)
  return Duel.GetMatchingGroup(function(x) return x:GetCode()==HANASAKI end,tp,LOCATION_SIGNI,0,nil):GetCount()>0
end
function s.virtual3(tp)
  return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_VIRTUAL),tp,LOCATION_SIGNI,0,nil):GetCount()>=3
end
