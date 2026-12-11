-- WXDi-CP01-044 コード２４３４　北小路ヒスイ
-- 【自】：このシグニがアタックしたとき、あなたの場に他の＜バーチャル＞のシグニがある場合、対戦相手のデッキの上からカードを２枚トラッシュに置く。
-- 【出】《無》：あなたのトラッシュから＜世怜音女学院＞のシグニ１枚を対象とし、それをエナゾーンに置く。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)
local function other_v(e) local h=e:GetHandler() return Duel.GetMatchingGroup(function(x) return x~=h and virtual(x) end,e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):GetCount()>0 end

local serene=aux.ClassFilter(0,RACE_SERENE)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(other_v)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(1-tp,2)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  -- 코스트로 낸 카드도 대상(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,serene,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToEna(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
