-- WXDi-P05-039 コードオーダー　ハニートアイス
-- 【チーム】＜きゅるきゅるーん☆＞
-- 【チーム自】：対戦相手のターン開始時、対戦相手の手札が２枚以上ある場合、そのターンのドローフェイズの間に対戦相手はカードを合計１枚までしか引けない。
-- 【自】：あなたのアタックフェイズ開始時、各プレイヤーはカードを１枚引く。あなたは対戦相手の手札を見て《ガードアイコン》を持たないカード１枚を選び、デッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 2체여도 1장까지(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_UP)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp and Duel.IsTeam(tp,"きゅるきゅるーん☆") end)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()<2 then return end
    -- [の間] 그 턴의 드로 페이즈 동안
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_DRAW_LIMIT)
    e1:SetTargetRange(0,1)
    e1:SetCondition(function() return Duel.GetPhase()==PHASE_DRAW end)
    e1:SetValue(1)
    e1:SetReset(RESET_PHASE+PHASE_DRAW)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    Duel.Draw(1-tp,1)
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()==0 then return end
    Duel.ConfirmCards(tp,h)
    local g=h:Filter(function(x) return not x:HasGuardIcon() end,nil)
    if g:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectCards(tp,g,1,1),false) end
  end)
  c:RegisterEffect(e2)
end
