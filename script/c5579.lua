-- WXDi-P11-008 喝采の歌姫　アルフォウ
-- 【自】《ターン１回》：対戦相手がリフレッシュしたとき、カードを１枚引くか【エナチャージ１】をする。
-- 【出】：対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ゲーム１回》《黒×0》：対戦相手のデッキの上からカードを８枚トラッシュに置く。その後、対戦相手のトラッシュから《ガードアイコン》を持たないカードを３枚まで対象とし、それらをゲームから除外する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_REFRESH)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep) return ep~=tp end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
  -- 7장 이하면 그 장수만 두고, 리프레시는 이 효과가 다 끝난 뒤(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(1-tp,8)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    local x=Duel.SelectTarget(tp,function(y) return not y:HasGuardIcon() end,tp,0,LOCATION_TRASH,0,3,nil)
    if x:GetCount()>0 then Duel.Exclude(x) end
  end)
  c:RegisterEffect(e3)
end
