-- SPDi47-05 プリンセス・ヴィオラ(サークルオブライフ)（プリンセッション・オーケストラSELECTOR サークルオブライフ スペシャルパック）
-- 【起】《ターン１回》エナゾーンから【歌のカケラ】を持つカード１枚をトラッシュに置く：このルリグはそのカードの【歌のカケラ】を使用する。
-- 【起】《ゲーム１回》《黒×0》：《リコレクトアイコン》［４枚以上］このターン、対戦相手のシグニがバニッシュされる場合、エナゾーンに置かれる代わりにゲームから除外される。対戦相手のシグニを好きな数対象とし、ターン終了時まで、それらのパワーを合計で－20000する。この効果では1000単位でしか数字を割り振れない。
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
    -- [の間] 「このターン」
    local r1=Effect.CreateEffect(e:GetHandler())
    r1:SetType(EFFECT_TYPE_FIELD)
    r1:SetCode(EFFECT_MOVE_REDIRECT)
    r1:SetValue(function(e2,x,from,to,r) if r&REASON_BANISH~=0 and to==LOCATION_ENA then return LOCATION_EXCLUDE end end)
    r1:SetTargetRange(0,LOCATION_SZONE)
    r1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(r1,tp)
    -- 합계 －20000을 1000 단위로 나눈다
    local g=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,3,nil)
    local left,list=20,{}
    for x in g:Iter() do list[#list+1]=x end
    for i,x in ipairs(list) do
      if left<=0 then break end
      local n=i==#list and left or Duel.AnnounceNumber(tp,0,left)
      if n>0 and x:IsRelateToEffect(e) then aux.AddPower(e,x,-1000*n) end  -- [まで] ターン終了時まで
      left=left-n
    end
  end)
  c:RegisterEffect(e2)
end
