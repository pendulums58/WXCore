-- WX25-P1-022 ミルルン・ケミストリー
-- 【起】《ターン１回》レベル２以下の＜原子＞のシグニ１体をバニッシュする：あなたのデッキの上からカードを３枚見る。その中からスペルか＜原子＞のシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- 【起】《ゲーム１回》ハプニング《青×0》：あなたと対戦相手のトラッシュからスペルをそれぞれ１枚まで対象とし、このターン、あなたはそれらを使用してもよい。（コストは支払う）
local s,id=GetID()
local function cost_signi(tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_GENSHI) and x:GetLevel()<=2 end,tp,LOCATION_SIGNI,0,nil) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return cost_signi(tp):GetCount()>0 end
    Duel.Banish(Duel.SelectCards(tp,cost_signi(tp),1,1))
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(function(x) return x:IsType(TYPE_SPELL) or (x:IsSigni() and x:IsClass(0,RACE_GENSHI)) end,nil),1,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
  -- 바로 쓰지 않아도 된다. 한 번만(옮기면 다른 카드, FAQ 1·2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local spell=function(x) return x:IsType(TYPE_SPELL) end
    Duel.SelectTarget(tp,spell,tp,LOCATION_TRASH,0,0,1,nil)
    Duel.SelectTarget(tp,spell,tp,0,LOCATION_TRASH,0,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then
        -- [まで] 「このターン」 그 카드
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_USE_FROM_TRASH)
        e1:SetValue(tp)
        e1:SetReset(RESET_PHASE+PHASE_END)
        x:RegisterEffect(e1)
      end
    end
  end)
  c:RegisterEffect(e2)
end
