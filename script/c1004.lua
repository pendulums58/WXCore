-- SPDi47-04 プリンセス・ミーティア(サークルオブライフ)（プリンセッション・オーケストラSELECTOR サークルオブライフ スペシャルパック）
-- 【起】《ターン１回》エナゾーンから【歌のカケラ】を持つカード１枚をトラッシュに置く：このルリグはそのカードの【歌のカケラ】を使用する。
-- 【起】《ゲーム１回》《緑×0》：《リコレクトアイコン》［４枚以上］あなたのエナゾーンからシグニを３枚まで対象とし、それらを場に出す。次の対戦相手のターン終了時まで、あなたのすべてのシグニのパワーを＋10000し、それらは【シャドウ（パワー10000以下のシグニ）】を得る。（それらは対戦相手のパワー10000以下のシグニによって対象にされない）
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
    local g=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,3,nil)
    for x in g:Iter() do Duel.PutOnField(x,tp) end
    -- 그때 장에 있는 시그니만(FAQ 1)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
      local n=Duel.GetTurnPlayer()==tp and 2 or 1  -- [まで] 次の対戦相手のターン終了時まで
      local p=aux.AddPower(e,x,10000)
      p:SetReset(RESET_PHASE+PHASE_END,n)
      local sh=Effect.CreateEffect(e:GetHandler())
      sh:SetType(EFFECT_TYPE_SINGLE)
      sh:SetCode(EFFECT_SHADOW)
      sh:SetValue(function(e2,y) return y and y:IsSigni() and y:GetPower()<=10000 end)
      sh:SetReset(RESET_PHASE+PHASE_END,n)
      x:RegisterEffect(sh)
    end
  end)
  c:RegisterEffect(e2)
end
