-- WXDi-P07-007 まほまほ☆さ～ん
-- 【自】：あなたのアタックフェイズ開始時、対戦相手は以下の２つから１つを選び、あなたはそれを行う。
-- ①対戦相手のデッキの上からカードを４枚トラッシュに置く。
-- ②あなたのトラッシュからシグニ１枚を対象とし、それを手札に加える。
-- 【出】：あなたのトラッシュからシグニ１枚を対象とし、それを場に出す。
-- 【起】《ゲーム１回》《黒×0》：以下を３回行う。「対戦相手は手札を１枚捨てるか《無》を支払わないかぎり、自分のデッキの上からカードを４枚トラッシュに置く。」
local s,id=GetID()
function s.initial_effect(c)
  -- ②의 대상은 내가 고른다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(1-tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      local g=Duel.GetDecktopGroup(1-tp,4)
      if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    else
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc) end
    end
  end)
  c:RegisterEffect(e1)
  -- 레벨·리미트를 넘는 시그니를 골라 내지 못해도 된다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
  -- 덱이 없어도 「置く」를 고를 수 있고, 리프레시는 다 끝난 뒤(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local p=1-tp
    for i=1,3 do
      local opts,map={},{}
      if Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>0 then opts[#opts+1]=aux.Stringid(id,2) map[#map+1]=0 end
      if Duel.CanPayEna(p,"{C}") then opts[#opts+1]=aux.Stringid(id,3) map[#map+1]=1 end
      opts[#opts+1]=aux.Stringid(id,4) map[#map+1]=2
      local m=map[Duel.SelectOption(p,table.unpack(opts))+1]
      if m==0 then aux.Discard(p,1)
      elseif m==1 then Duel.PayEna(p,"{C}")
      else
        local g=Duel.GetDecktopGroup(p,4)
        if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
      end
    end
  end)
  c:RegisterEffect(e3)
end
