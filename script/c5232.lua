-- WXDi-P05-052 ゲット・ヴォルグ
-- 以下の２つを行う。
-- ①あなたのデッキの上からカードを５枚見る。その中から白のシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- ②ターン終了時まで、あなたのセンタールリグは「【自】：このルリグがアタックしたとき、あなたの場に《大装　ゲイヴォルグ》がある場合、対戦相手のシグニ１体を対象とし、それをトラッシュに置く。」を得る。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  -- 5장 이하면 있는 만큼(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local f=function(x) return x:IsSigni() and x:IsColor(COLOR_WHITE) end
    local n=Duel.GetDecktopGroup(tp,5):Filter(f,nil):GetCount()>0 and 1 or 0
    local _,rest=aux.ExcavateToHand(tp,5,f,n,1,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if not lc then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,2))
    g:SetCode(EVENT_ATTACK)
    g:SetReset(RESET_PHASE+PHASE_END)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      if Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsCardName(744) end,tp2,LOCATION_SZONE,0,nil):GetCount()>0 then
        Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SZONE,1,1,nil)
      end
    end)
    g:SetOperation(function(e2)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e2) then Duel.SendToTrash(tc,REASON_EFFECT) end
    end)
    lc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
