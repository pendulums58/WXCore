-- WXDi-P05-004 パラダイスうちゅう (ピース)
-- （ピースはあなたの場にルリグが３体いると使用できる）
-- このゲームの間、あなたは以下の能力を得る。
-- 『【常】：あなたの能力か効果１つによって、あなたのデッキとトラッシュにあるレベル３以下の＜宇宙＞のシグニのレベルを参照する場合、レベル１として扱ってもよい。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    -- [の間] 「このゲームの間」. 「あなたの能力か効果１つによって」: 상대가 처리하는 효과가 참조하면 레벨 1로 다루지 않는다(처리 중인 효과가 없으면 내 【常】일 수 있어 다룬다)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_ANY_LEVEL)
    e1:SetTargetRange(LOCATION_MDECK+LOCATION_TRASH,0)
    e1:SetTarget(function(e2,x)
      local cp=Duel.GetChainPlayer()
      return (cp==nil or cp==tp) and x:IsSigni() and x:IsClass(0,RACE_UCHU) and x:GetLevel()<=3
    end)  -- IsLevelBetween은 이 효과를 다시 본다(무한 재귀)
    e1:SetValue(1<<1)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
