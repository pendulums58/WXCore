-- WX25-CP1-090 鬼方カヨコ(ドレス)
-- 【出】《黒》：あなたの場に他の＜ブルアカ＞のシグニがある場合、ターン終了時まで、このシグニは【アサシン（パワー5000以下のシグニ）】を得る。
-- （【アサシン（パワー5000以下のシグニ）】を持つシグニがアタックすると、正面のシグニがパワー5000以下の場合、バトルをせず対戦相手にダメージを与える）
-- 【絆自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－2000する。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 「あなたの場に他の＜ブルアカ＞のシグニがある場合」
local function other_ba(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_SZONE,0,e:GetHandler()):GetCount()>0 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{B}")
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not (h:IsLocation(LOCATION_SIGNI) and other_ba(e,tp)) then return end
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_ASSASSIN)
    e1:SetValue(function(e2,x) return x and x:GetPower()<=5000 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon(function(e,tp) return Duel.GetTurnPlayer()==tp end))
  eb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  eb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-2000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(eb)
end
