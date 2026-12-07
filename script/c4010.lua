-- WX25-P2-044 ダブル・ハーケン
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、ターン終了時まで、このシグニのパワーを－20000する。」を得る。あなたのトラッシュからあなたのセンタールリグと共通する色を持つシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
local function common(x,lc)
  if not lc then return false end
  for _,k in ipairs(COLORS) do if x:IsColor(k) and lc:IsColor(k) then return true end end
  return false
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and common(x,lc) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then
        if x:IsLocation(LOCATION_SIGNI) then
          -- [まで] ターン終了時まで. 파워 0이 되어 바니시돼도 다른 「アタックしたとき」는 발동한다(FAQ 1)
          local g=Effect.CreateEffect(e:GetHandler())
          g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
          g:SetDescription(aux.Stringid(id,0))
          g:SetCode(EVENT_ATTACK)
          g:SetOperation(function(e2) local me=e2:GetHandler() if me:IsLocation(LOCATION_SIGNI) then aux.AddPower(e2,me,-20000) end end)
          g:SetReset(RESET_PHASE+PHASE_END)
          x:GrantEffect(g)
        else
          Duel.SendToHand(x,REASON_EFFECT)
        end
      end
    end
  end)
  c:RegisterEffect(e1)
end
