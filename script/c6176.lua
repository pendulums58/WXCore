-- WXEX2-63 コードライド　アンビュランス
-- 【自】：このシグニがドライブ状態になったとき、あなたのセンタールリグのレベル以下の対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【出】《赤》：このシグニをチアガールにする。
-- 【出】：あなたのデッキの一番上を公開する。それが＜乗機＞のシグニの場合、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_DRIVE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    local lv=lc and lc:GetLevel() or 0
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=lv end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{R}")
  -- 맞지 않으면 그대로 덱 위(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp)
    local x=Duel.GetDecktopGroup(tp,1):GetFirst()
    if not x then return end
    Duel.RevealCards(x)
    if aux.ClassFilter(0,RACE_JOUKI)(x) then Duel.SendToHand(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
