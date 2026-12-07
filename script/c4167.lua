-- WX25-P3-104 ツヴァイ＝ドクニン
-- 【出】：あなたの場に他の＜毒牙＞のシグニがある場合、対戦相手のレベル２以下のシグニ１体を対象とし、このターン、パワーが０以下のそれがバニッシュされる場合、エナゾーンに置かれる代わりにトラッシュに置かれる。
-- ライフバースト：このターン、次にあなたがダメージを受ける場合、代わりにあなたのデッキの上からカードを３枚トラッシュに置く。（デッキが２枚以下の場合は置き換えられない）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_DOKUGA),tp,LOCATION_SIGNI,0,e:GetHandler()):GetCount()>0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e1:SetOperation(function(e) local tc=Duel.GetFirstTarget() if tc and tc:IsRelateToEffect(e) then aux.GrantRedirect(e,tc,aux.REDIRECT.ZERO_TO_TRASH) end end)
  c:RegisterEffect(e1)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp)
    -- [の間] 「このターン、次に」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
    e1:SetTargetRange(1,0)
    e1:SetLabel(3)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e9)
end
