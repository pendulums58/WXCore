-- WXDi-CP01-032 コード２４３４　レイン・パターソン
-- 【常】：対戦相手のターンの間、あなたの他のシグニ１体がバニッシュされる場合、代わりにこのシグニをバニッシュしてもよい。
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが＜バーチャル＞の場合、対戦相手のデッキの上からカードを３枚トラッシュに置く。この方法でトラッシュに置かれたシグニのレベルの合計が７の場合、対戦相手のデッキの上からカードを７枚トラッシュに置く。
-- ライフバースト：対戦相手のレベル２以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

function s.initial_effect(c)
  -- [の間] 【常】 여러 체가 바니시되면 하나만 대신한다(FAQ 1)
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_FIELD)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_BANISH_REPLACE)
  e0:SetRange(LOCATION_SIGNI)
  e0:SetTargetRange(LOCATION_SIGNI,0)
  e0:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e0:SetTarget(function(e,x) return x~=e:GetHandler() and x:IsSigni() end)
  e0:SetValue(function(e) return not e:GetHandler():HasNoMove(NOMOVE_BANISH) end)
  e0:SetOperation(function(e) Duel.Banish(e:GetHandler()) end)
  c:RegisterEffect(e0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp)
    if Duel.GetTurnPlayer()~=tp then return false end
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil)
    return g:Filter(function(x) return not virtual(x) end,nil):GetCount()==0
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(1-tp,3)
    if g:GetCount()==0 then return end
    local lv=0
    for x in g:Iter() do if x:IsSigni() then lv=lv+x:GetLevel() end end
    Duel.SendToTrash(g,REASON_EFFECT)
    if lv==7 then
      local g2=Duel.GetDecktopGroup(1-tp,7)
      if g2:GetCount()>0 then Duel.SendToTrash(g2,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(lb)
end
