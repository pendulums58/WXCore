-- WXDi-P14-061 TEMPO　UP
-- あなたの青のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、対戦相手のセンタールリグのレベル以下の数字１つを宣言する。対戦相手の手札を見て、《ガードアイコン》を持たず宣言した数字と同じレベルを持つすべてのシグニを捨てさせる。」を得る。それが《コードハート　ピルルク//フェゾーネ》の場合、それは覚醒する。（シグニは覚醒すると場にあるかぎり覚醒状態になる）
-- ライフバースト：対戦相手のシグニを２体まで対象とし、それらをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLUE) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで 「【自】：このシグニがアタックしたとき…」
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetOperation(function(e2,tp2)
      local oc=Duel.GetMatchingGroup(nil,1-tp2,LOCATION_LRIG,0,nil):GetFirst()
      local lv=Duel.AnnounceNumber(tp2,0,oc and oc:GetLevel() or 0)
      local h=Duel.GetMatchingGroup(nil,tp2,0,LOCATION_HAND,nil)
      if h:GetCount()==0 then return end
      Duel.ConfirmCards(tp2,h)
      local d=h:Filter(function(x) return x:IsSigni() and not x:HasGuardIcon() and x:GetLevel()==lv end,nil)
      if d:GetCount()>0 then Duel.SendToTrash(d,REASON_EFFECT+REASON_DISCARD) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
    if tc:IsCardName(5818) then Duel.Awaken(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  e2:SetOperation(function(e)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.Down(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
