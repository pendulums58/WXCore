-- WX26-P1-077 コードライド　スケボー
-- 【自】：このシグニがアタックしたとき、以下の２つから１つを選ぶ。
-- ①対戦相手のパワー3000以下のシグニ１体を対象とし、手札から＜乗機＞のシグニを１枚捨ててもよい。そうした場合、それをバニッシュする。
-- ②対戦相手のパワー8000以下のシグニ１体を対象とし、あなたのアップ状態のセンタールリグ１体をダウンしてもよい。そうした場合、それをバニッシュする。
-- 【起】《ターン１回》《コインアイコン》：手札を３枚まで捨てる。この方法で捨てたカードの枚数に等しい枚数のカードを引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    local lim=(m==0) and 3000 or 8000
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=lim end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsLocation(LOCATION_SZONE) then return end
    if e:GetLabel()==0 then
      local f=function(x) return x:IsSigni() and x:IsClass(0, RACE_JOUKI) end
      if Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()>0 and Duel.SelectYesNo(tp) then
        local g=Duel.SelectDiscard(tp,1,1,f)
        if g:GetCount()==1 and Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD) then
          Duel.Banish(tc,REASON_EFFECT)
        end
      end
    else
      local lg=Duel.GetMatchingGroup(function(x) return x:IsUp() end,tp,LOCATION_LRIG,0,nil)
      if lg:GetCount()>0 and Duel.SelectYesNo(tp) then
        local lc=lg:GetFirst()
        if lc then Duel.Down(lc,REASON_EFFECT) if lc:IsDown() then Duel.Banish(tc,REASON_EFFECT) end end
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(1)
  e2:SetOperation(function(e,tp)
    local g=Duel.SelectDiscard(tp,0,3)
    if g:GetCount()>0 then
      Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD)
      Duel.Draw(tp,g:GetCount())
    end
  end)
  c:RegisterEffect(e2)
end
