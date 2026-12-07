-- WX25-CD1-10 アビドスの夏休み
-- 対戦相手のパワー8000以下のシグニ１体を対象とし、それをエナゾーンに置く。
-- 《リコレクトアイコン》［４枚以上］代わりに対戦相手のシグニ１体を対象とし、それをエナゾーンに置く。
-- （あなたのルリグトラッシュに４枚以上のアーツがあるかぎり《リコレクトアイコン》［４枚以上］に続く文章が有効になる）
local s,id=GetID()
-- 《リコレクトアイコン》: 루리그 트래시의 아츠 장수. 쓰는 중인 이 아츠는 체크 존이라 세지 않는다(FAQ 1)
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  -- 바니시가 아니다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local any=recollect(tp,4)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and (any or x:GetPower()<=8000) end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToEna(tc) end
  end)
  c:RegisterEffect(e1)
end
