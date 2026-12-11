-- WXDi-CP01-036 コード２４３４　エリーラ ペンドラ
-- 【出】：以下の２つから１つを選ぶ。
-- ①あなたの場に他の＜バーチャル＞のシグニがある場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それは能力を失う。
-- ②あなたのデッキの上からカードを２枚見る。その中からカード１枚をデッキの一番上に戻し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

function s.initial_effect(c)
  -- ①은 다른 ＜バーチャル＞이 없어도 고를 수 있다(대상 없이 끝. FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local h=e:GetHandler()
    if e:GetLabel()==0 and Duel.GetMatchingGroup(function(x) return x~=h and virtual(x) end,tp,LOCATION_SIGNI,0,nil):GetCount()>0 then
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then
        local l=Effect.CreateEffect(e:GetHandler())
        l:SetType(EFFECT_TYPE_SINGLE)
        l:SetCode(EFFECT_LOSE_ABILITY)
        l:SetReset(RESET_PHASE+PHASE_END)
        tc:RegisterEffect(l)  -- [まで] ターン終了時まで
      end
      return
    end
    local g=Duel.GetDecktopGroup(tp,2)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local top=Duel.SelectCards(tp,g,1,1)
    local rest=g:Filter(function(x) return not top:IsContains(x) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
