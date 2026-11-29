-- WXEX2-37 羅星姫　ビッグ・ヴァン
-- 【自】：このシグニがアタックしたとき、あなたの他の＜宇宙＞のシグニ１体を対象とし、ターン終了時まで、それは【ダブルクラッシュ】を得る。
-- 【出】《赤》：このシグニをチアガールにする。
-- 【起】《ターン１回》手札から＜宇宙＞のシグニを１枚捨てる：あなたのデッキからこの方法で捨てたシグニより低いレベルを持つ＜宇宙＞のシグニを２枚まで探して公開し手札に加え、デッキをシャッフルする。
-- ライフバースト：あなたのトラッシュから＜宇宙＞のシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
s.uchu=aux.ClassFilter(0,RACE_UCHU)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.uchu,tp,LOCATION_SZONE,0,1,1,e:GetHandler())
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_DOUBLE_CRUSH) end
  end)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{R}")
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(s.uchu,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    local d=Duel.SelectDiscard(tp,1,1,s.uchu)
    e:SetLabel(d:GetFirst():GetLevel())
    Duel.SendToTrash(d,REASON_COST+REASON_DISCARD)
  end)
  e3:SetOperation(function(e,tp)
    local lv=e:GetLabel()
    aux.SearchToHand(tp,function(x) return s.uchu(x) and x:GetLevel()<lv end,2)
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.uchu,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e9:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,tc,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.SendToHand(tc,REASON_EFFECT) else Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e9)
end
