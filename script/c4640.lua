-- WXDi-CP02-102 天雨アコ
-- 【自】《ターン１回》：あなたの他の＜ブルアカ＞のシグニ１体がアタックしたとき、対戦相手のデッキの上からカードを５枚トラッシュに置く。
-- 【絆出】《黒》《無》：このターン、パワーが０以下の対戦相手のシグニがバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。
-- ライフバースト：あなたのトラッシュから《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep)
    local atk=eg:GetFirst()
    return ep==tp and atk and atk~=e:GetHandler() and atk:IsSigni() and ba(atk)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(1-tp,5)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(aux.BondCon())
  e2:SetEnaCost("{B}{C}")
  e2:SetOperation(function(e,tp)
    -- [の間] このターン
    local rd=Effect.CreateEffect(e:GetHandler())
    rd:SetType(EFFECT_TYPE_FIELD)
    rd:SetCode(EFFECT_MOVE_REDIRECT)
    rd:SetTargetRange(0,LOCATION_SZONE)
    rd:SetValue(aux.REDIRECT.ZERO_TO_TRASH)
    rd:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(rd,tp)
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.SendToHand(tc)
    else Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(lb)
end
