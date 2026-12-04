-- WXDi-P05-064 羅石　アウイナイト
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に青のシグニが３種類以上ある場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 이름이 다른 청색 시그니 3종류(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    if s.NameKinds(Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsColor(COLOR_BLUE) end,tp,LOCATION_SZONE,0,nil))>=3 then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
end
-- 카드 이름의 종류 수(「…が３種類以上」: 이름이 다른 카드)
function s.NameKinds(g)
  local seen={}
  for x in g:Iter() do
    local dup=false
    for _,y in ipairs(seen) do if x:IsSameName(y) then dup=true break end end
    if not dup then seen[#seen+1]=x end
  end
  return #seen
end
