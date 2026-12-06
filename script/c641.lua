-- WXDi-P11-071 翠将　バーバリアン
-- 【常】：このシグニは各ターンに一度しかアタックできない。
-- 【出】《緑》：ターン終了時まで、このシグニは「【常】：このシグニは正面のシグニのパワーが3000以下であるかぎり、【ランサー】を得る。」を得る。
-- （【ランサー】を持つシグニがバトルでシグニをバニッシュしたとき、対戦相手のライフクロスを１枚クラッシュする）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_ATTACK_COUNT)
  e1:SetValue(1)
  e1:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{G}")
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    -- [まで] ターン終了時まで 얻는 【常】(그 안의 조건은 [の間])
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE)
    g:SetCode(EFFECT_LANCER)
    g:SetRange(LOCATION_SZONE)
    g:SetCondition(function(e2)
      local f=e2:GetHandler():GetFrontCard()
      return f~=nil and f:GetPower()<=3000
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e2)
end
