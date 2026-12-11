-- WX26-CP1-036 プリンセス・リップル　レベル３
-- 【起】《ターン１回》エナゾーンから【歌のカケラ】を持つカード１枚をトラッシュに置く：このルリグはそのカードの【歌のカケラ】を使用する。
-- 【起】《ゲーム１回》このルリグの下からカード３枚をルリグトラッシュに置く：カードを４枚引く。その後、対戦相手のシグニを１体まで対象とし、それのレベル１につき手札を１枚捨ててもよい。そうした場合、それをデッキの一番下に置く。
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
    Duel.Draw(tp,4)
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,1,nil):GetFirst()
    if not x then return end
    local n=x:GetLevel()
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if h:GetCount()<n or not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,n)==n and x:IsLocation(LOCATION_SIGNI) then Duel.SendToDeckBottom(x,false) end
  end)
  c:RegisterEffect(e2)
end
