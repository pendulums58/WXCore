-- WXEX2-33 幻怪姫　ガシャスカル
-- 【レイヤー】あなたの＜怪異＞のシグニは《レイヤーアイコン》の能力を得る
-- 《レイヤーアイコン》【常】：あなたのターンの間、このシグニのパワーは＋3000される。
-- 【出】《白》：このシグニをチアガールにする。
-- 【起】《ターン１回》手札から＜怪異＞のシグニを１枚捨てる：あなたのデッキからこの方法で捨てたシグニと同じレベルの＜怪異＞のシグニを２枚まで探して公開し手札に加え、デッキをシャッフルする。
local s,id=GetID()
s.kaii=aux.ClassFilter(0,RACE_KAII)
function s.initial_effect(c)
  -- [の間] 【レイヤー】 2체면 각각(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return s.kaii(x) end)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetValue(3000)
  e1:SetProperty(aux.LayerProp(1))
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{W}")
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(s.kaii,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    local d=Duel.SelectDiscard(tp,1,1,s.kaii)
    e:SetLabel(d:GetFirst():GetLevel())
    Duel.SendToTrash(d,REASON_COST+REASON_DISCARD)
  end)
  e3:SetOperation(function(e,tp)
    local lv=e:GetLabel()
    aux.SearchToHand(tp,function(x) return s.kaii(x) and x:GetLevel()==lv end,2)
  end)
  c:RegisterEffect(e3)
end
