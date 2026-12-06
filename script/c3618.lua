-- WX24-P4-036 グロウ・エンハンス
-- あなたのルリグゾーンに【リミットアッパー】１つを置く。このゲームの間、あなたは以下の能力を得る。
-- 『【自】：あなたのセンタールリグがグロウしたとき、カードを１枚引く。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.PlaceLimitUpper(tp)
    -- [の間] 「このゲームの間」 플레이어가 얻는 【自】
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EVENT_GROW)
    e1:SetCondition(function(e2,tp2,eg,ep) local x=eg:GetFirst() return ep==tp2 and x and x:IsLocation(LOCATION_LRIG) end)
    e1:SetOperation(function(e2,tp2) Duel.Draw(tp2,1) end)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
