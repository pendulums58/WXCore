-- WXDi-CP01-006 【センター】アンジュ　レベル３’
-- 【出】：コラボライバー２人を呼ぶ。
-- 【起】《無》コラボライバー１人とコラボする：対戦相手のパワー12000以下のシグニ１体を対象とし、それを手札に戻す。
-- 【起】《ゲーム１回》＃賢者の時間《白×0》：ターン終了時まで、このルリグは「【自】《ターン１回》：このルリグがアタックしたとき、対戦相手が《無》《無》《無》《無》を支払うか《ガードアイコン》を持つカードを１枚捨てないかぎり、対戦相手にダメージを与える。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) aux.CallLiver(tp,2) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCost(aux.CollabCost(1,"{C}"))
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=12000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    -- [まで] ターン終了時まで 이 루리그가 얻는다. 데미지(라이프 버스트 포함) 뒤에 가드를 묻는다(FAQ 1)
    local h=e:GetHandler()
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetCountLimit(1)
    g:SetOperation(function(e2,tp2)
      local opp=1-tp2
      local pay=Duel.CanPayEna(opp,"{C}{C}{C}{C}")
      local guards=Duel.GetMatchingGroup(function(x) return x:HasGuardIcon() end,opp,LOCATION_HAND,0,nil)
      if (pay or guards:GetCount()>0) and Duel.SelectYesNo(opp) then
        -- 둘 다 되면 예 = 《無》×4
        local use_pay=pay and (guards:GetCount()==0 or Duel.SelectYesNo(opp))
        if use_pay then
          if Duel.PayEna(opp,"{C}{C}{C}{C}") then return end
        else
          Duel.SendToTrash(Duel.SelectCards(opp,guards,1,1),REASON_EFFECT+REASON_DISCARD)
          return
        end
      end
      Duel.Damage(opp)
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e3)
end
