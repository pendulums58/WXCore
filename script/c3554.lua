-- WX24-P3-066 小罠　ファイヤートーチ
-- 【自】：このシグニがアタックしたとき、このシグニと同じシグニゾーンに【マジックボックス】がある場合、以下の２つから１つを選ぶ。
-- ①対戦相手のパワー2000以下のシグニ１体を対象とし、それをバニッシュする。
-- ②対戦相手のパワー5000以下のシグニ１体を対象とし、このシグニと同じシグニゾーンにある【マジックボックス】１つを表向きにしトラッシュに置いてもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
local function box(h) return h:IsLocation(LOCATION_SIGNI) and Duel.GetMagicBox(h:GetZone()) or nil end
function s.initial_effect(c)
  -- 트래시에 둔 카드의 【出】·「場を離れたとき」는 발동하지 않는다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e) return box(e:GetHandler())~=nil end)
  e1:SetOperation(function(e,tp)
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    local lim=aux.BanishPowerLimit(e,m==0 and 2000 or 5000)
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=lim end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if not tc then return end
    if m==1 then
      local b=box(e:GetHandler())
      if not b or not Duel.SelectYesNo(tp) then return end
      Duel.TrashMagicBox(b)
    end
    Duel.Banish(tc)
  end)
  c:RegisterEffect(e1)
end
