-- WXDi-P08-037 大装　タマ//メモリア
-- 【常】：このシグニが覚醒状態であるかぎり、このシグニのパワーは＋2000され、このシグニは【シャドウ（レベル３以上のシグニ）】を得る。
-- 【自】：このシグニがアタックしたとき、あなたのデッキの一番上を公開する。そのカードがシグニの場合、そのシグニとあなたのアップ状態のシグニ１体の場所を入れ替えてもよい。そのシグニの【出】能力は発動しない。
-- 【自】：このシグニがバトルによって対戦相手のシグニ１体をバニッシュしたとき、このシグニは覚醒する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return e:GetHandler():IsAwakened() end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,0))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e) return e:GetHandler():IsAwakened() end)
  e2:SetValue(function(e,x) return x and x:IsType(TYPE_SIGNI) and x:GetLevel()>=3 end)
  c:RegisterEffect(e2)
  -- 「場所を入れ替える」: 둘 다 옮길 수 있을 때만(Duel.CanPutInstead). 한쪽이라도 안 되면 아무것도 움직이지 않는다(FAQ 1·2). 내 시그니는 덱 위 2번째 → 공개한 시그니가 나가면 맨 위
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,1))
  e3:SetCode(EVENT_ATTACK)
  e3:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if not (x and x:IsSigni()) then return end
    local g=Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:IsUp() end,tp,LOCATION_SZONE,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    local y=Duel.SelectCards(tp,g,1,1):GetFirst()
    if not Duel.CanPutInstead(x,y) then return end
    local z=y:GetZone()
    Duel.SendToDeckPosition(y,2)
    if y:IsLocation(LOCATION_SZONE) then return end  -- 이동 금지로 덱에 가지 않았다
    Duel.PutOnField(x,tp,true,false,false,z)
  end)
  c:RegisterEffect(e3)
  c:RegisterEffect(s.AwakenOnBattleBanish(c,aux.Ability(id,2)))
end
-- 「このシグニがバトルによって対戦相手のシグニ１体をバニッシュしたとき、このシグニは覚醒する」
function s.AwakenOnBattleBanish(c,desc)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(desc)
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    local x=eg:GetFirst()
    return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() and x and x:GetOwner()~=tp
  end)
  e1:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then Duel.Awaken(h) end
  end)
  return e1
end
