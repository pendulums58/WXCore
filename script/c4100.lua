-- WX25-P3-027 虚幸の閻魔姫　ウリス
-- 【自】：このルリグがアタックしたとき、あなたのトラッシュに＜悪魔＞のシグニが１５枚以上ある場合、《黒》を支払ってもよい。そうした場合、そのアタックの間、対戦相手は【ガード】ができない。
-- 【起】《ゲーム１回》ディスペア《黒×0》：次の対戦相手のターンの間、あなたのライフクロスとチェックゾーンにある【ライフバースト】を持たないカードは【ライフバースト】「対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。」を得る。
local s,id=GetID()
local function akuma(tp) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_AKUMA),tp,LOCATION_TRASH,0,nil):GetCount() end
function s.initial_effect(c)
  -- 《黒》로 낸 에나가 트래시에 가 15장이 되는 것은 안 된다(FAQ 1): 내기 전에 센다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return akuma(tp)>=15 end)
  e1:SetOperation(function(e,tp)
    if akuma(tp)<15 or not (Duel.CanPayEna(tp,"{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}")) then return end
    -- [の間] 「そのアタックの間」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_GUARD)
    e1:SetTargetRange(0,1)
    e1:SetReset(RESET_ATTACK)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local lb=Effect.CreateEffect(h)
    lb:SetType(EFFECT_TYPE_LIFEBURST)
    lb:SetDescription(aux.Stringid(id,0))
    lb:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    lb:SetOperation(function(e2,tp2)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e2) and Duel.CanPayEna(tp2,"{C}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{C}") then Duel.Banish(tc) end
    end)
    -- [の間] 「次の対戦相手のターンの間」
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_GRANT_LIFEBURST)
    e1:SetTargetRange(1,0)
    e1:SetLabelObject(lb)
    e1:SetCondition(function() return Duel.GetTurnPlayer()~=tp end)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
