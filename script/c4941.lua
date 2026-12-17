-- WXDi-P01-044 ドライ＝ランリョウオー
-- 【チーム】＜DIAGRAM＞
-- 【チーム自】：このシグニがアタックしたとき、あなたか対戦相手のデッキの上からカードを５枚トラッシュに置く。
-- 【出】《黒》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。あなたのトラッシュにカードが２０枚以上ある場合、代わりにターン終了時まで、それのパワーを－10000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,"DIAGRAM") end)
  e1:SetOperation(function(e,tp)
    local p=Duel.SelectOption(tp,aux.STR.YOU,aux.STR.OPPONENT)==0 and tp or 1-tp
    Duel.SendToTrash(Duel.GetDecktopGroup(p,5),REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{B}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  -- 코스트로 낸 카드도 센다(FAQ 2)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local many=Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil):GetCount()>=20
    aux.AddPower(e,tc,many and -10000 or -5000)  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
