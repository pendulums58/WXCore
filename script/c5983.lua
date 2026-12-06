-- WXDi-P16-039 アザエラ「逆転の炎」
-- 【出】：対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【出】：次の対戦相手のターン終了時まで、このルリグは「【自】《ターン２回》：あなたか対戦相手のライフクロス１枚がクラッシュされたとき、カードを１枚引くか【エナチャージ１】をする。」を得る。
local s,id=GetID()
s.cnt={}  -- 《ターン２回》: [필드 ID..":"..턴] = 쓴 횟수
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=aux.BanishPowerLimit(e,10000) end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  -- 【ダブルクラッシュ】면 「1枚がクラッシュされたとき」가 두 번(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then return end
    -- [まで] 다음 상대 턴 종료 시까지 「【自】《ターン２回》：あなたか対戦相手のライフクロス１枚がクラッシュされたとき、…」
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_CRUSHED)
    g:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
    g:SetCondition(function(e2)
      local k=e2:GetHandler():GetFieldID()..":"..Duel.GetTurnCount()
      return (s.cnt[k] or 0)<2
    end)
    g:SetOperation(function(e2,tp2,eg)
      local k=e2:GetHandler():GetFieldID()..":"..Duel.GetTurnCount()
      for _=1,eg:GetCount() do
        if (s.cnt[k] or 0)>=2 then break end
        s.cnt[k]=(s.cnt[k] or 0)+1
        if Duel.SelectOption(tp2,aux.STR.DRAW1,aux.STR.ENA_CHARGE1)==0 then Duel.Draw(tp2,1) else Duel.EnaCharge(tp2,1) end
      end
    end)
    g:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e2)
end
