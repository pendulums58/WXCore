-- WXDi-D02-19LAT サンバ・カーニバル (ピース)
-- 【使用条件】【チーム】＜さんばか＞＆全員レベル１以上
-- 対戦相手のシグニ１体を対象とし、それをトラッシュに置く。対戦相手のシグニ１体を対象とし、それを手札に戻す。あなたのトラッシュから＜バーチャル＞のシグニ１体を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(s.con)
  e1:SetTarget(s.tg)
  e1:SetOperation(s.op)
  c:RegisterEffect(e1)
end
function s.con(e,tp)
  if not Duel.IsTeam(tp,"さんばか") then return false end
  for c in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do
    if c:GetLevel()<1 then return false end
  end
  return true
end
-- 상대 시그니가 1체뿐이면 둘 다 그 시그니를 고르고, 위에서부터 처리해 트래시로 간다(FAQ 2)
function s.tg(e,tp,eg,ep,ev,re,r,rp,chk)
  if chk==0 then return true end
  local a=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetCount()
  local b=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetCount()
  e:SetLabel(a*2+b)
  Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_VIRTUAL),tp,LOCATION_TRASH,0,1,1,nil)
end
function s.op(e,tp)
  local list={}
  for tc in Duel.GetTargets():Iter() do list[#list+1]=tc end
  local n,i=e:GetLabel(),1
  local function nxt() local x=list[i] i=i+1 return x and x:IsRelateToEffect(e) and x or nil end
  if n>=2 then local x=nxt() if x then Duel.SendToTrash(x,REASON_EFFECT) end end
  if n%2==1 then local x=nxt() if x then Duel.SendToHand(x) end end
  local x=nxt()
  if x then Duel.SendToHand(x) end
end
