-- WX24-P3-043 アシスト・ディフェンス
-- このターン、あなたがダメージを受ける場合、代わりにあなたのレベル１以上のアップ状態のアシストルリグ２体をダウンしてもよい。
local s,id=GetID()
local function ups(tp) return Duel.GetMatchingGroup(function(x) return x:IsUp() and x:GetLevel()>=1 end,tp,LOCATION_ASSIST,0,nil) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    -- [の間] 「このターン」: 데미지마다 묻는다(코어의 SetCost 데미지 대체)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
    e1:SetTargetRange(1,0)
    e1:SetCost(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      local g=ups(tp2)
      if chk==0 then return g:GetCount()>=2 end
      for x in g:Iter() do Duel.Down(x) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
