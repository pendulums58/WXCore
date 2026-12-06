-- WXK11-001 プリンセス・ディフェンス
-- 以下の２つを行う。
-- ①このターンに対戦相手がアーツかスペルを使用していた場合、このターン、ルリグアタックステップをスキップする。
-- ②あなたのルリグデッキにあるコストの合計が２以上のアーツ１枚をゲームから除外してもよい。そうした場合、このターン、シグニアタックステップをスキップする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    -- [の間] 「このターン」 스킵(「効果を受けない」로 막지 못한다, FAQ 1)
    local function skip(code)
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetCode(EFFECT_SKIP_PHASE)
      e1:SetValue(code)
      e1:SetTargetRange(1,1)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
    end
    if Duel.GetArtsUsedCount(1-tp)+Duel.GetSpellsUsedCount(1-tp)>0 then skip(STEP_LRIG_ATTACK) end
    -- 코스트 합계는 왼쪽 위에 적힌 코스트(늘어난 것은 넣지 않는다, FAQ 2)
    local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) and x:GetCostTotal()>=2 end,tp,LOCATION_LDECK,0,nil)
    if g:GetCount()>0 and Duel.SelectYesNo(tp) and Duel.Exclude(Duel.SelectCards(tp,g,1,1))>0 then skip(STEP_SIGNI_ATTACK) end
  end)
  c:RegisterEffect(e1)
end
