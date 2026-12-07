-- WX25-P1-TK5 ダーク・アウト
-- （クラフトであるアーツは、使用後にゲームから除外される）
-- あなたのトラッシュから黒のシグニを３枚まで対象とし、それらを手札に加える。
-- 【常】：このアーツはあなたの、コストや効果でルリグデッキから他の領域に移動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) end,tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 자기 코스트·효과로 루리그 덱에서 옮겨지지 않는다(FAQ 2)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE)
  g:SetDescription(aux.Ability(id,1))
  g:SetCode(EFFECT_NO_MOVE)
  g:SetRange(LOCATION_LDECK)
  g:SetValue(function(e,x,to,r,rp) return r&(REASON_COST|REASON_EFFECT)~=0 and rp==e:GetHandlerPlayer() end)
  c:RegisterEffect(g)
end
