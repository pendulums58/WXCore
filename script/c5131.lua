-- WXDi-P04-016 マキナ・スリー
-- 【自】：【ソウル】が付いているあなたのシグニ１体がアタックしたとき、対戦相手のデッキの上からカードを２枚トラッシュに置く。
-- 【起】《黒×0》：あなたのシグニ１体を対象とし、このルリグの下からカード１枚をそれの【ソウル】にする。
-- 【起】《ゲーム１回》エクシード３：対戦相手のシグニを２体まで対象とし、あなたのルリグデッキにあるピース１枚をゲームから除外する。そうした場合、ターン終了時まで、それらのパワーをそれぞれ－12000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 【ソウル】로 얻은 【自】와 같이 트리거하면 순서는 고른다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x:GetControler()==tp and x:IsSigni() and x:GetSoul()~=nil end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(1-tp,2)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  c:RegisterEffect(s.SoulFromUnder(c,aux.Ability(id,1)))
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetExceedCost(3)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  e3:SetOperation(function(e,tp)
    if not s.ExcludePiece(tp) then return end
    for tc in Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil):Iter() do aux.AddPower(e,tc,-12000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e3)
end
function s.IsLrigCard(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end
-- 「【起】《×0》：あなたのシグニ１体を対象とし、このルリグの下からカード１枚をそれの【ソウル】にする」
function s.SoulFromUnder(c,desc)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(desc)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e) return e:GetHandler():GetUnderGroup():Filter(s.IsLrigCard,nil):GetCount()>0 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.IsExistingTarget(function(x) return x:IsSigni() and not x:GetSoul() end,tp,LOCATION_SZONE,0,1,nil) end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:GetSoul() end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local u=e:GetHandler():GetUnderGroup():Filter(s.IsLrigCard,nil)
    if tc and tc:IsRelateToEffect(e) and u:GetCount()>0 then Duel.Soul(Duel.SelectCards(tp,u,1,1):GetFirst(),tc) end
  end)
  return e1
end
-- 「あなたのルリグデッキにあるピース１枚をゲームから除外する。そうした場合」: 했으면 true
function s.ExcludePiece(tp)
  local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_PIECE) end,tp,LOCATION_LDECK,0,nil)
  if g:GetCount()==0 then return false end
  return Duel.Exclude(Duel.SelectCards(tp,g,1,1))>0
end
