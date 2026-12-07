-- WX25-CP1-046 不破レンゲ
-- 【自】《自分ターン》《ターン１回》：あなたのエナゾーンにカード１枚が置かれたとき、ターン終了時まで、このシグニのパワーを＋5000する。
-- 【自】：このシグニがアタックしたとき、あなたの場にあるすべてのシグニが＜ブルアカ＞の場合、《緑》《無》を支払ってもよい。そうした場合、ターン終了時まで、このシグニは【ランサー】を得る。このシグニのパワーが15000以上の場合、代わりにターン終了時まで、このシグニは【Ｓランサー】を得る。
-- 【絆常】：【シャドウ（レベル３以上のシグニ）】
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 「あなたの場にあるすべてのシグニが＜ブルアカ＞の場合」: 이 시그니 혼자여도 된다(FAQ 1)
local function all_ba(tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and not ba(x) end,tp,LOCATION_SZONE,0,nil):GetCount()==0 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_ENA)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    if Duel.GetTurnPlayer()~=tp then return false end
    for x in eg:Iter() do if x:GetOwner()==tp then return true end end
    return false
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e,h,5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return all_ba(tp) end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) or not Duel.CanPayEna(tp,"{G}{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{G}{C}") then return end
    -- [まで] ターン終了時まで. 파워는 처리할 때 본다
    aux.GrantKeyword(e,h,h:GetPower()>=15000 and EFFECT_S_LANCER or EFFECT_LANCER)
  end)
  c:RegisterEffect(e2)
  -- [の間] 【絆常】 레벨 3 이상 시그니의 능력과 그 카드의 라이프 버스트(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EFFECT_SHADOW)
  e3:SetRange(LOCATION_SIGNI)
  e3:SetCondition(aux.BondCon())
  e3:SetValue(function(e,x) return x~=nil and x:IsSigni() and x:GetLevel()>=3 end)
  c:RegisterEffect(e3)
end
