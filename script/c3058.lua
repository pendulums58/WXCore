-- WX19-034 轟砲　ガトリング
-- 【自】：あなたのセンタールリグがアタックしたとき、このシグニを場からトラッシュに置いてもよい。そうした場合、そのアタックの間、クラッシュされたカードはエナゾーンに置かれる代わりにトラッシュに置かれる。（ライフバーストは発動できる）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x:GetControler()==tp and x:IsType(TYPE_LRIG) end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not (h:IsLocation(LOCATION_SZONE) and Duel.SelectYesNo(tp)) or Duel.SendToTrash(h,REASON_EFFECT)==0 then return end
    -- [の間] 「そのアタックの間」 크러시된 카드는 에나 존 대신 트래시에(라이프 버스트는 발동할 수 있다)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_MOVE_REDIRECT)
    e1:SetTargetRange(1,1)
    e1:SetValue(function(e2,y,from,to,r) if from==LOCATION_CHECK and to==LOCATION_ENA and r&REASON_RULE~=0 then return LOCATION_TRASH end end)
    e1:SetReset(RESET_ATTACK)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
