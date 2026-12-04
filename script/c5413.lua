-- WXDi-P08-007 ゆかゆか☆さ～ん
-- 【自】：対戦相手のシグニ１体がアタックしたとき、対戦相手が《無》を支払わないかぎり、ターン終了時まで、そのシグニは能力を失う。
-- 【出】：対戦相手のシグニ１体を対象とし、それを手札に戻す。
-- 【起】《ゲーム１回》《白×0》：以下を３回行う。「対戦相手が手札を１枚捨てるか《無》を支払わないかぎり、あなたは自分のデッキの上からカードを３枚見る。その中からカードを１枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。」
local s,id=GetID()
function s.initial_effect(c)
  -- 상대의 「アタックしたとき」가 먼저. 그것이 준 ＋는 남는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x and x:IsSigni() and x:GetControler()~=tp end)
  e1:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    local p=1-tp
    if Duel.CanPayEna(p,"{C}") and Duel.SelectYesNo(p) and Duel.PayEna(p,"{C}") then return end
    if not x:IsLocation(LOCATION_SZONE) then return end
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LOSE_ABILITY)
    e1:SetReset(RESET_PHASE+PHASE_END)
    x:RegisterEffect(e1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  -- 패가 0장이면 「捨てる」를 고를 수 없다(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local p=1-tp
    for i=1,3 do
      local opts,map={},{}
      if Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>0 then opts[#opts+1]=aux.Stringid(id,0) map[#map+1]=0 end
      if Duel.CanPayEna(p,"{C}") then opts[#opts+1]=aux.Stringid(id,1) map[#map+1]=1 end
      opts[#opts+1]=aux.Stringid(id,2) map[#map+1]=2
      local m=map[Duel.SelectOption(p,table.unpack(opts))+1]
      if m==0 then aux.Discard(p,1)
      elseif m==1 then Duel.PayEna(p,"{C}")
      else s.LookTake(tp,3,nil,0,1) end
    end
  end)
  c:RegisterEffect(e3)
end
-- 「デッキの上からカードをｎ枚見る。その中から…を（ｍ枚まで）手札に加え、残りを好きな順番でデッキの一番下に置く」. min은 고를 수 있으면 반드시
function s.LookTake(tp,n,filter,min,max)
  local g=Duel.GetDecktopGroup(tp,n)
  local k=math.min(min,g:Filter(filter or function() return true end,nil):GetCount())
  local got,rest=aux.ExcavateToHand(tp,n,filter,k,max,true)
  if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  return got
end
