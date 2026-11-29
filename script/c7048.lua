-- WXK10-074 コードイート　ワラビモチ
-- 【出】《青》：あなたの＜調理＞のシグニ１体を対象とし、あなたのデッキから＜調理＞のシグニ１枚を探してそれの【アクセ】にし、デッキをシャッフルする。
-- 【常】：これにアクセされているシグニは「【自】：このシグニがアタックしたとき、対戦相手の手札を見て、このシグニよりパワーの低いシグニ１枚を選び、捨てさせる。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{U}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_CHOURI) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp,eg)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      local x=aux.Search(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_CHOURI) end,1):GetFirst()
      if x then Duel.Acce(x,tc) end
      aux.ShuffleDeck(tp)
    end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 이 카드가 아크세된 시그니가 【自】를 얻는다
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Ability(id,1))
  g:SetCode(EVENT_ATTACK)
  g:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local hand=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if hand:GetCount()==0 then return end
    Duel.ConfirmCards(tp,hand)
    local cand=hand:Filter(function(x) return x:IsSigni() and x:GetPower()<h:GetPower() end,nil)
    if cand:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,cand,1,1),REASON_EFFECT+REASON_DISCARD) end
  end)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_GRANT)
  e2:SetRange(LOCATION_ACCE)
  e2:SetTargetRange(LOCATION_SZONE,0)
  e2:SetTarget(function(e,x) return x==e:GetHandler():GetAcceHost() end)
  e2:SetLabelObject(g)
  c:RegisterEffect(e2)
end
