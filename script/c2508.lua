-- WX11-060 コードメイズ　ヒウンカ
-- 《クロスアイコン》《コードメイズ　ギンカク》の右
-- 【クロス常】：このシグニの基本パワーは5000になる。
-- 【クロス出】：あなたのデッキの一番上を公開する。それが＜迷宮＞のシグニの場合、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddCross(c,2505,CROSS_RIGHT)
  -- [の間] 【クロス常】
  aux.BasePower(c,5000,function(e) return e:GetHandler():IsCross() end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,2))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e) return e:GetHandler():IsCross() end)
  e1:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,1)
    if g:GetCount()==0 then return end
    for x in g:Iter() do if (function(x) return x:IsSigni() and (x:IsClass(0,RACE_MEIKYU)) end)(x) then Duel.SendToHand(x) end end
  end)
  c:RegisterEffect(e1)
end
