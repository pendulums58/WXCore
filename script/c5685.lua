-- WXDi-P12-075 EXTRA
-- このターンにあなたが《ディソナアイコン》ではないスペルを使用していた場合、このスペルは使用できない。
-- カードを１枚引く。対戦相手は手札を１枚捨てる。このターン、あなたは《ディソナアイコン》ではないスペルを使用できない。
-- ライフバースト：対戦相手のルリグかシグニ１体を対象とする。このターン、それがアタックしたとき、対戦相手が手札を３枚捨てないかぎり、そのアタックを無効にする。
local s,id=GetID()
function s.plain(x) return x:IsType(TYPE_SPELL) and not x:IsSetCard(SET_DISSONA) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return Duel.GetUsedCards(tp):Filter(s.plain,nil):GetCount()==0 end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    aux.Discard(1-tp,1)
    -- [の間] このターン
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_USE)
    e1:SetTargetRange(1,0)
    e1:SetTarget(function(ef,x) return s.plain(x) end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() or x:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) end,tp,0,LOCATION_SZONE+LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] このターン、それがアタックしたとき
    local fid=tc:GetFieldID()
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetCode(EVENT_ATTACK)
    g:SetCondition(function(e2,p,eg) return eg:GetFirst()==tc and tc:GetFieldID()==fid end)
    g:SetOperation(function(e2,p)
      if Duel.GetMatchingGroup(nil,p,0,LOCATION_HAND,nil):GetCount()>=3 and Duel.SelectYesNo(1-p) and aux.Discard(1-p,3)==3 then return end
      Duel.NegateAttack()
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e2)
end
