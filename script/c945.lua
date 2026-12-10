-- SPDi43-22 ドライ＝Sテッセン
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《VOGUE3-EXTREME サンガ》がいる場合、色１つを宣言し、あなたのエナゾーンから宣言した色を持つカード１枚をトラッシュに置いてもよい。そうした場合、次の対戦相手のターン終了時まで、このシグニは【シャドウ（宣言した色のシグニ）】を得、追加で宣言した色を得る。
-- 【自】：このシグニがアタックしたとき、このシグニと共通する色を持つ対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
local SANGA=939
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(SANGA) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local col=COLORS[Duel.SelectOption(tp,aux.STR.WHITE,aux.STR.RED,aux.STR.BLUE,aux.STR.GREEN,aux.STR.BLACK)+1]
    -- 카드의 색으로(서번트 ＃은 무색, FAQ 1)
    local g=Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_ENA,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT)==0 or not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] 次の対戦相手のターン終了時まで(내 턴 → 엔드 2번). 시그니의 라이프 버스트에서도(FAQ 2)
    local sh=Effect.CreateEffect(h)
    sh:SetType(EFFECT_TYPE_SINGLE)
    sh:SetCode(EFFECT_SHADOW)
    sh:SetValue(function(e2,src) return src~=nil and src:IsSigni() and src:IsColor(col) end)
    sh:SetReset(RESET_PHASE+PHASE_END,2)
    h:GrantEffect(sh)
    local ac=Effect.CreateEffect(h)
    ac:SetType(EFFECT_TYPE_SINGLE)
    ac:SetCode(EFFECT_ADD_COLOR)
    ac:SetValue(col)
    ac:SetReset(RESET_PHASE+PHASE_END,2)
    h:RegisterEffect(ac)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=e:GetHandler():GetColor()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()&m~=0 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
