-- SPDi43-28 幻水姫 Ａナックル
-- 【自】《ターン１回》：あなたの《335　アキノ》１体がアタックしたとき、手札から白のカードを３枚捨ててもよい。そうした場合、そのルリグをアップし、ターン終了時まで、そのルリグは能力を失う。
-- 【出】《白》：あなたのデッキの上からカードを５枚見る。その中からカードを１枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
local function white(x) return x:IsColor(COLOR_WHITE) end
-- 《335　アキノ》 = 《大志へ前進 アキノ》(같은 팩, FAQ 1)
local function akino(x) return x:IsCardName(946) end
function s.initial_effect(c)
  -- 2체 있어도 첫 어택에서 둘 다 발동한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) local a=eg:GetFirst() return a and a:GetControler()==tp and akino(a) end)
  e1:SetOperation(function(e,tp,eg)
    local a=eg:GetFirst()
    if Duel.GetMatchingGroup(white,tp,LOCATION_HAND,0,nil):GetCount()<3 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,3,3,white),REASON_EFFECT+REASON_DISCARD)<3 then return end
    if not a:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then return end
    Duel.Up(a)
    -- [まで] ターン終了時まで
    local l=Effect.CreateEffect(e:GetHandler())
    l:SetType(EFFECT_TYPE_SINGLE)
    l:SetCode(EFFECT_LOSE_ABILITY)
    l:SetReset(RESET_PHASE+PHASE_END)
    a:RegisterEffect(l)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{W}")
  e2:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,5,nil,0,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
end
