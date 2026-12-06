-- WX24-P4-018 あきら☆らぶりー
-- 【常】：このルリグはあなたのルリグトラッシュにあるレベル３の＜あきら＞と同じカード名としても扱い、そのルリグの【自】能力を得る。
-- 【出】エクシード４：対戦相手のシグニ１体を対象とし、対戦相手が手札を３枚捨てないかぎり、それをバニッシュする。
-- 【起】《ゲーム１回》ぶっとばす！《青×0》：《リコレクトアイコン》［４枚以上］カードを３枚引く。このターンのアタックフェイズの間、あなたのシグニ１体が場を離れたとき、カードを１枚引くか、対戦相手は手札を１枚捨てる。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  -- [の間] 【常】 루리그 트래시에 있는 레벨 3 ＜あきら＞의 이름으로도 취급하고, 그 【自】 능력을 얻는다(FAQ 1)
  local function lv3(e,l) return l:IsType(TYPE_LRIG) and l:GetLevel()==3 and l:IsLrigType(LRIG_AKIRA) end
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_ADD_NAME)
  e0:SetRange(LOCATION_LRIG)
  e0:SetTarget(lv3)
  c:RegisterEffect(e0)
  local g0=Effect.CreateEffect(c)
  g0:SetType(EFFECT_TYPE_SINGLE)
  g0:SetDescription(aux.Ability(id,0))
  g0:SetCode(EFFECT_GAIN_ABILITIES)
  g0:SetRange(LOCATION_LRIG)
  g0:SetTargetRange(LOCATION_LTRASH,0)
  g0:SetValue(ABILITY_AUTO)
  g0:SetTarget(lv3)
  c:RegisterEffect(g0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetExceedCost(4)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(1-tp) and aux.Discard(1-tp,3)==3 then return end
    Duel.Banish(tc)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    Duel.Draw(tp,3)
    -- [の間] 「このターンのアタックフェイズの間」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,2))
    e1:SetCode(EVENT_LEAVE_FIELD)
    e1:SetCondition(function(e2,tp2,eg)
      return Duel.GetPhase()==PHASE_ATTACK and eg:Filter(function(x) return x:GetPreviousControler()==tp2 and x:IsType(TYPE_SIGNI) end,nil):GetCount()>0
    end)
    e1:SetOperation(function(e2,tp2,eg)
      local n=eg:Filter(function(x) return x:GetPreviousControler()==tp2 and x:IsType(TYPE_SIGNI) end,nil):GetCount()
      for _=1,n do
        if Duel.SelectOption(tp2,aux.STR.DRAW1,aux.STR.OPP_DISCARD1)==0 then Duel.Draw(tp2,1) else aux.Discard(1-tp2,1) end
      end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
