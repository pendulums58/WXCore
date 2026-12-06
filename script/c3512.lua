-- WX24-P3-010 パープル・デイズ
-- このアーツを使用する際、あなたのシグニを好きな数場からトラッシュに置く。このアーツの使用コストはこの方法でトラッシュに置いたシグニ１体につき《黒×1》減る。
-- 《リコレクトアイコン》［４枚以上］ターン終了時まで、対戦相手のすべてのシグニは「【自】：このシグニがアタックしたとき、ターン終了時まで、このシグニのパワーを－15000する。」を得る。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
local function mine(tp) return Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil) end
function s.initial_effect(c)
  local sel=nil
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetMinCost(function(e,tp,base) return Duel.ReduceCost(base,"{B}",mine(tp):GetCount()) end)
  e1:SetDeclare(function(e,tp)
    local base,g=Duel.GetUseCost(),mine(tp)
    local lo=0
    while lo<g:GetCount() and not Duel.CanPayEna(tp,Duel.ReduceCost(base,"{B}",lo)) do lo=lo+1 end
    sel=Duel.SelectCards(tp,g,lo,g:GetCount())
    Duel.SetUseCost(Duel.ReduceCost(base,"{B}",sel:GetCount()))
  end)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if sel and sel:GetCount()>0 then Duel.SendToTrash(sel,REASON_COST) end
  end)
  -- 0 이하로 바니시되면 배틀·데미지 없음(FAQ 2)
  e1:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do
      -- [まで] ターン終了時まで 「【自】：このシグニがアタックしたとき、ターン終了時まで、このシグニのパワーを－15000する。」
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Stringid(id,0))
      g:SetCode(EVENT_ATTACK)
      g:SetOperation(function(e2) local h=e2:GetHandler() if h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e2,h,-15000) end end)
      g:SetReset(RESET_PHASE+PHASE_END)
      x:GrantEffect(g)
    end
  end)
  c:RegisterEffect(e1)
end
