-- WXEX2-29 羅星姫　ペルセデス
-- 【自】：対戦相手のシグニ１体が効果によって場に出たとき、そのシグニを凍結し、ターン終了時まで、そのシグニは能力を失う。
-- 【出】《白》：このシグニをチアガールにする。
-- 【起】《ターン１回》《無》：対戦相手のシグニ１体を対象とし、それをトラッシュに置く。そうした場合、各プレイヤーは自分のデッキからそのシグニと同じレベルのシグニ１枚を探して場に出し、デッキをシャッフルする。
-- ライフバースト：あなたのトラッシュから白のシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- 상대 쪽 【出】보다 먼저일 수 있어도 한 번 트리거한 【出】은 발동한다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return r&REASON_EFFECT~=0 and eg:Filter(function(x) return x:IsSigni() and x:GetControler()~=tp end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp,eg)
    for x in eg:Filter(function(w) return w:IsSigni() and w:GetControler()~=tp and w:IsLocation(LOCATION_SZONE) end,nil):Iter() do
      Duel.Freeze(x)
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{W}")
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetEnaCost("{C}")
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local lv=tc:GetLevel()
    if Duel.SendToTrash(tc,REASON_EFFECT)==0 then return end
    for _,p in ipairs{tp,1-tp} do
      local x=aux.Search(p,function(w) return w:IsSigni() and w:GetLevel()==lv end,1):GetFirst()
      if x then Duel.PutOnField(x,p) end
      aux.ShuffleDeck(p)
    end
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_WHITE) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e9:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,tc,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.SendToHand(tc,REASON_EFFECT) else Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e9)
end
