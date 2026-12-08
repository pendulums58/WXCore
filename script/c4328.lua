-- WX26-P1-065 凶魔姫　アシュラ
-- 【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをあなたのトラッシュにあるカード５枚につき－1000する。
-- 【出】《黒》：あなたのデッキの上からカードを３枚トラッシュに置く。その後、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをこの方法でトラッシュに置かれたシグニのレベルの合計１につき－1000する。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、ターン終了時まで、それのパワーを－15000する。②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then
      local n=math.floor(Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil):GetCount()/5)
      if n>0 then aux.AddPower(e,tc,-1000*n) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{K}")
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    local lvsum=0
    if g:GetCount()>0 then
      Duel.SendToTrash(g,REASON_EFFECT)
      for x in g:Iter() do
        if x:IsLocation(LOCATION_TRASH) and x:IsSigni() then lvsum=lvsum+x:GetLevel() end
      end
    end
    local og=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,nil)
    if og:GetCount()>0 then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc and tc:IsLocation(LOCATION_SZONE) and lvsum>0 then aux.AddPower(e,tc,-1000*lvsum) end
    end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    if m==0 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  lb:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,tc,-15000) end
    else Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(lb)
end
