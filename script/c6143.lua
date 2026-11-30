-- WXEX2-30 コードラビリンス　ツーテン
-- 【常】：アタックフェイズの間、能力を持たない対戦相手のシグニが場を離れる場合、代わりにデッキの一番下に置かれる。
-- 【出】《白》：このシグニをチアガールにする。
-- 【起】《ターン１回》他の＜迷宮＞のシグニ１体を場からトラッシュに置く：あなたのデッキから＜迷宮＞のシグニ１枚を探して場に出し、デッキをシャッフルする。その後、対戦相手のシグニ１体を対象とし、ターン終了時まで、それは能力を失う。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
s.meikyu=aux.ClassFilter(0,RACE_MEIKYU)
function s.initial_effect(c)
  -- [の間] 【常】 アタックフェイズの間、能力を持たない対戦相手のシグニが場を離れる場合、代わりにデッキの一番下に置かれる
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_FIELD)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_MOVE_REDIRECT)
  e0:SetRange(LOCATION_SZONE)
  e0:SetTargetRange(0,1)
  e0:SetValue(function(e,x,from,to)
    if Duel.GetPhase()==PHASE_ATTACK and from&LOCATION_SZONE~=0 and to&LOCATION_SZONE==0 and x:IsSigni() and not x:HasAbility() then
      return LOCATION_MDECK,true
    end
  end)
  c:RegisterEffect(e0)
  aux.AddCheer(c,aux.Ability(id,1),"{W}")
  -- 상대 시그니가 없어도 쓸 수 있다(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(s.meikyu,tp,LOCATION_SZONE,0,e:GetHandler())
    if chk==0 then return g:GetCount()>0 end
    Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  e3:SetOperation(function(e,tp)
    local x=aux.Search(tp,s.meikyu,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    aux.ShuffleDeck(tp)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      tc:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e9:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e9)
end
