-- WXDi-P08-046 コードラビリンス　アト//メモリア
-- 【常】：このシグニが場を離れる場合、代わりにこれをデッキの一番下に置いてもよい。
-- 【自】：このシグニが場を離れたとき、あなたのデッキをシャッフルしてもよい。そうした場合、あなたのデッキの上から、カードを２枚トラッシュに置きカードを４枚見る。その見たカードの中から《コードラビリンス　アト//メモリア》を１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。
-- ライフバースト：あなたのデッキの一番上と一番下を見る。その中からシグニを１枚まで場に出し、残りを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 근사: 「てもよい」를 묻지 않고 늘 덱 맨 아래로(이동 대체는 처리 중에 물을 수 없다)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MOVE_REDIRECT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(1,0)
  e1:SetValue(function(e,x,from,to)
    if x~=e:GetHandler() or from&LOCATION_SZONE==0 or to&(LOCATION_SZONE+LOCATION_MDECK)~=0 then return nil end
    return LOCATION_MDECK,true
  end)
  c:RegisterEffect(e1)
  -- 덱 맨 아래에 간 이 카드도 섞인다(FAQ 1). 덱이 1장이면 그것을 트래시에 두고 끝(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_LEAVE_FIELD)
  e2:SetOperation(function(e,tp)
    if not Duel.SelectYesNo(tp) then return end
    aux.ShuffleDeck(tp)
    local t=Duel.GetDecktopGroup(tp,2)
    local more=Duel.GetDecktopGroup(tp,3):GetCount()>2
    if t:GetCount()>0 then Duel.SendToTrash(t,REASON_EFFECT) end
    if not more then return end
    local g=Duel.GetDecktopGroup(tp,4)
    Duel.ConfirmCards(tp,g)
    local a=g:Filter(function(x) return x:IsCardName(id) end,nil)
    local x=a:GetCount()>0 and Duel.SelectCards(tp,a,0,1):GetFirst()
    if x then Duel.PutOnField(x,tp,false,true) end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,1)
    g:Merge(Duel.GetDeckbottomGroup(tp,1))
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local sg=g:Filter(Card.IsSigni,nil)
    local x=sg:GetCount()>0 and Duel.SelectCards(tp,sg,0,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToHand(rest) end
  end)
  c:RegisterEffect(e3)
end
