-- WX26-CP1-040 プリンセス・ミーティア　レベル３
-- 【起】《ターン１回》エナゾーンから【歌のカケラ】を持つカード１枚をトラッシュに置く：このルリグはそのカードの【歌のカケラ】を使用する。
-- 【起】《ゲーム１回》このルリグの下からカード３枚をルリグトラッシュに置く：次の対戦相手のターン終了時まで、あなたのすべてのシグニのパワーを＋3000する。このターン、次にあなたのシグニがバトルによって対戦相手のシグニ１体をバニッシュしたとき、対戦相手にダメージを与える。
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
    -- 그때 장에 있는 시그니만(FAQ 3)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
      local p=aux.AddPower(e,x,3000)
      p:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)  -- [まで] 次の対戦相手のターン終了時まで
    end
    -- [の間] 「このターン、次に」 배틀 바니시 한 번 → 루리그의 데미지(【ルリグバリア】로 막힌다, FAQ 4)
    local done=false
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,1))
    g:SetCode(EVENT_BANISHED)
    g:SetCondition(function(e2,tp2,eg,ep,ev,re,r)
      local b,x=Duel.GetBanisher(),eg:GetFirst()
      return not done and r&REASON_BATTLE~=0 and b and b:GetControler()==tp2 and x and x:GetPreviousControler()~=tp2
    end)
    g:SetOperation(function(e2,tp2)
      if done then return end
      done=true
      Duel.Damage(1-tp2)
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e2)
end
