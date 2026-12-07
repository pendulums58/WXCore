-- WX25-P1-TK3 ダーク・アナライズ
-- （クラフトであるアーツは、使用後にゲームから除外される）
-- 数字１つを宣言する。対戦相手の手札を見て、宣言した数字と同じレベルを持つすべてのシグニを捨てさせる。
-- 【常】：このアーツはあなたの、コストや効果でルリグデッキから他の領域に移動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local n=Duel.AnnounceNumber(tp,0,5)
    local h=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
    Duel.ConfirmCards(tp,h)
    local g=h:Filter(function(x) return x:IsType(TYPE_SIGNI) and x:GetLevel()==n end,nil)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD) end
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
