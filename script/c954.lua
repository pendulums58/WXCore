-- SPDi43-31 羅星姫 Nフライングギター
-- 【自】：あなたのターン終了時、あなたのデッキの一番上を公開する。この方法で公開されたカードがレベル１の場合、対戦相手は自分のシグニ１体を選びトラッシュに置く。レベル２の場合、次の対戦相手のターンの間、対戦相手のアーツとスペルの使用コストは《無×2》増える。レベル３の場合、次の対戦相手のターン終了時まで、あなたのすべてのシグニのパワーを＋3000する。
-- 【起】《白》《ダウン》：あなたの場に《337　ノヴァ》がいる場合、対戦相手のパワー8000以下のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
local NOVA=949  -- 《337　ノヴァ》 = 《粛命　ノヴァ》(같은 팩, 《335　アキノ》와 같은 표기. SPDi43-28 FAQ 1)
function s.initial_effect(c)
  -- 스펠은 레벨이 없어 아무 일도 없다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,1)
    local x=top:GetFirst()
    if not x then return end
    Duel.RevealCards(top)
    if not x:IsSigni() then return end
    local lv,o,h=x:GetLevel(),1-tp,e:GetHandler()
    if lv==1 then
      local g=Duel.GetMatchingGroup(Card.IsSigni,o,LOCATION_SIGNI,0,nil)
      if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(o,g,1,1),REASON_EFFECT) end
    elseif lv==2 then
      -- [の間] 「次の対戦相手のターンの間」
      local now=Duel.GetTurnCount()
      local r=Effect.CreateEffect(h)
      r:SetType(EFFECT_TYPE_FIELD)
      r:SetCode(EFFECT_REDUCE_COST)
      r:SetTargetRange(0,1)
      r:SetTarget(function(e2,y) return y:IsType(TYPE_ARTS) or y:IsType(TYPE_SPELL) end)
      r:SetEnaCost("{C}")
      r:SetValue(-2)
      r:SetCondition(function() return Duel.GetTurnCount()==now+1 end)
      r:SetReset(RESET_PHASE+PHASE_END,2)
      Duel.RegisterEffect(r,tp)
    elseif lv==3 then
      -- [まで] 처리할 때 장에 있는 시그니. 내 턴 끝 → 다음 상대 턴 끝 = 엔드 2번
      for y in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
        local p=Effect.CreateEffect(h)
        p:SetType(EFFECT_TYPE_SINGLE)
        p:SetCode(EFFECT_UPDATE_POWER)
        p:SetValue(3000)
        p:SetReset(RESET_PHASE+PHASE_END,2)
        y:RegisterEffect(p)
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetEnaCost("{W}")
  e2:SetCost(aux.SelfDownCost)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if Duel.GetMatchingGroup(function(x) return x:IsCardName(NOVA) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()==0 then return end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
