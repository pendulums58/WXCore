-- WX25-P3-019 天弓へ一歩　ヒラナ
-- 【自】：あなたのアタックフェイズ開始時、あなたのアップ状態の＜天使＞のシグニ２体をダウンし《赤》を支払ってもよい。そうした場合、ターン終了時まで、このルリグは「【自】《ターン１回》：このルリグがアタックしたとき、対戦相手が自分のルリグデッキからカード１枚をルリグトラッシュに置かないかぎり、対戦相手にダメージを与える。」を得る。
-- 【起】《ゲーム１回》行こう、てっぺん！　エナゾーンにあるすべてのカードをトラッシュに置き、手札をすべて捨てる：カードを３枚引き【エナチャージ３】をする。
local s,id=GetID()
local function up_tenshi(tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) and x:IsUp() end,tp,LOCATION_SIGNI,0,nil) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local g=up_tenshi(tp)
    if g:GetCount()<2 or not Duel.CanPayEna(tp,"{R}") or not Duel.SelectYesNo(tp) then return end
    for x in Duel.SelectCards(tp,g,2,2):Iter() do Duel.Down(x) end
    if not Duel.PayEna(tp,"{R}") or not h:IsLocation(LOCATION_LRIG) then return end
    -- [まで] ターン終了時まで. 크래프트는 카드가 아니라 고를 수 없다(FAQ 1)
    local gr=Effect.CreateEffect(h)
    gr:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    gr:SetDescription(aux.Stringid(id,0))
    gr:SetCode(EVENT_ATTACK)
    gr:SetCountLimit(1)
    gr:SetOperation(function(e2,tp2)
      local opp=1-tp2
      local ld=Duel.GetMatchingGroup(function(x) return not x:IsType(TYPE_CRAFT) end,opp,LOCATION_LDECK,0,nil)
      if ld:GetCount()>0 and Duel.SelectYesNo(opp) then
        Duel.SendToLrigTrash(Duel.SelectCards(opp,ld,1,1),REASON_EFFECT)
        return
      end
      Duel.Damage(opp)
    end)
    gr:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(gr)
  end)
  c:RegisterEffect(e1)
  -- 에나·패가 0장이어도 쓸 수 있다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local ena=Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil)
    if ena:GetCount()>0 then Duel.SendToTrash(ena,REASON_COST) end
    local hand=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if hand:GetCount()>0 then Duel.SendToTrash(hand,REASON_COST+REASON_DISCARD) end
  end)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    Duel.EnaCharge(tp,3)
  end)
  c:RegisterEffect(e2)
end
