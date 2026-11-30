-- WXDi-P00-076 コード２４３４　郡道美玲
-- 【出】《黒》：あなたのデッキの上からカードを３枚トラッシュに置く。その後、あなたのトラッシュからレベル１の＜バーチャル＞のシグニ１枚を対象とし、それを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{B}")
  -- 「その後」의 대상은 3장을 트래시에 둔 뒤에 고른다
  e1:SetOperation(function(e,tp)
    Duel.SendToTrash(Duel.GetDecktopGroup(tp,3),REASON_EFFECT)
    local tc=Duel.SelectTarget(tp,function(x) return aux.ClassFilter(0,RACE_VIRTUAL)(x) and x:GetLevel()==1 end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if tc then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
end
