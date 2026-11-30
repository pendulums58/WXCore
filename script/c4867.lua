-- WXDi-P00-037 コードラビラント　ヨグソトス
-- 【チーム】＜アンシエント・サプライズ＞
-- 【チーム自】《ターン１回》：場にあるこのシグニが他のシグニゾーンに移動したとき、《青》《青》を支払ってもよい。そうした場合、対戦相手の手札を３枚まで見ないで選び、それらを見て１枚をデッキの一番下に置く。
-- 【起】《ターン１回》《青》《青》：対戦相手はデッキの一番下のカードをトラッシュに置く。その後、そのカードと同じカード名の対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_SIGNI_MOVED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) return eg:IsContains(e:GetHandler()) and Duel.IsTeam(tp,"アンシエント・サプライズ") end)
  e1:SetOperation(function(e,tp)
    local hand=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if hand:GetCount()==0 or not Duel.CanPayEna(tp,"{U}{U}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{U}{U}") then return end
    local g=Duel.SelectCards(tp,hand,1,3)
    Duel.ConfirmCards(tp,g)
    Duel.SendToDeckBottom(Duel.SelectCards(tp,g,1,1),false)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{U}{U}")
  -- 덱이 1장이면 그것을 트래시에 두고 같은 이름을 바니시한 뒤 리프레시(FAQ 2)
  e2:SetOperation(function(e,tp)
    local x=Duel.GetDeckbottomGroup(1-tp,1):GetFirst()
    if not x or Duel.SendToTrash(x,REASON_EFFECT)==0 then return end
    local tc=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:IsSameName(x) end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
