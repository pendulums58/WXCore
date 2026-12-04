-- WXDi-P06-007 閃光へ飛翔　レイ
-- 【自】：あなたのアタックフェイズ開始時、このターンにあなたが効果によってカードを２枚以上引いていた場合、青のシグニ１体を対象とし、手札を３枚捨ててもよい。そうした場合、ターン終了時まで、それは【アサシン】を得る。
-- 【出】：カードを１枚引き【エナチャージ１】をする。
-- 【起】《ゲーム１回》《青×0》：ターン終了時まで、このルリグは「【自】《ターン２回》：対戦相手のライフクロス１枚がクラッシュされたとき、カードを１枚引くか、対戦相手は手札を１枚捨てる。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 「引く」로 뽑은 것만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if Duel.GetDrawCount(tp)>=2 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLUE) end,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()<3 or not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,3)==3 and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_ASSASSIN) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    Duel.EnaCharge(tp,1)
  end)
  c:RegisterEffect(e2)
  -- 2장 동시면 2번. 라이프 버스트와는 턴 플레이어 것부터(FAQ 2·3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_CRUSHED)
    g:SetRange(LOCATION_LRIG)
    g:SetCountLimit(2)
    g:SetReset(RESET_PHASE+PHASE_END)
    g:SetCondition(function(e2,tp2,eg) return eg:GetFirst():GetOwner()~=tp2 end)
    g:SetOperation(function(e2,tp2)
      if Duel.SelectOption(tp2,aux.Stringid(id,1),aux.Stringid(id,2))==0 then Duel.Draw(tp2,1) else aux.Discard(1-tp2,1) end
    end)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e3)
end
