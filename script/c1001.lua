-- SPDi47-01 プリンセス・ネージュ(サークルオブライフ)（プリンセッション・オーケストラSELECTOR サークルオブライフ スペシャルパック）
-- 【起】《ターン１回》エナゾーンから【歌のカケラ】を持つカード１枚をトラッシュに置く：このルリグはそのカードの【歌のカケラ】を使用する。
-- 【起】《ゲーム１回》《白×0》：《リコレクトアイコン》［４枚以上］このターン、対戦相手の手札と場とエナゾーンとトラッシュにあるシグニは能力を失う。その後、対戦相手のシグニ１体を対象とし、それを手札に戻す。
-- （あなたのルリグトラッシュに４枚以上のアーツがあるかぎり《リコレクトアイコン》［４枚以上］に続く文章が有効になる）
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
    -- [の間] 「このターン」 패의 시그니도 【ガード】를 잃는다(FAQ 1), 라이프 클로스·체크 존은 아니다(FAQ 2)
    local l=Effect.CreateEffect(e:GetHandler())
    l:SetType(EFFECT_TYPE_FIELD)
    l:SetCode(EFFECT_LOSE_ABILITY)
    l:SetTargetRange(0,LOCATION_HAND+LOCATION_SIGNI+LOCATION_ENA+LOCATION_TRASH)
    l:SetTarget(function(e2,x) return x:IsSigni() end)
    l:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(l,tp)
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if x then Duel.SendToHand(x) end
  end)
  c:RegisterEffect(e2)
end
