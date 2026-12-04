-- WXDi-P06-071 羅星　カプリコーン
-- 【出】：あなたのデッキの一番上を公開し、そのカードをデッキの一番下に置いてもよい。この効果で公開されたカードがレベル１のシグニの場合、次の対戦相手のターン終了時まで、このシグニのパワーを＋4000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 공개는 강제, 아래에 두는 것은 고른다. 둔 곳과 상관없이 ＋4000(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if not x then return end
    local lv1=x:IsSigni() and x:CanBeLevel(1)
    if Duel.SelectYesNo(tp) then Duel.SendToDeckBottom(Group.CreateGroup(x),false) end
    local h=e:GetHandler()
    if not lv1 or not h:IsLocation(LOCATION_SZONE) then return end
    -- [まで] 다음 상대 턴 종료 시까지
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(4000)
    e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
end
