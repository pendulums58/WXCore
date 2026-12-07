-- WX25-P3-003 赤道燐廻
-- 手札を１枚捨ててもよい。そうした場合、対戦相手のライフクロス１枚をクラッシュする。そうしなかった場合、カードを２枚引き【エナチャージ２】をする。
-- 《リコレクトアイコン》［４枚以上］追加でエクシード３を支払ってもよい。そうした場合、このターン、対戦相手のセンタールリグと共通する色を持たない対戦相手のカードのライフバーストは発動しない。次のあなたのアタックフェイズ開始時、あなたのシグニ１体を対象とし、ターン終了時まで、それは【アサシン】を得る。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
local function common(x,lc)
  if not lc then return false end
  for _,k in ipairs(COLORS) do if x:IsColor(k) and lc:IsColor(k) then return true end end
  return false
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- 「そうしなかった場合」는 버리지 않은 경우(FAQ 2)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 and Duel.SelectYesNo(tp) then
      Duel.SendToTrash(Duel.SelectDiscard(tp,1,1),REASON_EFFECT+REASON_DISCARD)
      Duel.Crush(1-tp,1)
    else
      Duel.Draw(tp,2)
      Duel.EnaCharge(tp,2)
    end
    -- 크러시한 카드를 보고 정해도 된다(FAQ 4). 리코렉트가 아니면 뒤는 없다(FAQ 1)
    if not recollect(tp,4) or not aux.PayExceed(tp,3) then return end
    -- [の間] 「このターン」 발동할 때의 상대 센터 루리그로 본다(FAQ 3)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_BURST)
    e1:SetTargetRange(0,1)
    e1:SetTarget(function(e2,x) return not common(x,Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()) end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
    -- 「次のあなたのアタックフェイズ開始時」 한 번
    local done=false
    local e2=Effect.CreateEffect(h)
    e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e2:SetDescription(aux.Ability(id,0))
    e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    e2:SetCondition(function(e3,tp2) return not done and Duel.GetTurnPlayer()==tp2 end)
    e2:SetTarget(function(e3,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      done=true
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,LOCATION_SIGNI,0,1,1,nil)
    end)
    e2:SetOperation(function(e3)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e3) then aux.GrantKeyword(e,tc,EFFECT_ASSASSIN) end  -- [まで] ターン終了時まで
    end)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
end
