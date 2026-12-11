-- WXDi-CP01-029 コード２４３４　笹木咲
-- 【常】：あなたのターンの間、このシグニのパワーはあなたのトラッシュにある＜バーチャル＞のシグニ５枚につき＋1000される。
-- 【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、《黒》を支払ってもよい。そうした場合、ターン終了時まで、それとこのシグニのパワーをそれぞれ－12000する。
-- 【出】：あなたのデッキの一番上のカードをトラッシュに置く。そのカードが＜バーチャル＞のシグニでない場合、このシグニをダウンする。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetValue(function(e) return Duel.GetMatchingGroup(virtual,e:GetHandlerPlayer(),LOCATION_TRASH,0,nil):GetCount()//5*1000 end)
  c:RegisterEffect(e1)
  -- 자신이 0 이하가 되면 룰로 바니시, 어택 처리는 없다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if not (Duel.CanPayEna(tp,"{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}")) then return end
    -- [まで] ターン終了時まで
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-12000) end
    if h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e,h,-12000) end
  end)
  c:RegisterEffect(e2)
  -- 강제(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,1)
    if g:GetCount()==0 then return end
    local x=g:GetFirst()
    Duel.SendToTrash(g,REASON_EFFECT)
    local h=e:GetHandler()
    if not virtual(x) and h:IsLocation(LOCATION_SIGNI) then Duel.Down(h) end
  end)
  c:RegisterEffect(e3)
end
