-- WXDi-P02-016 DJ.LOVIT-3rdVerse
-- 【チーム】＜Card Jockey＞
-- 【チーム起】《ダウン》：対戦相手のセンタールリグがレベル３以上の場合、対戦相手のエナゾーンからカード１枚を対象とし、それをトラッシュに置く。
-- 【出】：対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ゲーム１回》《赤×0》：ターン終了時まで、このルリグは「【起】アップ状態のレベル２のルリグ１体をダウンする：このルリグをアップする。」を得る。
local s,id=GetID()
s.team="Card Jockey"
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,s.team) end)
  e1:SetCost(aux.SelfDownCost)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    if lc and lc:GetLevel()>=3 then Duel.SelectTarget(tp,nil,tp,0,LOCATION_ENA,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,3))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [まで] ターン終了時まで 얻는 【起】
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_IGNITION)
    g:SetDescription(aux.Stringid(id,0))
    g:SetRange(LOCATION_LRIG)
    g:SetCost(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      local lg=Duel.GetMatchingGroup(function(x) return x:IsUp() and x:GetLevel()==2 end,tp2,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
      if chk==0 then return lg:GetCount()>0 end
      Duel.Down(Duel.SelectCards(tp2,lg,1,1),REASON_COST)
    end)
    g:SetOperation(function(e2) Duel.Up(e2:GetHandler()) end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e3)
end
