-- WXK11-018 コードＶＬ　健屋花那
-- 【自】《ターン１回》：このシグニより低いレベルを持つあなたのシグニ１体がバニッシュされたとき、エナゾーンからそのシグニを場に出してもよい。
-- 【自】《ターン１回》：このシグニがアタックしたアタック終了時、このシグニより低いレベルを持つあなたのシグニ１体を対象とし、そのアタックによって対戦相手にダメージが与えられていない場合、それをアップする。
-- 【出】《白》《無》：あなたのトラッシュからレベル３以下のシグニ１枚を対象とし、それを場に出す。
-- ライフバースト：あなたのトラッシュからレベル３以下のシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- EVENT_BANISHED의 ev = 바니시되기 직전의 레벨
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev) local x=eg:GetFirst() return x~=e:GetHandler() and x:GetPreviousControler()==tp and ev<e:GetHandler():GetLevel() end)
  e1:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    if x:IsLocation(LOCATION_ENA) then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK_END)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg) return eg:GetFirst()==e:GetHandler() end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lv=e:GetHandler():GetLevel()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<lv end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and not Duel.IsAttackDamaged() then Duel.Up(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetEnaCost("{W}{C}")
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsLevelBetween(0,3) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsLevelBetween(0,3) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e4:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,tc,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 or not Duel.PutOnField(tc,tp) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e4)
end
