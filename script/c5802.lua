-- WXDi-P14-027 ミルルン☆フラッシュ
-- 【出】：あなたのトラッシュから《ガードアイコン》を持たないそれぞれ名前の異なるシグニを好きな枚数対象とし、それらをデッキに加えてシャッフルする。その後、対戦相手のシグニを、レベルの合計がこの方法でデッキに加えたシグニの枚数と同じになるように好きな数対象とし、それらをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  -- 덱에 넣은 장수와 레벨 합계가 같아야 한다. 한 체만 골라 모자라게 할 수 없다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    Duel.SetSelectCheck(function(sg)
      local seen={}
      for x in sg:Iter() do
        if seen[x:GetCode()] then return false end
        seen[x:GetCode()]=true
      end
      return true
    end)
    local g=Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,99,nil)
    g=g:Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()==0 then return end
    Duel.SendToDeckShuffle(g,tp)
    local n=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil):GetCount()
    if n==0 then return end
    Duel.SetSelectCheck(function(sg)
      local lv=0
      for x in sg:Iter() do lv=lv+x:GetLevel() end
      return lv==n
    end)
    local t=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,3,nil):Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if t:GetCount()>0 then Duel.Down(t,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
