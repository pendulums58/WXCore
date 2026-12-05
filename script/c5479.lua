-- WXDi-P09-036 あーやのホログラフ！
-- 【出】：ターン終了時まで、このルリグは「【自】：対戦相手のシグニかルリグ１体がアタックしたとき、あなたと対戦相手は自分のデッキの一番上を公開し、そのカードをデッキの一番下に置く。この方法で公開されたカードがどちらも【ライフバースト】を持っているか、どちらも【ライフバースト】を持っていない場合、そのアタックを無効にする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    -- [まで] ターン終了時まで このルリグが得る. 어택마다 발동한다(FAQ 2)
    local h=e:GetHandler()
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
    g:SetCondition(function(e2,tp2,eg) local x=eg:GetFirst() return x and x:GetControler()~=tp2 end)
    -- 텍스트대로 덱 맨 아래에 둔다(FAQ 1은 「덱 맨 위에 돌린다」로 텍스트와 다르다)
    g:SetOperation(function(e2,tp2)
      local a=aux.RevealTop(tp2,1):GetFirst()
      local b=aux.RevealTop(tp2,1,1-tp2):GetFirst()
      if a then Duel.SendToDeckBottom(a,false) end
      if b then Duel.SendToDeckBottom(b,false) end
      if a and b and a:IsLifeBurst()==b:IsLifeBurst() then Duel.NegateAttack() end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
end
