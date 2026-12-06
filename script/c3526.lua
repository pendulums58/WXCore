-- WX24-P3-032 フォルトナ・ディフェンス
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- ②【アサシン】か【ランサー】か【Ｓランサー】か【ダブルクラッシュ】を持つ対戦相手のシグニ１体を対象とし、それを手札に戻す。（【ランサー（条件）】は【ランサー】に含まれる）
local s,id=GetID()
-- 조건 붙은 【ランサー】·【アサシン】도 포함(FAQ 1)
local function strong(x)
  return x:IsSigni() and (x:HasKeyword(EFFECT_ASSASSIN) or x:HasKeyword(EFFECT_LANCER) or x:HasKeyword(EFFECT_S_LANCER) or x:HasKeyword(EFFECT_DOUBLE_CRUSH))
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,e:GetLabel()==0 and Card.IsSigni or strong,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==0 then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) else Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end
