-- WXDi-P08-048 幻竜姫　ダークゲツァル
-- 【常】：このシグニは下にレベル１、レベル２、レベル３のシグニがそれぞれ１枚以上あるかぎり、「【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－12000する。」を得る。それぞれ２枚以上あるかぎり、追加で【アサシン】を得る。
-- 【自】：あなたのアタックフェイズ開始時、あなたのデッキをシャッフルし上からカード４枚をこのシグニの下に置く。（表向きで置く）
local s,id=GetID()
-- 아래의 레벨 lv 시그니가 n장 이상
local function under(h,n)
  for lv=1,3 do
    if h:GetUnderGroup():Filter(function(x) return x:IsSigni() and x:GetLevel()==lv end,nil):GetCount()<n then return false end
  end
  return true
end
function s.initial_effect(c)
  -- [の間] 【常】 【アサシン】은 6장 이상이 필요(FAQ 1)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  g:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-12000) end  -- [まで] ターン終了時まで
  end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return under(e:GetHandler(),1) end)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,0))
  e2:SetCode(EFFECT_ASSASSIN)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e) return under(e:GetHandler(),2) end)
  c:RegisterEffect(e2)
  -- 덱이 3장 이하면 전부(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,1))
  e3:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e3:SetRange(LOCATION_SZONE)
  e3:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    aux.ShuffleDeck(tp)
    local t=Duel.GetDecktopGroup(tp,4)
    if t:GetCount()>0 and h:IsLocation(LOCATION_SZONE) then Duel.PutUnder(h,t) end
  end)
  c:RegisterEffect(e3)
end
