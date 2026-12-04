-- WXDi-P07-054 聖天　タウィル//メモリア
-- 【常】：あなたのトラッシュに＜天使＞のシグニが７枚以上あるかぎり、このシグニのパワーは＋4000される。
-- 【常】：対戦相手のターンの間、あなたのトラッシュに白のシグニが７枚以上あるかぎり、このシグニは【シャドウ（赤）】を得る。（このシグニは対戦相手の赤の能力と効果によって対象にされない）
-- ライフバースト：あなたのデッキの上からカードを３枚見る。その中からシグニ１枚を公開し手札に加えるか場に出し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 둘 다 맞으면 둘 다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_TENSHI),e:GetHandlerPlayer(),LOCATION_TRASH,0,nil):GetCount()>=7 end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  -- [の間] 【常】 빨간 카드·크래프트 모두(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e)
    local p=e:GetHandlerPlayer()
    return Duel.GetTurnPlayer()~=p and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsColor(COLOR_WHITE) end,p,LOCATION_TRASH,0,nil):GetCount()>=7
  end)
  e2:SetValue(function(e,x) return x and x:IsColor(COLOR_RED) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp) s.LookPickPlace(tp,3,Card.IsSigni,id,0) end)
  c:RegisterEffect(e3)
end
-- 「デッキの上からカードをｎ枚見る。その中から…１枚を公開し手札に加えるか場に出し、残りを好きな順番でデッキの一番下に置く」. 선택지는 str base, base+1
function s.LookPickPlace(tp,n,filter,id,base)
  base=base or 0
  local g=Duel.GetDecktopGroup(tp,n)
  if g:GetCount()==0 then return end
  Duel.ConfirmCards(tp,g)
  local pick=Duel.SelectCards(tp,g:Filter(filter,nil),0,1):GetFirst()
  if pick then
    Duel.RevealCards(Group.CreateGroup(pick))
    if Duel.SelectOption(tp,pick,aux.Stringid(id,base),aux.Stringid(id,base+1))==0 then Duel.SendToHand(pick) else Duel.PutOnField(pick,tp) end
  end
  local rest=g:Filter(function(x) return x~=pick and x:IsLocation(LOCATION_MDECK) end,nil)
  if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
end
