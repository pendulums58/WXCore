-- WX26-P1-043 促成栽培
-- 以下の２つから２つまで選ぶ。
-- ①対戦相手のパワー15000以下のシグニ１体を対象とし、このターン、次にそれがアタックしたとき、そのアタックを無効にする。
-- ②手札から緑のカードを３枚まで捨てる。この方法で捨てたカード１枚につき【エナチャージ１】をする。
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
      if m==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=15000 end,tp,0,LOCATION_SZONE,1,1,nil) end
    end
    e:SetLabel(mask)
  end)
  e1:SetOperation(function(e,tp)
    local mask=e:GetLabel()
    if (mask&1)~=0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) then
        -- [まで] 次にアタックしたとき無効にする
        local e0=Effect.CreateEffect(e:GetHandler())
        e0:SetType(EFFECT_TYPE_SINGLE)
        e0:SetCode(EFFECT_NEGATE_NEXT_ATTACK)
        e0:SetReset(RESET_PHASE+PHASE_END)
        tc:RegisterEffect(e0)
      end
    end
    if (mask&2)~=0 then
      local g=Duel.SelectDiscard(tp,0,3,function(x) return x:IsColor(COLOR_GREEN) end)
      if g:GetCount()>0 then
        Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD)
        Duel.EnaCharge(tp,g:GetCount())
      end
    end
  end)
  c:RegisterEffect(e1)
end
