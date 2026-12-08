-- WXDi-CP02-062 黒舘ハルナ
-- 【自】：あなたのアタックフェイズ開始時、あなたのトラッシュに＜ブルアカ＞のカードが５枚以上ある場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。１０枚以上ある場合、追加で対戦相手のデッキの上からカードを３枚トラッシュに置く。
-- 【絆出】《黒》：対戦相手のシグニ１体を対象とし、このターン、あなたの効果によってそれのパワーが－（マイナス）される場合、代わりに２倍－（マイナス）される。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(ba,tp,LOCATION_TRASH,0,nil):GetCount()>=5
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local cnt=Duel.GetMatchingGroup(ba,tp,LOCATION_TRASH,0,nil):GetCount()
    if cnt<5 then return end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-5000) end -- [まで]
    -- 対象が取れなくても10枚以上あれば3枚トラッシュ(FAQ 2)
    if cnt>=10 then
      local m=Duel.GetDecktopGroup(1-tp,3)
      if m:GetCount()>0 then Duel.SendToTrash(m,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(aux.BondCon())
  e2:SetEnaCost("{B}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      -- [まで] このターン. label 1 = 自分の効果のみ
      local d=Effect.CreateEffect(e:GetHandler())
      d:SetType(EFFECT_TYPE_SINGLE)
      d:SetCode(EFFECT_DOUBLE_MINUS)
      d:SetLabel(1)
      d:SetReset(RESET_PHASE+PHASE_END)
      tc:RegisterEffect(d)
    end
  end)
  c:RegisterEffect(e2)
end
