-- WXDi-P07-085 翠英　ナイチール
-- 【起】《緑》《緑》：以下の３つから１つを選ぶ。
-- ①ターン終了時まで、このシグニは基本パワーが5000になり、【ランサー】を得る。
-- ②ターン終了時まで、このシグニは基本パワーが10000になり、「【常】：対戦相手の効果によってこのシグニのパワーは－（マイナス）されない。」を得る。
-- ③ターン終了時まで、このシグニは基本パワーが12000になり、「【常】：対戦相手の効果によってダウンしない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 여러 번 쓰면 기본 파워는 마지막 것, 능력은 모두(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetEnaCost("{G}{G}")
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    local m=e:GetLabel()
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_SET_BASE_POWER)
    e1:SetValue(({5000,10000,12000})[m+1])
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:RegisterEffect(e1)
    if m==0 then aux.GrantKeyword(e,h,EFFECT_LANCER) return end
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE)
    g:SetDescription(aux.Stringid(id,m))
    g:SetRange(LOCATION_SZONE)
    if m==1 then
      g:SetCode(EFFECT_NO_OPP_POWER_CARD)
      g:SetValue(1)
    else
      g:SetCode(EFFECT_NO_DOWN_BY_OPP)
    end
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
end
