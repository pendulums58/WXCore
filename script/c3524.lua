-- WX24-P3-030 黒想の花嫁　アルフォウ
-- 【自】《自分ターン》《ターン１回》：あなたの＜悪魔＞のシグニの効果１つによってあなたのデッキからカードが１枚以上トラッシュに置かれたとき、その効果によってあなたのトラッシュに置かれたカードの中からカード１枚を対象とし、それを手札に加えるかエナゾーンに置く。
-- 【起】《ゲーム１回》ジェラシー《黒×0》：このターン、あなたの効果１つによってデッキからカードが合計１枚以上トラッシュに置かれたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
local function mine(tp) return function(x) return x:GetOwner()==tp and x:IsLocation(LOCATION_TRASH) end end
function s.initial_effect(c)
  -- 강제, 1장은 반드시(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_DECK_TO_TRASH)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if Duel.GetTurnPlayer()~=tp or rp~=tp or not re then return false end
    local src=re:GetHandler()
    return src and src:IsSigni() and src:IsClass(0,RACE_AKUMA) and eg:Filter(mine(tp),nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTargetGroup(tp,eg:Filter(mine(tp),nil),1,1)
  end)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetFirstTarget()
    if not (x and x:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,x,aux.STR.TO_HAND,aux.STR.TO_ENA)==0 then Duel.SendToHand(x) else Duel.SendToEna(x) end
  end)
  c:RegisterEffect(e1)
  -- 효과 하나에 한 번(FAQ 2·3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    -- [の間] 「このターン」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,1))
    e1:SetCode(EVENT_DECK_TO_TRASH)
    e1:SetCondition(function(e2,tp2,eg,ep,ev,re,r,rp) return rp==tp2 end)
    e1:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    e1:SetOperation(function(e2)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e2) then aux.AddPower(e,tc,-5000) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
