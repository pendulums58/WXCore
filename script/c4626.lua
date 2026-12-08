-- WXDi-CP02-081 才羽ミドリ
-- 【自】：あなたのアタックフェイズ開始時、このターンにあなたが手札から＜ブルアカ＞のカードを１枚以上捨てていた場合、以下の２つから１つを選ぶ。①カードを１枚引く。②あなたの場に《才羽モモイ》がある場合、カードを２枚引き、手札を１枚捨てる。
-- 【絆自】：あなたのアタックフェイズ開始時、アップ状態のこのシグニをダウンしてもよい。そうした場合、カードを１枚引く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
local MOMOI=4625
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetDiscardedThisTurn(tp):Filter(ba,nil):GetCount()>0 end)
  e1:SetOperation(function(e,tp)
    local has_momoi=Duel.GetMatchingGroup(function(x) return x:IsCardName(MOMOI) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
    local op=has_momoi and Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1)) or 0
    if op==0 then Duel.Draw(tp,1)
    else Duel.Draw(tp,2) aux.Discard(tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon(function(e,tp) return Duel.GetTurnPlayer()==tp and not e:GetHandler():IsDown() end))
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) and not h:IsDown() then
      Duel.Down(h)
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(e2)
end
