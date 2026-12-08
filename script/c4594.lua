-- WXDi-CP02-047 銀鏡イオリ[一網打尽]
-- 【出】《無》：以下を３回行う。「対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。対戦相手のデッキの上からカードを２枚トラッシュに置く。」（１回行うたびに改めて対象を決める）
-- 【絆出】：あなたのトラッシュから＜ブルアカ＞のカード１枚を対象とし、それを手札に加える。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{C}")
  e1:SetOperation(function(e,tp)
    for i=1,3 do
      local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,nil)
      if g:GetCount()>0 then
        local tc=Duel.SelectCards(tp,g,1,1):GetFirst()
        if tc then aux.AddPower(e,tc,-5000) end -- [まで]
      end
      local m=Duel.GetDecktopGroup(1-tp,2)
      if m:GetCount()>0 then Duel.SendToTrash(m,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(aux.BondCon())
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,ba,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
