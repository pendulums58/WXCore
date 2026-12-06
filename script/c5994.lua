-- WXDi-P16-051 コードラビリンス　トビラ
-- 【起】《ターン１回》手札を２枚捨てる：このターン終了時、カードを２枚引くか【エナチャージ２】をする。
-- 【起】《緑》《無》：あなたの場に《収斂せし扉　アト＝トレ》がいる場合、ターン終了時まで、このシグニは【ランサー】を得る。あなたのエナゾーンにカードが無い場合、代わりにターン終了時まで、このシグニは【Ｓランサー】を得る。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。②【エナチャージ１】
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니가 장을 떠나도 「このターン終了時」는 발동(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCost(aux.DiscardCost(2))
  e1:SetOperation(function(e,tp)
    -- [まで] このターン終了時
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_TURN_END)
    e1:SetCountLimit(1)
    e1:SetOperation(function(e2,tp2)
      if Duel.SelectOption(tp2,aux.Stringid(id,2),aux.Stringid(id,3))==0 then Duel.Draw(tp2,2) else Duel.EnaCharge(tp2,2) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  -- 《収斂せし扉　アト＝トレ》가 없으면 뒷부분도 없다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetEnaCost("{G}{C}")
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) or Duel.GetMatchingGroup(function(x) return x:IsCardName(5968) end,tp,LOCATION_LRIG,0,nil):GetCount()==0 then return end
    local s_l=Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil):GetCount()==0
    aux.GrantKeyword(e,h,s_l and EFFECT_S_LANCER or EFFECT_LANCER)  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.EnaCharge(tp,1) return end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e3)
end
