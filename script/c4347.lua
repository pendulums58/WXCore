-- WX26-P1-087 光剣の抜刀
-- 以下の２つから１つを選ぶ。
-- ①あなたのデッキの上からカードを５枚見る。その中から＜武勇＞のシグニを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- ②《ライズアイコン》を持つあなたのシグニ１体を対象とし、ターン終了時まで、それは【アサシン】を得る。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    if m==1 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasRiseIcon() end,tp,LOCATION_SZONE,0,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local top=Duel.GetDecktopGroup(tp,5)
      if top:GetCount()==0 then return end
      Duel.ConfirmCards(tp,top)
      local cands=top:Filter(function(x) return x:IsSigni() and x:IsClass(0, RACE_BUYU) end,nil)
      if cands:GetCount()>0 then
        local sg=Duel.SelectCards(tp,cands,0,math.min(2,cands:GetCount()))
        if sg:GetCount()>0 then
          Duel.RevealCards(sg)
          Duel.SendToHand(sg,REASON_EFFECT)
        end
      end
      local rest=top:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    else
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,tc,EFFECT_ASSASSIN) end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(lb)
end
