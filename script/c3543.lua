-- WX24-P3-050 大罠　バーニングチョリソー
-- 【自】：このシグニがアタックしたとき、あなたの場に《ちより　第三章》がいる場合、このシグニと同じシグニゾーンにある【マジックボックス】１つを表向きにしトラッシュに置いてもよい。その後、そのカードが【ライフバースト】を持つ場合、対戦相手のシグニ１体を対象とし、それをバニッシュする。【ライフバースト】を持たない場合、このアタックを無効にし、対戦相手が《無》《無》《無》《無》《無》を支払わないかぎり、対戦相手にダメージを与える。
-- 【出】：場に他の＜トリック＞のシグニがない場合、このシグニをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  -- 트래시에 둔 카드의 【出】·「場を離れたとき」는 발동하지 않는다(FAQ 2). 무효가 돼도 상대의 「アタックしたとき」는 발동(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsCardName(3519) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local b=h:IsLocation(LOCATION_SIGNI) and Duel.GetMagicBox(h:GetZone()) or nil
    if not b or not Duel.SelectYesNo(tp) then return end
    local lb=b:IsLifeBurst()
    Duel.TrashMagicBox(b)
    if lb then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if tc then Duel.Banish(tc) end
      return
    end
    Duel.NegateAttack()
    if Duel.CanPayEna(1-tp,"{C}{C}{C}{C}{C}") and Duel.SelectYesNo(1-tp) and Duel.PayEna(1-tp,"{C}{C}{C}{C}{C}") then return end
    Duel.Damage(1-tp)
  end)
  c:RegisterEffect(e1)
  -- 상대의 장의 ＜トリック＞도 본다(FAQ 4)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local g=Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsClass(0,RACE_TRICK) end,tp,LOCATION_SIGNI,LOCATION_SIGNI,nil)
    if g:GetCount()==0 and h:IsLocation(LOCATION_SIGNI) then Duel.Down(h) end
  end)
  c:RegisterEffect(e2)
end
