-- WXK08-048 轟書　エノキアン
-- 【常】：あなたのアタックフェイズの間、このシグニはこのカードの下にあるレベル３以下の黒の＜ウェポン＞のシグニの【自】能力を得る。
-- 【起】《ターン１回》《黒》：対象のあなたのトラッシュからシグニ１枚を対象のあなたの＜ウェポン＞のシグニ１体の下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 내 어택 페이즈 동안 아래의 레벨 3 이하 흑 ＜ウェポン＞ 시그니의 【自】 능력을 얻는다
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_GAIN_ABILITIES)
  e0:SetRange(LOCATION_SZONE)
  e0:SetValue(ABILITY_AUTO)
  e0:SetTarget(function(e,x) return x:IsSigni() and x:IsClass(0,RACE_WEAPON) and x:IsColor(COLOR_BLACK) and x:GetLevel()<=3 end)
  e0:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() and Duel.GetPhase()==PHASE_ATTACK end)
  c:RegisterEffect(e0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetEnaCost("{B}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_WEAPON) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    local x=g:Filter(function(y) return y:IsLocation(LOCATION_TRASH) end,nil):GetFirst()
    local host=g:Filter(function(y) return y:IsLocation(LOCATION_SZONE) end,nil):GetFirst()
    if x and host then Duel.PutUnder(host,Group.CreateGroup(x)) end
  end)
  c:RegisterEffect(e1)
end
