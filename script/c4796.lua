-- WXDi-D08-004 奏月の巫女　タマヨリヒメ
-- 【自】《ターン１回》：このルリグがアタックしたとき、あなたのアップ状態のシグニ２体をダウンし《白》《無》を支払ってもよい。そうした場合、このルリグをアップし、ターン終了時まで、このルリグは能力を失う。
-- 【出】：あなたのデッキの上からカードを４枚見る。その中からカードを２枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。
-- 【起】《ゲーム１回》《白×0》：ターン終了時まで、このルリグは「【自】《ターン１回》：このルリグがアタックしたとき、あなたのすべてのシグニをアップする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 얻은 【自】와 같이 트리거하면 순서를 고른다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCountLimit(1)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local up=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsUp() end,tp,LOCATION_SIGNI,0,nil)
    if up:GetCount()<2 or not Duel.CanPayEna(tp,"{W}{C}") or not Duel.SelectYesNo(tp) then return end
    for x in Duel.SelectCards(tp,up,2,2):Iter() do Duel.Down(x) end
    if not Duel.PayEna(tp,"{W}{C}") or not h:IsLocation(LOCATION_LRIG) then return end
    Duel.Up(h)
    -- [まで] ターン終了時まで
    local l=Effect.CreateEffect(h)
    l:SetType(EFFECT_TYPE_SINGLE)
    l:SetCode(EFFECT_LOSE_ABILITY)
    l:SetReset(RESET_PHASE+PHASE_END)
    h:RegisterEffect(l)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,4,nil,0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [まで] ターン終了時まで 얻은 【自】
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,2))
    g:SetCode(EVENT_ATTACK)
    g:SetCountLimit(1)
    g:SetOperation(function(e2,tp2)
      for x in Duel.GetMatchingGroup(Card.IsSigni,tp2,LOCATION_SIGNI,0,nil):Iter() do Duel.Up(x) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e3)
end
