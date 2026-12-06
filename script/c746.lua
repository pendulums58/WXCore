-- WXDi-P13-051 翠美姫　アン//ディソナ
-- 【出】：色１つを指定する。
-- 【常】：対戦相手のターンの間、このシグニは【シャドウ（このシグニの【出】能力で指定した色）】を得る。
-- 【自】《ターン２回》：対戦相手の効果１つによって、あなたの手札が１枚以上捨てられるかあなたのエナゾーンからカードが１枚以上トラッシュに置かれたとき、カードを１枚引くか【エナチャージ１】をする。
local s,id=GetID()
s.col={}  -- [필드 ID] = 【出】로 지정한 색(장을 떠나 다시 나오면 다른 객체)
s.cnt={}  -- 《ターン２回》: [필드 ID..":"..턴] = 쓴 횟수(두 트리거가 같이 센다)
-- [필드 ID] = 아직 처리하지 않은 이 능력을 발동시킨 효과. 효과 하나가 패 버리기와 에나 트래시를 같이 해도 1번.
-- 트리거는 그 효과의 처리가 끝난 바로 뒤에 처리되므로, 같은 효과를 다시 쓰기 전에 지워진다
s.pend={}
function s.left(e)
  local k=e:GetHandler():GetFieldID()..":"..Duel.GetTurnCount()
  return (s.cnt[k] or 0)<2, k
end
-- 조건: 남은 횟수가 있고, 같은 효과로 이미 발동하지 않았다. 발동하면 그 효과를 적어 둔다
function s.fresh(e,re)
  local fid=e:GetHandler():GetFieldID()
  if not s.left(e) or s.pend[fid]==re then return false end
  s.pend[fid]=re
  return true
end
function s.op(e,tp)
  s.pend[e:GetHandler():GetFieldID()]=nil
  local ok,k=s.left(e)
  if not ok then return end
  s.cnt[k]=(s.cnt[k] or 0)+1
  if Duel.SelectOption(tp,aux.STR.DRAW1,aux.STR.ENA_CHARGE1)==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end
end
function s.initial_effect(c)
  -- 무색은 지정할 수 없다(FAQ 1)
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EVENT_ON_PLAY)
  e0:SetOperation(function(e,tp)
    local m=Duel.SelectOption(tp,aux.STR.WHITE,aux.STR.RED,aux.STR.BLUE,aux.STR.GREEN,aux.STR.BLACK)
    s.col[e:GetHandler():GetFieldID()]=({COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK})[m+1]
  end)
  c:RegisterEffect(e0)
  -- [の間] 【常】 【出】로 지정한 색의 카드에 대해서만 【シャドウ】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() and s.col[e:GetHandler():GetFieldID()]~=nil end)
  e1:SetValue(function(e,x) return x~=nil and x:IsColor(s.col[e:GetHandler():GetFieldID()] or 0) end)
  c:RegisterEffect(e1)
  -- 효과 하나로 여러 장이어도 1번(FAQ 2). 효과로 에나 코스트를 낸 것은 코스트라 아니다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return rp==1-tp and r&REASON_EFFECT~=0 and r&REASON_DISCARD~=0 and eg:Filter(function(x) return x:GetOwner()==tp end,nil):GetCount()>0
      and s.fresh(e,re)
  end)
  e2:SetOperation(s.op)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ENA_LEFT)
  e3:SetRange(LOCATION_SZONE)
  e3:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return ep==tp and rp==1-tp and r&REASON_EFFECT~=0 and r&REASON_COST==0
      and eg:Filter(function(x) return x:IsLocation(LOCATION_TRASH) end,nil):GetCount()>0 and s.fresh(e,re)
  end)
  e3:SetOperation(s.op)
  c:RegisterEffect(e3)
end
