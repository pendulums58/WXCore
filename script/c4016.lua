-- WX25-P2-051 あーやの旗あげゲーム！
-- 【出】：カードを３枚引く。
-- 【出】：あなたの手札からカードを１枚まで裏向きでルリグゾーンに置く。次の対戦相手のアタックフェイズ開始時、そのカードを表向きにしてトラッシュに置き、そのカードと同じレベルの対戦相手のすべてのシグニをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,3) end)
  c:RegisterEffect(e1)
  -- 스펠이면 레벨이 없어 다운하지 않는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil),0,1):GetFirst()
    if not x then return end
    Duel.PutLrigFaceDown(x)
    local done=false
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,1))
    e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    e1:SetCondition(function(e2,tp2) return not done and Duel.GetTurnPlayer()~=tp2 end)
    e1:SetOperation(function(e2,tp2)
      if done then return end
      done=true
      if not x:IsLocation(LOCATION_LRIG_FACEDOWN) then return end
      Duel.RevealCards(Group.CreateGroup(x))
      local lv=x:IsSigni() and x:GetOriginalLevel() or nil
      Duel.SendToTrash(x,REASON_EFFECT)
      if not lv then return end
      for y in Duel.GetMatchingGroup(function(z) return z:IsSigni() and z:GetLevel()==lv end,tp2,0,LOCATION_SIGNI,nil):Iter() do Duel.Down(y) end
    end)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
