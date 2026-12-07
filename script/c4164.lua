-- WX25-P3-099 凶魔　アニマ
-- 【出】：あなたのデッキの上からカードを２枚トラッシュに置く。その後、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをこの方法でトラッシュに置かれた＜悪魔＞のシグニ１枚につき－1000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,2)
    local k=0
    if g:GetCount()>0 then
      Duel.SendToTrash(g,REASON_EFFECT)
      k=g:Filter(function(x) return x:IsLocation(LOCATION_TRASH) and x:IsSigni() and x:IsClass(0,RACE_AKUMA) end,nil):GetCount()
    end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc and k>0 then aux.AddPower(e,tc,-1000*k) end
  end)
  c:RegisterEffect(e1)
end
