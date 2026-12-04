-- WXDi-P05-038 羅原姫　Ｈ２Ｏ
-- 【ライズ】あなたの＜原子＞のシグニ１体の上に置く
-- 【常】《相手ターン》：下にカードが１枚以上あるこのシグニが対戦相手の効果によって場を離れる場合、代わりにこのシグニの下からすべてのカードをトラッシュに置いてもよい。
-- 【自】：このシグニがアタックしたとき、カードを１枚引くか、対戦相手は手札を１枚捨てる。
-- ライフバースト：カードを２枚引く。あなたの手札から＜原子＞のシグニを１枚まで場に出す。
local s,id=GetID()
-- 「代わりにこのシグニの下からすべてのカードをトラッシュに置いてもよい」
aux.LEAVE_GUARD_OPS[id]=function(ge,c) Duel.SendToTrash(c:GetUnderGroup(),REASON_EFFECT) end
function s.initial_effect(c)
  aux.AddRise(c,aux.ClassFilter(0,RACE_GENSHI))
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_LEAVE_GUARD)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() and e:GetHandler():GetUnderGroup():GetCount()>0 end)
  e1:SetValue(0)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.Draw(tp,1) else aux.Discard(1-tp,1) end
  end)
  c:RegisterEffect(e2)
  -- 뽑은 카드도 낼 수 있다(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_GENSHI),tp,LOCATION_HAND,0,nil)
    local x=g:GetCount()>0 and Duel.SelectCards(tp,g,0,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e3)
end
