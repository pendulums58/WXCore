-- WX25-P2-057 羅原姫　Pt
-- 【自】《ターン１回》：あなたの青のシグニ１体がバニッシュされたとき、以下の２つから１つを選ぶ。①カードを１枚引く。②あなたの手札からレベル１のシグニ１枚をダウン状態で場に出す。そのシグニの【出】能力は発動しない。
-- 【自】：対戦相手のターン終了時、このシグニをバニッシュしてもよい。そうした場合、対戦相手は手札を１枚捨てる。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니 자신이 바니시돼도 발동(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return eg:Filter(function(x) return x:GetPreviousControler()==tp and x:IsType(TYPE_SIGNI) and x:IsColor(COLOR_BLUE) end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.Draw(tp,1) return end
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:GetLevel()==1 and Duel.CanPutAll(Group.CreateGroup(y),tp) end,tp,LOCATION_HAND,0,nil),1,1):GetFirst()
    if x then Duel.PutOnField(x,tp,true,true) end
  end)
  c:RegisterEffect(e1)
  -- 먼저 이 능력을 끝까지 처리하고, 그 뒤 위 능력이 발동(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TURN_END)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) and Duel.SelectYesNo(tp) and Duel.Banish(h)>0 then aux.Discard(1-tp,1) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(Group.CreateGroup(tc),false) end
  end)
  c:RegisterEffect(e3)
end
