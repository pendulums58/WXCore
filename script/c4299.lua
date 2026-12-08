-- WX26-P1-036 メガホン・ガンナー
-- 以下の２つから２つまで選ぶ。
-- ①対戦相手のパワー10000以下のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- ②手札から白のカードを３枚まで捨てる。この方法で捨てたカード１枚につき【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local ms=Duel.SelectModes(tp,0,2,aux.Stringid(id,0),aux.Stringid(id,1))
    local mask=0
    for _,m in ipairs(ms) do
      mask=mask|(1<<m)
      if m==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SZONE,1,1,nil) end
    end
    e:SetLabel(mask)
  end)
  e1:SetOperation(function(e,tp)
    local mask=e:GetLabel()
    if (mask&1)~=0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end
    end
    if (mask&2)~=0 then
      local g=Duel.SelectDiscard(tp,0,3,function(x) return x:IsColor(COLOR_WHITE) end)
      if g:GetCount()>0 then
        Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD)
        Duel.EnaCharge(tp,g:GetCount())
      end
    end
  end)
  c:RegisterEffect(e1)
end
