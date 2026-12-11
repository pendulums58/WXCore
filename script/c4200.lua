-- WX26-CP1-028 プリンセス・ネージュ　レベル３
-- 【起】《ターン１回》エナゾーンから【歌のカケラ】を持つカード１枚をトラッシュに置く：このルリグはそのカードの【歌のカケラ】を使用する。
-- 【起】《ゲーム１回》このルリグの下からカード３枚をルリグトラッシュに置く：対戦相手のルリグ１体を対象とし、次の対戦相手のターン終了時まで、それは能力を失う。その後、対戦相手のシグニ１体を対象とし、それをトラッシュに置く。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
-- 「このルリグの下からカード３枚をルリグトラッシュに置く」
local function under3(e,tp,eg,ep,ev,re,r,rp,chk)
  local u=e:GetHandler():GetUnderGroup()
  if chk==0 then return u:GetCount()>=3 end
  Duel.SendToLrigTrash(Duel.SelectCards(tp,u,3,3),REASON_COST)
end
local function lose(e,x,reset_n)
  local l=Effect.CreateEffect(e:GetHandler())
  l:SetType(EFFECT_TYPE_SINGLE)
  l:SetCode(EFFECT_LOSE_ABILITY)
  l:SetReset(RESET_PHASE+PHASE_END,reset_n or 1)
  x:RegisterEffect(l)
end
function s.initial_effect(c)
  -- 【歌のカケラ】는 이 루리그의 효과(【シャドウ（ルリグ）】는 대상으로 못 한다, FAQ 2)
  aux.AddSongIgnition(c,aux.Ability(id,0))
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetCost(under3)
  e2:SetOperation(function(e,tp)
    -- 그로우하면 새 루리그는 잃지 않는다(FAQ 3)
    local l=Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil):GetFirst()
    if l then lose(e,l,Duel.GetTurnPlayer()==tp and 2 or 1) end  -- [まで] 次の対戦相手のターン終了時まで
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if x then Duel.SendToTrash(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
