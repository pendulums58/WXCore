-- SPDi47-03 プリンセス・リップル(サークルオブライフ)（プリンセッション・オーケストラSELECTOR サークルオブライフ スペシャルパック）
-- 【起】《ターン１回》エナゾーンから【歌のカケラ】を持つカード１枚をトラッシュに置く：このルリグはそのカードの【歌のカケラ】を使用する。
-- 【起】《ゲーム１回》《青×0》：《リコレクトアイコン》［４枚以上］カードを３枚引き、手札を好きな枚数捨てる。その後、この方法で手札を１枚以上捨てた場合、対戦相手のシグニ１体を対象とし、それをデッキの一番下に置く。手札を８枚以上捨てた場合、追加で対戦相手のライフクロス１枚をデッキの一番下に置く。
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
  aux.AddSongIgnition(c,aux.Ability(id,0))
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    Duel.Draw(tp,3)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    local n=h:GetCount()>0 and Duel.SendToTrash(Duel.SelectCards(tp,h,0,h:GetCount()),REASON_EFFECT+REASON_DISCARD) or 0
    if n<1 then return end
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if x then Duel.SendToDeckBottom(x,false) end
    -- 맨 위 라이프를 뒷면 그대로(FAQ 1·2)
    if n>=8 then
      local l=Duel.GetLifetopGroup(1-tp,1)
      if l:GetCount()>0 then Duel.SendToDeckBottom(l,false) end
    end
  end)
  c:RegisterEffect(e2)
end
