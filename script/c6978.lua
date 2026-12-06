-- WXK10-004 プロテクション・マッピング
-- あなたのセンタールリグのレベル１につきカードを１枚引くか、あなたのセンタールリグのレベル１につき【エナチャージ１】をする。あなたのデッキの一番上のカードをライフクロスに加える。
-- このターンと次のターンの間、場以外のあなたの領域にあるカードは、対戦相手の効果によって他の領域に移動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp,eg)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    local n=lc and lc:GetLevel() or 0
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.Draw(tp,n) else Duel.EnaCharge(tp,n) end
    local g=Duel.GetDecktopGroup(tp,1)
    if g:GetCount()>0 then Duel.SendToLife(g) end
    -- 장 밖의 내 카드는 상대 효과로 다른 영역에 가지 않는다
    -- [の間] 「このターンと次のターンの間」
    local now=Duel.GetTurnCount()
    local e0=Effect.CreateEffect(e:GetHandler())
    e0:SetType(EFFECT_TYPE_FIELD)
    e0:SetCode(EFFECT_NO_MOVE)
    e0:SetTargetRange(aux.LOCATION_NONFIELD,0)
    e0:SetCondition(function() return Duel.GetTurnCount()<=now+1 end)
    e0:SetValue(function(ef,x,to_loc,reason,rp) return reason&REASON_EFFECT~=0 and rp~=tp and true end)
    e0:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e0,tp)
  end)
  c:RegisterEffect(e1)
end
