-- WXDi-P14-042 紅天姫　ヒラナ//フェゾーネ
-- 【自】：あなたのアタックフェイズ開始時、あなたのエナゾーンにあるすべてのカードをトラッシュに置いてもよい。この方法でカードを７枚以上トラッシュに置いた場合、対戦相手のライフクロス１枚をクラッシュする。
-- 【自】：このシグニがアタックしたとき、あなたの場に共通する色を持つルリグが２体以上いる場合、対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.pair(tp)
  local cols={}
  for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do cols[#cols+1]=x:GetColor() end
  for i=1,#cols do for j=i+1,#cols do if cols[i]&cols[j]~=0 then return true end end end
  return false
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  -- 크러시한 카드의 라이프 버스트는 발동한다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(g,REASON_EFFECT)>=7 then Duel.Crush(1-tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return s.pair(tp) end)
  e2:SetTarget(aux.BanishPowerTarget(8000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
