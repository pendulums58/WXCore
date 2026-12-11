-- WXDi-CP01-004 LazuLight FLASH
-- 【使用条件】【ドリームチーム】白のルリグを１体以上含む
-- 【使用条件】このゲームの間にあなたがリレーピースを使用している
-- 以下の３つから２つまで選ぶ。
-- ①コラボライバー２人を呼ぶ。　②対戦相手のシグニ１体を対象とし、それを手札に戻す。
-- ③あなたのデッキの上からカードを３枚見る。その中からカードを好きな枚数手札に加え、残りをエナゾーンに置く。
local s,id=GetID()
local function cond(e,tp)
  if Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_WHITE) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()==0 then return false end
  return Duel.GetUsedCards(tp,true):Filter(function(x) return x:IsType(TYPE_RELAY) end,nil):GetCount()>=1
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(cond)
  e1:SetDeclare(function(e,tp)
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,1,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) do m=m|(1<<i) end
    e:SetLabel(m)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()&2~=0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m&1~=0 then aux.CallLiver(tp,2) end
    if m&2~=0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
    end
    if m&4~=0 then
      local g=Duel.GetDecktopGroup(tp,3)
      if g:GetCount()>0 then
        Duel.ConfirmCards(tp,g)
        local sg=Duel.SelectCards(tp,g,0,g:GetCount())
        local rest=g:Filter(function(x) return not sg:IsContains(x) end,nil)
        if sg:GetCount()>0 then Duel.SendToHand(sg) end
        if rest:GetCount()>0 then Duel.SendToEna(rest,REASON_EFFECT) end
      end
    end
  end)
  c:RegisterEffect(e1)
end
