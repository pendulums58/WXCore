-- WXDi-CP01-008 【センター】月ノ美兎　レベル３
-- 【出】：コラボライバー２人を呼ぶ。
-- 【起】コラボライバー１人とコラボする：あなたのトラッシュから黒のシグニ１枚を対象とし、それを場に出す。
-- 【起】《ゲーム１回》＃みとの生放送《黒×0》：各プレイヤーは自分のデッキの上からカードを１０枚トラッシュに置く。その後、あなたは自分のトラッシュからそれぞれ名前の異なるカード３枚を対象とし、それらをデッキに加えてシャッフルする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) aux.CallLiver(tp,2) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCost(aux.CollabCost(1))
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    for _,p in ipairs{tp,1-tp} do
      local g=Duel.GetDecktopGroup(p,10)
      -- 처리 중에는 리프레시하지 않는다(FAQ 1)
      if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    end
    local tr=Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil)
    local pick=Group.CreateGroup()
    for i=1,3 do
      local cand=tr:Filter(function(x) return not pick:IsContains(x) and pick:Filter(function(y) return y:IsCardName(x:GetCode()) end,nil):GetCount()==0 end,nil)
      if cand:GetCount()==0 then break end
      local x=Duel.SelectTarget(tp,function(y) return cand:IsContains(y) end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
      if not x then break end
      pick:AddCard(x)
    end
    if pick:GetCount()==3 then Duel.SendToDeckShuffle(pick,tp) end
  end)
  c:RegisterEffect(e3)
end
