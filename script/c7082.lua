-- WXK11-011 フォーカラー・マイオーラ
-- 以下の４つから４つまで選ぶ。
-- ①対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
-- ②あなたのトラッシュからレベル３以下のシグニ１枚を対象とし、それを場に出す。
-- ③あなたのエナゾーンからシグニ１枚を対象とし、それを手札に加える。
-- ④各プレイヤーは自分のデッキの上からカードを７枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp)
    local m=0
    for _,i in ipairs(Duel.SelectModes(tp,1,4,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2),aux.Stringid(id,3))) do m=m|(1<<i) end
    e:SetLabel(m)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=e:GetLabel()
    if m&1~=0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=12000 end,tp,0,LOCATION_SZONE,1,1,nil) end
    if m&2~=0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsLevelBetween(0,3) end,tp,LOCATION_TRASH,0,1,1,nil) end
    if m&4~=0 then Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    local function pick(f) for tc in Duel.GetTargets():Iter() do if tc:IsRelateToEffect(e) and f(tc) then return tc end end end
    -- 순서는 ①②③④. 트리거는 처리가 끝난 뒤(FAQ 1·2)
    local x=m&1~=0 and pick(function(tc) return tc:IsLocation(LOCATION_SZONE) and tc:GetControler()~=tp end)
    if x then Duel.Banish(x) end
    x=m&2~=0 and pick(function(tc) return tc:IsLocation(LOCATION_TRASH) end)
    if x then Duel.PutOnField(x,tp) end
    x=m&4~=0 and pick(function(tc) return tc:IsLocation(LOCATION_ENA) end)
    if x then Duel.SendToHand(x) end
    if m&8~=0 then
      for _,p in ipairs{tp,1-tp} do Duel.SendToTrash(Duel.GetDecktopGroup(p,7),REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
end
