-- WXEX2-51 彷徨変異の超悪　ソユラギ
-- 【自】：アタックフェイズの間、あなたのカード名に《ユラギ》を含むシグニ１体が場を離れたとき、あなたのトラッシュからそのシグニより低いレベルを持つカード名に《ユラギ》を含むシグニを１枚まで対象とし、それを場に出す。
-- 【自】：このシグニがアタックしたとき、他のすべてのシグニをバニッシュする。
-- 【出】：各プレイヤーは自分のデッキの上からカードを３枚トラッシュに置く。その後、あなたのトラッシュからパワー12000以下の黒のシグニ１枚を対象とし、それを場に出す。
-- ライフバースト：あなたのトラッシュから黒のシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
s.yuragi=function(x) return x:IsSigni() and x:IsSetCard(SET_YURAGI) end
function s.initial_effect(c)
  -- 같이 떠나면 각각(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg)
    return Duel.GetPhase()==PHASE_ATTACK and eg:Filter(function(x) return s.yuragi(x) and x:GetOwner()==tp end,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lv=eg:Filter(function(x) return s.yuragi(x) and x:GetOwner()==tp end,nil):GetFirst():GetLevel()
    Duel.SelectTarget(tp,function(x) return s.yuragi(x) and x:GetLevel()<lv end,tp,LOCATION_TRASH,0,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
  -- 내 다른 시그니도(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    Duel.Banish(Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,LOCATION_SZONE,e:GetHandler()))
  end)
  c:RegisterEffect(e2)
  -- 방금 트래시에 놓인 카드도(FAQ 4)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp)
    for _,p in ipairs{tp,1-tp} do Duel.SendToTrash(Duel.GetDecktopGroup(p,3),REASON_EFFECT) end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) and x:GetPower()<=12000 end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if tc then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e9:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,tc,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.SendToHand(tc,REASON_EFFECT) else Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e9)
end
