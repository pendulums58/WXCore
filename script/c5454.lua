-- WXDi-P08-074 量産 (スペル)
-- 以下の２つから１つを選ぶ。
-- ①あなたのエナゾーンから緑のシグニ１枚を対象とし、それを場に出す。
-- ②あなたのエナゾーンから《コードラビリンス　アト//メモリア》か《コードメイズ　ウムル//メモリア》か《紅魔　タウィル//メモリア》１枚を対象とし、それを場に出す。次の対戦相手のターン終了時まで、それのパワーを＋3000する。
-- ライフバースト：【エナチャージ１】をする。その後、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_GREEN) end,tp,LOCATION_ENA,0,1,1,nil)
    else Duel.SelectTarget(tp,function(x) return x:IsCardName(5439) or x:IsCardName(3302) or x:IsCardName(5445) end,tp,LOCATION_ENA,0,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.PutOnField(tc,tp) or e:GetLabel()==0 then return end
    -- [まで] 次の対戦相手のターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(3000)
    e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    tc:RegisterEffect(e1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if not tc then return end
    if Duel.SelectOption(tp,tc,aux.Stringid(id,2),aux.Stringid(id,3))==0 then Duel.SendToHand(tc) else Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
end
