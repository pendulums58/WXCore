-- WX25-CP1-047 陸八魔アル(ドレス)
-- 【自】《ターン１回》：あなたの他の＜ブルアカ＞のシグニ１体がアタックしたとき、あなたのトラッシュから黒の＜ブルアカ＞のシグニを３枚まで対象とし、それらを好きな順番でデッキの一番下に置く。この方法でデッキに移動したカード１枚につき対戦相手のデッキの上からカードを２枚トラッシュに置く。
-- 【絆自】：対戦相手がリフレッシュしたとき、【エナチャージ１】をする。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、ターン終了時まで、それのパワーを－15000する。②カードを１枚引く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x~=e:GetHandler() and x:GetControler()==tp and x:IsSigni() and ba(x)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) and ba(x) end,tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) and x:IsLocation(LOCATION_TRASH) end,nil)
    if g:GetCount()==0 then return end
    Duel.SendToDeckBottom(Duel.SelectOrder(tp,g),false)
    local n=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil):GetCount()
    local og=Duel.GetDecktopGroup(1-tp,2*n)
    if og:GetCount()>0 then Duel.SendToTrash(og,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_REFRESH)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(aux.BondCon(function(e,tp,eg,ep) return ep~=tp end))
  e2:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-15000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e3)
end
