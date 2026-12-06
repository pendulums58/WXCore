-- WXDi-P13-086 コードライド　マキナ//ディソナ
-- 【自】：このシグニがアタックしたとき、このシグニの下に《ディソナアイコン》のカードがある場合、対戦相手のデッキの上からカードを４枚トラッシュに置く。
-- 【出】：あなたのデッキの一番上のカードをこのシグニの下に置く。
-- （シグニの下に置かれるカードは表向きである）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e) return e:GetHandler():GetUnderGroup():Filter(function(x) return x:IsSetCard(SET_DISSONA) end,nil):GetCount()>0 end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(1-tp,4)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  -- 이 시그니가 장을 떠나면 아래 카드는 룰 처리로 트래시에(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h,top=e:GetHandler(),Duel.GetDecktopGroup(tp,1)
    if top:GetCount()>0 and h:IsLocation(LOCATION_SZONE) then Duel.PutUnder(h,top) end
  end)
  c:RegisterEffect(e2)
end
