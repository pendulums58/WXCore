-- WXDi-CP01-040 コード２４３４　ぽむ れいんぱふ
-- 【自】：あなたのルリグ１体がアタックしたとき、アップ状態のこのシグニをダウンしてもよい。そうした場合、あなたのデッキの一番上を公開する。そのカードが＜バーチャル＞のシグニの場合、カードを１枚引く。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x and x:GetControler()==tp and (x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG))
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not (h:IsLocation(LOCATION_SIGNI) and h:IsUp() and Duel.SelectYesNo(tp)) then return end
    Duel.Down(h)
    local x=aux.RevealTop(tp,1):GetFirst()
    if x and virtual(x) then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
end
