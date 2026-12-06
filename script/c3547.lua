-- WX24-P3-058 コードラビリンス　バンリ
-- 【自】：このシグニがアタックしたとき、《黒》《黒》を支払ってもよい。そうした場合、ターン終了時まで、このシグニは「【常】：このシグニの正面のシグニの基本パワーは０になる。」を得る。
-- （シグニのパワーを計算する場合、先に基本パワーを適用してプラスやマイナスをする）
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、ターン終了時まで、それのパワーを－15000する。②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- ＋가 있으면 그만큼 남는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) or not (Duel.CanPayEna(tp,"{B}{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}{B}")) then return end
    -- [まで] ターン終了時まで 얻은 【常】([の間] 정면의 시그니)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Stringid(id,2))
    e1:SetCode(EFFECT_SET_BASE_POWER)
    e1:SetRange(LOCATION_SIGNI)
    e1:SetTargetRange(0,LOCATION_SIGNI)
    e1:SetTarget(function(e2,x) return e2:GetHandler():GetFrontCard()==x end)
    e1:SetValue(0)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e2:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-15000) end
  end)
  c:RegisterEffect(e2)
end
