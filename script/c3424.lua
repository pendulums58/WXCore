-- WX24-P2-001 インフィニット・フォース
-- あなたのデッキの上からカードを３枚見る。その中からシグニを１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。その後、あなたのシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、このシグニをアップし、ターン終了時まで、このシグニは能力を失う。」を得る。
-- 《リコレクトアイコン》［４枚以上］追加で対戦相手のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 「その後」의 대상과 리콜렉트의 대상은 장에 낸 뒤 고른다(FAQ 2)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local x=Duel.SelectCards(tp,g:Filter(Card.IsSigni,nil),0,1):GetFirst()
      if x then Duel.PutOnField(x,tp) end
      local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SIGNI,0,1,1,nil):GetFirst()
    if tc then
      -- [まで] ターン終了時まで 「【自】：このシグニがアタックしたとき、このシグニをアップし、…能力を失う。」
      local g1=Effect.CreateEffect(e:GetHandler())
      g1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g1:SetDescription(aux.Stringid(id,0))
      g1:SetCode(EVENT_ATTACK)
      g1:SetOperation(function(e2)
        local h=e2:GetHandler()
        if not h:IsLocation(LOCATION_SIGNI) then return end
        Duel.Up(h)
        local e3=Effect.CreateEffect(h)
        e3:SetType(EFFECT_TYPE_SINGLE)
        e3:SetCode(EFFECT_LOSE_ABILITY)
        e3:SetReset(RESET_PHASE+PHASE_END)
        h:RegisterEffect(e3)
      end)
      g1:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(g1)
    end
    if recollect(tp,4) then
      local o=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if o then Duel.SendToHand(o) end
    end
  end)
  c:RegisterEffect(e1)
end
