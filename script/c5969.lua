-- WXDi-P16-013 扉の俯瞰者　ウムル＝トレ
-- 【出】：各プレイヤーは自分のデッキの上からカードを３枚トラッシュに置く。
-- 【起】《ターン１回》《黒×0》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをあなたのトラッシュにある黒のカード１０枚につき－5000する。
-- 【起】《ゲーム１回》《黒×0》：あなたのトラッシュから黒のシグニを２枚まで対象とし、それらを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    for _,p in ipairs{tp,1-tp} do
      local g=Duel.GetDecktopGroup(p,3)
      if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local n=Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_BLACK) end,tp,LOCATION_TRASH,0,nil):GetCount()//10
    if tc and tc:IsRelateToEffect(e) and n>0 then aux.AddPower(e,tc,-5000*n) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    Duel.SetSelectCheck(function(g) return Duel.CanPutAll(g,tp) end)
    for x in Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:IsColor(COLOR_BLACK) end,tp,LOCATION_TRASH,0,0,2,nil):Iter() do
      if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end
    end
  end)
  c:RegisterEffect(e3)
end
