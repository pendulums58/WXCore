-- WXDi-P15-008 闘争者カーニバル　#T#
-- 【出】：あなたのトラッシュから＜闘争派＞のシグニを２枚まで対象とし、それらをエナゾーンに置く。
-- 【起】《ターン１回》《無》：あなたのエナゾーンから＜闘争派＞のシグニ１枚を対象とし、それを手札に加える。
-- 【起】《ゲーム１回》《緑×0》：《コインアイコン》《コインアイコン》《コインアイコン》《コインアイコン》《コインアイコン》を得る。このゲームの間、あなたは《コインアイコン》をスペルとシグニにしか支払えない。
local s,id=GetID()
s.tou=aux.ClassFilter(SYS_TOUSOUHA,0)  -- ＜闘争派＞のシグニ
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.tou,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToEna(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.tou,tp,LOCATION_ENA,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  -- 이미 코인이 있어도 5장(상한, FAQ 1). 스펠의 ベット에는 낼 수 있다(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    Duel.AddCoin(tp,5)
    -- [の間] このゲームの間
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_COIN_USE_LIMIT)
    e1:SetTargetRange(1,0)
    e1:SetValue(TYPE_SPELL+TYPE_SIGNI)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
