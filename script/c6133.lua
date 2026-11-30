-- WXEX2-20 ママ♥４　MODE５
-- 【自】《ターン１回》：あなたの＜英知＞のシグニ１体がアタックしたとき、あなたのエナゾーンから＜英知＞のシグニを１枚まで対象とし、それを手札に加えるか場に出す。
-- 【出】《緑》：あなたのデッキの一番上のカードをライフクロスに加える。
-- 【起】カンニング《アタックフェイズアイコン》《コインアイコン》《コインアイコン》：ターン終了時まで、このルリグは「【自】：対戦相手のシグニ１体がアタックしたとき、手札からシグニを１枚捨ててもよい。その後、この方法で捨てたシグニと同じレベルの対戦相手のダウン状態のシグニ１体を対象とし、それをエナゾーンに置く。」を得る。
local s,id=GetID()
s.eichi=aux.ClassFilter(0,RACE_EICHI)
function s.initial_effect(c)
  -- 에나에 없어도 발동은 한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x and x:GetControler()==tp and s.eichi(x) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.eichi,tp,LOCATION_ENA,0,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,tc,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.SendToHand(tc,REASON_EFFECT) else Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{G}")
  e2:SetOperation(function(e,tp)
    local x=Duel.GetDecktopGroup(tp,1):GetFirst()
    if x then Duel.SendToLife(x) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetProperty(EFFECT_FLAG_COIN_TECH)  -- コイン技「カンニング」
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetCoinCost(2)
  e3:SetOperation(function(e,tp)
    -- [まで] ターン終了時まで このルリグは「【自】：対戦相手のシグニ１体がアタックしたとき…」を得る. 상대 쪽 트리거가 먼저(FAQ 3)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetCode(EVENT_ATTACK)
    g:SetRange(LOCATION_LRIG)
    g:SetCondition(function(ef,p,eg2) local x=eg2:GetFirst() return x and x:IsSigni() and x:GetControler()~=p end)
    g:SetOperation(function(ef,p)
      local d=Duel.SelectDiscard(p,0,1,Card.IsSigni)
      if d:GetCount()==0 then return end
      local lv=d:GetFirst():GetLevel()
      Duel.SendToTrash(d,REASON_EFFECT+REASON_DISCARD)
      -- 「バニッシュされない」여도 에나로(FAQ 4)
      local tc=Duel.SelectTarget(p,function(x) return x:IsSigni() and x:IsDown() and x:GetLevel()==lv end,p,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.SendToEna(tc,REASON_EFFECT) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    e:GetHandler():GrantEffect(g)
  end)
  c:RegisterEffect(e3)
end
