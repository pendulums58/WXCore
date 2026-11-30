-- WXK11-019 羅祝石　ダイヤブライド
-- 【常】：このシグニは中央のシグニゾーンにあるかぎり、「【自】《ターン１回》：このシグニがアタックしたとき、《無》《無》を支払ってもよい。そうした場合、このシグニをアップする。」を得る。
-- 【自】《ターン１回》：あなたのシグニ１体が対戦相手のアーツの効果を受けたとき、そのシグニをアップし、ターン終了時まで、そのシグニは効果によって得ている能力を失う。
-- ライフバースト：対戦相手のレベル３以下のシグニ１体を対象とし、それを手札に戻す。あなたのライフクロスが２枚以下の場合、代わりに対戦相手のシグニ１体を対象とし、それをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetCountLimit(1)
  g:SetOperation(function(e,tp)
    if Duel.CanPayEna(tp,"{C}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}{C}") then Duel.Up(e:GetHandler()) end
  end)
  -- [の間] 【常】 중앙 시그니 존에 있는 동안 얻는다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x==e:GetHandler() and x:IsInZone("signi_center") end)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
  -- 「効果を受ける」 = 상대 아츠의 이동·정보 변경·상태 변경. 아츠 처리 뒤 강제로(FAQ 1·4). 「得ている能力」 = 「～を得る」로 얻은 것(FAQ 2·3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ARTS_HIT)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x:GetControler()==tp and x:IsSigni() end)
  e2:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    if not x:IsLocation(LOCATION_SZONE) then return end
    Duel.Up(x)
    Duel.LoseGranted(x)  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local low=Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()<=2
    e:SetLabel(low and 1 or 0)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and (low or x:GetLevel()<=3) end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==1 then Duel.SendToTrash(tc,REASON_EFFECT) else Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
end
