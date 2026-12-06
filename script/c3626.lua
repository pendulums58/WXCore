-- WX24-P4-046 コードアクセル　ホウルトラック
-- 【自】：あなたのアタックフェイズ開始時、あなたの手札とエナゾーンからカードを合計３枚までこのシグニの下に置く。
-- 【自】：このシグニがアタックしたとき、このシグニの下からそれぞれレベルの異なるシグニ３枚をトラッシュに置いてもよい。そうした場合、ターン終了時まで、このシグニは【アサシン】を得る。
-- 【出】：《リコレクトアイコン》［４枚以上］あなたのトラッシュからシグニ１枚を対象とし、それをこのシグニの下に置く。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  -- 반드시 발동하지만 0장도 고를 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    local g=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,tp,LOCATION_HAND+LOCATION_ENA,0,nil),0,3)
    if g:GetCount()>0 then Duel.PutUnder(h,g) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local under=h:GetUnderGroup():Filter(Card.IsSigni,nil)
    local lv={}
    for x in under:Iter() do lv[x:GetLevel()]=true end
    local n=0
    for _ in pairs(lv) do n=n+1 end
    if not h:IsLocation(LOCATION_SIGNI) or n<3 or not Duel.SelectYesNo(tp) then return end
    Duel.SetSelectCheck(function(g) return g:GetCount()==3 and aux.DistinctLevels(g) end)
    local g=Duel.SelectCards(tp,under,3,3)
    if g:GetCount()==3 and Duel.SendToTrash(g,REASON_EFFECT)==3 then aux.GrantKeyword(e,h,EFFECT_ASSASSIN) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCondition(function(e,tp) return recollect(tp,4) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e3:SetOperation(function(e)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if tc and tc:IsRelateToEffect(e) and h:IsLocation(LOCATION_SIGNI) then Duel.PutUnder(h,tc) end
  end)
  c:RegisterEffect(e3)
end
