-- WXDi-P06-045 コードメイズ　ユキ//メモリア
-- 【出】：以下の２つから１つを選ぶ。
-- ①対戦相手のシグニ１体を対象とし、ターン終了時まで、それは能力を失う。
-- ②対戦相手のシグニ１体を対象とし、それを他のシグニゾーン１つに配置する。（すでにシグニのあるシグニゾーンには配置できない）
local s,id=GetID()
function s.initial_effect(c)
  -- 상대의 빈 시그니 존에만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==0 then
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(e1)
      return
    end
    local empty={}
    for _,z in ipairs(Duel.GetSigniZones(1-tp)) do
      if Duel.GetMatchingGroup(function(x) return x:GetZone()==z end,tp,0,LOCATION_SIGNI,nil):GetCount()==0 then empty[#empty+1]=z end
    end
    local z=#empty>0 and Duel.SelectZone(tp,empty)
    if z then Duel.MoveSigni(tc,z) end
  end)
  c:RegisterEffect(e1)
end
