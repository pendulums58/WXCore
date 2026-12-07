-- WX25-P2-008 夢幻泡影
-- このアーツを使用する際、あなたのルリグデッキからアーツ１枚をルリグトラッシュに置いてもよい。そうした場合、このアーツの使用コストは《無×3》減る。
-- このターン、あなたはパワー12000以上のシグニによってダメージを受けない。
-- 《リコレクトアイコン》［４枚以上］追加でシグニを２体まで対象とし、ターン終了時まで、それらのパワーを＋10000する。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  aux.ArtsDiscount(e1,nil,"{C}{C}{C}")
  -- 상대 시그니도 고를 수 있다(FAQ 2)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if recollect(tp,4) then Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SIGNI,LOCATION_SIGNI,0,2,nil) end
  end)
  e1:SetOperation(function(e,tp)
    -- [の間] 「このターン」 데미지를 줄 때의 파워를 본다
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetTargetRange(1,0)
    e1:SetTarget(function(e2,x) return x:IsSigni() and x:GetPower()>=12000 end)
    e1:SetValue(aux.DAMAGE.SIGNI)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
    if not recollect(tp,4) then return end
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then aux.AddPower(e,x,10000) end
    end
  end)
  c:RegisterEffect(e1)
end
